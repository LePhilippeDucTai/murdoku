// What the clues mean, and how a player reasons on them. Used by gen.mjs to keep only the cases
// where every clue is needed and where deduction is enough.
//
// A case P is { N, k, room, obj, victim }: an N by N plan, k rooms, the room and the furniture of
// each cell. People are numbered from 0, and a clue is { t, p, q?, v? }.

export const BLOCKED = new Set(['table', 'plante', 'etagere', 'piano']);
const DIRS = [[-1, 0], [1, 0], [0, -1], [0, 1]];

export function cellInfo(P, cell) {
  return { r: Math.floor(cell / P.N), c: cell % P.N, room: P.room[cell], obj: P.obj[cell] };
}
export function adjObjects(P, cell) {
  const { r, c } = cellInfo(P, cell);
  const s = new Set();
  for (const [dr, dc] of DIRS) {
    const r2 = r + dr, c2 = c + dc;
    if (r2 < 0 || r2 >= P.N || c2 < 0 || c2 >= P.N) continue;
    const o = P.obj[r2 * P.N + c2];
    if (o) s.add(o);
  }
  return s;
}

// Unary clues test a cell, binary clues test two; 'alone' needs to know where everyone is.
const BINARY = new Set(['same', 'diff', 'north', 'west', 'nextTo']);

export function testUnary(P, cl, cell) {
  const x = cellInfo(P, cell);
  const edge = x.r === 0 || x.c === 0 || x.r === P.N - 1 || x.c === P.N - 1;
  switch (cl.t) {
    case 'room': return x.room === cl.v;
    case 'notRoom': return x.room !== cl.v;
    case 'row': return x.r === cl.v;
    case 'col': return x.c === cl.v;
    case 'on': return x.obj === cl.v;
    case 'free': return x.obj === null;
    case 'next': return adjObjects(P, cell).has(cl.v);
    case 'edge': return edge;
    case 'inner': return !edge;
  }
  throw new Error(cl.t);
}
export function testBinary(P, cl, a, b) {
  const A = cellInfo(P, a), B = cellInfo(P, b);
  switch (cl.t) {
    case 'same': return A.room === B.room;
    case 'diff': return A.room !== B.room;
    case 'north': return A.r < B.r;
    case 'west': return A.c < B.c;
    case 'nextTo': return Math.abs(A.r - B.r) === 1 && Math.abs(A.c - B.c) === 1;
  }
  throw new Error(cl.t);
}

const groupsOf = new Map();
/** Every group of [size] among n. */
function groups(n, size) {
  const key = n * 10 + size;
  if (!groupsOf.has(key)) {
    const out = [];
    const grow = (from, g) => {
      if (g.length === size) out.push(g);
      else for (let i = from; i < n; i++) grow(i + 1, [...g, i]);
    };
    grow(0, []);
    groupsOf.set(key, out);
  }
  return groupsOf.get(key);
}

/** The cells each clue leaves to each person, before any reasoning. */
function openCells(P, clues) {
  const cells = [...Array(P.N * P.N).keys()].filter((c) => !BLOCKED.has(P.obj[c]));
  return Array.from({ length: P.N }, (_, p) => {
    const mine = clues.filter((cl) => cl.p === p && cl.t !== 'alone' && !BINARY.has(cl.t));
    return cells.filter((c) => mine.every((cl) => testUnary(P, cl, c)));
  });
}

/**
 * Crosses out of [open] every cell that direct reasoning excludes, until nothing moves. Returns
 * false on a contradiction. The reasoning is that of a player with crosses:
 * - a row or column taken by someone is closed to the others, and the last person who can reach
 *   a row or column has to be there. With [group] above 1, the same for two people who share
 *   the same two rows, and so on;
 * - a clue about two people excludes a cell that leaves the other one nowhere to stand;
 * - someone who is alone keeps the others out of the room;
 * - with [victimRule], the victim shares the room with exactly one person.
 */
export function deduce(P, clues, open, { group = 1, victimRule = true } = {}) {
  const n = P.N;
  const lines = [(c) => Math.floor(c / n), (c) => c % n];
  const binary = clues.filter((cl) => BINARY.has(cl.t));
  const alone = clues.filter((cl) => cl.t === 'alone');
  let moved = true;
  const keep = (p, test) => {
    const left = open[p].filter(test);
    if (left.length !== open[p].length) { open[p] = left; moved = true; }
    return left.length > 0;
  };
  /** The room someone must be in, or -1 while several are possible. */
  const roomFor = (p) => {
    const r = P.room[open[p][0]];
    return open[p].every((c) => P.room[c] === r) ? r : -1;
  };
  if (open.some((l) => !l.length)) return false;
  while (moved) {
    moved = false;
    for (const line of lines) {
      for (let size = 1; size <= group; size++) {
        for (const g of groups(n, size)) {
          const reach = new Set(g.flatMap((p) => open[p].map(line)));
          if (reach.size < size) return false;
          if (reach.size === size) {
            for (let q = 0; q < n; q++) if (!g.includes(q) && !keep(q, (c) => !reach.has(line(c)))) return false;
          }
          // The same group read as rows (or columns): who can still reach them?
          const who = [];
          for (let q = 0; q < n; q++) if (open[q].some((c) => g.includes(line(c)))) who.push(q);
          if (who.length < size) return false;
          if (who.length === size) for (const q of who) if (!keep(q, (c) => g.includes(line(c)))) return false;
        }
      }
    }
    const apart = (a, b) => lines.every((line) => line(a) !== line(b));
    for (const cl of binary) {
      if (!keep(cl.p, (a) => open[cl.q].some((b) => apart(a, b) && testBinary(P, cl, a, b)))) return false;
      if (!keep(cl.q, (b) => open[cl.p].some((a) => apart(a, b) && testBinary(P, cl, a, b)))) return false;
    }
    for (const { p } of alone) {
      for (let q = 0; q < n; q++) {
        if (q === p) continue;
        const r = roomFor(q), mine = roomFor(p);
        if (r >= 0 && !keep(p, (c) => P.room[c] !== r)) return false;
        if (mine >= 0 && !keep(q, (c) => P.room[c] !== mine)) return false;
      }
    }
    if (victimRule) {
      const sure = Array(P.k).fill(0), maybe = Array(P.k).fill(0);
      for (let q = 0; q < n; q++) {
        if (q === P.victim) continue;
        if (roomFor(q) >= 0) sure[roomFor(q)]++;
        for (const r of new Set(open[q].map((c) => P.room[c]))) maybe[r]++;
      }
      if (!keep(P.victim, (c) => sure[P.room[c]] <= 1 && maybe[P.room[c]] >= 1)) return false;
      const r = roomFor(P.victim);
      if (r >= 0 && (sure[r] === 1 || maybe[r] === 1)) {
        for (let q = 0; q < n; q++) {
          if (q === P.victim || roomFor(q) === r || !open[q].some((c) => P.room[c] === r)) continue;
          // The place is taken, or this is the only person left to take it.
          if (!keep(q, (c) => (P.room[c] === r) === (sure[r] === 0))) return false;
        }
      }
    }
  }
  return true;
}

const settled = (open) => open.every((l) => l.length === 1);
const suppose = (open, p, c) => open.map((l, q) => (q === p ? [c] : l));

/**
 * How many solutions the clues leave, up to [limit]. The rule about the victim is left out unless
 * asked for: the clues have to be enough by themselves.
 */
export function countSolutions(P, clues, { limit = 2, victimRule = false } = {}) {
  let found = 0;
  const search = (open) => {
    if (!deduce(P, clues, open, { victimRule })) return;
    if (settled(open)) { found++; return; }
    let p = -1;
    for (let q = 0; q < P.N; q++) if (open[q].length > 1 && (p < 0 || open[q].length < open[p].length)) p = q;
    for (const c of open[p]) {
      search(suppose(open, p, c));
      if (found >= limit) return;
    }
  };
  search(openCells(P, clues));
  return found;
}

/** The clues that a player who also uses the rule about the victim could do without. */
export const uselessClues = (P, clues) =>
  clues.filter((cl) => countSolutions(P, clues.filter((x) => x !== cl), { victimRule: true }) === 1);

/**
 * How many times the player has to say "suppose X stands here" and meet a contradiction by direct
 * reasoning, taking the most telling supposition each time. 0 when direct reasoning is enough,
 * Infinity past [max] or when a supposition within a supposition would be needed.
 */
export function suppositions(P, clues, { max = 9, group = 2, victimRule = true } = {}) {
  let open = openCells(P, clues);
  if (!deduce(P, clues, open, { group, victimRule })) return Infinity;
  for (let k = 0; ; k++) {
    if (settled(open)) return k;
    if (k === max) return Infinity;
    let best = null, size = Infinity;
    for (let p = 0; p < P.N; p++) {
      if (open[p].length < 2) continue;
      for (const c of open[p]) {
        if (deduce(P, clues, suppose(open, p, c), { victimRule })) continue;
        const left = open.map((l, q) => (q === p ? l.filter((x) => x !== c) : l));
        if (!deduce(P, clues, left, { group, victimRule })) return Infinity;
        const total = left.reduce((sum, l) => sum + l.length, 0);
        if (total < size) { size = total; best = left; }
      }
    }
    if (!best) return Infinity;
    open = best;
  }
}

/**
 * What each level asks of the player, from the clues alone:
 * - easy: each deduction follows from the last;
 * - medium: still no supposition, but the player has to reason on two people at once;
 * - hard: one to three suppositions, each refuted by direct reasoning.
 *
 * The rule about the victim only serves to name the murderer. A player may still use it as a short
 * cut, but it does not bring the case down to the level below.
 */
export function suits(P, clues, level) {
  const direct = (group, victimRule) => suppositions(P, clues, { max: 0, group, victimRule }) === 0;
  if (level === 'easy') return direct(1, false);
  if (level === 'medium') return direct(2, false) && !direct(1, true);
  const s = suppositions(P, clues, { max: 3, victimRule: false });
  return s >= 1 && s <= 3 && !direct(2, true);
}

/** Whether the clues leave a single solution, are all needed, and suit the level. */
export const wellPosed = (P, clues, level) =>
  countSolutions(P, clues) === 1 && suits(P, clues, level) && uselessClues(P, clues).length === 0;
