"""Independent brute-force check: every puzzle in puzzles.js (or in the file given as argument,
such as the app's puzzles.json) has exactly one placement that obeys its clues, equal to the stored one, and the murderer is
the only other person in the victim's room. That last rule is not needed to find the placement, and no
clue can be removed even by someone who uses it: without any one of them there would be several
solutions."""
import itertools, json, pathlib, sys

BLOCKED = {"table", "plante", "etagere", "piano"}
src = (pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).with_name("puzzles.js")).read_text()
puzzles = json.loads(src[src.index("["): src.rindex("]") + 1])

def solutions(pz, without=None, victim_rule=False):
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
    unary = [[cl for cl in clues if cl["p"] == p and cl.get("q") is None and cl["t"] != "alone"] for p in range(n)]
    pairs = {(p, q): [cl for cl in clues if {cl["p"], cl.get("q")} == {p, q}] for p in range(n) for q in range(n) if p != q}
    def fits(p, cell, tests):
        pos[p] = cell
        good = ok(pz, pos, tests, rc, adj_objs, edge, room, obj, final=False)
        pos[p] = None
        return good
    def rec(left):
        if len(out) > 1: return
        if not left:
            if ok(pz, pos, clues, rc, adj_objs, edge, room, obj, victim_rule=victim_rule): out.append(pos[:])
            return
        # Whoever has the fewest cells left goes next, which only changes the time it takes.
        p = min(left, key=lambda q: len(left[q]))
        for cell in left[p]:
            r, c = rc(cell)
            pos[p] = cell
            rec({q: [x for x in cells if rc(x)[0] != r and rc(x)[1] != c and (not pairs[p, q] or fits(q, x, pairs[p, q]))]
                 for q, cells in left.items() if q != p})
        pos[p] = None
    rec({p: [x for x in range(n * n) if obj[x] not in BLOCKED and fits(p, x, unary[p])] for p in range(n)})
    return out

def ok(pz, pos, clues, rc, adj_objs, edge, room, obj, final=True, victim_rule=False):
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
    if not final or not victim_rule: return True
    vr = room[pos[pz["victim"]]]
    return sum(room[x] == vr for x in pos) == 2

bad = 0
for pz in puzzles:
    sols = solutions(pz)
    vr = pz["roomOf"][pz["solution"][pz["victim"]]]
    others = [i for i, c in enumerate(pz["solution"]) if pz["roomOf"][c] == vr and i != pz["victim"]]
    useless = [c["text"] for i, c in enumerate(pz["clues"]) if len(solutions(pz, without=i, victim_rule=True)) == 1]
    good = not useless and len(sols) == 1 and sols[0] == pz["solution"] and others == [pz["murderer"]]
    bad += not good
    print(f"#{pz['id']} {pz['level']:6} {pz['N']}x{pz['N']} solutions={len(sols)} clues={len(pz['clues'])} useless={useless} {'OK' if good else 'FAIL'}")
sys.exit(1 if bad else 0)
