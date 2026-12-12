// ===== 화면 전환 / 홈(팩) / 도감 / 덱 / 미션 =====

let CURRENT = 'home';
let CF = { el: 'all', rar: 'all', own: 'all' };
let DF = 'all';
let SHOW_NEW = new Set();

const TABS = [
  ['collection', '도감', 'book'],
  ['deck', '덱', 'cards'],
  ['home', '팩', 'pack'],
  ['battle', '대전', 'swords'],
  ['missions', '미션', 'check'],
];

function go(screen) {
  if (screen === 'collection') { SHOW_NEW = new Set(S.newIds); S.newIds = []; save(); }
  CURRENT = screen;
  closeInspect();
  closeSheet();
  rerender();
  $('#app').scrollTop = 0;
}

function rerender() {
  $('#phone').classList.toggle('battle-mode', CURRENT === 'battle' && !!B);
  renderHeader();
  if (CURRENT === 'home') renderHome();
  else if (CURRENT === 'collection') renderCollection();
  else if (CURRENT === 'deck') renderDeck();
  else if (CURRENT === 'battle') renderBattle();
  else if (CURRENT === 'missions') renderMissions();
}

function renderHeader() { renderStatus(); renderTabbar(); }

function renderStatus() {
  const need = xpNeed(S.level);
  $('#status').innerHTML = `
    <button class="lv-ring" style="--p:${Math.round((S.xp / need) * 100)}%" onclick="go('missions')" aria-label="레벨">
      <span class="lv-in"><small>Lv</small>${S.level}</span>
    </button>
    <div class="pills">
      <div class="pill" title="골드">${ICON.coin}<b>${S.gold}</b></div>
      <div class="pill" title="가루 · 카드 제작에 사용">${ICON.dust}<b>${S.dust}</b></div>
      <div class="pill" title="열 수 있는 팩">${ICON.ticket}<b>${packCount()}</b></div>
    </div>`;
}

function missionClaimable() {
  checkDaily();
  return MISSIONS.some(m => !S.daily.claimed[m.id] && (S.daily.prog[m.id] || 0) >= m.goal);
}
function milestoneClaimable() {
  const u = uniqueOwned();
  return MILESTONES.some((m, i) => !S.milestones[i] && u >= m.need);
}

function renderTabbar() {
  const dots = {
    collection: S.newIds.length > 0 || milestoneClaimable(),
    deck: S.deck.length !== DECK_SIZE,
    missions: missionClaimable(),
  };
  const n = packCount();
  $('#tabbar').innerHTML = TABS.map(([id, label, icon]) => `
    <button class="tab${id === 'home' ? ' center' : ''}${CURRENT === id ? ' active' : ''}" onclick="go('${id}')">
      <span class="tab-ic">${ICON[icon]}${dots[id] ? '<i class="tab-dot"></i>' : ''}${id === 'home' && n ? `<i class="tab-count">${n}</i>` : ''}</span>
      <span class="tab-lb">${label}</span>
    </button>`).join('');
}

// ---------- 홈: 가운데 팩을 밀어서 바로 개봉 ----------
function renderHome() {
  const n = packCount();
  const full = S.freeCharge >= FREE_CAP;
  const gauge = full ? 100 : (1 - freeRemainMs() / FREE_INTERVAL) * 100;
  const first = S.stats.opened === 0;
  $('#app').innerHTML = `
    <div class="home">
      <div class="set-line"><span class="set-chip">1탄</span><b>원소의 각성</b>
        <button class="ic-btn sm" onclick="showRates()" aria-label="확률 정보">${ICON.info}</button></div>

      <div class="pk-wrap${n ? '' : ' empty'}">
        <div class="pk-glow"></div>
        <div class="pk-fan">${cardBackHTML('fan l')}${cardBackHTML('fan r')}</div>
        <div class="pk-stack" id="pkStack">
          ${packHTML('body')}${packHTML('top')}
          <div class="cut-line"><i class="cut-fill" id="cutFill"></i></div>
          ${n ? '<div class="swipe-hint"><i></i></div>' : '<div class="pk-lock">충전 중</div>'}
        </div>
      </div>

      <div class="home-hint">${n
        ? (first ? `환영 선물로 팩 <b>${n}</b>개가 도착했어요! 팩 윗부분을 옆으로 밀어서 뜯어보세요` : '팩 윗부분을 옆으로 밀어서 뜯어보세요')
        : '무료 팩이 충전되면 다시 열 수 있어요'}</div>

      <div class="home-cta">
        ${n ? `<button class="btn cta xl wide" onclick="autoCutHome()">팩 열기<span class="cnt">${n}</span></button>`
          : `<button class="btn cta xl wide" ${S.gold >= PACK_PRICE ? '' : 'disabled'} onclick="buyPack()">${ICON.coin}${PACK_PRICE} 팩 구매</button>`}
      </div>

      <div class="free-card">
        <div class="fc-ic">${ICON.hourglass}</div>
        <div class="fc-main">
          <div class="fc-row"><b>무료 팩</b><span id="freeTimer">${full ? '가득 참' : `다음 충전 ${fmtTime(freeRemainMs())}`}</span></div>
          <div class="fc-bar"><i id="freeBar" style="width:${gauge}%"></i></div>
        </div>
        <div class="fc-cnt">${S.freeCharge}<small>/${FREE_CAP}</small></div>
      </div>

      <div class="pity-chips">
        <span class="chip-p e">영웅 확정까지 <b>${PACK_RATES.pityE - S.pity.e}</b></span>
        <span class="chip-p l">전설 확정까지 <b>${PACK_RATES.pityL - S.pity.l}</b></span>
        ${n ? `<button class="chip-p buy" onclick="buyPack()">${ICON.coin}${PACK_PRICE} 구매</button>` : ''}
      </div>
    </div>`;
  attachCut($('#pkStack'), doCut, autoCutHome);
}

// ---------- 도감 ----------
function elSeg(cur, fn) {
  return [['all', '전체'], ...Object.keys(ELEMENTS).map(k => [k, ELEMENTS[k].name])].map(([v, label]) =>
    `<button class="${cur === v ? 'on' : ''}" onclick="${fn}('${v}')">${v === 'all' ? '' : elIcon(v)}${label}</button>`).join('');
}
function setCollEl(v) { CF.el = v; renderCollection(); }
function setCF(k, v) { CF[k] = v; renderCollection(); }

function renderCollection() {
  const uniq = uniqueOwned();
  const list = CARDS.filter(c =>
    (CF.el === 'all' || c.el === CF.el) &&
    (CF.rar === 'all' || c.rar === CF.rar) &&
    (CF.own === 'all' || (CF.own === 'have' ? owned(c.id) > 0 : owned(c.id) === 0)));
  const ms = MILESTONES.map((m, i) => {
    const got = S.milestones[i], can = uniq >= m.need && !got;
    return `<button class="ms${got ? ' got' : can ? ' can' : ''}" ${can ? `onclick="claimMilestone(${i})"` : ''}>
      <b>${m.need}종</b><span>${got ? '받음' : can ? '받기!' : `팩 ${m.tickets}개`}</span></button>`;
  }).join('');

  $('#app').innerHTML = `
    <div class="page">
      <div class="page-h"><h1>도감</h1></div>
      <div class="box">
        <div class="ct-row">
          <div class="ct-big">${uniq}<small> / ${CARDS.length}</small></div>
          <div class="ct-els">${Object.keys(ELEMENTS).map(e =>
            `<span>${elIcon(e)}${CARDS.filter(c => c.el === e && owned(c.id)).length}</span>`).join('')}</div>
        </div>
        <div class="bar"><i style="width:${(uniq / CARDS.length) * 100}%"></i></div>
        <div class="ms-row">${ms}</div>
      </div>
      <div class="seg">${elSeg(CF.el, 'setCollEl')}</div>
      <div class="chips">
        ${[['all', '모든 등급'], ...Object.entries(RARITY).map(([k, r]) => [k, r.name])].map(([v, l]) =>
          `<button class="chip${CF.rar === v ? ' on' : ''}" onclick="setCF('rar','${v}')">${l}</button>`).join('')}
        <span class="chip-sep"></span>
        ${[['all', '전체'], ['have', '보유'], ['miss', '미보유']].map(([v, l]) =>
          `<button class="chip${CF.own === v ? ' on' : ''}" onclick="setCF('own','${v}')">${l}</button>`).join('')}
      </div>
      <div class="tip-line">${ICON.rotate}${IS_TOUCH ? '카드를 길게 누른 채 움직이면 3D로 볼 수 있어요' : '카드를 우클릭한 채 마우스를 움직이면 3D로 볼 수 있어요'}</div>
      <div class="grid3">
        ${list.map(c => {
          const n = owned(c.id);
          return `<div class="gi" onclick="inspectCard('${c.id}')">
            ${cardHTML(c.id, { size: 'md', shiny: hasShiny(c.id), locked: n === 0, badge: SHOW_NEW.has(c.id) ? 'NEW' : '' })}
            <div class="gi-sub${n ? '' : ' off'}">${n ? `${n} / ${playset(c.id)}${hasShiny(c.id) ? ' · 반짝이' : ''}` : '미보유'}</div>
          </div>`;
        }).join('') || '<p class="empty-msg">조건에 맞는 카드가 없어요</p>'}
      </div>
    </div>`;
}

function claimMilestone(i) {
  const m = MILESTONES[i];
  if (S.milestones[i] || uniqueOwned() < m.need) return;
  S.milestones[i] = true;
  S.tickets += m.tickets;
  save();
  toast(`수집 보상 · 팩 ${m.tickets}개를 받았어요`);
  rerender();
}

function craftCard(id) {
  const r = RARITY[CARD_MAP[id].rar];
  if (owned(id) >= playset(id) || S.dust < r.craft) return;
  S.dust -= r.craft;
  const e = S.coll[id] || (S.coll[id] = { n: 0, s: false });
  e.n++;
  save();
  rerender();
  inspectCard(id);
  burst(document.querySelector('.insp-card .card'), r.color, 20);
  toast(`${CARD_MAP[id].name} 제작 완료!`);
}

function dustCard(id) {
  const e = S.coll[id];
  if (!e || !e.n) return;
  const c = CARD_MAP[id], gain = RARITY[c.rar].dust;
  askConfirm('카드 분해', `${c.name} 1장을 분해하고 가루 ${gain}을(를) 받을까요?`, '분해', () => {
    e.n--;
    if (!e.n) e.s = false;
    S.dust += gain;
    const inDeck = S.deck.filter(x => x === id).length;
    if (inDeck > e.n) { S.deck.splice(S.deck.indexOf(id), 1); toast('덱에서도 1장 빠졌어요'); }
    save();
    rerender();
    inspectCard(id);
  }, true);
}

// ---------- 덱 ----------
function setDF(v) { DF = v; renderDeck(); }

function renderDeck() {
  const cnt = {};
  S.deck.forEach(id => cnt[id] = (cnt[id] || 0) + 1);
  const sorted = [...S.deck].sort((a, b) => CARD_MAP[a].cost - CARD_MAP[b].cost || a.localeCompare(b));
  const curve = [1, 2, 3, 4, 5, 6].map(k => S.deck.filter(id => CARD_MAP[id].cost === k).length);
  const maxC = Math.max(2, ...curve);
  const els = {};
  S.deck.forEach(id => { const e = CARD_MAP[id].el; els[e] = (els[e] || 0) + 1; });
  const ownedCards = CARDS.filter(c => owned(c.id) > 0 && (DF === 'all' || c.el === DF));
  const full = S.deck.length === DECK_SIZE;

  $('#app').innerHTML = `
    <div class="page">
      <div class="page-h"><h1>덱</h1><span class="deck-n${full ? ' ok' : ''}">${S.deck.length}/${DECK_SIZE}</span>
        <div class="ph-right">
          <button class="btn sm" onclick="clearDeck()">비우기</button>
          <button class="btn sm blue" onclick="autoDeck()">자동 구성</button>
        </div></div>
      <div class="box">
        <div class="deck-slots">${Array.from({ length: DECK_SIZE }, (_, i) => sorted[i]
          ? `<div class="slot" onclick="deckRemove('${sorted[i]}')">${cardHTML(sorted[i], { size: 'xs', shiny: hasShiny(sorted[i]) })}</div>`
          : '<div class="slot empty"></div>').join('')}</div>
        <div class="deck-meta">
          <div class="curve">${curve.map((v, i) => `<div class="cv"><em>${v || ''}</em><i style="height:${(v / maxC) * 100}%"></i><span>${i + 1}</span></div>`).join('')}</div>
          <div class="deck-els">${Object.entries(els).map(([e, k]) => `<span>${elIcon(e)}${k}</span>`).join('') || '<span class="muted">비어 있음</span>'}</div>
        </div>
        <p class="hint-s">위의 카드를 탭하면 빠지고, 아래 카드를 탭하면 들어가요 · 비용 곡선은 1~6 에너지별 장수</p>
      </div>
      <div class="seg">${elSeg(DF, 'setDF')}</div>
      <div class="grid4">
        ${ownedCards.map(c => {
          const left = Math.min(owned(c.id), playset(c.id)) - (cnt[c.id] || 0);
          return `<div class="gi${left > 0 ? '' : ' used'}" onclick="deckAdd('${c.id}')">
            ${cardHTML(c.id, { size: 'sm', shiny: hasShiny(c.id) })}
            ${left > 0 ? `<span class="count-badge">${left}</span>` : ''}
            <button class="gi-info" onclick="event.stopPropagation();inspectCard('${c.id}')" aria-label="자세히">${ICON.info}</button>
          </div>`;
        }).join('') || '<p class="empty-msg">보유한 카드가 없어요</p>'}
      </div>
      ${full ? `<div class="sticky-cta"><button class="btn cta xl wide" onclick="go('battle')">이 덱으로 대전</button></div>` : ''}
    </div>`;
}

function deckAdd(id) {
  if (S.deck.length >= DECK_SIZE) { toast(`덱이 가득 찼어요 (${DECK_SIZE}장)`); return; }
  const inDeck = S.deck.filter(x => x === id).length;
  if (inDeck >= Math.min(owned(id), playset(id))) { toast('더 넣을 수 있는 카드가 없어요'); return; }
  S.deck.push(id);
  save();
  renderDeck();
  renderTabbar();
}

function deckRemove(id) {
  const i = S.deck.indexOf(id);
  if (i >= 0) S.deck.splice(i, 1);
  save();
  renderDeck();
  renderTabbar();
}

function clearDeck() { S.deck = []; save(); renderDeck(); renderTabbar(); }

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
  // 비용 곡선 목표: 1코 2 · 2코 3 · 3코 3 · 4코 2 · 5코 1 · 6코 1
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
  renderTabbar();
}

// ---------- 미션 ----------
function rewardLabel(r) {
  return r.gold ? `${ICON.coin}${r.gold}` : r.tickets ? `${ICON.ticket}${r.tickets}` : '';
}

function renderMissions() {
  checkDaily();
  const need = xpNeed(S.level);
  const icons = { open: ICON.pack, win: ICON.swords, play: ICON.cards };
  $('#app').innerHTML = `
    <div class="page">
      <div class="page-h"><h1>미션</h1></div>
      <div class="box lv-card">
        <div class="lv-big"><small>Lv</small>${S.level}</div>
        <div class="lv-main">
          <div class="lv-row"><b>레벨 ${S.level + 1}까지</b><span>${S.xp} / ${need} XP</span></div>
          <div class="bar"><i style="width:${(S.xp / need) * 100}%"></i></div>
          <small>레벨이 오를 때마다 팩 1개를 받아요</small>
        </div>
      </div>
      <div class="sec-h">일일 미션<small id="resetTimer">초기화까지 ${fmtTime(msToMidnight())}</small></div>
      ${MISSIONS.map(m => {
        const p = Math.min(m.goal, S.daily.prog[m.id] || 0);
        const done = p >= m.goal, claimed = !!S.daily.claimed[m.id];
        return `<div class="mission${claimed ? ' claimed' : ''}">
          <div class="ms-ic">${icons[m.id]}</div>
          <div class="ms-main">
            <div class="ms-top"><b>${m.text}</b><span>${p}/${m.goal}</span></div>
            <div class="bar"><i style="width:${(p / m.goal) * 100}%"></i></div>
          </div>
          ${claimed ? '<span class="ms-done">완료</span>'
            : `<button class="btn sm${done ? ' cta' : ''}" ${done ? '' : 'disabled'} onclick="claimMission('${m.id}')">${rewardLabel(m.reward)}</button>`}
        </div>`;
      }).join('')}
      <div class="sec-h">내 기록</div>
      <div class="stats">
        <div class="stat"><b>${S.stats.opened}</b><span>개봉한 팩</span></div>
        <div class="stat"><b>${uniqueOwned()}</b><span>수집 종류</span></div>
        <div class="stat"><b>${S.stats.wins}</b><span>승리</span></div>
        <div class="stat"><b>${S.stats.losses}</b><span>패배</span></div>
      </div>
      <div class="center-row"><button class="link-btn danger" onclick="confirmReset()">데이터 초기화</button></div>
    </div>`;
}

function claimMission(id) {
  const m = MISSIONS.find(x => x.id === id);
  if (!m || S.daily.claimed[id] || (S.daily.prog[id] || 0) < m.goal) return;
  S.daily.claimed[id] = true;
  grantReward(m.reward);
  save();
  toast('미션 보상을 받았어요');
  rerender();
}

function confirmReset() {
  askConfirm('데이터 초기화', '모든 카드와 진행 상황이 지워지고 처음부터 시작해요.', '초기화', () => {
    resetSave();
    B = null;
    NEXT_AI = null;
    go('home');
  }, true);
}

// ---------- 시작 ----------
window.addEventListener('DOMContentLoaded', () => {
  injectElementStyles();
  loadState();
  go('home');

  document.addEventListener('keydown', e => {
    if (e.key === 'Escape') { closeInspect(); closeSheet(); }
  });

  setInterval(() => {
    const before = S.freeCharge;
    tickFree();
    if (S.freeCharge !== before) {
      save();
      renderHeader();
      if (CURRENT === 'home' && !CUTTING && $('#overlay').classList.contains('hidden')) renderHome();
    }
    const ft = document.getElementById('freeTimer');
    if (ft && S.freeCharge < FREE_CAP) {
      ft.textContent = `다음 충전 ${fmtTime(freeRemainMs())}`;
      const fb = document.getElementById('freeBar');
      if (fb) fb.style.width = ((1 - freeRemainMs() / FREE_INTERVAL) * 100) + '%';
    }
    const rt = document.getElementById('resetTimer');
    if (rt) rt.textContent = '초기화까지 ' + fmtTime(msToMidnight());
    if (S.daily.date !== todayStr()) {
      checkDaily();
      save();
      renderHeader();
      if (CURRENT === 'missions') renderMissions();
    }
  }, 1000);
});
