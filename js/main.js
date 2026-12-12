// ===== 화면 / 공통 UI =====

let CURRENT = 'home';
let CF = { el: 'all', rar: 'all', own: 'all' };
let SHOW_NEW = new Set();

const $ = s => document.querySelector(s);

function cardHTML(id, o = {}) {
  const c = CARD_MAP[id], el = ELEMENTS[c.el], r = RARITY[c.rar];
  const cost = o.cost ?? c.cost, pow = o.pow ?? c.pow;
  const costCls = cost < c.cost ? 'up' : '';
  const cls = ['card', 'r-' + c.rar, o.size || 'md', o.shiny ? 'shiny' : '', o.locked ? 'locked' : ''].join(' ');
  return `<div class="${cls}" style="--el1:${el.grad[0]};--el2:${el.grad[1]};--rc:${r.color}">
    <div class="card-inner">
      <div class="c-cost ${costCls}">${cost}</div>
      <div class="c-pow ${o.powCls || ''}">${pow}</div>
      <div class="c-art"><span>${o.locked ? '❔' : c.emoji}</span></div>
      <div class="c-name">${o.locked ? '???' : c.name}</div>
      <div class="c-text">${abilityText(c)}</div>
      <div class="c-foot"><span>${el.icon} ${el.name}</span><span class="c-rar">${'◆'.repeat(r.order + 1)} ${r.name}</span></div>
    </div>
    ${o.shiny ? '<div class="holo"></div>' : ''}
    ${o.badge ? `<div class="badge">${o.badge}</div>` : ''}
  </div>`;
}

// ---------- 공통 ----------
function toast(msg) {
  const t = $('#toast');
  t.innerHTML = msg;
  t.classList.add('show');
  clearTimeout(toast._t);
  toast._t = setTimeout(() => t.classList.remove('show'), 2400);
}

function showModal(html) {
  const m = $('#modal');
  m.innerHTML = `<div class="modal-box">${html}</div>`;
  m.className = 'modal';
  m.onclick = e => { if (e.target === m) closeModal(); };
}
function closeModal() { $('#modal').className = 'modal hidden'; }

function closeOverlay() {
  const ov = $('#overlay');
  ov.className = 'overlay hidden';
  ov.innerHTML = '';
  rerender();
}

function fmtTime(ms) {
  const s = Math.ceil(ms / 1000);
  const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), x = s % 60;
  return `${h}:${String(m).padStart(2, '0')}:${String(x).padStart(2, '0')}`;
}

function go(screen) {
  if (CURRENT === 'battle' && screen !== 'battle' && B && !B.over) {
    if (!confirm('대전 중이에요. 나가면 패배 처리돼요. 나갈까요?')) return;
    finishBattle(true);
    closeModal();
    B = null;
  }
  if (CURRENT === 'battle' && B && B.over) B = null;
  if (screen === 'collection') { SHOW_NEW = new Set(S.newIds); S.newIds = []; save(); }
  CURRENT = screen;
  document.querySelectorAll('.nav button').forEach(b => b.classList.toggle('active', b.dataset.s === screen));
  rerender();
  window.scrollTo(0, 0);
}

function rerender() {
  renderHeader();
  if (CURRENT === 'home') renderHome();
  else if (CURRENT === 'collection') renderCollection();
  else if (CURRENT === 'deck') renderDeck();
  else if (CURRENT === 'battle') renderBattle();
}

function renderHeader() {
  const need = xpNeed(S.level);
  $('#res').innerHTML = `
    <div class="lv" title="XP ${S.xp}/${need}">Lv.${S.level}<div class="xpbar"><i style="width:${(S.xp / need) * 100}%"></i></div></div>
    <div class="res-item" title="골드">🪙 ${S.gold}</div>
    <div class="res-item" title="가루: 카드 제작에 사용">✨ ${S.dust}</div>
    <div class="res-item" title="열 수 있는 팩">🎴 ${packCount()}</div>`;
  const nb = document.querySelector('.nav button[data-s="collection"]');
  if (nb) nb.classList.toggle('dot', S.newIds.length > 0);
}

// ---------- 홈 ----------
function renderHome() {
  checkDaily();
  const n = packCount();
  const uniq = uniqueOwned();
  const missions = MISSIONS.map(m => {
    const p = Math.min(m.goal, S.daily.prog[m.id] || 0);
    const done = p >= m.goal, claimed = S.daily.claimed[m.id];
    return `<div class="mission ${claimed ? 'claimed' : ''}">
      <div class="m-text">${m.text}<div class="m-bar"><i style="width:${(p / m.goal) * 100}%"></i></div></div>
      <div class="m-prog">${p}/${m.goal}</div>
      ${claimed ? '<span class="muted">완료</span>' :
        `<button class="btn small ${done ? 'primary' : ''}" ${done ? '' : 'disabled'} onclick="claimMission('${m.id}')">${m.label}</button>`}
    </div>`;
  }).join('');

  $('#app').innerHTML = `
    <div class="home">
      <section class="hero panel">
        <div class="hero-pack ${n ? 'ready' : ''}" onclick="startPackOpening()">
          <div class="pack mini"><div class="pack-shine"></div><div class="pack-icons">🔥💧🌿⚡</div><div class="pack-logo">ELEMENTAL<b>PACK</b></div></div>
          ${n ? `<div class="pack-count">${n}</div>` : ''}
        </div>
        <div class="hero-info">
          <h2>팩 개봉</h2>
          <div class="free-line">🎁 무료 팩 <b>${S.freeCharge}/${FREE_CAP}</b>
            <span id="freeTimer" class="muted">${S.freeCharge < FREE_CAP ? `· 다음 충전 ${fmtTime(freeRemainMs())}` : '· 가득 참'}</span></div>
          <div class="free-line">🎫 팩 티켓 <b>${S.tickets}</b></div>
          <div class="row-btns">
            <button class="btn primary big" ${n ? '' : 'disabled'} onclick="startPackOpening()">팩 열기</button>
            <button class="btn" onclick="buyPack()">팩 구매 🪙${PACK_PRICE}</button>
          </div>
          <div class="pity-line">${pityText()} · <a href="#" onclick="showRates();return false">확률 공개</a></div>
        </div>
      </section>

      <section class="panel">
        <h3>📅 오늘의 미션 <span class="muted small">매일 자정 초기화</span></h3>
        ${missions}
      </section>

      <section class="panel quick">
        <div class="q-item" onclick="go('collection')"><div class="q-big">${uniq}<small>/${CARDS.length}</small></div><div>도감 수집</div></div>
        <div class="q-item" onclick="go('battle')"><div class="q-big">${S.stats.wins}<small>승</small></div><div>대전하기 ⚔️</div></div>
        <div class="q-item" onclick="go('deck')"><div class="q-big">${S.deck.length}<small>/${DECK_SIZE}</small></div><div>내 덱</div></div>
      </section>

      <p class="muted small center">진행 상황은 이 브라우저에 자동 저장돼요 · <a href="#" onclick="confirmReset();return false">데이터 초기화</a></p>
    </div>`;
}

function claimMission(id) {
  const m = MISSIONS.find(x => x.id === id);
  if (!m || S.daily.claimed[id] || (S.daily.prog[id] || 0) < m.goal) return;
  S.daily.claimed[id] = true;
  grantReward(m.reward);
  save();
  toast(`미션 보상 ${m.label} 획득!`);
  rerender();
}

function confirmReset() {
  if (!confirm('모든 진행 상황을 지우고 처음부터 시작할까요?')) return;
  resetSave();
  B = null;
  go('home');
}

// ---------- 컬렉션 ----------
function renderCollection() {
  const uniq = uniqueOwned();
  const chips = (key, opts) => opts.map(([v, label]) =>
    `<button class="chip ${CF[key] === v ? 'on' : ''}" onclick="CF.${key}='${v}';renderCollection()">${label}</button>`).join('');
  const list = CARDS.filter(c =>
    (CF.el === 'all' || c.el === CF.el) &&
    (CF.rar === 'all' || c.rar === CF.rar) &&
    (CF.own === 'all' || (CF.own === 'have' ? owned(c.id) > 0 : owned(c.id) === 0)));

  const ms = MILESTONES.map((m, i) => {
    const got = S.milestones[i];
    const can = uniq >= m.need && !got;
    return `<div class="ms ${got ? 'got' : can ? 'can' : ''}">
      <div>${m.need}종</div><div>🎫×${m.tickets}</div>
      ${can ? `<button class="btn small primary" onclick="claimMilestone(${i})">받기</button>` : got ? '<span>✔</span>' : ''}
    </div>`;
  }).join('');

  const elStats = Object.keys(ELEMENTS).map(e => {
    const all = CARDS.filter(c => c.el === e);
    const have = all.filter(c => owned(c.id) > 0).length;
    return `<span>${ELEMENTS[e].icon} ${have}/${all.length}</span>`;
  }).join('');

  $('#app').innerHTML = `
    <div class="panel">
      <div class="coll-head">
        <h2>📖 도감 <span class="muted">${uniq}/${CARDS.length}</span></h2>
        <div class="el-stats">${elStats}</div>
        <div class="dust-box">✨ 가루 <b>${S.dust}</b></div>
      </div>
      <div class="progress"><i style="width:${(uniq / CARDS.length) * 100}%"></i></div>
      <div class="milestones">${ms}</div>
      <div class="filters">
        ${chips('el', [['all', '전체'], ...Object.entries(ELEMENTS).map(([k, e]) => [k, e.icon + ' ' + e.name])])}
        <span class="sep"></span>
        ${chips('rar', [['all', '모든 등급'], ...Object.entries(RARITY).map(([k, r]) => [k, r.name])])}
        <span class="sep"></span>
        ${chips('own', [['all', '전체'], ['have', '보유'], ['miss', '미보유']])}
      </div>
      <div class="grid">
        ${list.map(c => {
          const n = owned(c.id);
          return `<div class="grid-item" onclick="showCardDetail('${c.id}')">
            ${cardHTML(c.id, { shiny: hasShiny(c.id), locked: n === 0, badge: SHOW_NEW.has(c.id) ? 'NEW' : '' })}
            <div class="g-count">${n ? `보유 ${n}/${playset(c.id)}${hasShiny(c.id) ? ' ✨' : ''}` : `<span class="muted">미보유 · ✨${RARITY[c.rar].craft}</span>`}</div>
          </div>`;
        }).join('') || '<p class="muted">조건에 맞는 카드가 없어요.</p>'}
      </div>
    </div>`;
}

function claimMilestone(i) {
  const m = MILESTONES[i];
  if (S.milestones[i] || uniqueOwned() < m.need) return;
  S.milestones[i] = true;
  S.tickets += m.tickets;
  save();
  toast(`수집 보상 🎫 팩 ${m.tickets}개 획득!`);
  rerender();
}

function showCardDetail(id, readOnly = false) {
  const c = CARD_MAP[id], r = RARITY[c.rar];
  const n = owned(id), ps = playset(id);
  const canCraft = n < ps && S.dust >= r.craft;
  showModal(`
    <div class="detail">
      ${cardHTML(id, { size: 'lg', shiny: hasShiny(id), locked: !readOnly && n === 0 })}
      <div class="detail-info">
        <h2>${n || readOnly ? c.name : '???'}</h2>
        <div class="tags"><span style="color:${r.color}">${r.name}</span> · ${ELEMENTS[c.el].icon} ${ELEMENTS[c.el].name} · 비용 ${c.cost} · 파워 ${c.pow}</div>
        <p class="ability">${abilityText(c)}</p>
        ${readOnly ? '' : `
        <p>보유 <b>${n}</b> / ${ps}장 ${hasShiny(id) ? '· ✨반짝이 보유' : ''}</p>
        <div class="row-btns">
          <button class="btn primary" ${canCraft ? '' : 'disabled'} onclick="craftCard('${id}')">제작 ✨${r.craft}</button>
          <button class="btn" ${n ? '' : 'disabled'} onclick="dustCard('${id}')">분해 +✨${r.dust}</button>
        </div>
        <p class="muted small">${n >= ps ? '덱에 넣을 수 있는 최대 수량을 보유 중이에요.' : S.dust < r.craft ? `가루가 ${r.craft - S.dust} 더 필요해요.` : ''}</p>`}
        <button class="btn ghost" onclick="closeModal()">닫기</button>
      </div>
    </div>`);
}

function craftCard(id) {
  const r = RARITY[CARD_MAP[id].rar];
  if (owned(id) >= playset(id) || S.dust < r.craft) return;
  S.dust -= r.craft;
  const e = S.coll[id] || (S.coll[id] = { n: 0, s: false });
  e.n++;
  save();
  toast(`${CARD_MAP[id].name} 제작 완료!`);
  rerender();
  showCardDetail(id);
}

function dustCard(id) {
  const e = S.coll[id];
  if (!e || !e.n) return;
  if (!confirm(`${CARD_MAP[id].name} 1장을 분해할까요?`)) return;
  e.n--;
  if (!e.n) e.s = false;
  S.dust += RARITY[CARD_MAP[id].rar].dust;
  const inDeck = S.deck.filter(x => x === id).length;
  if (inDeck > e.n) { S.deck.splice(S.deck.indexOf(id), 1); toast('덱에서도 1장 빠졌어요'); }
  save();
  rerender();
  showCardDetail(id);
}

// ---------- 덱 ----------
function renderDeck() {
  const deckCnt = {};
  S.deck.forEach(id => deckCnt[id] = (deckCnt[id] || 0) + 1);
  const sorted = Object.keys(deckCnt).sort((a, b) => CARD_MAP[a].cost - CARD_MAP[b].cost || a.localeCompare(b));
  const curve = [1, 2, 3, 4, 5, 6].map(k => S.deck.filter(id => CARD_MAP[id].cost === k).length);
  const maxC = Math.max(1, ...curve);
  const els = {};
  S.deck.forEach(id => { const e = CARD_MAP[id].el; els[e] = (els[e] || 0) + 1; });
  const ownedCards = CARDS.filter(c => owned(c.id) > 0 && (CF.el === 'all' || c.el === CF.el));

  $('#app').innerHTML = `
    <div class="deck-layout">
      <div class="panel deck-panel">
        <h2>🃏 내 덱 <span class="${S.deck.length === DECK_SIZE ? 'ok' : 'warn'}">${S.deck.length}/${DECK_SIZE}</span></h2>
        <div class="curve">${curve.map((v, i) => `<div class="cv"><i style="height:${(v / maxC) * 100}%"></i><span>${v}</span><b>${i + 1}</b></div>`).join('')}</div>
        <div class="deck-els">${Object.entries(els).map(([e, n]) => `${ELEMENTS[e].icon} ${n}`).join(' · ') || '<span class="muted">비어 있음</span>'}</div>
        <div class="deck-list">
          ${sorted.map(id => {
            const c = CARD_MAP[id];
            return `<div class="deck-row" onclick="deckRemove('${id}')" style="--rc:${RARITY[c.rar].color};--el2:${ELEMENTS[c.el].grad[1]}">
              <span class="dr-cost">${c.cost}</span><span class="dr-emoji">${c.emoji}</span>
              <span class="dr-name">${c.name}</span><span class="dr-pow">${c.pow}</span><span class="dr-n">×${deckCnt[id]}</span></div>`;
          }).join('') || '<p class="muted">오른쪽에서 카드를 눌러 추가하세요.</p>'}
        </div>
        <div class="row-btns">
          <button class="btn primary" onclick="autoDeck()">자동 구성</button>
          <button class="btn" onclick="S.deck=[];save();renderDeck()">비우기</button>
        </div>
        <p class="muted small">같은 카드는 2장(전설은 1장)까지 · 한 지역에 같은 속성 3장이면 공명 +3, 1~2개 속성으로 모으는 게 유리해요</p>
        ${S.deck.length === DECK_SIZE ? `<button class="btn primary big wide" onclick="go('battle')">이 덱으로 대전 ⚔️</button>` : ''}
      </div>
      <div class="panel">
        <div class="filters">
          ${[['all', '전체'], ...Object.entries(ELEMENTS).map(([k, e]) => [k, e.icon + ' ' + e.name])].map(([v, l]) =>
            `<button class="chip ${CF.el === v ? 'on' : ''}" onclick="CF.el='${v}';renderDeck()">${l}</button>`).join('')}
        </div>
        <div class="grid">
          ${ownedCards.map(c => {
            const left = Math.min(owned(c.id), playset(c.id)) - (deckCnt[c.id] || 0);
            return `<div class="grid-item ${left > 0 ? '' : 'used'}" onclick="deckAdd('${c.id}')">
              ${cardHTML(c.id, { size: 'mid', shiny: hasShiny(c.id) })}
              <div class="g-count">${left > 0 ? `추가 가능 ${left}` : '모두 사용'}</div></div>`;
          }).join('')}
        </div>
      </div>
    </div>`;
}

function deckAdd(id) {
  if (S.deck.length >= DECK_SIZE) { toast('덱이 가득 찼어요 (12장)'); return; }
  const inDeck = S.deck.filter(x => x === id).length;
  if (inDeck >= Math.min(owned(id), playset(id))) { toast('더 넣을 수 있는 카드가 없어요'); return; }
  S.deck.push(id);
  save();
  renderDeck();
}

function deckRemove(id) {
  const i = S.deck.indexOf(id);
  if (i >= 0) S.deck.splice(i, 1);
  save();
  renderDeck();
}

function cardScore(c) {
  return c.pow + RARITY[c.rar].order * 1.6 + (c.ab !== 'none' ? 1 : 0) - c.cost * 0.4;
}

function autoDeck() {
  const elScore = {};
  CARDS.forEach(c => { if (owned(c.id)) elScore[c.el] = (elScore[c.el] || 0) + Math.min(owned(c.id), playset(c.id)) * (1 + RARITY[c.rar].order); });
  const top = Object.keys(elScore).sort((a, b) => elScore[b] - elScore[a]).slice(0, 2);
  const pool = [];
  CARDS.forEach(c => { for (let k = 0; k < Math.min(owned(c.id), playset(c.id)); k++) pool.push(c); });
  const prim = pool.filter(c => top.includes(c.el)).sort((a, b) => cardScore(b) - cardScore(a));
  const rest = pool.filter(c => !top.includes(c.el)).sort((a, b) => cardScore(b) - cardScore(a));
  const deck = [];
  // 비용 곡선 목표: 1코 2 · 2코 3 · 3코 3 · 4코 2 · 5코 1 · 6코 1 (6턴 동안 에너지를 낭비 없이 쓰도록)
  const CURVE = { 1: 2, 2: 3, 3: 3, 4: 2, 5: 1, 6: 1 };
  const tryAdd = (list, respectCurve) => {
    for (const c of list) {
      if (deck.length >= DECK_SIZE) return;
      if (respectCurve && deck.filter(x => x.cost === c.cost).length >= CURVE[c.cost]) continue;
      const used = deck.filter(x => x === c).length;
      const avail = pool.filter(x => x === c).length;
      if (used < avail) deck.push(c);
    }
  };
  tryAdd(prim, true);
  tryAdd(rest, true);
  tryAdd([...prim, ...rest], false);
  S.deck = deck.map(c => c.id);
  save();
  toast('보유 카드로 덱을 구성했어요');
  renderDeck();
}

// ---------- 시작 ----------
function onboarding() {
  if (S.tutorialDone) return;
  showModal(`
    <h2>엘리멘탈 팩에 오신 걸 환영해요!</h2>
    <p>불🔥 물💧 풀🌿 번개⚡ 네 속성의 크리처 카드 <b>${CARDS.length}종</b>을 모으고, 덱을 짜서 대전하세요.</p>
    <ul class="rules">
      <li>🎁 <b>환영 선물:</b> 팩 ${S.tickets + S.freeCharge}개가 준비돼 있어요</li>
      <li>🎴 무료 팩이 <b>2시간</b>마다 충전돼요 (최대 2개)</li>
      <li>⚔️ 대전에서 이기면 골드와 경험치를 받아요. 레벨이 오르면 팩을 줘요</li>
      <li>✨ 중복 카드는 가루가 되고, 가루로 원하는 카드를 만들 수 있어요</li>
    </ul>
    <button class="btn primary big" onclick="S.tutorialDone=true;save();closeModal();startPackOpening()">첫 팩 열기!</button>`);
}

document.addEventListener('pointermove', e => {
  const card = e.target.closest && e.target.closest('.card.shiny');
  if (!card) return;
  const r = card.getBoundingClientRect();
  card.style.setProperty('--mx', ((e.clientX - r.left) / r.width * 100) + '%');
  card.style.setProperty('--my', ((e.clientY - r.top) / r.height * 100) + '%');
  card.classList.add('tilt');
  const rx = ((e.clientY - r.top) / r.height - 0.5) * -12, ry = ((e.clientX - r.left) / r.width - 0.5) * 12;
  card.style.transform = `rotateX(${rx}deg) rotateY(${ry}deg)`;
});
document.addEventListener('pointerout', e => {
  const card = e.target.closest && e.target.closest('.card.shiny');
  if (card && !card.contains(e.relatedTarget)) { card.style.transform = ''; card.classList.remove('tilt'); }
});

window.addEventListener('DOMContentLoaded', () => {
  loadState();
  document.querySelectorAll('.nav button').forEach(b => b.onclick = () => go(b.dataset.s));
  go('home');
  onboarding();
  setInterval(() => {
    const before = S.freeCharge;
    tickFree();
    if (S.freeCharge !== before) { save(); if (CURRENT === 'home') renderHome(); renderHeader(); }
    const ft = document.getElementById('freeTimer');
    if (ft && S.freeCharge < FREE_CAP) ft.textContent = `· 다음 충전 ${fmtTime(freeRemainMs())}`;
  }, 1000);
});
