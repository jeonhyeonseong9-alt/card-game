// ===== 팩: 확률 · 천장 · 중복 방지 + 개봉 연출(밀어서 뜯기 → 카드 더미 → 결과) =====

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

function buyPack(n = 1) {
  if (S.gold < PACK_PRICE * n) { toast('골드가 부족해요 · 대전과 미션으로 모을 수 있어요'); return; }
  S.gold -= PACK_PRICE * n;
  S.tickets += n;
  save();
  toast(`팩 ${n}개를 구매했어요`);
  rerender();
}

// 중복 방지: 덱에 넣을 수 있는 만큼 모으지 못한 카드를 먼저 뽑는다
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
  // 테스트: 마지막 카드 등급 고정 (다른 칸은 그 등급을 넘지 않게)
  const force = TEST_MODE ? S.testLast : null;
  if (force && RARITY[force]) {
    const ord = RARITY[force].order;
    rars = rars.map(r => (RARITY[r].order > ord ? force : r));
    rars[4] = force;
  }
  S.pity.l = rars.includes('L') ? 0 : S.pity.l + 1;
  S.pity.e = (rars.includes('E') || rars.includes('L')) ? 0 : S.pity.e + 1;

  const cards = rars.map(r => grantCard(pickCard(r).id, Math.random() < PACK_RATES.shiny));
  // 가장 좋은 카드가 마지막에 나오도록 (등급 → 반짝이 순으로 오름차순)
  const score = c => RARITY[CARD_MAP[c.id].rar].order * 2 + (c.shiny ? 1 : 0);
  cards.sort((a, b) => score(a) - score(b));
  S.stats.opened++;
  addProgress('open');
  save();
  return { cards, god, pityHit };
}

function pityText() {
  return `영웅 확정까지 <b>${PACK_RATES.pityE - S.pity.e}</b>팩 · 전설 확정까지 <b>${PACK_RATES.pityL - S.pity.l}</b>팩`;
}

function noPackToast() {
  toast(S.gold >= PACK_PRICE ? '열 수 있는 팩이 없어요 · 골드로 구매할 수 있어요'
    : `다음 무료 팩까지 ${fmtTime(freeRemainMs())}`);
}

// ---------- 팩 그래픽 ----------
function packHTML(extra = '') {
  return `<div class="pk ${extra}">
    <div class="pk-face">
      <div class="pk-crimp t"></div><div class="pk-crimp b"></div>
      <div class="pk-brand">ELEMENTAL</div>
      <div class="pk-set">원소의 각성</div>
      <div class="pk-hero">${svgW('0 0 200 200', charSVG('f10'), 'xMidYMid meet')}</div>
      <div class="pk-orbs">${Object.keys(ELEMENTS).map(k => elIcon(k)).join('')}</div>
      <div class="pk-count">카드 5장</div>
      <div class="pk-foil"></div>
    </div>
  </div>`;
}

// 팩 윗부분을 옆으로 밀어서 뜯는 제스처 (탭하면 자동으로 뜯김)
function attachCut(stack, onCut, onTap) {
  let g = null;
  const fill = stack.querySelector('.cut-fill');
  stack.addEventListener('pointerdown', e => {
    if (e.pointerType === 'mouse' && e.button !== 0) return;
    if (stack.classList.contains('torn')) return;
    g = { id: e.pointerId, x0: e.clientX, r: stack.getBoundingClientRect(), t0: Date.now(), max: 0 };
    try { stack.setPointerCapture(e.pointerId); } catch (err) { /* 무시 */ }
    stack.classList.add('cutting');
  });
  stack.addEventListener('pointermove', e => {
    if (!g || e.pointerId !== g.id) return;
    const dx = e.clientX - g.x0;
    g.max = Math.max(g.max, Math.abs(dx));
    if (!canOpenPack()) return;
    const a = ((g.x0 - g.r.left) / g.r.width) * 100;
    const b = Math.max(0, Math.min(100, ((e.clientX - g.r.left) / g.r.width) * 100));
    fill.style.transition = 'none';
    fill.style.left = Math.min(a, b) + '%';
    fill.style.width = Math.abs(b - a) + '%';
    if (Math.abs(dx) > g.r.width * 0.55) {
      g = null;
      fill.style.left = '0';
      fill.style.width = '100%';
      onCut();
    }
  });
  const end = e => {
    if (!g || e.pointerId !== g.id) return;
    const gg = g;
    g = null;
    stack.classList.remove('cutting');
    if (e.type === 'pointerup' && gg.max < 10 && Date.now() - gg.t0 < 600) { onTap(); return; }
    fill.style.transition = 'width .25s';
    fill.style.width = '0';
  };
  stack.addEventListener('pointerup', end);
  stack.addEventListener('pointercancel', end);
}

let PACK_RES = null, REVEAL_I = 0, CUTTING = false;

function doCut() {
  if (CUTTING) return;
  if (!canOpenPack()) { noPackToast(); return; }
  const st = document.getElementById('pkStack');
  CUTTING = true;
  consumePack();
  PACK_RES = openPack();
  renderHeader();
  vibrate(18);
  if (st) { st.classList.remove('cutting'); st.classList.add('torn'); }
  setTimeout(() => { CUTTING = false; showStack(); }, st ? 640 : 0);
}

function autoCutHome() {
  if (CUTTING) return;
  if (!canOpenPack()) { noPackToast(); return; }
  const fill = document.getElementById('cutFill');
  const st = document.getElementById('pkStack');
  if (!fill || !st) { doCut(); return; }
  st.classList.add('cutting');
  fill.style.transition = 'width .32s ease-in';
  fill.style.left = '0';
  requestAnimationFrame(() => { fill.style.width = '100%'; });
  setTimeout(doCut, 360);
}

// ---------- 카드 더미 공개 ----------
function stackItemHTML(r, i) {
  const c = CARD_MAP[r.id];
  // 엎어 두는 건 '마지막 카드가 영웅·전설일 때'뿐. 나머지(희귀 포함)는 모두 앞면.
  // 엎은 카드는 중립색으로만 빛나고, 탭해서 차징이 시작될 때 등급 색이 드러난다.
  const last = i === PACK_RES.cards.length - 1;
  const down = last && (c.rar === 'E' || c.rar === 'L');
  const badge = r.isNew ? 'NEW' : r.newShiny ? '반짝 NEW' : '';
  const cls = down ? 'down glow-N' : 'flipped';
  return `<div class="stk ${cls}" id="stk${i}" style="--d:${i * 70}ms">
    <div class="stk-in">
      <div class="stk-back">${cardBackHTML('xl')}</div>
      <div class="stk-front">${cardHTML(r.id, { size: 'xl', shiny: r.shiny, badge })}
        ${r.dust ? `<div class="dust-tag">중복 · ${ICON.dust}+${r.dust}</div>` : ''}</div>
    </div>
  </div>`;
}

function showStack() {
  const res = PACK_RES;
  REVEAL_I = 0;
  const ov = $('#overlay');
  ov.className = 'overlay stage';
  ov.innerHTML = `
    <div class="stg-top">
      <div class="stg-dots">${res.cards.map(() => '<i></i>').join('')}</div>
      <button class="txt-btn" onclick="showSummary()">모두 보기</button>
    </div>
    ${res.god ? '<div class="stg-banner god">갓팩! 전부 희귀 이상</div>'
      : res.pityHit ? `<div class="stg-banner">천장 발동 · ${RARITY[res.pityHit].name} 확정</div>` : ''}
    <div class="stack" id="stack"><div class="rays"></div>${res.cards.map(stackItemHTML).join('')}</div>
    <div class="stg-tip" id="stgTip"></div>`;
  restack();
  attachStackGesture($('#stack'));
}

function topStk() { return document.getElementById('stk' + REVEAL_I); }

function restack() {
  PACK_RES.cards.forEach((_, i) => {
    const el = document.getElementById('stk' + i);
    if (!el) return;
    const rel = i - REVEAL_I;
    el.classList.toggle('top', rel === 0);
    if (rel < 0) return;
    el.style.setProperty('--rel', rel);
    el.style.zIndex = String(50 - rel);
  });
  document.querySelectorAll('.stg-dots i').forEach((d, i) => {
    d.className = i < REVEAL_I ? 'done' : i === REVEAL_I ? 'on' : '';
  });
  const tip = $('#stgTip'), top = topStk();
  // 뒤의 회전 광선 색 = 맨 위 카드 등급. 엎어진 마지막 카드는 중립색(등급 비밀)
  const stackEl = $('#stack');
  if (stackEl && top) {
    const r = PACK_RES.cards[REVEAL_I], rar = CARD_MAP[r.id].rar;
    const hidden = !top.classList.contains('flipped');
    stackEl.style.setProperty('--ray', hidden ? '#AFC2E8' : RARITY[rar].color);
    stackEl.dataset.rar = hidden ? 'N' : rar;
  }
  if (tip) {
    tip.innerHTML = !top ? '' : !top.classList.contains('flipped') ? '<b>마지막 카드!</b> 탭해서 뒤집어 보세요'
      : IS_TOUCH ? '탭하거나 옆으로 넘기기 · <b>길게 누른 채 움직이면 3D</b>'
        : '클릭하거나 옆으로 넘기기 · <b>우클릭 드래그로 3D</b>';
  }
}

function attachStackGesture(stage) {
  let g = null;
  stage.addEventListener('pointerdown', e => {
    if (e.pointerType === 'mouse' && e.button !== 0) return;
    if (REVEAL_I >= PACK_RES.cards.length) return;
    g = { id: e.pointerId, x0: e.clientX, moved: false };
  });
  stage.addEventListener('pointermove', e => {
    if (!g || e.pointerId !== g.id) return;
    if (Tilt.active()) { g = null; return; }
    const dx = e.clientX - g.x0;
    if (!g.moved && Math.abs(dx) > 10) g.moved = true;
    const el = topStk();
    if (g.moved && el && el.classList.contains('flipped')) {
      el.style.transition = 'none';
      el.style.transform = `translateX(${dx}px) rotate(${dx / 16}deg)`;
    }
  });
  const end = e => {
    if (!g || e.pointerId !== g.id) return;
    const gg = g;
    g = null;
    if (Tilt.active() || Date.now() - Tilt.lastEnd() < 80) return;
    const el = topStk();
    if (!el) return;
    const dx = e.clientX - gg.x0;
    if (e.type === 'pointercancel') { el.style.transition = ''; el.style.transform = ''; return; }
    if (!gg.moved) { stackAdvance(-1); return; }
    if (Math.abs(dx) > 70 && el.classList.contains('flipped')) stackAdvance(Math.sign(dx));
    else { el.style.transition = ''; el.style.transform = ''; }
  };
  stage.addEventListener('pointerup', end);
  stage.addEventListener('pointercancel', end);
}

function stackAdvance(dir) {
  const total = PACK_RES.cards.length;
  if (REVEAL_I >= total) return;
  const el = topStk();
  if (!el.classList.contains('flipped')) {
    // 엎어진 카드는 마지막 영웅·전설뿐 → 등급별 피날레
    if (el.classList.contains('charging')) return;
    finaleReveal(el, REVEAL_I);
    return;
  }
  if (el.classList.contains('fin-pop')) return; // 희귀 피날레 중엔 넘기지 않음
  el.style.transition = 'transform .42s cubic-bezier(.45,.05,.55,.95), opacity .42s';
  el.style.transform = `translateX(${dir * 135}%) translateY(-6%) rotate(${dir * 24}deg)`;
  el.style.opacity = '0';
  el.style.pointerEvents = 'none';
  REVEAL_I++;
  restack();
  if (REVEAL_I >= total) { setTimeout(showSummary, 380); return; }
  // 새로 맨 위에 온 앞면 카드의 작은 연출
  const nt = topStk(), r = PACK_RES.cards[REVEAL_I], rar = CARD_MAP[r.id].rar;
  if (!nt.classList.contains('flipped')) return;
  if (REVEAL_I === total - 1 && rar === 'R') setTimeout(() => { if (topStk() === nt) finaleRare(nt, r); }, 260);
  else if (rar === 'E' || rar === 'L') setTimeout(() => { if (topStk() === nt) burst(nt, rar === 'L' ? '#FFC93D' : '#A774FF', 14); }, 300);
  else if (r.shiny) setTimeout(() => { if (topStk() === nt) { burst(nt, '#5FE3F0', 16); popLabel('반짝이!', 'S'); } }, 300);
}

// ---------- 마지막 카드 피날레 (등급마다 무게가 다르게) ----------
// 희귀: 앞면 그대로 짧게 반짝 · 영웅: 어두워짐 → 떨림·빛 → 폭발 · 전설: 더 길고 무겁게, 정적의 순간 뒤 대폭발
function finaleColor(rar) { return rar === 'L' ? '#FFB300' : rar === 'C' ? '#8E9BB5' : RARITY[rar].color; }
const FINALE_MS = { E: 1600, L: 2900 };

function finaleRare(el, r) {
  const col = RARITY.R.color;
  const card = el.querySelector('.stk-front .card');
  el.classList.add('fin-pop');
  el.style.setProperty('--fc', col);
  vibrate(14);
  setTimeout(() => {
    if (!el.isConnected) return;
    burst(card, col, 16);
    burst(card, '#FFFFFF', 8);
    shockAt(card, col, [0], 'sm');
    if (r.shiny) { burst(card, '#5FE3F0', 14); popLabel('반짝이!', 'S'); }
  }, 280);
  setTimeout(() => el.classList.remove('fin-pop'), 720);
}

function shockAt(target, col, delays, size = '') {
  const ov = $('#overlay');
  const rect = target.getBoundingClientRect(), o = ov.getBoundingClientRect();
  const cx = rect.left + rect.width / 2 - o.left, cy = rect.top + rect.height / 2 - o.top;
  const nodes = delays.map(d => {
    const s = document.createElement('div');
    s.className = 'shock ' + size;
    s.style.cssText = `left:${cx}px;top:${cy}px;--fc:${col};animation-delay:${d}ms`;
    ov.appendChild(s);
    return s;
  });
  setTimeout(() => nodes.forEach(n => n.remove()), 1600 + Math.max(...delays));
  return { cx, cy };
}

function finaleReveal(el, i) {
  const r = PACK_RES.cards[i], rar = CARD_MAP[r.id].rar;
  const tier = rar === 'L' ? 'L' : 'E';
  const dur = FINALE_MS[tier];
  const col = finaleColor(rar);
  const ov = $('#overlay'), stack = $('#stack');
  el.classList.add('charging', 'finale', 'fin-' + tier);
  el.style.setProperty('--fc', col);
  el.style.setProperty('--fdur', dur + 'ms');
  el.insertAdjacentHTML('afterbegin', '<div class="charge-rings"><i></i><i></i><i></i></div>');
  if (tier === 'L') {
    el.querySelector('.stk-back').insertAdjacentHTML('beforeend', `<svg class="fin-cracks" viewBox="0 0 100 140" preserveAspectRatio="none"><path pathLength="100" d="M50 70L38 52L42 34L30 14M50 70L66 56L62 38L76 20M50 70L34 82L22 80L8 96M50 70L64 88L80 90L92 112M50 70L48 96L56 116L50 138M42 34L54 26M66 56L82 60M34 82L30 100M64 88L60 104"/></svg>`);
    stack.insertAdjacentHTML('afterbegin', `<div class="fin-beams">${[0, 1, 2, 3, 4, 5].map(k => `<i style="--k:${k}"></i>`).join('')}</div>`);
    stack.classList.add('rumble');
  }
  stack.style.setProperty('--ray', col);
  stack.dataset.rar = rar;
  const dim = document.createElement('div');
  dim.className = 'finale-dim' + (tier === 'L' ? ' heavy' : '');
  dim.style.setProperty('--fdur', dur + 'ms');
  ov.insertBefore(dim, stack);
  stack.classList.add('finale-on');
  const tip = $('#stgTip');
  if (tip) tip.innerHTML = `<span class="finale-tip dt${tier === 'L' ? ' L' : ''}">${tier === 'L' ? '엄청난 기운이 느껴진다…!' : '마지막 카드!'}</span>`;
  vibrate(tier === 'L'
    ? [20, 260, 24, 220, 30, 180, 36, 140, 44, 100, 56, 70, 70, 50, 90]
    : [12, 160, 16, 120, 22, 80, 30, 50, 40, 30, 60]);

  setTimeout(() => {
    el.querySelectorAll('.charge-rings, .fin-cracks').forEach(n => n.remove());
    stack.querySelectorAll('.fin-beams').forEach(n => n.remove());
    stack.classList.remove('finale-on', 'rumble');
    if (tier === 'L') setTimeout(() => dim.classList.add('out-slow'), 900);
    else dim.classList.add('out');
    setTimeout(() => dim.remove(), tier === 'L' ? 2400 : 700);
    if (!el.isConnected || REVEAL_I !== i) return;
    el.classList.remove('charging', 'finale', 'fin-' + tier);
    // 섬광에 가려진 순간 바로 앞면으로 (회전 없이 '펑' 하고 드러나게)
    const inner = el.querySelector('.stk-in');
    inner.style.transition = 'none';
    revealStk(el, i, true);
    void inner.offsetWidth;
    inner.style.transition = '';
    finaleBlast(el, col, tier, r);
  }, dur);
}

function finaleBlast(el, col, tier, r) {
  const ov = $('#overlay'), stack = $('#stack');
  const big = tier === 'L';
  const { cx, cy } = shockAt(el, col, big ? [0, 110, 240, 400] : [0, 140, 300], big ? 'big' : '');
  const flash = document.createElement('div');
  flash.className = 'finale-flash' + (big ? ' big' : '');
  flash.style.setProperty('--fc', col);
  flash.style.setProperty('--cx', cx + 'px');
  flash.style.setProperty('--cy', cy + 'px');
  ov.appendChild(flash);
  const fx = [flash];
  burst(el, col, big ? 70 : 40);
  burst(el, '#FFFFFF', big ? 32 : 24);
  if (big) {
    flashScreen();
    burst(el, '#FF8A3D', 26);
    setTimeout(() => { if (el.isConnected) burst(el, '#FFE07A', 40); }, 320);
    // 남는 여운: 금빛 후광 + 쏟아지는 금가루
    const glow = document.createElement('div');
    glow.className = 'afterglow';
    glow.style.cssText = `left:${cx}px;top:${cy}px`;
    stack.insertBefore(glow, stack.firstChild.nextSibling);
    fx.push(glow);
    const H = ov.clientHeight;
    for (let k = 0; k < 40; k++) {
      const c = document.createElement('i');
      c.className = 'confetti';
      c.style.cssText = `left:${(Math.random() * 100).toFixed(1)}%;--t:${(1.6 + Math.random() * 1.4).toFixed(2)}s;--dl:${(Math.random() * 0.6).toFixed(2)}s;--dx:${Math.round(Math.random() * 80 - 40)}px;--fy:${H + 30}px;--rot:${Math.round(Math.random() * 720 - 360)}deg`;
      ov.appendChild(c);
      fx.push(c);
    }
  }
  el.classList.add('blast', big ? 'blast-L' : 'blast-E');
  if (stack) stack.classList.add(big ? 'shake-L' : 'shake');
  vibrate(big ? [90, 40, 140, 60, 200] : 45);
  setTimeout(() => { el.classList.remove('blast', 'blast-L', 'blast-E'); if (stack) stack.classList.remove('shake', 'shake-L'); }, big ? 1050 : 700);
  setTimeout(() => fx.forEach(n => n.remove()), big ? 3600 : 1300);
}

function revealStk(el, i, fromFinale = false) {
  el.classList.add('flipped');
  el.classList.remove('down');
  const r = PACK_RES.cards[i], c = CARD_MAP[r.id];
  restack();
  setTimeout(() => {
    if (c.rar === 'L') { if (!fromFinale) { flashScreen(); burst(el, '#FFC93D', 38); } vibrate([20, 40, 70]); popLabel('전설!', fromFinale ? 'L big' : 'L', fromFinale ? 2400 : 1500); }
    else if (c.rar === 'E') { if (!fromFinale) burst(el, '#A774FF', 24); vibrate(28); popLabel('영웅!', 'E'); }
    else if (c.rar === 'R') { burst(el, '#5E9BFF', 14); }
    if (r.shiny) { burst(el, '#5FE3F0', 18); if (c.rar !== 'L' && c.rar !== 'E') popLabel('반짝이!', 'S'); }
  }, 300);
}

function showSummary() {
  const res = PACK_RES;
  if (!res) return;
  REVEAL_I = res.cards.length;
  const newCnt = res.cards.filter(r => r.isNew).length;
  const dust = res.cards.reduce((a, r) => a + r.dust, 0);
  const best = res.cards.map(r => CARD_MAP[r.id]).sort((a, b) => RARITY[b.rar].order - RARITY[a.rar].order)[0];
  const ov = $('#overlay');
  ov.className = 'overlay stage';
  ov.innerHTML = `
    <div class="sum">
      <div class="sum-head">
        <div class="ribbon gold big"><h2 class="dt">획득한 카드</h2></div>
        <p>신규 <b>${newCnt}</b>장 · 최고 등급 <b style="color:${RARITY[best.rar].color}">${RARITY[best.rar].name}</b>${dust ? ` · 가루 <b>+${dust}</b>` : ''}</p>
      </div>
      <div class="sum-grid">
        ${res.cards.map((r, i) => `
          <div class="sum-item" style="--d:${i * 60}ms" onclick="inspectCard('${r.id}', {shiny:${r.shiny}, readOnly:true})">
            ${cardHTML(r.id, { size: 'md', shiny: r.shiny, badge: r.isNew ? 'NEW' : '' })}
            ${r.dust ? `<span class="dust-tag sm">${ICON.dust}+${r.dust}</span>` : ''}
          </div>`).join('')}
      </div>
      <div class="sum-tip">${ICON.rotate}${IS_TOUCH ? '카드를 길게 누른 채 움직이면 3D로 볼 수 있어요' : '카드를 우클릭한 채 움직이면 3D로 볼 수 있어요'}</div>
      <div class="sum-pity">${pityText()}</div>
      <div class="sum-actions">
        <button class="btn" onclick="closeOverlay()"><span class="dt">확인</span></button>
        ${canOpenPack() ? `<button class="btn cta" onclick="openAnother()"><span class="dt">한 팩 더</span><span class="cnt dt">${packCount()}</span></button>` : ''}
      </div>
    </div>`;
}

function openAnother() {
  closeOverlay();
  setTimeout(autoCutHome, 520);
}

function closeOverlay() {
  const ov = $('#overlay');
  ov.className = 'overlay hidden';
  ov.innerHTML = '';
  rerender();
}

function showRates() {
  const pct = x => (x * 100).toFixed(1) + '%';
  const keys = ['C', 'U', 'R', 'E', 'L'];
  const row = (name, w) => `<tr><th>${name}</th>${keys.map(k => `<td>${w[k] ? pct(w[k]) : '–'}</td>`).join('')}</tr>`;
  openSheet(`
    <h2 class="sh-title dt">확률 정보</h2>
    <table class="rates">
      <tr><th></th>${keys.map(k => `<th><i class="rdot" style="--rc:${RARITY[k].color}"></i>${RARITY[k].name}</th>`).join('')}</tr>
      ${row('1~3번째', PACK_RATES.slot123)}
      ${row('4번째', PACK_RATES.slot4)}
      ${row('5번째', PACK_RATES.slot5)}
      ${row('갓팩', PACK_RATES.godSlot)}
    </table>
    <ul class="rate-notes">
      <li>모든 카드는 <b>${pct(PACK_RATES.shiny)}</b> 확률로 <b>반짝이</b>로 나와요</li>
      <li><b>${pct(PACK_RATES.god)}</b> 확률로 5장 모두 희귀 이상인 <b>갓팩</b>이 나와요</li>
      <li><b>천장</b> ${PACK_RATES.pityE}팩 안에 영웅 이상, ${PACK_RATES.pityL}팩 안에 전설 확정</li>
      <li><b>중복 방지</b> 덱 최대 수량(일반~영웅 2장, 전설 1장)을 채우기 전엔 다른 카드가 먼저 나와요</li>
      <li>넘치는 중복은 자동으로 <b>가루</b>가 되고, 가루로 원하는 카드를 만들 수 있어요</li>
    </ul>
    <div class="sh-pity">${pityText()}</div>
    <button class="btn wide" onclick="closeSheet()">닫기</button>`);
}
