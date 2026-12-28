// Murdoku puzzle generator: builds puzzles with a unique solution and writes puzzles.js.
// Usage: node gen.mjs [seed]              -> puzzles.js, the 10 puzzles of the web game
//        node gen.mjs [seed] --app <file> -> the 30 cases of the mobile app, as a JSON file
import { writeFileSync } from 'node:fs';

const appAt = process.argv.indexOf('--app');
const appOut = appAt > 0 ? process.argv[appAt + 1] : null;
const seedArg = process.argv[2] && !process.argv[2].startsWith('--') ? process.argv[2] : null;
let seed = Number(seedArg ?? (appOut ? 20270101 : 20261212)) >>> 0;
function rand() { // mulberry32
  seed = (seed + 0x6d2b79f5) >>> 0;
  let t = seed;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}
const ri = (n) => Math.floor(rand() * n);
const pick = (a) => a[ri(a.length)];
function shuffle(a) { for (let i = a.length - 1; i > 0; i--) { const j = ri(i + 1); [a[i], a[j]] = [a[j], a[i]]; } return a; }

const ROOM_NAMES = [
  ['la cuisine', 'Cuisine'], ['le salon', 'Salon'], ['le bureau', 'Bureau'], ['la bibliothèque', 'Bibliothèque'],
  ['la chambre', 'Chambre'], ['la salle de bain', 'Salle de bain'], ['le hall', 'Hall'], ['la véranda', 'Véranda'],
  ['la salle à manger', 'Salle à manger'], ['le fumoir', 'Fumoir'], ['la cave', 'Cave'], ['le grenier', 'Grenier'],
];
// blocked: nobody can stand there. walkable: a person can stand on it.
const OBJECTS = {
  table: { blocked: true, art: 'une table' },
  plante: { blocked: true, art: 'une plante' },
  etagere: { blocked: true, art: 'une étagère' },
  piano: { blocked: true, art: 'un piano' },
  chaise: { blocked: false, art: 'une chaise', on: 'assis(e) sur une chaise' },
  tapis: { blocked: false, art: 'un tapis', on: 'debout sur un tapis' },
  lit: { blocked: false, art: 'un lit', on: 'allongé(e) sur un lit' },
};
const PEOPLE = [
  ['Agathe', 'f'], ['Basile', 'm'], ['Capucine', 'f'], ['Désiré', 'm'],
  ['Eugénie', 'f'], ['Firmin', 'm'], ['Gertrude', 'f'], ['Hector', 'm'],
];
const VICTIMS = [['Victor Delacour', 'm'], ['Violette Marchal', 'f'], ['Valentin Morel', 'm'], ['Vivienne Roche', 'f']];

const DIRS = [[-1, 0], [1, 0], [0, -1], [0, 1]];

function makeRooms(N, k) {
  for (;;) {
    const room = Array(N * N).fill(-1);
    const seeds = shuffle([...Array(N * N).keys()]).slice(0, k);
    seeds.forEach((s, i) => (room[s] = i));
    let left = N * N - k;
    while (left > 0) {
      const i = ri(N * N);
      if (room[i] < 0) continue;
      const [r, c] = [Math.floor(i / N), i % N];
      const [dr, dc] = pick(DIRS);
      const r2 = r + dr, c2 = c + dc;
      if (r2 < 0 || r2 >= N || c2 < 0 || c2 >= N) continue;
      const j = r2 * N + c2;
      if (room[j] >= 0) continue;
      room[j] = room[i];
      left--;
    }
    const sizes = Array(k).fill(0);
    room.forEach((x) => sizes[x]++);
    if (Math.min(...sizes) >= 3 && Math.max(...sizes) <= Math.ceil((N * N) / k) * 1.8) return room;
  }
}

function makeLayout(N, k) {
  const room = makeRooms(N, k);
  const sol = shuffle([...Array(N).keys()]).map((c, r) => r * N + c); // person i -> cell
  const occupied = new Set(sol);
  const obj = Array(N * N).fill(null);
  const blockedTypes = ['table', 'plante', 'etagere', 'piano'];
  const walkTypes = ['chaise', 'tapis', 'lit'];
  for (let i = 0; i < N * N; i++) {
    const p = rand();
    if (!occupied.has(i) && p < 0.2) obj[i] = pick(blockedTypes);
    else if (p > 0.84) obj[i] = pick(walkTypes);
  }
  // count persons per room; need a room with exactly two persons for the victim
  const cnt = Array(k).fill(0);
  sol.forEach((cell) => cnt[room[cell]]++);
  const pairRooms = [...cnt.keys()].filter((x) => cnt[x] === 2);
  if (!pairRooms.length) return null;
  const pr = pick(pairRooms);
  const inPair = [...sol.keys()].filter((p) => room[sol[p]] === pr);
  return { N, k, room, obj, sol, pairPeople: inPair };
}

// ---------- clues ----------
// unary clues test a cell; binary clues test two cells; 'alone' needs the room counts.
function cellInfo(P, cell) {
  const N = P.N;
  return { r: Math.floor(cell / N), c: cell % N, room: P.room[cell], obj: P.obj[cell] };
}
function adjObjects(P, cell) {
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
function testUnary(P, cl, cell) {
  const x = cellInfo(P, cell);
  switch (cl.t) {
    case 'room': return x.room === cl.v;
    case 'notRoom': return x.room !== cl.v;
    case 'row': return x.r === cl.v;
    case 'col': return x.c === cl.v;
    case 'on': return x.obj === cl.v;
    case 'free': return x.obj === null;
    case 'next': return adjObjects(P, cell).has(cl.v);
    case 'edge': return x.r === 0 || x.c === 0 || x.r === P.N - 1 || x.c === P.N - 1;
    case 'inner': return !(x.r === 0 || x.c === 0 || x.r === P.N - 1 || x.c === P.N - 1);
  }
  throw new Error(cl.t);
}
function testBinary(P, cl, a, b) {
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
const UNARY = new Set(['room', 'notRoom', 'row', 'col', 'on', 'free', 'next', 'edge', 'inner']);
const BINARY = new Set(['same', 'diff', 'north', 'west', 'nextTo']);

function candidateClues(P, level) {
  const out = [];
  const n = P.N;
  const victim = P.victim, murderer = P.murderer;
  for (let p = 0; p < n; p++) {
    const cell = P.sol[p];
    const x = cellInfo(P, cell);
    out.push({ t: 'room', p, v: x.room, w: 1 });
    out.push({ t: 'row', p, v: x.r, w: 1 });
    out.push({ t: 'col', p, v: x.c, w: 1 });
    const others = shuffle([...Array(P.k).keys()].filter((r) => r !== x.room));
    for (const r of others.slice(0, 2)) out.push({ t: 'notRoom', p, v: r, w: 2 });
    if (x.obj) out.push({ t: 'on', p, v: x.obj, w: 1 });
    else out.push({ t: 'free', p, w: 3 });
    for (const o of adjObjects(P, cell)) out.push({ t: 'next', p, v: o, w: 2 });
    if (level !== 'easy') {
      out.push({ t: testUnary(P, { t: 'edge' }, cell) ? 'edge' : 'inner', p, w: 3 });
      const alone = P.sol.filter((c) => P.room[c] === x.room).length === 1;
      if (alone) out.push({ t: 'alone', p, w: 3 });
      for (let q = 0; q < n; q++) {
        if (q === p) continue;
        const pair = (p === victim && q === murderer) || (q === victim && p === murderer);
        const y = cellInfo(P, P.sol[q]);
        if (q > p) {
          if (y.room === x.room) { if (!pair) out.push({ t: 'same', p, q, w: 3 }); }
          else out.push({ t: 'diff', p, q, w: 3 });
          if (Math.abs(x.r - y.r) <= 1 && Math.abs(x.c - y.c) <= 1 && !pair) out.push({ t: 'nextTo', p, q, w: 3 });
        }
        if (x.r < y.r && rand() < 0.5) out.push({ t: 'north', p, q, w: 3 });
        if (x.c < y.c && rand() < 0.5) out.push({ t: 'west', p, q, w: 3 });
      }
    }
  }
  return out;
}

// ---------- solver ----------
function countSolutions(P, clues, limit = 2) {
  const n = P.N, N = P.N;
  const cand = [];
  for (let p = 0; p < n; p++) {
    const list = [];
    for (let cell = 0; cell < N * N; cell++) {
      if (P.obj[cell] && OBJECTS[P.obj[cell]].blocked) continue;
      let ok = true;
      for (const cl of clues) if (cl.p === p && UNARY.has(cl.t) && !testUnary(P, cl, cell)) { ok = false; break; }
      if (ok) list.push(cell);
    }
    cand.push(list);
  }
  const bin = Array.from({ length: n }, () => []);
  for (const cl of clues) if (BINARY.has(cl.t)) { bin[cl.p].push(cl); bin[cl.q].push(cl); }
  const aloneSet = new Set(clues.filter((c) => c.t === 'alone').map((c) => c.p));
  const pos = Array(n).fill(-1);
  const rowUsed = Array(N).fill(false), colUsed = Array(N).fill(false);
  const roomCount = Array(P.k).fill(0);
  let found = 0, nodes = 0;

  function fits(p, cell) {
    const r = Math.floor(cell / N), c = cell % N;
    if (rowUsed[r] || colUsed[c]) return false;
    const rm = P.room[cell];
    for (const cl of bin[p]) {
      const other = cl.p === p ? cl.q : cl.p;
      if (pos[other] < 0) continue;
      const ok = cl.p === p ? testBinary(P, cl, cell, pos[other]) : testBinary(P, cl, pos[other], cell);
      if (!ok) return false;
    }
    if (roomCount[rm] > 0) {
      if (aloneSet.has(p)) return false;
      for (let q = 0; q < n; q++) if (pos[q] >= 0 && aloneSet.has(q) && P.room[pos[q]] === rm) return false;
    }
    // victim room holds exactly two people
    if (p === P.victim) { if (roomCount[rm] > 1) return false; }
    else if (pos[P.victim] >= 0 && P.room[pos[P.victim]] === rm && roomCount[rm] >= 2) return false;
    return true;
  }
  function dfs(placed) {
    nodes++;
    if (placed === n) {
      if (roomCount[P.room[pos[P.victim]]] === 2) found++;
      return;
    }
    let best = -1, bestList = null;
    for (let p = 0; p < n; p++) {
      if (pos[p] >= 0) continue;
      const l = cand[p].filter((cell) => fits(p, cell));
      if (!l.length) return;
      if (!bestList || l.length < bestList.length) { best = p; bestList = l; }
    }
    for (const cell of bestList) {
      const r = Math.floor(cell / N), c = cell % N, rm = P.room[cell];
      pos[best] = cell; rowUsed[r] = colUsed[c] = true; roomCount[rm]++;
      dfs(placed + 1);
      pos[best] = -1; rowUsed[r] = colUsed[c] = false; roomCount[rm]--;
      if (found >= limit) return;
    }
  }
  dfs(0);
  return { found, nodes };
}

// ---------- text ----------
function clueText(P, cl) {
  const name = (p) => P.people[p].name;
  const g = (p, m, f) => (P.people[p].g === 'f' ? f : m);
  const roomName = (r) => P.rooms[r].the;
  const colL = (c) => String.fromCharCode(65 + c);
  const X = name(cl.p);
  const que = (q) => (/^[AEIOUÉH]/.test(name(q)) ? `qu'${name(q)}` : `que ${name(q)}`);
  switch (cl.t) {
    case 'room': return `${X} est dans ${roomName(cl.v)}.`;
    case 'notRoom': return `${X} n'est pas dans ${roomName(cl.v)}.`;
    case 'row': return `${X} se trouve sur la ligne ${cl.v + 1}.`;
    case 'col': return `${X} se trouve dans la colonne ${colL(cl.v)}.`;
    case 'on': return `${X} est ${OBJECTS[cl.v].on.replace('(e)', g(cl.p, '', 'e'))}.`;
    case 'free': return `${X} n'est sur aucun meuble.`;
    case 'next': return `${X} est juste à côté d'${OBJECTS[cl.v].art}.`;
    case 'edge': return `${X} est contre un mur extérieur de la maison.`;
    case 'inner': return `${X} ne touche aucun mur extérieur.`;
    case 'alone': return `${X} est ${g(cl.p, 'seul', 'seule')} dans sa pièce.`;
    case 'same': return `${X} et ${name(cl.q)} sont dans la même pièce.`;
    case 'diff': return `${X} et ${name(cl.q)} ne sont pas dans la même pièce.`;
    case 'north': return `${X} est plus au nord (plus haut) ${que(cl.q)}.`;
    case 'west': return `${X} est plus à l'ouest (plus à gauche) ${que(cl.q)}.`;
    case 'nextTo': return `${X} et ${name(cl.q)} se touchent en diagonale (cases voisines par un coin).`;
  }
}

// ---------- build one puzzle ----------
function build(level, N, k, forcedVictim) {
  for (let attempt = 0; ; attempt++) {
    const L = makeLayout(N, k);
    if (!L) continue;
    const P = { ...L };
    const names = shuffle(ROOM_NAMES.slice()).slice(0, k);
    P.rooms = names.map(([the, label]) => ({ the, label }));
    const victimIdx = ri(2);
    P.victim = P.pairPeople[victimIdx];
    P.murderer = P.pairPeople[1 - victimIdx];
    const sus = PEOPLE.slice(0, N - 1);
    const vic = forcedVictim ?? pick(VICTIMS);
    P.people = [];
    let si = 0;
    for (let p = 0; p < N; p++) {
      if (p === P.victim) P.people.push({ name: vic[0], g: vic[1], victim: true });
      else { const [nm, gg] = sus[si++]; P.people.push({ name: nm, g: gg }); }
    }
    let clues = candidateClues(P, level);
    if (countSolutions(P, clues).found !== 1) continue;
    // remove clues: harder puzzles remove direct clues first
    const order = shuffle(clues.slice());
    if (level === 'hard') order.sort((a, b) => a.w - b.w);
    if (level === 'medium') order.sort((a, b) => (a.w === 1 ? 0 : 1) - (b.w === 1 ? 0 : 1) || 0);
    let kept = clues.slice();
    for (const cl of order) {
      const trial = kept.filter((x) => x !== cl);
      if (countSolutions(P, trial).found === 1) kept = trial;
    }
    if (level === 'easy') {
      // add back a couple of direct clues to smooth the start
      const extra = shuffle(clues.filter((c) => !kept.includes(c) && (c.t === 'room' || c.t === 'on' || c.t === 'row')));
      kept = kept.concat(extra.slice(0, 2));
    }
    const { nodes } = countSolutions(P, kept, 2);
    const nClues = kept.length;
    if (level === 'easy' && nodes > 40) continue;
    if (level === 'medium' && (nodes < 12 || nodes > 400)) continue;
    if (level === 'hard' && nodes < 40) continue;
    kept.sort((a, b) => a.p - b.p);
    return {
      level, N, nodes, nClues,
      rooms: P.rooms.map((r) => r.label),
      roomOf: P.room, obj: P.obj,
      people: P.people,
      victim: P.victim, murderer: P.murderer,
      solution: P.sol,
      clues: kept.map((c) => ({ p: c.p, text: clueText(P, c), c: { t: c.t, p: c.p, q: c.q, v: c.v } })),
    };
  }
}

const plan = [
  ['easy', 5, 4], ['easy', 5, 5], ['easy', 6, 5], ['easy', 6, 5],
  ['medium', 6, 5], ['medium', 6, 6], ['medium', 7, 6],
  ['hard', 7, 6], ['hard', 8, 7], ['hard', 8, 8],
];
// The app has one victim per case, so that every case has its own name.
const APP_VICTIMS = [
  ['Victor Delacour', 'm'], ['Violette Marchal', 'f'], ['Valentin Morel', 'm'], ['Vivienne Roche', 'f'],
  ['Virgile Aubert', 'm'], ['Valérie Besson', 'f'], ['Vincent Carpentier', 'm'], ['Victoire Dumas', 'f'],
  ['Valère Fontaine', 'm'], ['Véronique Garnier', 'f'], ['Vital Hubert', 'm'], ['Virginie Jourdan', 'f'],
  ['Vianney Lambert', 'm'], ['Vanessa Maillard', 'f'], ['Venance Noël', 'm'], ['Violaine Perrin', 'f'],
  ['Vladimir Renaud', 'm'], ['Valentine Sauvage', 'f'], ['Vivien Tessier', 'm'], ['Viviane Vasseur', 'f'],
  ['Valéry Lemoine', 'm'], ['Vérane Blanchet', 'f'], ['Victorien Chevalier', 'm'], ['Violette Deschamps', 'f'],
  ['Virgile Escoffier', 'm'], ['Valentine Faure', 'f'], ['Vincent Guérin', 'm'], ['Victoire Hamel', 'f'],
  ['Valentin Imbert', 'm'], ['Vivienne Joubert', 'f'],
];
const appPlan = [
  ['easy', 5, 4], ['easy', 5, 4], ['easy', 5, 5], ['easy', 5, 5], ['easy', 6, 5],
  ['easy', 6, 5], ['easy', 6, 5], ['easy', 6, 6], ['easy', 6, 6], ['easy', 6, 6],
  ['medium', 6, 5], ['medium', 6, 5], ['medium', 6, 6], ['medium', 6, 6], ['medium', 7, 6],
  ['medium', 7, 6], ['medium', 7, 6], ['medium', 7, 7], ['medium', 7, 7], ['medium', 7, 7],
  ['hard', 7, 6], ['hard', 7, 6], ['hard', 7, 7], ['hard', 7, 7], ['hard', 8, 7],
  ['hard', 8, 7], ['hard', 8, 7], ['hard', 8, 8], ['hard', 8, 8], ['hard', 8, 8],
];
const puzzles = (appOut ? appPlan : plan).map(([lv, N, k], i) => {
  const t = Date.now();
  const pz = build(lv, N, k, appOut ? APP_VICTIMS[i] : undefined);
  console.error(`#${i + 1} ${lv} ${N}x${N} clues=${pz.nClues} nodes=${pz.nodes} (${Date.now() - t} ms)`);
  return { id: i + 1, ...pz };
});
if (appOut) writeFileSync(appOut, `${JSON.stringify(puzzles)}\n`);
else writeFileSync(new URL('./puzzles.js', import.meta.url), `// generated by gen.mjs\nwindow.PUZZLES = ${JSON.stringify(puzzles)};\n`);
