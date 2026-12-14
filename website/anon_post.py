#!/usr/bin/env python3
"""Post-process the anonymous build: python3 anon_post.py OUT (needs ANON_SITE_URL, ANON_REPO_URL).

Points repository links at the review copy (anon-config.toml), turns links to files or pages the
copy lacks into text, and fails if any page still identifies the authors. With ANON_COPY_ROOT,
every linked file must exist there.
"""
from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import tomllib
from pathlib import Path
from urllib.parse import unquote

SITE = Path(__file__).resolve().parent
ROOT = SITE.parent
TEXT = {".html", ".js", ".json", ".xml", ".css", ".md", ".txt", ".svg", ".dat"}

CONFIG = tomllib.loads((SITE / "anon-config.toml").read_text(encoding="utf-8"))
COPY_PATHS = list(CONFIG["copy_paths"].items())
# Links to this ref (gen_review_proofs.py) keep their line anchors: the copy holds that commit.
REVIEW_REF = "review"
SITE_PAGES = {"doc/theory/exact-front.md": "proofs.html"}
# Names to audit for: $ANON_DENY (comma-separated) or anon-deny.txt, which the copy does not ship.
_words = os.environ.get("ANON_DENY", "").split(",")
if (SITE / "anon-deny.txt").exists():
    _words += (SITE / "anon-deny.txt").read_text(encoding="utf-8").split()
DENY_WORDS = [w.strip() for w in _words if w.strip()]
DENY = re.compile("(?i)" + "|".join([re.escape(w) for w in DENY_WORDS] +
                                    [r"(?:anon|source)\\?\.invalid", "/Users/", "/home/", "/private/tmp"]))
ANCHOR = re.compile(r'<a\b([^>]*?)\bhref="([^"]*)"([^>]*)>(.*?)</a>', re.S)


SOURCE_PLACEHOLDER = "https://source.invalid/repo"


def source_repos() -> list[str]:
    repos = [SOURCE_PLACEHOLDER]
    cfg = SITE / "_quarto-public.yml"
    if cfg.exists():
        m = re.search(r"^\s*repo-url:\s*(\S+)", cfg.read_text(encoding="utf-8"), re.M)
        if m:
            repos.append(m.group(1).rstrip("/"))
    return repos


def copy_path(path: str) -> str | None:
    for src, dst in COPY_PATHS:
        if path == src or (src.endswith("/") and path.startswith(src)):
            return dst + path[len(src):]
    return None


LOG: list[str] = []
COPY_ROOT = os.environ.get("ANON_COPY_ROOT")
TARGETS: dict[str, str] = {}  # copy path -> page
ANCHORS: list[tuple[str, int, str, str]] = []  # (copy path, line, declaration, page)


def strip_tags(s: str) -> str:
    return re.sub(r"<[^>]+>", "", s).strip()


def unlink(inner: str) -> str:
    return re.sub(r"\s*↗\s*$", "", inner)


def rewrite_html(text: str, page: Path, out: Path, srcs: list[str], repo: str, counts: dict[str, int]) -> str:
    def missing(href: str) -> bool:
        if re.match(r"^(?:[a-z]+:|#|//)", href) or not href.split("#")[0]:
            return False
        p = (page.parent / unquote(href.split("#")[0].split("?")[0])).resolve()
        return not (p / "index.html" if p.is_dir() else p).exists()

    def card(m: re.Match[str]) -> str:
        if not missing(m.group(1)):
            return m.group(0)
        counts["cards removed"] += 1
        LOG.append(f"{page.name}: card linking to {m.group(1)} removed")
        return ""
    text = re.sub(r'\s*<li><a class="route" href="([^"]+)">.*?</a></li>', card, text, flags=re.S)

    def one(m: re.Match[str]) -> str:
        pre, href, post, inner = m.groups()
        src = next((r for r in srcs if href == r or href.startswith(r + "/")), None)
        if src:
            rest = href[len(src):]
            fm = re.match(r"/(?:blob|tree|raw)/([^/]+)/([^#?]+)(#[^?]*)?", rest)
            path = unquote(fm.group(2)) if fm else ""
            frag = fm.group(3) or "" if fm else ""
            is_lines = re.fullmatch(r"#L\d+(?:-L\d+)?", frag) is not None
            lines = frag if is_lines and fm.group(1) == REVIEW_REF else ""
            section = "" if is_lines else frag
            if path in SITE_PAGES and (out / SITE_PAGES[path]).exists():
                counts["to site page"] += 1
                return f'<a{pre}href="{os.path.relpath(out / SITE_PAGES[path], page.parent)}"{post}>{inner}</a>'
            dst = copy_path(path)
            if dst:
                counts["mapped"] += 1
                TARGETS.setdefault(dst, page.name)
                if lines:
                    ANCHORS.append((dst, int(lines[2:].split("-")[0]), strip_tags(inner).split(".")[-1], page.name))
                if not lines:
                    inner = re.sub(r",\s*lines?\s+\d+(?:[–-]\d+)?", "", inner)
                return f'<a{pre}href="{repo}/blob/main/{dst}{lines or section}"{post}>{inner}</a>'
            counts["unlinked repo"] += 1
            LOG.append(f"{page.name}: repository link {rest} -> text {strip_tags(inner)!r}")
            return unlink(inner)
        if not missing(href):
            return m.group(0)
        counts["unlinked page"] += 1
        LOG.append(f"{page.name}: link to {href}, not in this build -> text {strip_tags(inner)!r}")
        return unlink(inner)
    return ANCHOR.sub(one, text)


def js_regex(url: str) -> str:
    return re.sub(r"([/.])", r"\\\1", url)


def own_commits(tokens: set[str]) -> set[str]:
    if not tokens or not (ROOT / ".git").exists():
        return set()
    names = sorted(tokens)
    try:
        run = subprocess.run(["git", "cat-file", "--batch-check=%(objecttype)"], cwd=ROOT, capture_output=True,
                             text=True, input="".join(t + "\n" for t in names), check=True)
    except (OSError, subprocess.CalledProcessError):
        return set()
    return {t for t, line in zip(names, run.stdout.splitlines()) if line in ("commit", "tag")}


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    out = Path(sys.argv[1]).resolve()
    site_url, repo = os.environ.get("ANON_SITE_URL"), os.environ.get("ANON_REPO_URL")
    if not site_url or not repo:
        raise SystemExit("anon: set ANON_SITE_URL and ANON_REPO_URL")
    site_url, repo = site_url.rstrip("/") + "/", repo.rstrip("/")
    srcs = source_repos()
    counts = {"mapped": 0, "to site page": 0, "unlinked repo": 0, "unlinked page": 0,
              "cards removed": 0}
    # Quarto copies the source of a linked page it does not render.
    for p in sorted(out.rglob("*.qmd")):
        print(f"anon: removed the source copy {p.relative_to(out)}")
        p.unlink()
    files = [p for p in out.rglob("*") if p.is_file() and p.suffix in TEXT and "site_libs" not in p.parts]
    for p in files:
        t = p.read_text(encoding="utf-8", errors="strict")
        new = t
        for old, value in (("https://anon.invalid/site/", site_url), ("https://anon.invalid/repo", repo)):
            new = new.replace(old, value).replace(js_regex(old), js_regex(value))
        if p.suffix == ".html":
            new = rewrite_html(new, p, out, srcs, repo, counts)
            script = os.path.relpath(out / "js/navigation.js", p.parent)
            new = new.replace("</body>", f'<script src="{script}"></script>\n</body>')
        elif p.name == "search.json":
            entries = json.loads(re.sub(r"\s*↗", "", new))
            for entry in entries:
                if entry["href"] == "suite/v1/index.html":
                    entry["text"] = "Browse 222 instances by map, size, front shape and transfer requirement."
                if entry["href"] == "problem.html":
                    entry["text"] += " Passenger transfer, hand-over, no transfer, zero separation."
                if entry["href"] == "instances/evaluate.html":
                    entry["text"] += " Score a planner, PDDL validation and hypervolume."
                if entry["href"] == "review/proofs.html":
                    entry["text"] += " Every result of the supplement, with its proof and its Lean declarations."
            data = json.loads((out / "suite/v1/data/index.json").read_text())["data"]
            for i, name in enumerate(data["id"]):
                href = f"suite/v1/index.html#i={name}"
                label = "Transfer required" if data["needs_ho"][i] else "No transfer required"
                entries.append({"objectID": href, "href": href, "title": name,
                                "section": "ZenoBench v1",
                                "text": f"{name} · {data['k'][i]} Pareto points · {label}"})
            new = json.dumps(entries, ensure_ascii=False, indent=2)
        if new != t:
            p.write_text(new, encoding="utf-8")
    print("anon: " + ", ".join(f"{v} {k}" for k, v in counts.items()))
    print("\n".join(f"anon:   {line}" for line in LOG))

    bad: list[str] = []
    hexes: dict[str, Path] = {}
    if COPY_ROOT:
        gone = sorted(d for d in TARGETS if not (Path(COPY_ROOT) / d).exists())
        bad += [f"{TARGETS[d]}: links to {d}, which the copy does not hold" for d in gone]
        print(f"anon: {len(TARGETS) - len(gone)} of {len(TARGETS)} linked files are in {COPY_ROOT}")
        for dst, line, name, pg in ANCHORS:
            f = Path(COPY_ROOT) / dst
            text = f.read_text(encoding="utf-8").splitlines() if f.exists() else []
            if not (0 < line <= len(text) and re.search(rf"\b{re.escape(name)}\b", text[line - 1])):
                bad.append(f"{pg}: {dst}#L{line} is not the declaration of {name} in the copy")
        print(f"anon: {len(ANCHORS)} line anchors checked")
    every = sorted(q for q in out.rglob("*") if q.is_file())
    for p in every:
        t = p.read_bytes().decode("utf-8", errors="replace")
        for m in DENY.finditer(t):
            bad.append(f"{p.relative_to(out)}: {t[max(0, m.start() - 40):m.end() + 40]!r}")
        for m in re.finditer(r"(?<![0-9a-fA-F])[0-9a-f]{7,40}(?![0-9a-fA-F])", t):
            hexes.setdefault(m.group(0), p)
    for h in sorted(own_commits(set(hexes))):
        bad.append(f"{hexes[h].relative_to(out)}: commit id {h}")
    if bad:
        print("\n".join(f"anon: {b}" for b in bad[:200]), file=sys.stderr)
        raise SystemExit(f"anon: {len(bad)} problems in {out} (identifying strings, or links to files the copy does not hold)")
    print(f"anon: audit clean ({len(every)} files, {len(DENY_WORDS)} names)")
    if not DENY_WORDS:
        print("anon: warning: no names audited (set ANON_DENY)", file=sys.stderr)


if __name__ == "__main__":
    main()
