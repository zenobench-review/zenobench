"""An executable order for the actions a planner starts at the same integer instant (MultiZenoTravel).

MO-DaE_YAHSP lists the actions of one instant in no meaningful order (a start printed T only carries 0.01 per
action listed before it), and its plans may hold no-op pairs (a person boarding a plane and leaving it at once).
retime_plan.py keeps the given order and moves an action only when it cannot yet execute, taking the first one
that can; a no-op pair can then strand a person (boarded on another plane first). Here each instant's actions are
ordered by a depth-first search that tries the given order first, so a plan whose
order already executes is returned unchanged.

When that search gives up (NODES), the instant is decided exactly. The instant's actions split into groups that
share no plane and no person, and so commute. Each group is first ordered by construction, in four phases: the
debarks of persons aboard at the start; then each board followed at once by a debark of the same person from the same
plane (a round trip, which leaves both free again); then the boards left; then the flights. The order built is
kept only if it executes (_step, action by action). Otherwise a depth-first search in the given order decides the
group, skipping a state already found dead and any state where a count rules out every order: a plane's boards minus
its debarks must leave it with 0 or 1 person, a person's must leave it aboard at most one plane, a person's boards of
one plane minus its debarks from it must leave it aboard 0 or 1 times, and a plane that has taken off has no board or
debark left (it lands at least 1 later). An instant with no executable order (daemo's plan boards 8 persons on one
plane at once, for one) still returns the plan as given, and VAL rejects it.

    ordered(rows, problem) -> (rows, changed)   rows: (instant, words, duration), sorted by instant
"""
import re

Row = tuple  # (int instant, list[str] words, int duration)
NODES = 200_000  # depth-first nodes per instant before giving up (the plan is then returned as given)
EXACT_NODES = 5_000_000  # the exact search's nodes per group of an instant before giving up


def _state(problem: str):
    init = problem.split(":init", 1)[1].split(":goal", 1)[0]
    loc = dict(re.findall(r"\(\s*at\s+(\S+)\s+(\S+?)\s*\)", init))
    libre = frozenset(re.findall(r"\(\s*libre\s+(\S+?)\s*\)", init))
    return {k.lower(): v.lower() for k, v in loc.items()}, frozenset(x.lower() for x in libre)


def _step(words, loc, libre, t, d):
    """The state after one action, or None if it cannot execute; a flight also returns its arrival."""
    w = [x.lower() for x in words]
    if w[0] == "board":
        p, a, c = w[1:4]
        if loc.get(p) == c and loc.get(a) == c and a in libre:
            return {**loc, p: ("in", a)}, libre - {a}, None
    elif w[0] == "debark":
        p, a, c = w[1:4]
        if loc.get(p) == ("in", a) and loc.get(a) == c:
            return {**loc, p: c}, libre | {a}, None
    elif w[0] == "fly":
        a, x, y = w[1:4]
        if loc.get(a) == x:
            return {**loc, a: None}, libre, (t + d, a, y)
    return None


def _counts_ok(rest, loc, libre) -> bool:
    """False when a count rules out every order of `rest` from this state (see the module's docstring)."""
    load: dict = {}
    aboard: dict = {}
    ride: dict = {}
    for _, w, _ in rest:
        if w[0] in ("board", "debark"):
            s = 1 if w[0] == "board" else -1
            load[w[2]] = load.get(w[2], 0) + s
            aboard[w[1]] = aboard.get(w[1], 0) + s
            ride[w[1], w[2]] = ride.get((w[1], w[2]), 0) + s
    for a, n in load.items():
        if loc.get(a) is None or (0 if a in libre else 1) + n not in (0, 1):
            return False
    if not all((1 if loc.get(p) == ("in", a) else 0) + n in (0, 1) for (p, a), n in ride.items()):
        return False
    return all((1 if isinstance(loc.get(p), tuple) else 0) + n in (0, 1) for p, n in aboard.items())


def _groups(group: list) -> list:
    """The instant's actions split into groups sharing no plane and no person, in order of first action."""
    parent: dict = {}

    def find(x):
        while parent.setdefault(x, x) != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    for _, w, _ in group:
        objs = w[1:3] if w[0] in ("board", "debark") else w[1:2]
        for o in objs[1:]:
            parent[find(o)] = find(objs[0])
    out: dict = {}
    for row in group:
        out.setdefault(find(row[1][1]), []).append(row)
    return list(out.values())


def _built(group: list, loc, libre, t):
    """The four-phase order of the module's docstring, if it executes; None otherwise (the search then decides)."""
    rest = list(group)
    seq: list = []
    arr: list = []

    def take(row) -> bool:
        nonlocal loc, libre
        nxt = _step(row[1], loc, libre, t, row[2])
        if nxt is None:
            return False
        loc, libre = nxt[0], nxt[1]
        arr.extend([nxt[2]] if nxt[2] else [])
        seq.append(row)
        rest.remove(row)
        return True

    for row in [r for r in rest if r[1][0] == "debark" and loc.get(r[1][1]) == ("in", r[1][2])]:
        if loc.get(row[1][1]) == ("in", row[1][2]):  # one debark per person aboard
            take(row)
    progress = True
    while progress:  # round trips
        progress = False
        for row in [r for r in rest if r[1][0] == "board"]:
            back = next((r for r in rest if r[1][0] == "debark" and r[1][1:3] == row[1][1:3]), None)
            if back is not None and row in rest and take(row):
                if not take(back):
                    return None
                progress = True
    for kind in ("board", "debark", "fly"):
        for row in [r for r in rest if r[1][0] == kind]:
            take(row)
    return (seq, loc, libre, arr) if not rest else None


class GaveUp(Exception):
    """The exact search spent EXACT_NODES on a group without deciding it."""


def _exact(group: list, loc, libre, t):
    """An executable order of one group of actions sharing planes or persons, or None if none exists; GaveUp after
    EXACT_NODES nodes."""
    objs = sorted({o for _, w, _ in group for o in (w[1:3] if w[0] != "fly" else w[1:2])})
    dead: set = set()
    budget = [EXACT_NODES]

    def dfs(rest, loc, libre):
        if not rest:
            return [], loc, libre, []
        key = (frozenset(id(r) for r in rest), tuple(loc.get(o) for o in objs), libre)
        if key in dead or not _counts_ok(rest, loc, libre):
            return None
        budget[0] -= 1
        if budget[0] < 0:
            raise GaveUp
        for k, row in enumerate(rest):
            nxt = _step(row[1], loc, libre, t, row[2])
            if nxt is None:
                continue
            sub = dfs(rest[:k] + rest[k + 1:], nxt[0], nxt[1])
            if sub is not None:
                return [row] + sub[0], sub[1], sub[2], ([nxt[2]] if nxt[2] else []) + sub[3]
        dead.add(key)
        return None

    return dfs(group, loc, libre)


def _exact_instant(group: list, loc, libre, t):
    """The exact search over the instant, group by group; None when a group has no order (or its budget is spent)."""
    seq: list = []
    arr: list = []
    for g in _groups([(r[0], [x.lower() for x in r[1]], r[2]) for r in group]):
        try:
            found = _built(g, loc, libre, t) or _exact(g, loc, libre, t)
        except GaveUp:
            return None
        if found is None:
            return None
        seq += found[0]
        loc, libre = found[1], found[2]
        arr += found[3]
    by_words = {}
    for r in group:  # the caller's own rows, in the order found
        by_words.setdefault(tuple(x.lower() for x in r[1]), []).append(r)
    return [by_words[tuple(r[1])].pop(0) for r in seq], loc, libre, arr


def ordered(rows: list, problem: str):
    loc, libre = _state(problem)
    arrivals: list = []
    out: list = []
    changed = False
    i = 0
    while i < len(rows):
        t = rows[i][0]
        j = i
        while j < len(rows) and rows[j][0] == t:
            j += 1
        for arr in sorted(x for x in arrivals if x[0] <= t):
            loc = {**loc, arr[1]: arr[2]}
            arrivals.remove(arr)
        group, budget = rows[i:j], [NODES]

        def dfs(rest, loc, libre):
            if not rest:
                return [], loc, libre, []
            budget[0] -= 1
            if budget[0] < 0:
                return None
            for k, row in enumerate(rest):
                nxt = _step(row[1], loc, libre, t, row[2])
                if nxt is None:
                    continue
                sub = dfs(rest[:k] + rest[k + 1:], nxt[0], nxt[1])
                if sub is not None:
                    return [row] + sub[0], sub[1], sub[2], ([nxt[2]] if nxt[2] else []) + sub[3]
            return None

        found = dfs(group, loc, libre)
        if found is None:
            found = _exact_instant(group, loc, libre, t)
        if found is None:  # no executable order: the plan is returned as given, and VAL rejects it
            return rows, False
        seq, loc, libre, arr = found
        arrivals += arr
        changed |= seq != group
        out += seq
        i = j
    return out, changed
