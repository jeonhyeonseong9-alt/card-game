// ===== 공통 UI: 아이콘 · 카드 렌더 · 토스트 · 시트 · 모달 · 카드 상세 보기 =====

const $ = s => document.querySelector(s);
const IS_TOUCH = !!(window.matchMedia && matchMedia('(pointer: coarse)').matches);

const line = p => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${p}</svg>`;

const ICON = {
  pack: line('<path d="M6 3.5l1.5 1.2L9 3.5l1.5 1.2L12 3.5l1.5 1.2L15 3.5l1.5 1.2L18 3.5v17H6z"/><path d="M9 11.5h6M9 15h4"/>'),
  book: line('<path d="M3 5.5C5.5 4 8.5 4 12 6c3.5-2 6.5-2 9-.5V19c-2.5-1.5-5.5-1.5-9 .5-3.5-2-6.5-2-9-.5z"/><path d="M12 6v13.5"/>'),
  cards: line('<rect x="3.5" y="6.5" width="11" height="15" rx="2"/><path d="M8.2 4l.2-.4a2 2 0 0 1 2.6-.9l8.5 3.8a2 2 0 0 1 1 2.6l-4.6 10.3"/>'),
  swords: line('<path d="M14.5 17.5L3 6V3h3l11.5 11.5"/><path d="M13 19l6-6M16 16l4 4M19 21l2-2"/><path d="M14.5 6.5L18 3h3v3l-3.5 3.5"/><path d="M5 14l4 4M7 17l-3 3M3 19l2 2"/>'),
  check: line('<rect x="4" y="3" width="16" height="18" rx="3"/><path d="M8.5 10l2 2 4-4.5M8.5 16h7"/>'),
  close: line('<path d="M6 6l12 12M18 6L6 18"/>'),
  info: line('<circle cx="12" cy="12" r="9"/><path d="M12 11v5.5"/><path d="M12 7.6v.2"/>'),
  flag: line('<path d="M5 21V4"/><path d="M5 4h12l-2.5 4L17 12H5"/>'),
  hourglass: line('<path d="M6 3h12M6 21h12"/><path d="M7 3c0 4.5 5 5 5 9s-5 4.5-5 9M17 3c0 4.5-5 5-5 9s5 4.5 5 9"/>'),
  rotate: line('<path d="M20 12a8 8 0 1 1-2.4-5.7"/><path d="M20 4v5h-5"/>'),
  user: line('<circle cx="12" cy="8" r="4"/><path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6"/>'),
  chev: line('<path d="M9 6l6 6-6 6"/>'),
  bolt: line('<path d="M13 2L4.5 13.5H11L10 22l8.5-11.5H12z"/>'),
  plus: line('<path d="M12 5v14M5 12h14"/>'),
  shop: line('<path d="M4.5 8.5h15l-1.3 12H5.8z"/><path d="M9 8.5V7a3 3 0 0 1 6 0v1.5"/>'),
  gift: line('<rect x="3.5" y="8" width="17" height="4" rx="1"/><path d="M5 12v8.5h14V12M12 8v12.5"/><path d="M12 8c-1.5-3-5-3.5-5-1.2C7 8 9.5 8 12 8zM12 8c1.5-3 5-3.5 5-1.2C17 8 14.5 8 12 8z"/>'),
  coin: '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="10" fill="#FFC93D"/><circle cx="12" cy="12" r="7" fill="#FFD964" stroke="#E3A200" stroke-width="1.5"/><path d="M12 8.3l1.1 2.3 2.5.3-1.8 1.7.5 2.5L12 13.9l-2.3 1.2.5-2.5-1.8-1.7 2.5-.3z" fill="#E3A200"/></svg>',
  dust: '<svg viewBox="0 0 24 24"><path d="M12 2.5l6.5 7L12 21.5 5.5 9.5z" fill="#B48CFF"/><path d="M5.5 9.5h13L12 21.5z" fill="#8F5CF5"/><path d="M12 2.5l-2.6 7h5.2z" fill="#DCC8FF"/></svg>',
  ticket: '<svg viewBox="0 0 24 24"><path d="M6 2.8l1.5 1L9 2.8l1.5 1L12 2.8l1.5 1L15 2.8l1.5 1L18 2.8v18.4H6z" fill="#6E56FF"/><path d="M6 6.3h12" stroke="#fff" stroke-opacity=".55" stroke-dasharray="1.6 1.4"/><circle cx="12" cy="13.2" r="3.4" fill="#FFD964"/></svg>',
};

const EL_GLYPH = {
  fire: '<path d="M12 2.8c.9 3 4.6 4.7 4.6 9.3a4.6 4.6 0 0 1-9.2 0c0-1.9.9-3.3 1.9-4.3.1 1.6.9 2.6 2 3-.9-2.6-.6-5.4.7-8z"/>',
  water: '<path d="M12 2.8s5.6 6 5.6 10.3a5.6 5.6 0 0 1-11.2 0C6.4 8.8 12 2.8 12 2.8z"/>',
  grass: '<path d="M5.2 19.5C4.6 11 9.6 5.3 19.3 4.6c.4 9.7-5.3 14.9-14.1 14.9z"/>',
  thunder: '<path d="M13.6 2.5L5.5 13.2h5.6l-1 8.3 8.4-11h-5.9z"/>',
};

function elIcon(el) {
  return `<span class="el-ic" style="--ec:${ELEMENTS[el].color}"><svg viewBox="0 0 24 24">${EL_GLYPH[el]}</svg></span>`;
}

const EMBLEM = '<svg viewBox="0 0 48 48"><path d="M24 3.5L44.5 24 24 44.5 3.5 24z" fill="none" stroke="#FFD36B" stroke-width="2.2"/><path d="M24 13L35 24 24 35 13 24z" fill="#FFD36B"/><path d="M24 18.5l5.5 5.5-5.5 5.5-5.5-5.5z" fill="#1B2357" opacity=".3"/><circle cx="24" cy="7.5" r="2.8" fill="#FF6B3D"/><circle cx="40.5" cy="24" r="2.8" fill="#3D9BFF"/><circle cx="24" cy="40.5" r="2.8" fill="#34B864"/><circle cx="7.5" cy="24" r="2.8" fill="#F2B300"/></svg>';

function injectElementStyles() {
  const css = Object.entries(ELEMENTS).map(([k, e]) =>
    `.card[data-el="${k}"]{--e1:${e.light};--e2:${e.deep};--pat:url("data:image/svg+xml,${encodeURIComponent(e.pattern)}")}`).join('\n');
  const st = document.createElement('style');
  st.textContent = css;
  document.head.appendChild(st);
}

// size: xs(지역) · sm(손패/덱) · md(도감) · lg(상세) · xl(개봉)
function cardHTML(id, o = {}) {
  const c = CARD_MAP[id], el = ELEMENTS[c.el], r = RARITY[c.rar];
  const cost = o.cost ?? c.cost, pow = o.pow ?? c.pow;
  const locked = !!o.locked;
  const fancy = c.rar === 'E' || c.rar === 'L';
  return `<div class="card ${o.size || 'md'} r-${c.rar}${o.shiny ? ' shiny' : ''}${locked ? ' locked' : ''}" data-el="${c.el}" style="--rc:${r.color}">
    <div class="card-inner">
      <div class="c-art">${artHTML(id)}${locked ? '<span class="c-q">?</span>' : ''}</div>
      <div class="c-cost${cost < c.cost ? ' up' : ''}">${cost}</div>
      <div class="c-pow ${o.powCls || ''}">${pow}</div>
      <div class="c-body">
        <div class="c-name">${locked ? '???' : c.name}</div>
        <div class="c-text">${locked ? '' : abilityText(c)}</div>
        <div class="c-foot"><span class="c-type">${elIcon(c.el)}${el.name}</span><span class="c-no">${String(c.no).padStart(3, '0')}/${CARDS.length}</span><i class="c-gem"></i></div>
      </div>
    </div>
    ${fancy && !locked ? ornHTML(c.rar) : ''}
    <div class="foil"></div><div class="sparkle"></div><div class="glare"></div>
    ${o.badge ? `<div class="badge">${o.badge}</div>` : ''}
  </div>`;
}

function cardBackHTML(cls = '') {
  return `<div class="card-back ${cls}"><div class="cb-in"><div class="cb-emb">${EMBLEM}</div><div class="cb-word">ELEMENTAL</div></div></div>`;
}

// ---------- 알림 / 시트 / 모달 ----------
function toast(msg) {
  const t = $('#toast');
  t.innerHTML = msg;
  t.classList.add('show');
  clearTimeout(toast._t);
  toast._t = setTimeout(() => t.classList.remove('show'), 2200);
}

function showModal(html, dismissible = true) {
  const m = $('#modal');
  m.innerHTML = `<div class="modal-box">${html}</div>`;
  m.className = 'modal';
  m.onclick = e => { if (dismissible && e.target === m) closeModal(); };
}
function closeModal() { const m = $('#modal'); m.className = 'modal hidden'; m.innerHTML = ''; }

function askConfirm(title, text, okLabel, onOk, danger = false) {
  showModal(`<div class="dlg"><h3 class="dt">${title}</h3><p>${text}</p>
    <div class="dlg-btns"><button class="btn" onclick="closeModal()">취소</button>
    <button class="btn ${danger ? 'red' : 'blue'}" id="dlgOk">${okLabel}</button></div></div>`);
  $('#dlgOk').onclick = () => { closeModal(); onOk(); };
}

function openSheet(html) {
  const w = $('#sheet');
  w.innerHTML = `<div class="sheet-bg" onclick="closeSheet()"></div><div class="sheet"><div class="sheet-handle"></div>
    <button class="ic-btn sm sheet-x" onclick="closeSheet()" aria-label="닫기">${ICON.close}</button>${html}</div>`;
  w.className = 'sheet-wrap';
}
function closeSheet() { const w = $('#sheet'); w.className = 'sheet-wrap hidden'; w.innerHTML = ''; }

// ---------- 카드 상세 보기 (드래그로 3D 회전) ----------
function inspectCard(id, o = {}) {
  const c = CARD_MAP[id], r = RARITY[c.rar];
  const n = owned(id), ps = playset(id);
  const ro = !!o.readOnly;
  const locked = !ro && n === 0;
  const shiny = o.shiny !== undefined ? !!o.shiny : hasShiny(id);
  const canCraft = n < ps && S.dust >= r.craft;
  const box = $('#inspect');
  box.innerHTML = `
    <div class="insp-bg" onclick="closeInspect()"></div>
    <button class="ic-btn insp-x" onclick="closeInspect()" aria-label="닫기">${ICON.close}</button>
    <div class="insp-card">${cardHTML(id, { size: 'lg', shiny, locked })}</div>
    <div class="insp-hint">${ICON.rotate}<span>${IS_TOUCH ? '카드를 드래그해서 돌려보세요' : '카드를 드래그해서 돌려보세요 · 다른 화면에선 우클릭 드래그'}</span></div>
    <div class="insp-panel">
      <div class="ip-title"><b>${locked ? '아직 발견하지 못한 카드' : c.name}</b><span class="rar-tag" style="--rc:${r.color}">${r.name}</span></div>
      <div class="ip-meta">${elIcon(c.el)}<span>${ELEMENTS[c.el].name} 속성 · 비용 ${c.cost} · 파워 ${c.pow}</span></div>
      ${ro ? '' : `
      <div class="ip-own">보유 <b>${n}</b> / ${ps}장${hasShiny(id) ? ' · <span class="shiny-txt">반짝이 보유</span>' : ''}</div>
      <div class="ip-actions">
        <button class="btn blue" ${canCraft ? '' : 'disabled'} onclick="craftCard('${id}')">제작 ${ICON.dust}${r.craft}</button>
        <button class="btn" ${n ? '' : 'disabled'} onclick="dustCard('${id}')">분해 +${r.dust}</button>
      </div>
      ${n < ps && S.dust < r.craft ? `<div class="ip-note">제작하려면 가루가 ${r.craft - S.dust} 더 필요해요</div>` : ''}
      ${n >= ps ? '<div class="ip-note">덱에 넣을 수 있는 최대 수량을 모았어요</div>' : ''}`}
    </div>`;
  box.className = 'inspect';
}

function closeInspect() {
  const b = $('#inspect');
  if (!b) return;
  b.className = 'inspect hidden';
  b.innerHTML = '';
}

// ---------- 연출 ----------
function vibrate(p) { try { if (navigator.vibrate) navigator.vibrate(p); } catch (e) { /* 미지원 */ } }

function burst(el, color, n) {
  if (!el) return;
  const rect = el.getBoundingClientRect();
  const cx = rect.left + rect.width / 2, cy = rect.top + rect.height / 2;
  for (let k = 0; k < n; k++) {
    const p = document.createElement('div');
    p.className = 'particle';
    const ang = Math.random() * Math.PI * 2, dist = 90 + Math.random() * 170;
    const size = 5 + Math.random() * 7;
    p.style.cssText = `left:${cx}px;top:${cy}px;width:${size}px;height:${size}px;background:${color};--dx:${Math.cos(ang) * dist}px;--dy:${Math.sin(ang) * dist}px`;
    document.body.appendChild(p);
    setTimeout(() => p.remove(), 1100);
  }
}

function flashScreen() {
  const f = document.createElement('div');
  f.className = 'screen-flash';
  $('#phone').appendChild(f);
  setTimeout(() => f.remove(), 900);
}

function popLabel(text, kind, ms = 1500) {
  const host = $('#overlay');
  if (!host) return;
  const d = document.createElement('div');
  d.className = 'pop-label ' + kind;
  d.innerHTML = `<span>${text}</span>`;
  host.appendChild(d);
  setTimeout(() => d.remove(), ms);
}

function fmtNum(n) { return Number(n).toLocaleString('ko-KR'); }

// 작은 팩 그림 (상점·보상 타일용)
function miniPackHTML(n = 1) {
  const k = Math.min(3, n);
  return `<span class="mini-pk">${Array.from({ length: k }, (_, i) => `<i style="--i:${i - (k - 1) / 2}"></i>`).join('')}</span>`;
}

function fmtTime(ms) {
  const s = Math.max(0, Math.ceil(ms / 1000));
  const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), x = s % 60;
  return h ? `${h}:${String(m).padStart(2, '0')}:${String(x).padStart(2, '0')}` : `${m}:${String(x).padStart(2, '0')}`;
}
