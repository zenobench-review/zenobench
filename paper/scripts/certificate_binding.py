"""Bind a certificate to the input it was produced for (doc/certificate-format.md of the pinned solver).

A checker accepts a certificate for the instance written in it, under the assumptions it lists, for every central
table that satisfies them (and agrees with a listed `central` block). Acceptance says nothing about another input.
So a newly produced certificate counts only if, against the intended data file:
  - `instance n t p` is the manifest's n, t, p, and `d`, `dbar`, `c` are the data file's (dbar = d when the data
    file has two rows);
  - every entry of a `central` block equals the intended table's entry, in both directions;
  - every listed assumption holds on the intended table: the data file's `central` matrix, or, without one, zeno's
    default table d_ij = max(d_i, dbar_i) + max(d_j, dbar_j) + 100. The tokens:
      S      d = dbar;
      A1, A1|AD   (A1) d_ij >= d_i + d_j, or (AΔ): dur(a, b) <= dur(a, x) + dur(x, b) for every three locations
             among C_I, the cities and C_G whose three flights exist (no C_I - C_G flight);
      A1-NS  d_ij >= min(d_i + d_j, dbar_i + dbar_j);
      T      d_ij >= max(|d_i - d_j|, |dbar_i - dbar_j|);
      T+AL   (T), and no crossed pair (d_x < d_y and dbar_y < dbar_x);
      H      d_ij >= |d_i - d_j|;
    an unknown token fails;
  - for a released instance, its front equals the committed exact front.
Returns the list of failures (empty: bound).
"""

from __future__ import annotations

from itertools import combinations
from typing import Any


def read_data(text: str) -> dict[str, Any]:
    rows: list[list[int]] = []
    central: list[list[int]] = []
    in_central = False
    for line in text.splitlines():
        s = line.strip()
        if not s:
            continue
        if s == "central":
            in_central = True
            continue
        (central if in_central else rows).append([int(x) for x in s.split()])
    d, c = rows[0], rows[-1]
    dbar = rows[1] if len(rows) == 3 else rows[0]
    return {"d": d, "dbar": dbar, "c": c, "central": central or None}


def table(data: dict[str, Any]) -> list[list[int]]:
    """The intended central table, cities 0..n-1."""
    d, dbar, central = data["d"], data["dbar"], data["central"]
    n = len(d)  # type: ignore[arg-type]
    if central:
        return central  # type: ignore[return-value]
    m = [max(d[i], dbar[i]) for i in range(n)]  # type: ignore[index]
    return [[0 if i == j else m[i] + m[j] + 100 for j in range(n)] for i in range(n)]


def read_certificate(text: str) -> dict[str, Any]:
    lines = text.splitlines()
    cert: dict[str, Any] = {"assume": [], "central": [], "front": []}
    i = 0
    while i < len(lines):
        head, _, rest = lines[i].partition(" ")
        if head == "instance" and "instance" not in cert:
            cert["instance"] = [int(x) for x in rest.split()]
        elif head in ("d", "dbar", "c") and head not in cert:
            cert[head] = [int(x) for x in rest.split()]
        elif head == "assume":
            cert["assume"] = rest.split()
        elif head == "central" and not cert["central"]:
            k = int(rest)
            cert["central"] = [tuple(int(x) for x in lines[i + 1 + j].split()) for j in range(k)]
            i += k
        elif head == "front":
            k = int(rest)
            cert["front"] = sorted((int(a), int(b)) for a, b in (lines[i + 1 + j].split() for j in range(k)))
            break
        i += 1
    cert.setdefault("dbar", cert.get("d"))
    return cert


def assumption_holds(token: str, data: dict[str, Any], dc: list[list[int]]) -> bool:
    d, dbar = data["d"], data["dbar"]
    n = len(d)  # type: ignore[arg-type]
    pairs = list(combinations(range(n), 2))
    if token == "S":
        return d == dbar
    if token in ("A1", "A1|AD"):
        a1 = all(dc[i][j] >= d[i] + d[j] and dc[i][j] >= dbar[i] + dbar[j] for i, j in pairs)  # type: ignore[index]
        return a1 or triangle(data, dc)
    if token == "A1-NS":
        return all(dc[i][j] >= min(d[i] + d[j], dbar[i] + dbar[j]) for i, j in pairs)  # type: ignore[index]
    if token in ("T", "T+AL"):
        t_ok = all(dc[i][j] >= max(abs(d[i] - d[j]), abs(dbar[i] - dbar[j])) for i, j in pairs)  # type: ignore[index]
        if token == "T":
            return t_ok
        crossed = any((d[x] < d[y] and dbar[y] < dbar[x]) or (d[y] < d[x] and dbar[x] < dbar[y])  # type: ignore[index]
                      for x, y in pairs)
        return t_ok and not crossed
    if token == "H":
        return all(dc[i][j] >= abs(d[i] - d[j]) for i, j in pairs)  # type: ignore[index]
    return False


def triangle(data: dict[str, Any], dc: list[list[int]]) -> bool:
    """(AΔ) over C_I (index n), C_G (n + 1) and the cities; the C_I - C_G flight does not exist."""
    d, dbar = data["d"], data["dbar"]
    n = len(d)  # type: ignore[arg-type]
    ci, cg = n, n + 1
    INF = None

    def dur(a: int, b: int) -> int | None:
        if a == b:
            return 0
        if {a, b} == {ci, cg}:
            return INF
        if a == ci or b == ci:
            return d[b if a == ci else a]  # type: ignore[index]
        if a == cg or b == cg:
            return dbar[b if a == cg else a]  # type: ignore[index]
        return dc[a][b]

    locs = range(n + 2)
    for a in locs:
        for b in locs:
            ab = dur(a, b)
            if ab is None or a == b:
                continue
            for x in locs:
                ax, xb = dur(a, x), dur(x, b)
                if ax is not None and xb is not None and ab > ax + xb:
                    return False
    return True


def bind(cert_text: str, data_text: str, ntp: tuple[int, int, int],
         reference_front: list[tuple[int, int]] | None = None) -> list[str]:
    cert, data = read_certificate(cert_text), read_data(data_text)
    fail: list[str] = []
    if cert.get("instance") != list(ntp):
        fail.append(f"instance {cert.get('instance')} != {list(ntp)}")
    for key in ("d", "dbar", "c"):
        if cert.get(key) != data[key]:
            fail.append(f"{key} differs from the data file")
    if len(data["d"]) != ntp[0]:  # type: ignore[arg-type]
        fail.append("the data file has another n")
    dc = table(data)
    for i, j, dur in cert["central"]:  # type: ignore[misc]
        if not (1 <= i < j <= ntp[0]) or dc[i - 1][j - 1] != dur or dc[j - 1][i - 1] != dur:
            fail.append(f"central entry {i} {j} {dur} is not the intended table's")
    for token in cert["assume"]:  # type: ignore[union-attr]
        if not assumption_holds(token, data, dc):
            fail.append(f"assumption {token} fails on the intended table")
    if reference_front is not None and cert["front"] != sorted(reference_front):
        fail.append("front differs from the committed exact front")
    return fail
