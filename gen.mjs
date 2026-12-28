// Murdoku puzzle generator: builds puzzles with a unique solution and writes puzzles.js.
// Usage: node gen.mjs [seed]              -> puzzles.js, the 10 puzzles of the web game
//        node gen.mjs [seed] --app <file> -> the 30 cases of the mobile app, as a JSON file
//        node gen.mjs [seed] --reclue <file> -> new clues for the cases of an existing file that
//          are not well posed. The plans and the solutions stay, so that saved games remain valid.
import { readFileSync, writeFileSync } from 'node:fs';
import { adjObjects, cellInfo, countSolutions, suppositions, testUnary, wellPosed } from './logic.mjs';

const reclueAt = process.argv.indexOf('--reclue');
const reclueFile = reclueAt > 0 ? process.argv[reclueAt + 1] : null;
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
// Those without 'on' are in BLOCKED (logic.mjs): nobody can stand there.
const OBJECTS = {
  table: { art: 'une table' },
  plante: { art: 'une plante' },
  etagere: { art: 'une étagère' },
  piano: { art: 'un piano' },
  chaise: { art: 'une chaise', on: 'assis(e) sur une chaise' },
  tapis: { art: 'un tapis', on: 'debout sur un tapis' },
  lit: { art: 'un lit', on: 'allongé(e) sur un lit' },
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

// ---------- choice of the clues ----------
/**
 * Lower is better: varied clues, spread over everyone, few that only say where not to look and,
 * past the easy level, some that link two people.
 */
function dullness(P, level, clues) {
  const times = (key) => {
    const n = {};
    for (const cl of clues) n[key(cl)] = (n[key(cl)] ?? 0) + 1;
    return Object.values(n);
  };
  const named = new Set(clues.flatMap((cl) => (cl.q === undefined ? [cl.p] : [cl.p, cl.q])));
  return clues.length
    + times((cl) => cl.t).reduce((sum, n) => sum + (n - 1) ** 2, 0) * 0.5
    + times((cl) => cl.p).reduce((sum, n) => sum + (n - 1) ** 2, 0)
    + (P.N - named.size) * 3
    + (level === 'easy' ? 0 : Math.max(0, 2 - clues.filter((cl) => cl.q !== undefined).length) * 4)
    + clues.filter((cl) => cl.t === 'notRoom' || cl.t === 'diff').length;
}

/**
 * Draws sets of clues where none can be spared and that suit the level, and keeps the best.
 * Returns null when this plan yields none.
 */
function chooseClues(P, level, tries = 1000, enough = 15) {
  let best = null, found = 0;
  for (let i = 0; i < tries && found < enough; i++) {
    const pool = shuffle(candidateClues(P, level));
    // Direct clues make the case easier: how early they come varies from one try to the next.
    // Past the easy level they mostly come late, or nearly every try would be too easy.
    const taste = level === 'easy' ? rand() * 2 : rand() * 1.5 - 1;
    const rank = new Map(pool.map((cl) => [cl, rand() + (cl.w === 1 ? -taste : 0) + (cl.t === 'notRoom' ? 0.5 : 0)]));
    pool.sort((a, b) => rank.get(a) - rank.get(b));
    let kept = [];
    let from = 0;
    while (countSolutions(P, kept) !== 1 && from < pool.length) kept = pool.slice(0, (from += 2));
    if (countSolutions(P, kept) !== 1) return null;
    // One pass is enough: a clue that is needed now stays needed once others have gone.
    for (const cl of shuffle(kept.slice())) {
      const without = kept.filter((x) => x !== cl);
      if (countSolutions(P, without) === 1) kept = without;
    }
    if (!wellPosed(P, kept, level)) continue;
    found++;
    const score = dullness(P, level, kept);
    if (!best || score < best.score) best = { score, clues: kept };
  }
  return best && best.clues.sort((a, b) => a.p - b.p);
}

// ---------- build one puzzle ----------
function publish(P, level, clues) {
  return {
    level, N: P.N, nClues: clues.length, suppositions: level === 'hard' ? suppositions(P, clues, { victimRule: false }) : 0,
    rooms: P.rooms.map((r) => r.label),
    roomOf: P.room, obj: P.obj,
    people: P.people,
    victim: P.victim, murderer: P.murderer,
    solution: P.sol,
    clues: clues.map((c) => ({ p: c.p, text: clueText(P, c), c: { t: c.t, p: c.p, q: c.q, v: c.v } })),
  };
}

function build(level, N, k, forcedVictim) {
  for (;;) {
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
    const clues = chooseClues(P, level, 200);
    if (clues) return publish(P, level, clues);
  }
}

/** New clues for a published case that is not well posed, on the same plan and with the same solution. */
function reclue(z) {
  const P = {
    N: z.N, k: z.rooms.length, room: z.roomOf, obj: z.obj, sol: z.solution, people: z.people,
    victim: z.victim, murderer: z.murderer,
    rooms: z.rooms.map((label) => ({ label, the: ROOM_NAMES.find((r) => r[1] === label)[0] })),
  };
  const current = z.clues.map(({ c }) => c);
  const clues = wellPosed(P, current, z.level) ? current : chooseClues(P, z.level);
  if (!clues) throw new Error(`case ${z.id}: no set of clues suits its level`);
  return publish(P, z.level, clues);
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
const report = (pz, id, since) => {
  console.error(`#${id} ${pz.level} ${pz.N}x${pz.N} clues=${pz.nClues} suppositions=${pz.suppositions} (${Date.now() - since} ms)`);
  return { id, ...pz };
};
const web = (puzzles) => `// generated by gen.mjs\nwindow.PUZZLES = ${JSON.stringify(puzzles)};\n`;
if (reclueFile) {
  const source = readFileSync(reclueFile, 'utf8');
  const old = JSON.parse(source.slice(source.indexOf('['), source.lastIndexOf(']') + 1));
  const puzzles = old.map((z) => { const t = Date.now(); return report(reclue(z), z.id, t); });
  writeFileSync(reclueFile, reclueFile.endsWith('.js') ? web(puzzles) : `${JSON.stringify(puzzles)}\n`);
} else {
  const puzzles = (appOut ? appPlan : plan).map(([lv, N, k], i) => {
    const t = Date.now();
    return report(build(lv, N, k, appOut ? APP_VICTIMS[i] : undefined), i + 1, t);
  });
  if (appOut) writeFileSync(appOut, `${JSON.stringify(puzzles)}\n`);
  else writeFileSync(new URL('./puzzles.js', import.meta.url), web(puzzles));
}
