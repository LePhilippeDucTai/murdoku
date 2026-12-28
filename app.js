'use strict';
const PZ = window.PUZZLES;
const LEVEL = { easy: 'Facile', medium: 'Moyen', hard: 'Difficile' };
const ROOM_COLORS = ['#e8d5b0', '#c9dcb8', '#b9d2e3', '#e3c1c9', '#d6c8e6', '#f0dfa0', '#bfe0d8', '#e6cdb0'];
const PERSON_COLORS = ['#c0392b', '#2471a3', '#1e8449', '#b9770e', '#7d3c98', '#117a65', '#a04000', '#2e4053'];
const VICTIM_COLOR = '#6b6b6b';
const OBJ = {
  table: { e: '🍽️', name: 'Table', blocked: true },
  plante: { e: '🪴', name: 'Plante', blocked: true },
  etagere: { e: '📚', name: 'Étagère', blocked: true },
  piano: { e: '🎹', name: 'Piano', blocked: true },
  chaise: { e: '🪑', name: 'Chaise', blocked: false },
  lit: { e: '🛏️', name: 'Lit', blocked: false },
  tapis: { e: '', name: 'Tapis', blocked: false },
};
const STORE = 'murdoku-v1';

const $ = (s) => document.querySelector(s);
let saved = JSON.parse(localStorage.getItem(STORE) || '{}');
let cur = saved.cur || 0;
let st; // state of the current puzzle
let selected = null;
let markMode = false;
let wrongShown = new Set();

function persist() { saved.cur = cur; saved[PZ[cur].id] = st; localStorage.setItem(STORE, JSON.stringify(saved)); }
function freshState() { return { pos: {}, marks: [], struck: [], solved: false, accused: null, history: [] }; }
function color(p) { const P = PZ[cur]; return P.people[p].victim ? VICTIM_COLOR : PERSON_COLORS[p % PERSON_COLORS.length]; }
function initial(p) { const n = PZ[cur].people[p].name; return PZ[cur].people[p].victim ? '✝' : n[0]; }

function renderPicker() {
  const nav = $('#picker');
  nav.innerHTML = '';
  PZ.forEach((P, i) => {
    const b = document.createElement('button');
    const done = saved[P.id]?.solved;
    b.innerHTML = `<span class="lv ${P.level}">${LEVEL[P.level]}</span>${done ? '✅ ' : ''}Énigme ${P.id}`;
    if (i === cur) b.className = 'cur';
    b.onclick = () => load(i);
    nav.appendChild(b);
  });
  nav.querySelector('.cur')?.scrollIntoView({ inline: 'center', block: 'nearest' });
}

function load(i) {
  cur = i;
  st = saved[PZ[i].id] || freshState();
  st.history = st.history || [];
  // Struck clues are saved by rank: forget them when the case has been given new clues since.
  const wording = PZ[i].clues.map((c) => c.text).join('\n');
  if (st.wording !== wording) st.struck = [];
  st.wording = wording;
  selected = null; markMode = false; wrongShown = new Set();
  $('#modeBtn').setAttribute('aria-pressed', 'false');
  const P = PZ[i];
  const v = P.people[P.victim];
  $('#title').textContent = `Énigme ${P.id} · ${LEVEL[P.level]} · ${P.N}×${P.N}`;
  $('#intro').textContent = `${v.name} a été ${v.g === 'f' ? 'retrouvée assassinée' : 'retrouvé assassiné'} dans la maison. ` +
    `${P.N - 1} suspects étaient présents. Placez chacun, puis démasquez le meurtrier : la seule personne qui partageait la pièce de la victime.`;
  persist();
  renderPicker();
  renderAll();
}

function renderAll() { renderBoard(); renderPeople(); renderClues(); renderLegend(); setStatus(st.solved ? '✅ Énigme résolue' : '', st.solved ? 'good' : ''); }

function renderBoard() {
  const P = PZ[cur], N = P.N, b = $('#board');
  b.style.setProperty('--n', N);
  b.innerHTML = '';
  b.appendChild(Object.assign(document.createElement('div'), { className: 'coord' }));
  for (let c = 0; c < N; c++) b.appendChild(Object.assign(document.createElement('div'), { className: 'coord', textContent: String.fromCharCode(65 + c) }));
  const labelled = new Set();
  const occ = {}; // cell -> person
  for (const [p, cell] of Object.entries(st.pos)) occ[cell] = Number(p);
  const rowsUsed = new Map(), colsUsed = new Map();
  for (const cell of Object.values(st.pos)) {
    const r = Math.floor(cell / N), c = cell % N;
    rowsUsed.set(r, (rowsUsed.get(r) || 0) + 1); colsUsed.set(c, (colsUsed.get(c) || 0) + 1);
  }
  for (let r = 0; r < N; r++) {
    b.appendChild(Object.assign(document.createElement('div'), { className: 'coord', textContent: r + 1 }));
    for (let c = 0; c < N; c++) {
      const i = r * N + c, room = P.roomOf[i];
      const d = document.createElement('div');
      d.className = 'cell';
      d.style.background = ROOM_COLORS[room % ROOM_COLORS.length];
      if (r === 0 || P.roomOf[i - N] !== room) d.classList.add('wt');
      if (r === N - 1 || P.roomOf[i + N] !== room) d.classList.add('wb');
      if (c === 0 || P.roomOf[i - 1] !== room) d.classList.add('wl');
      if (c === N - 1 || P.roomOf[i + 1] !== room) d.classList.add('wr');
      if (!labelled.has(room)) { labelled.add(room); d.appendChild(Object.assign(document.createElement('span'), { className: 'label', textContent: P.rooms[room] })); }
      const o = P.obj[i];
      if (o) {
        d.classList.add(o);
        if (OBJ[o].blocked) d.classList.add('blocked');
        if (OBJ[o].e) d.appendChild(Object.assign(document.createElement('span'), { className: 'obj', textContent: OBJ[o].e }));
      }
      if (occ[i] !== undefined) {
        const p = occ[i];
        const t = Object.assign(document.createElement('div'), { className: 'token' + (P.people[p].victim ? ' victim' : ''), textContent: initial(p) });
        t.style.background = color(p);
        d.appendChild(t);
        if (rowsUsed.get(r) > 1 || colsUsed.get(c) > 1) d.classList.add('conflict');
        if (wrongShown.has(i)) d.classList.add('wrong');
      } else {
        if (rowsUsed.has(r) || colsUsed.has(c) || (o && OBJ[o].blocked)) d.classList.add('shade');
        if (st.marks.includes(i)) d.appendChild(Object.assign(document.createElement('span'), { className: 'mark', textContent: '✕' }));
      }
      d.setAttribute('role', 'gridcell');
      d.setAttribute('aria-label', `${String.fromCharCode(65 + c)}${r + 1}, ${P.rooms[room]}${o ? ', ' + OBJ[o].name : ''}${occ[i] !== undefined ? ', ' + P.people[occ[i]].name : ''}`);
      d.onclick = () => tapCell(i, d);
      b.appendChild(d);
    }
  }
}

function renderPeople() {
  const P = PZ[cur], box = $('#people');
  box.innerHTML = '';
  P.people.forEach((pp, p) => {
    const b = document.createElement('button');
    b.className = 'chip' + (selected === p ? ' sel' : '') + (st.pos[p] !== undefined ? ' placed' : '');
    b.innerHTML = `<span class="dot" style="background:${color(p)}">${initial(p)}</span>${pp.name}${pp.victim ? ' <small>(victime)</small>' : ''}`;
    b.onclick = () => { selected = selected === p ? null : p; if (markMode) toggleMode(false); renderPeople(); };
    box.appendChild(b);
  });
}

function renderClues() {
  const P = PZ[cur], ul = $('#clues');
  ul.innerHTML = '';
  P.clues.forEach((cl, k) => {
    const li = document.createElement('li');
    if (st.struck.includes(k)) li.className = 'done';
    li.innerHTML = `<span class="dot" style="background:${color(cl.p)}"></span><span></span>`;
    li.lastChild.textContent = cl.text;
    li.onclick = () => { toggleIn(st.struck, k); persist(); renderClues(); };
    ul.appendChild(li);
  });
}

function renderLegend() {
  const P = PZ[cur], lg = $('#legend');
  lg.innerHTML = '';
  P.rooms.forEach((name, r) => lg.insertAdjacentHTML('beforeend', `<div class="item"><span class="sw" style="background:${ROOM_COLORS[r % ROOM_COLORS.length]}"></span>${name}</div>`));
  const used = new Set(P.obj.filter(Boolean));
  for (const [k, o] of Object.entries(OBJ)) {
    if (!used.has(k)) continue;
    const sw = k === 'tapis' ? `<span class="sw" style="background:repeating-linear-gradient(45deg,rgba(150,60,60,.5) 0 3px,rgba(150,60,60,.15) 3px 6px)"></span>` : `<span class="sw">${o.e}</span>`;
    lg.insertAdjacentHTML('beforeend', `<div class="item">${sw}${o.name} <span class="note">${o.blocked ? 'bloquant' : 'on peut y être'}</span></div>`);
  }
}

function toggleIn(arr, x) { const k = arr.indexOf(x); if (k >= 0) arr.splice(k, 1); else arr.push(x); }
function snapshot() { st.history.push(JSON.stringify({ pos: st.pos, marks: st.marks })); if (st.history.length > 200) st.history.shift(); }

function tapCell(i, el) {
  const P = PZ[cur];
  if (st.solved) return;
  const occupant = Object.keys(st.pos).find((p) => st.pos[p] === i);
  if (markMode) {
    if (occupant !== undefined) return;
    snapshot(); toggleIn(st.marks, i);
  } else if (selected === null) {
    if (occupant !== undefined) { selected = Number(occupant); renderPeople(); return; }
    setStatus('Choisissez d\'abord une personne ci-dessous (ou passez en mode ✖).', '');
    return;
  } else {
    const o = P.obj[i];
    if (o && OBJ[o].blocked) { el.classList.remove('shake'); void el.offsetWidth; el.classList.add('shake'); setStatus(`Impossible de se tenir sur : ${OBJ[o].name.toLowerCase()}.`, 'bad'); return; }
    snapshot();
    if (st.pos[selected] === i) { delete st.pos[selected]; }
    else {
      if (occupant !== undefined) delete st.pos[occupant];
      st.pos[selected] = i;
      const k = st.marks.indexOf(i); if (k >= 0) st.marks.splice(k, 1);
      // move on to the next person still to place
      const next = P.people.findIndex((_, p) => st.pos[p] === undefined);
      selected = next >= 0 ? next : null;
    }
  }
  wrongShown.clear();
  setStatus('', '');
  persist(); renderBoard(); renderPeople();
}

function toggleMode(on) {
  markMode = on ?? !markMode;
  $('#modeBtn').setAttribute('aria-pressed', String(markMode));
  if (markMode) selected = null;
  renderPeople();
}

function setStatus(t, cls) { const s = $('#status'); s.textContent = t; s.className = cls; }

function check() {
  const P = PZ[cur];
  const placed = Object.keys(st.pos).length;
  const wrong = P.people.map((_, p) => p).filter((p) => st.pos[p] !== undefined && st.pos[p] !== P.solution[p]);
  if (placed < P.N) {
    setStatus(wrong.length ? `${wrong.length} personne(s) mal placée(s) parmi les ${placed} placées.` : `Rien d'incohérent pour l'instant (${placed}/${P.N} placées).`, wrong.length ? 'bad' : 'good');
    return;
  }
  if (wrong.length) {
    wrongShown = new Set(wrong.map((p) => st.pos[p]));
    setStatus(`${wrong.length} personne(s) mal placée(s) (entourées en rouge).`, 'bad');
    renderBoard();
    return;
  }
  openAccuse();
}

function openAccuse() {
  const P = PZ[cur], v = P.people[P.victim];
  $('#accuseText').textContent = `Qui a tué ${v.name} ?`;
  $('#accuseResult').textContent = '';
  const box = $('#accuseBtns');
  box.innerHTML = '';
  P.people.forEach((pp, p) => {
    if (pp.victim) return;
    const b = document.createElement('button');
    b.innerHTML = `<span class="chip"><span class="dot" style="background:${color(p)}">${initial(p)}</span>${pp.name}</span>`;
    b.style.padding = '2px';
    b.onclick = () => {
      if (p === P.murderer) {
        $('#accuseResult').textContent = `🎉 Bravo ! ${pp.name} était seul${pp.g === 'f' ? 'e' : ''} avec ${v.name} dans la pièce « ${P.rooms[P.roomOf[P.solution[P.victim]]]} ».`;
        $('#accuseResult').style.color = 'var(--good)';
        st.solved = true; st.accused = p; persist(); renderPicker(); setStatus('✅ Énigme résolue', 'good');
      } else {
        $('#accuseResult').textContent = `Non : ${pp.name} n'était pas dans la même pièce que ${v.name}. Regardez bien la pièce de la victime.`;
        $('#accuseResult').style.color = 'var(--bad)';
      }
    };
    box.appendChild(b);
  });
  $('#accuse').showModal();
}

function hint() {
  const P = PZ[cur];
  if (st.solved) return;
  const wrong = P.people.map((_, p) => p).find((p) => st.pos[p] !== undefined && st.pos[p] !== P.solution[p]);
  if (wrong !== undefined) {
    snapshot(); delete st.pos[wrong];
    setStatus(`Indice : ${P.people[wrong].name} n'était pas à cet endroit, je l'ai retiré${P.people[wrong].g === 'f' ? 'e' : ''}.`, 'bad');
  } else {
    // reveal the person with the fewest clues among those not placed yet
    const todo = P.people.map((_, p) => p).filter((p) => st.pos[p] === undefined && !P.people[p].victim);
    const pool = todo.length ? todo : P.people.map((_, p) => p).filter((p) => st.pos[p] === undefined);
    if (!pool.length) { check(); return; }
    const p = pool[Math.floor(Math.random() * pool.length)];
    snapshot();
    for (const [q, cell] of Object.entries(st.pos)) if (cell === P.solution[p]) delete st.pos[q];
    st.pos[p] = P.solution[p];
    const c = P.solution[p];
    setStatus(`Indice : ${P.people[p].name} est en ${String.fromCharCode(65 + (c % P.N))}${Math.floor(c / P.N) + 1}.`, '');
  }
  wrongShown.clear();
  persist(); renderBoard(); renderPeople();
}

function undo() {
  const h = st.history.pop();
  if (!h) return;
  const s = JSON.parse(h); st.pos = s.pos; st.marks = s.marks;
  wrongShown.clear(); persist(); renderBoard(); renderPeople();
}

$('#modeBtn').onclick = () => toggleMode();
$('#checkBtn').onclick = check;
$('#hintBtn').onclick = hint;
$('#undoBtn').onclick = undo;
$('#resetBtn').onclick = () => { if (confirm('Effacer cette grille ?')) { st = freshState(); persist(); load(cur); } };
$('#rulesBtn').onclick = () => $('#rules').showModal();

if (!saved.seenRules) { saved.seenRules = true; localStorage.setItem(STORE, JSON.stringify(saved)); setTimeout(() => $('#rules').showModal(), 300); }
load(Math.min(cur, PZ.length - 1));
