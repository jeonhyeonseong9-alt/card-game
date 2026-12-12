// ===== 팩 개봉: 확률, 천장, 중복 방지, 개봉 연출 =====

function rollW(w) {
  const r = Math.random();
  let acc = 0;
  for (const k in w) { acc += w[k]; if (r < acc) return k; }
  return Object.keys(w).pop();
}

function canOpenPack() { tickFree(); return S.freeCharge > 0 || S.tickets > 0; }
function packCount() { tickFree(); return S.freeCharge + S.tickets; }

function consumePack() {
  tickFree();
  if (S.freeCharge > 0) {
    if (S.freeCharge >= FREE_CAP) S.freeTs = Date.now();
    S.freeCharge--;
    return true;
  }
  if (S.tickets > 0) { S.tickets--; return true; }
  return false;
}

function buyPack() {
  if (S.gold < PACK_PRICE) { toast('골드가 부족해요. 대전과 미션으로 모을 수 있어요.'); return; }
  S.gold -= PACK_PRICE;
  S.tickets++;
  save();
  toast('🎫 팩 1개를 구매했어요!');
  rerender();
}

// 중복 방지: 아직 덱에 넣을 수 있는 만큼 모으지 못한 카드를 먼저 뽑는다
function pickCard(rar) {
  const pool = CARDS.filter(c => c.rar === rar);
  const notFull = pool.filter(c => owned(c.id) < playset(c.id));
  const src = notFull.length ? notFull : pool;
  return src[Math.floor(Math.random() * src.length)];
}

function grantCard(id, shiny) {
  const e = S.coll[id] || (S.coll[id] = { n: 0, s: false });
  const isNew = e.n === 0;
  const full = e.n >= playset(id);
  let dust = 0, newShiny = false;
  if (!full) e.n++;
  if (shiny && !e.s) { e.s = true; newShiny = true; }
  else if (full) dust = RARITY[CARD_MAP[id].rar].dust * (shiny ? 4 : 1);
  S.dust += dust;
  if (isNew && !S.newIds.includes(id)) S.newIds.push(id);
  return { id, shiny, isNew, newShiny, dust };
}

function openPack() {
  const god = Math.random() < PACK_RATES.god;
  let rars;
  if (god) {
    rars = [0, 1, 2, 3, 4].map(() => rollW(PACK_RATES.godSlot));
    if (!rars.some(r => r === 'E' || r === 'L')) rars[4] = 'E';
  } else {
    rars = [rollW(PACK_RATES.slot123), rollW(PACK_RATES.slot123), rollW(PACK_RATES.slot123),
            rollW(PACK_RATES.slot4), rollW(PACK_RATES.slot5)];
  }
  let pityHit = null;
  const hasL = rars.includes('L');
  const hasE = hasL || rars.includes('E');
  if (!hasL && S.pity.l + 1 >= PACK_RATES.pityL) { rars[4] = 'L'; pityHit = 'L'; }
  else if (!hasE && S.pity.e + 1 >= PACK_RATES.pityE) { rars[4] = 'E'; pityHit = 'E'; }
  S.pity.l = rars.includes('L') ? 0 : S.pity.l + 1;
  S.pity.e = (rars.includes('E') || rars.includes('L')) ? 0 : S.pity.e + 1;

  const cards = rars.map(r => grantCard(pickCard(r).id, Math.random() < PACK_RATES.shiny));
  S.stats.opened++;
  addProgress('open');
  save();
  return { cards, god, pityHit };
}

// ---------- 개봉 연출 ----------
let PACK_RES = null;
let PACK_FLIPPED = new Set();

function startPackOpening() {
  if (!canOpenPack()) { toast('열 수 있는 팩이 없어요. 골드로 구매하거나 무료 팩 충전을 기다려 주세요.'); return; }
  consumePack();
  PACK_RES = openPack();
  PACK_FLIPPED = new Set();
  renderHeader();
  const ov = document.getElementById('overlay');
  ov.className = 'overlay';
  ov.innerHTML = `
    <div class="pack-stage">
      <div class="pack ${PACK_RES.god ? 'god' : ''}" id="packEl" onclick="tearPack()">
        <div class="pack-shine"></div>
        <div class="pack-icons">🔥💧🌿⚡</div>
        <div class="pack-logo">ELEMENTAL<b>PACK</b></div>
        <div class="pack-sub">카드 5장 · 마지막 장은 희귀 이상</div>
        <div class="pack-hint">탭해서 개봉!</div>
      </div>
    </div>`;
}

function tearPack() {
  const p = document.getElementById('packEl');
  if (!p || p.classList.contains('tearing')) return;
  p.classList.add('tearing');
  setTimeout(showPackCards, 950);
}

function showPackCards() {
  const res = PACK_RES;
  const ov = document.getElementById('overlay');
  const banner = res.god ? '<div class="god-banner">✨ 갓팩 등장! 전부 희귀 이상! ✨</div>'
    : res.pityHit ? `<div class="pity-banner">천장 발동! ${RARITY[res.pityHit].name} 확정</div>` : '';
  ov.innerHTML = `
    <div class="reveal-stage">
      ${banner}
      <div class="reveal-row">
        ${res.cards.map((r, i) => {
          const c = CARD_MAP[r.id];
          const glow = (c.rar === 'C' || c.rar === 'U') ? '' : 'glow-' + c.rar;
          const badge = r.isNew ? 'NEW' : r.newShiny ? '반짝 NEW' : '';
          return `
          <div class="flip ${glow} ${r.shiny ? 'glow-shiny' : ''}" id="flip${i}" onclick="flipCard(${i})" style="animation-delay:${i * 0.08}s">
            <div class="flip-inner">
              <div class="flip-back"><div class="back-logo">◆</div><div class="back-text">ELEMENTAL</div></div>
              <div class="flip-front">
                ${cardHTML(r.id, { shiny: r.shiny, badge })}
                ${r.dust ? `<div class="dust-gain">중복 → ✨${r.dust} 가루</div>` : ''}
              </div>
            </div>
          </div>`;
        }).join('')}
      </div>
      <p class="reveal-tip">빛나는 카드일수록 희귀해요 — 하나씩 뒤집어 보세요</p>
      <div class="reveal-actions" id="revealActions">
        <button class="btn" onclick="flipAll()">모두 뒤집기</button>
      </div>
    </div>`;
}

function flipCard(i) {
  if (PACK_FLIPPED.has(i)) return;
  PACK_FLIPPED.add(i);
  const el = document.getElementById('flip' + i);
  el.classList.add('flipped');
  const r = PACK_RES.cards[i];
  const rar = CARD_MAP[r.id].rar;
  if (rar === 'L' || rar === 'E' || r.shiny) {
    burst(el, rar === 'L' ? '#ffd65a' : r.shiny ? '#9ff' : '#c58bff', rar === 'L' ? 34 : 20);
    if (rar === 'L') flashScreen();
  }
  if (PACK_FLIPPED.size === PACK_RES.cards.length) packDone();
}

function flipAll() {
  PACK_RES.cards.forEach((_, i) => setTimeout(() => flipCard(i), i * 220));
}

function packDone() {
  const res = PACK_RES;
  const newCnt = res.cards.filter(r => r.isNew).length;
  const dust = res.cards.reduce((a, r) => a + r.dust, 0);
  const best = res.cards.map(r => CARD_MAP[r.id]).sort((a, b) => RARITY[b.rar].order - RARITY[a.rar].order)[0];
  const box = document.getElementById('revealActions');
  setTimeout(() => {
    box.innerHTML = `
      <div class="pack-summary">
        신규 카드 <b>${newCnt}</b>장 · 최고 등급 <b style="color:${RARITY[best.rar].color}">${RARITY[best.rar].name}</b>
        ${dust ? ` · 가루 <b>+${dust}</b>` : ''}
        <div class="pity-line">${pityText()}</div>
      </div>
      ${canOpenPack() ? `<button class="btn primary" onclick="startPackOpening()">한 팩 더 열기 (${packCount()})</button>` : ''}
      <button class="btn" onclick="closeOverlay()">닫기</button>`;
  }, 650);
}

function pityText() {
  const toE = PACK_RATES.pityE - S.pity.e;
  const toL = PACK_RATES.pityL - S.pity.l;
  return `영웅 이상 확정까지 <b>${toE}</b>팩 · 전설 확정까지 <b>${toL}</b>팩`;
}

function burst(el, color, n) {
  const rect = el.getBoundingClientRect();
  const cx = rect.left + rect.width / 2, cy = rect.top + rect.height / 2;
  for (let k = 0; k < n; k++) {
    const p = document.createElement('div');
    p.className = 'particle';
    const ang = Math.random() * Math.PI * 2, dist = 80 + Math.random() * 160;
    p.style.cssText = `left:${cx}px;top:${cy}px;background:${color};--dx:${Math.cos(ang) * dist}px;--dy:${Math.sin(ang) * dist}px`;
    document.body.appendChild(p);
    setTimeout(() => p.remove(), 1000);
  }
}

function flashScreen() {
  const f = document.createElement('div');
  f.className = 'screen-flash';
  document.body.appendChild(f);
  setTimeout(() => f.remove(), 800);
}

function showRates() {
  const pct = x => (x * 100).toFixed(1) + '%';
  const row = (name, w) => `<tr><td>${name}</td>${['C', 'U', 'R', 'E', 'L'].map(k =>
    `<td style="color:${RARITY[k].color}">${w[k] ? pct(w[k]) : '-'}</td>`).join('')}</tr>`;
  showModal(`
    <h2>확률 공개</h2>
    <table class="rates">
      <tr><th>슬롯</th>${['C', 'U', 'R', 'E', 'L'].map(k => `<th style="color:${RARITY[k].color}">${RARITY[k].name}</th>`).join('')}</tr>
      ${row('1~3번째', PACK_RATES.slot123)}
      ${row('4번째', PACK_RATES.slot4)}
      ${row('5번째', PACK_RATES.slot5)}
      ${row('갓팩(각 슬롯)', PACK_RATES.godSlot)}
    </table>
    <ul class="rate-notes">
      <li>모든 카드는 <b>${pct(PACK_RATES.shiny)}</b> 확률로 <b>반짝이 카드</b>로 나와요.</li>
      <li><b>${pct(PACK_RATES.god)}</b> 확률로 5장 모두 희귀 이상인 <b>갓팩</b>이 나와요.</li>
      <li><b>천장:</b> ${PACK_RATES.pityE}팩 안에 영웅 이상, ${PACK_RATES.pityL}팩 안에 전설이 반드시 나와요.</li>
      <li><b>중복 방지:</b> 덱에 넣을 수 있는 만큼(일반~영웅 2장, 전설 1장) 모으기 전까지는 같은 등급의 다른 카드가 먼저 나와요.</li>
      <li>넘치는 중복 카드는 자동으로 <b>가루</b>가 되고, 가루로 원하는 카드를 만들 수 있어요.</li>
    </ul>
    <div class="pity-line">${pityText()}</div>
    <button class="btn" onclick="closeModal()">닫기</button>`);
}
