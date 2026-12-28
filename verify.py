"""Independent brute-force check: every puzzle in puzzles.js (or in the file given as argument,
such as the app's puzzles.json) has exactly one solution, equal to the stored one, the murderer is
the only other person in the victim's room, and no clue can be removed: without any one of them there
would be several solutions."""
import itertools, json, pathlib, sys

BLOCKED = {"table", "plante", "etagere", "piano"}
src = (pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).with_name("puzzles.js")).read_text()
puzzles = json.loads(src[src.index("["): src.rindex("]") + 1])

def solutions(pz, without=None):
    n = pz["N"]; room = pz["roomOf"]; obj = pz["obj"]
    clues = [c["c"] for i, c in enumerate(pz["clues"]) if i != without]
    rc = lambda cell: divmod(cell, n)
    def adj_objs(cell):
        r, c = rc(cell)
        return {obj[(r + dr) * n + c + dc] for dr, dc in ((1,0),(-1,0),(0,1),(0,-1))
                if 0 <= r + dr < n and 0 <= c + dc < n and obj[(r + dr) * n + c + dc]}
    edge = lambda cell: rc(cell)[0] in (0, n-1) or rc(cell)[1] in (0, n-1)
    out = []
    pos = [None] * n
    # Cells each person may take by the clues about them alone. Whoever has the fewest goes first,
    # which only changes the time it takes.
    def allowed(p):
        mine = [cl for cl in clues if cl["p"] == p and cl.get("q") is None and cl["t"] != "alone"]
        cells = []
        for cell in range(n * n):
            pos[p] = cell
            if obj[cell] not in BLOCKED and ok(pz, pos, mine, rc, adj_objs, edge, room, obj, final=False):
                cells.append(cell)
        pos[p] = None
        return cells
    cells = [allowed(p) for p in range(n)]
    order = sorted(range(n), key=lambda p: len(cells[p]))
    rank = {p: i for i, p in enumerate(order)}
    pairs = [[cl for cl in clues if cl.get("q") is not None and max(rank[cl["p"]], rank[cl["q"]]) == i]
             for i in range(n)]
    def rec(i, rows, cols):
        if len(out) > 1: return
        if i == n:
            if ok(pz, pos, clues, rc, adj_objs, edge, room, obj): out.append(pos[:])
            return
        p = order[i]
        for cell in cells[p]:
            r, c = rc(cell)
            if r in rows or c in cols: continue
            pos[p] = cell
            # prune with the clues about two people both placed (alone/victim rule only at the end)
            if ok(pz, pos, pairs[i], rc, adj_objs, edge, room, obj, final=False):
                rec(i + 1, rows | {r}, cols | {c})
        pos[p] = None
    rec(0, frozenset(), frozenset())
    return out

def ok(pz, pos, clues, rc, adj_objs, edge, room, obj, final=True):
    for cl in clues:
        a = pos[cl["p"]]; t = cl["t"]; v = cl.get("v")
        b = pos[cl["q"]] if cl.get("q") is not None else None
        good = {
            "room": lambda: room[a] == v, "notRoom": lambda: room[a] != v,
            "row": lambda: rc(a)[0] == v, "col": lambda: rc(a)[1] == v,
            "on": lambda: obj[a] == v, "free": lambda: obj[a] is None,
            "next": lambda: v in adj_objs(a), "edge": lambda: edge(a), "inner": lambda: not edge(a),
            "alone": lambda: sum(room[x] == room[a] for x in pos) == 1,
            "same": lambda: room[a] == room[b], "diff": lambda: room[a] != room[b],
            "north": lambda: rc(a)[0] < rc(b)[0], "west": lambda: rc(a)[1] < rc(b)[1],
            "nextTo": lambda: abs(rc(a)[0]-rc(b)[0]) == 1 and abs(rc(a)[1]-rc(b)[1]) == 1,
        }[t]()
        if not good: return False
    if not final: return True
    vr = room[pos[pz["victim"]]]
    return sum(room[x] == vr for x in pos) == 2

bad = 0
for pz in puzzles:
    sols = solutions(pz)
    vr = pz["roomOf"][pz["solution"][pz["victim"]]]
    others = [i for i, c in enumerate(pz["solution"]) if pz["roomOf"][c] == vr and i != pz["victim"]]
    useless = [c["text"] for i, c in enumerate(pz["clues"]) if len(solutions(pz, without=i)) == 1]
    good = not useless and len(sols) == 1 and sols[0] == pz["solution"] and others == [pz["murderer"]]
    bad += not good
    print(f"#{pz['id']} {pz['level']:6} {pz['N']}x{pz['N']} solutions={len(sols)} clues={len(pz['clues'])} useless={useless} {'OK' if good else 'FAIL'}")
sys.exit(1 if bad else 0)
