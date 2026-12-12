// ===== 대전: 3개 지역 쟁탈, 6턴, 동시 공개 =====

const MAX_TURN = 6, LANE_CAP = 4, HAND_MAX = 7;
let B = null;
let NEXT_AI = null;
let uidSeq = 0;

const sleep = ms => new Promise(r => setTimeout(r, ms));
function shuffle(a) {
  for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}
function mkInst(id, side) { return { uid: ++uidSeq, id, side, buff: 0, costMod: 0, revealed: false }; }
function instCost(i) { return Math.max(0, CARD_MAP[i.id].cost + i.costMod); }
function laneCap(L) { return L.t.cap || LANE_CAP; }

function effPower(inst, li, side) {
  const c = CARD_MAP[inst.id], L = B.lanes[li], t = L.t;
  let p = c.pow + inst.buff;
  if (t.el && t.el === c.el) p += 2;
  if (t.all) p += t.all;
  if (t.heavy && c.cost >= 4) p += t.heavy;
  for (const o of L.cards[side]) {
    if (o !== inst && o.revealed && CARD_MAP[o.id].ab === 'aura') p += CARD_MAP[o.id].val;
  }
  return Math.max(0, p);
}

// 속성 공명: 한 지역에 같은 속성 아군 3장 이상이면 지역 파워 +3
function resonance(li, side) {
  const cnt = {};
  for (const o of B.lanes[li].cards[side]) if (o.revealed) {
    const el = CARD_MAP[o.id].el;
    cnt[el] = (cnt[el] || 0) + 1;
    if (cnt[el] >= 3) return el;
  }
  return null;
}

function laneTotal(li, side) {
  let sum = 0;
  for (const o of B.lanes[li].cards[side]) if (o.revealed) sum += effPower(o, li, side);
  if (resonance(li, side)) sum += 3;
  return sum;
}

function drawCards(side, n) {
  for (let k = 0; k < n; k++) {
    if (!B.decks[side].length || B.hands[side].length >= HAND_MAX) return;
    B.hands[side].push(B.decks[side].pop());
  }
}

function buildAiDeck() {
  const els = shuffle(Object.keys(ELEMENTS)).slice(0, Math.random() < 0.5 ? 1 : 2);
  const lvl = S.level;
  const allowed = lvl < 3 ? ['C', 'U'] : lvl < 6 ? ['C', 'U', 'R'] : ['C', 'U', 'R', 'E', 'L'];
  const pool = CARDS.filter(c => els.includes(c.el) && allowed.includes(c.rar));
  const deck = [], cnt = {};
  let guard = 0;
  while (deck.length < DECK_SIZE && guard++ < 1000) {
    const c = pool[Math.floor(Math.random() * pool.length)];
    if ((cnt[c.id] || 0) < playset(c.id)) { cnt[c.id] = (cnt[c.id] || 0) + 1; deck.push(c.id); }
  }
  const titles = ['견습', '숙련된', '베테랑', '마스터'];
  const tier = Math.min(titles.length - 1, Math.floor((lvl - 1) / 3));
  return { deck, els, tier, name: `${titles[tier]} ${els.map(e => ELEMENTS[e].name).join('·')} 조련사` };
}

function startBattle() {
  if (S.deck.length !== DECK_SIZE) { toast(`덱을 ${DECK_SIZE}장으로 맞춰 주세요`); go('deck'); return; }
  const ai = NEXT_AI || buildAiDeck();
  NEXT_AI = null;
  const ter = shuffle([...TERRAINS]).slice(0, 3);
  B = {
    turn: 0, ai,
    lanes: ter.map(t => ({ t, cards: [[], []] })),
    hands: [[], []],
    decks: [shuffle(S.deck.map(id => mkInst(id, 0))), shuffle(ai.deck.map(id => mkInst(id, 1)))],
    energy: [0, 0], surge: [0, 0],
    staged: [], aiStaged: [],
    busy: false, over: false, sel: null,
    fx: {}, msg: '', played: 0,
  };
  drawCards(0, 3); drawCards(1, 3);
  startTurn();
  go('battle');
  showVsIntro();
}

function showVsIntro() {
  const el = document.createElement('div');
  el.className = 'vs-intro';
  el.innerHTML = `<div class="vi-side me"><div class="av me">${ICON.user}</div><b>나</b></div>
    <div class="vi-vs">VS</div>
    <div class="vi-side opp"><div class="av">${B.ai.els.map(e => elIcon(e)).join('')}</div><b>${B.ai.name}</b></div>`;
  $('#phone').appendChild(el);
  setTimeout(() => el.remove(), 1600);
}

function startTurn() {
  B.turn++;
  for (const s of [0, 1]) {
    B.energy[s] = B.turn + B.surge[s];
    B.surge[s] = 0;
    drawCards(s, 1);
  }
  B.staged = [];
  B.sel = null;
  B.msg = B.turn === MAX_TURN ? '마지막 턴! 남은 에너지를 모두 쓰세요'
    : `턴 ${B.turn} · ${B.turn % 2 === 1 ? '내 카드가' : '상대 카드가'} 먼저 공개돼요`;
}

// ---------- 플레이어 조작 ----------
function bSelect(uid) {
  if (!B || B.busy || B.over) return;
  B.sel = B.sel === uid ? null : uid;
  renderBattle();
}

function bLaneClick(li) {
  if (!B || B.busy || B.over || B.sel == null) return;
  stage(B.sel, li);
}

function stage(uid, li) {
  const hand = B.hands[0];
  const inst = hand.find(i => i.uid === uid);
  if (!inst) return;
  const L = B.lanes[li];
  if (instCost(inst) > B.energy[0]) { toast('에너지가 부족해요'); return; }
  if (L.cards[0].length >= laneCap(L)) { toast('이 지역은 가득 찼어요'); return; }
  hand.splice(hand.indexOf(inst), 1);
  L.cards[0].push(inst);
  B.staged.push({ inst, lane: li });
  B.energy[0] -= instCost(inst);
  B.sel = null;
  renderBattle();
}

function unstage(uid) {
  if (!B || B.busy || B.over) return;
  const idx = B.staged.findIndex(s => s.inst.uid === uid);
  if (idx < 0) return;
  const { inst, lane } = B.staged[idx];
  B.staged.splice(idx, 1);
  const arr = B.lanes[lane].cards[0];
  arr.splice(arr.indexOf(inst), 1);
  B.hands[0].push(inst);
  B.energy[0] += instCost(inst);
  renderBattle();
}

function bDragStart(ev, uid) { ev.dataTransfer.setData('text/plain', String(uid)); B.sel = uid; }
function bDrop(ev, li) {
  ev.preventDefault();
  const uid = Number(ev.dataTransfer.getData('text/plain'));
  if (uid && !B.busy && !B.over) stage(uid, li);
}

// ---------- 상대 AI ----------
function aiChooseLane(inst) {
  const c = CARD_MAP[inst.id];
  let best = -1, bs = -Infinity;
  B.lanes.forEach((L, i) => {
    if (L.cards[1].length >= laneCap(L)) return;
    const pending = B.aiStaged.filter(s => s.lane === i).reduce((a, s) => a + CARD_MAP[s.inst.id].pow, 0);
    const diff = laneTotal(i, 1) + pending - laneTotal(i, 0);
    let s = Math.random() * 3;
    if (diff < -10) s -= 3; else if (diff <= 4) s += 4; else if (diff > 10) s -= 3;
    if (L.t.el === c.el) s += 3;
    if (L.t.heavy && c.cost >= 4) s -= 3;
    if (L.t.all) s += 1;
    const foes = L.cards[0].filter(o => o.revealed).length;
    const mine = L.cards[1].length;
    if (['burn', 'snipe', 'destroy'].includes(c.ab)) s += foes ? 3 + foes : -3;
    if (c.ab === 'lone') s += mine === 0 ? 5 : -5;
    if (['rally', 'swarm', 'tide'].includes(c.ab)) s += mine * 2;
    if (c.ab === 'aura') s += mine;
    if (c.ab === 'terrain' && L.t.el === c.el) s += 5;
    if (s > bs) { bs = s; best = i; }
  });
  return best;
}

function aiPlay() {
  B.aiStaged = [];
  let e = B.energy[1];
  const hand = B.hands[1];
  const cands = shuffle([...hand]).sort((a, b) => instCost(b) - instCost(a));
  for (const inst of cands) {
    const cost = instCost(inst);
    if (cost > e) continue;
    if (CARD_MAP[inst.id].ab === 'late' && B.turn < MAX_TURN && Math.random() < 0.85) continue;
    const li = aiChooseLane(inst);
    if (li < 0) continue;
    hand.splice(hand.indexOf(inst), 1);
    B.lanes[li].cards[1].push(inst);
    B.aiStaged.push({ inst, lane: li });
    e -= cost;
  }
  B.energy[1] = e;
}

// ---------- 공개 & 능력 ----------
function pickBy(list, li, side, better) {
  let best = null, bp = null;
  for (const o of list) {
    const p = effPower(o, li, side);
    if (best === null || better(p, bp)) { best = o; bp = p; }
  }
  return best;
}

function addFx(inst, text, kind) { B.fx[inst.uid] = { text, kind, until: Date.now() + 1100 }; }

function applyReveal(inst, li, side) {
  const c = CARD_MAP[inst.id], v = c.val, L = B.lanes[li], en = 1 - side;
  const mine = L.cards[side].filter(o => o !== inst && o.revealed);
  const foes = L.cards[en].filter(o => o.revealed);
  const buff = (o, n) => { o.buff += n; addFx(o, (n > 0 ? '+' : '') + n, n > 0 ? 'up' : 'down'); };
  switch (c.ab) {
    case 'rally': mine.forEach(o => buff(o, v)); break;
    case 'kin':
      B.lanes.forEach(LL => LL.cards[side].forEach(o => {
        if (o !== inst && o.revealed && CARD_MAP[o.id].el === c.el) buff(o, v);
      }));
      break;
    case 'burn': foes.forEach(o => buff(o, -v)); break;
    case 'burn_all': B.lanes.forEach(LL => LL.cards[en].forEach(o => { if (o.revealed) buff(o, -v); })); break;
    case 'draw': drawCards(side, v); addFx(inst, `드로우 ${v}`, 'up'); break;
    case 'surge': B.surge[side] += v; addFx(inst, `에너지 +${v}`, 'up'); break;
    case 'terrain': if (L.t.el === c.el) buff(inst, v); break;
    case 'late': if (B.turn === MAX_TURN) buff(inst, v); break;
    case 'snipe': { const t = pickBy(foes, li, en, (a, b) => a > b); if (t) buff(t, -v); break; }
    case 'chain':
      B.lanes.forEach((LL, i) => {
        const t = pickBy(LL.cards[en].filter(o => o.revealed), i, en, (a, b) => a > b);
        if (t) buff(t, -v);
      });
      break;
    case 'lone': if (L.cards[side].length === 1) buff(inst, v); break;
    case 'swarm': { const n = L.cards[side].length - 1; if (n > 0) buff(inst, n * v); break; }
    case 'destroy': {
      const t = pickBy(foes, li, en, (a, b) => a < b);
      if (t) {
        L.cards[en].splice(L.cards[en].indexOf(t), 1);
        B.msg = `${c.name}이(가) ${CARD_MAP[t.id].name}을(를) 파괴했어요!`;
      }
      break;
    }
    case 'tide': mine.forEach(o => { const p = effPower(o, li, side); if (p > 0) { o.buff += p; addFx(o, '×2', 'up'); } }); break;
  }
}

async function endTurn() {
  if (!B || B.busy || B.over) return;
  B.busy = true;
  B.sel = null;
  aiPlay();
  B.played += B.staged.length;
  const mineQ = B.staged.map(s => ({ ...s, side: 0 }));
  const aiQ = B.aiStaged.map(s => ({ ...s, side: 1 }));
  const order = B.turn % 2 === 1 ? [...mineQ, ...aiQ] : [...aiQ, ...mineQ];
  B.msg = aiQ.length ? `상대가 카드 ${aiQ.length}장을 냈어요 · 공개!` : '상대는 이번 턴에 카드를 내지 않았어요';
  renderBattle();
  for (const p of order) {
    await sleep(520);
    if (!B) return;
    p.inst.revealed = true;
    p.inst.justRevealed = Date.now();
    applyReveal(p.inst, p.lane, p.side);
    renderBattle();
  }
  await sleep(380);
  if (!B) return;
  let grew = false;
  B.lanes.forEach(L => [0, 1].forEach(s => L.cards[s].forEach(o => {
    const c = CARD_MAP[o.id];
    if (o.revealed && c.ab === 'grow') { o.buff += c.val; addFx(o, '+' + c.val, 'up'); grew = true; }
  })));
  if (grew) { renderBattle(); await sleep(450); }
  if (!B) return;
  if (B.turn >= MAX_TURN) { finishBattle(); return; }
  startTurn();
  B.busy = false;
  renderBattle();
}

function finishBattle(surrendered = false) {
  B.over = true;
  B.busy = false;
  let w = 0, l = 0, t0 = 0, t1 = 0;
  B.lanes.forEach((_, i) => {
    const a = laneTotal(i, 0), b = laneTotal(i, 1);
    t0 += a; t1 += b;
    if (a > b) w++; else if (b > a) l++;
  });
  let result = w > l ? 'win' : l > w ? 'lose' : t0 > t1 ? 'win' : t1 > t0 ? 'lose' : 'draw';
  if (surrendered) result = 'lose';
  const R = { win: { gold: 30, xp: 25 }, draw: { gold: 15, xp: 12 }, lose: { gold: 10, xp: 8 } }[result];
  if (surrendered) { R.gold = 0; R.xp = 3; }
  S.gold += R.gold;
  const ups = addXp(R.xp);
  if (result === 'win') { S.stats.wins++; addProgress('win'); }
  else if (result === 'lose') S.stats.losses++;
  else S.stats.draws++;
  S.stats.played += B.played;
  addProgress('play', B.played);
  save();
  renderBattle();
  renderHeader();
  const title = { win: '승리!', lose: '패배', draw: '무승부' }[result];
  const sub = surrendered ? '항복했어요' : `지역 ${w} : ${l}${w === l ? ` · 총 파워 ${t0} : ${t1}` : ''}`;
  const show = () => showModal(`
    <div class="result ${result}">
      <div class="res-rays"></div>
      <div class="ribbon big ${result === 'win' ? 'gold' : result === 'draw' ? 'blue' : 'gray'}"><div class="res-title dt">${title}</div></div>
      <div class="res-sub">${sub}</div>
      <div class="res-rw">
        <span class="rw-tile">${ICON.coin}<b class="dt">+${R.gold}</b><small>골드</small></span>
        <span class="rw-tile xp"><i class="xp-ic dt">XP</i><b class="dt">+${R.xp}</b><small>경험치</small></span>
        ${ups ? `<span class="rw-tile lv">${ICON.ticket}<b class="dt">+${ups}</b><small>레벨 업 팩</small></span>` : ''}
      </div>
      ${ups ? `<div class="res-lv dt">레벨 업! Lv.${S.level}</div>` : ''}
      <div class="dlg-btns">
        <button class="btn" onclick="closeModal();exitBattle()"><span class="dt">나가기</span></button>
        <button class="btn cta" onclick="closeModal();startBattle()"><span class="dt">다시 대전</span></button>
      </div>
    </div>`, false);
  if (surrendered) show(); else setTimeout(show, 600);
}

function exitBattle() {
  B = null;
  go('battle');
}

function surrender() {
  if (!B || B.over) return;
  askConfirm('항복할까요?', '이번 대전은 패배로 기록되고 보상이 거의 없어요.', '항복', () => finishBattle(true), true);
}

// ---------- 렌더링 ----------
function miniCard(inst, li, side) {
  const c = CARD_MAP[inst.id];
  if (!inst.revealed && side === 1) return `<div class="mini">${cardBackHTML('xs')}</div>`;
  const p = effPower(inst, li, side);
  const powCls = p > c.pow ? 'up' : p < c.pow ? 'down' : '';
  const fx = B.fx[inst.uid] && B.fx[inst.uid].until > Date.now() ? B.fx[inst.uid] : null;
  const pending = !inst.revealed;
  const pop = inst.justRevealed && Date.now() - inst.justRevealed < 600 ? ' pop' : '';
  const shiny = side === 0 && hasShiny(inst.id);
  const onclick = pending ? `unstage(${inst.uid})` : `inspectCard('${inst.id}', {readOnly:true, shiny:${shiny}})`;
  return `<div class="mini${pending ? ' pending' : ''}${pop}" onclick="event.stopPropagation();${onclick}">
    ${cardHTML(inst.id, { size: 'xs', pow: p, powCls, shiny })}
    ${fx ? `<div class="fx ${fx.kind}">${fx.text}</div>` : ''}
    ${pending ? '<div class="pend-x">×</div>' : ''}
  </div>`;
}

function renderBattle() {
  if (CURRENT !== 'battle') return;
  $('#phone').classList.toggle('battle-mode', !!B);
  const app = $('#app');
  if (!B) { app.innerHTML = battleLobbyHTML(); return; }

  const lanesHTML = B.lanes.map((L, i) => {
    const a = laneTotal(i, 0), b = laneTotal(i, 1);
    const ra = resonance(i, 0), rb = resonance(i, 1);
    const canDrop = B.sel != null && !B.busy && L.cards[0].length < laneCap(L);
    return `
      <div class="lane${canDrop ? ' droppable' : ''}" onclick="bLaneClick(${i})" ondragover="event.preventDefault()" ondrop="bDrop(event,${i})">
        <div class="ls enemy">${L.cards[1].map(o => miniCard(o, i, 1)).join('')}</div>
        <div class="loc" style="--tint:${L.t.tint}">
          <div class="lp enemy${b > a ? ' win' : ''}">${b}${rb ? '<i class="reso">+3</i>' : ''}</div>
          <div class="loc-ic">${L.t.icon}</div>
          <div class="loc-nm">${L.t.name}</div>
          <div class="loc-tx">${L.t.text}</div>
          <div class="lp me${a > b ? ' win' : ''}">${a}${ra ? '<i class="reso">+3</i>' : ''}</div>
        </div>
        <div class="ls me">${L.cards[0].map(o => miniCard(o, i, 0)).join('')}${canDrop ? '<div class="drop-slot">+</div>' : ''}</div>
      </div>`;
  }).join('');

  const hand = B.hands[0], n = hand.length;
  const W = Math.min($('#phone').clientWidth || 400, 520) - 28;
  const cw = W < 350 ? 74 : 84;
  const step = n > 1 ? Math.min(cw + 6, (W - cw) / (n - 1)) : 0;
  const handHTML = hand.map((inst, idx) => {
    const cost = instCost(inst);
    const playable = !B.busy && !B.over && cost <= B.energy[0];
    const off = idx - (n - 1) / 2;
    const sel = B.sel === inst.uid;
    return `<div class="hc${sel ? ' sel' : ''} ${playable ? 'ok' : 'no'}"
        style="left:calc(50% + ${(off * step - cw / 2).toFixed(1)}px);--rot:${(off * 2.5).toFixed(1)}deg;--lift:${(Math.abs(off) * 2.5).toFixed(1)}px;z-index:${sel ? 40 : idx + 1}"
        draggable="${playable}" ondragstart="bDragStart(event,${inst.uid})" onclick="bSelect(${inst.uid})">
        ${cardHTML(inst.id, { size: 'sm', cost, shiny: hasShiny(inst.id) })}</div>`;
  }).join('');

  const selInst = hand.find(i => i.uid === B.sel);
  const info = selInst ? `<b>${CARD_MAP[selInst.id].name}</b> · ${abilityText(CARD_MAP[selInst.id])}`
    : B.over ? '대전이 끝났어요' : B.busy ? '카드를 공개하는 중…' : '카드를 탭하고, 놓을 지역을 탭하세요';

  app.innerHTML = `
    <div class="battle">
      <div class="b-head">
        <div class="opp-av">${B.ai.els.map(e => elIcon(e)).join('')}</div>
        <div class="opp-info"><b>${B.ai.name}</b><span>손패 ${B.hands[1].length} · 덱 ${B.decks[1].length}</span></div>
        <div class="turn-pill${B.turn === MAX_TURN ? ' last' : ''}"><span class="dt">턴 ${B.turn}/${MAX_TURN}</span></div>
        <button class="ic-btn" onclick="surrender()" aria-label="항복">${ICON.flag}</button>
      </div>
      <div class="b-msg">${B.msg}</div>
      <div class="lanes">${lanesHTML}</div>
      <div class="b-bottom">
        <div class="b-ctrl">
          <div class="energy"><b class="dt">${B.energy[0]}</b><small>에너지</small></div>
          <div class="sel-info">${info}</div>
          <button class="btn cta end" ${B.busy || B.over ? 'disabled' : ''} onclick="endTurn()"><span class="dt">${B.busy ? '공개 중' : B.turn === MAX_TURN ? '최종 공개' : '턴 종료'}</span></button>
        </div>
        <div class="hand" style="--cw:${cw}px">${handHTML || '<div class="hand-empty">손패가 없어요</div>'}</div>
        <div class="b-foot">내 덱 ${B.decks[0].length}장 남음</div>
      </div>
    </div>`;
}

function battleLobbyHTML() {
  if (!NEXT_AI) NEXT_AI = buildAiDeck();
  const ai = NEXT_AI;
  const deckOk = S.deck.length === DECK_SIZE;
  const sorted = [...S.deck].sort((a, b) => CARD_MAP[a].cost - CARD_MAP[b].cost || a.localeCompare(b));
  const stars = '★'.repeat(ai.tier + 1) + '☆'.repeat(3 - Math.min(3, ai.tier + 1));
  return `
    <div class="page lobby">
      <div class="page-h"><h1 class="dt">대전</h1><span class="rec">${S.stats.wins}승 ${S.stats.losses}패 ${S.stats.draws}무</span></div>
      <div class="mode-card">
        <div class="mode-banner"><b class="dt">3지역 점령전</b><span>6턴 · 3곳 중 2곳을 이기면 승리</span></div>
        <div class="mode-locs">${['🌋', '🌊', '🌿', '⛈️'].map(i => `<span>${i}</span>`).join('')}</div>
      </div>
      <div class="vs-card">
        <div class="vs-side"><div class="av me">${ICON.user}</div><b>나</b><span>Lv.${S.level}</span></div>
        <div class="vs-mid dt">VS</div>
        <div class="vs-side"><div class="av">${ai.els.map(e => elIcon(e)).join('')}</div><b>${ai.name}</b><span class="stars">${stars}</span></div>
      </div>
      <div class="how">
        <div class="how-step"><i>1</i><b>배치</b><span>에너지만큼 카드를 지역에 놓아요</span></div>
        <div class="how-step"><i>2</i><b>공개</b><span>턴이 끝나면 양쪽이 동시에 공개</span></div>
        <div class="how-step"><i>3</i><b>점령</b><span>6턴 뒤 3곳 중 2곳을 이기면 승리</span></div>
      </div>
      <div class="box">
        <div class="box-h"><b>내 덱</b><span class="${deckOk ? 'ok' : 'warn'}">${S.deck.length}/${DECK_SIZE}</span><button class="link-btn" onclick="go('deck')">편집${ICON.chev}</button></div>
        <div class="md-cards">${sorted.map(id => cardHTML(id, { size: 'xs', shiny: hasShiny(id) })).join('')}</div>
      </div>
      <button class="btn cta xl wide" ${deckOk ? '' : 'disabled'} onclick="startBattle()"><span class="dt">대전 시작</span></button>
      <p class="fine">승리 ${ICON.coin}30 · 패배 ${ICON.coin}10 · 같은 속성 3장이 한 지역에 모이면 공명 +3</p>
    </div>`;
}
