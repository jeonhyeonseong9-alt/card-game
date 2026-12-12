// ===== 3D 카드 틸트 =====
// PC: 카드를 우클릭한 채로 마우스를 움직이면 카드가 상하좌우로 기울며 3D로 보임
// 모바일: 카드를 길게 누른 뒤(0.33초) 움직이면 같은 효과
// 카드 상세 보기: 왼쪽 클릭/손가락으로 바로 드래그
// 놓으면 탄성 있게 제자리로 돌아오고, 빛 반사(glare)·홀로(foil)·그림자가 기울기를 따라 움직인다.

const Tilt = (() => {
  const MAX = 32;          // 최대 기울기(도)
  const LONG_PRESS = 330;  // 모바일 길게 누르기 시간(ms)
  let cur = null, lp = null, raf = 0, lastEnd = 0, suppressClick = false;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

  function paint() {
    raf = 0;
    if (!cur) return;
    const { el, rx, ry, tx, ty, s } = cur;
    el.style.transform = `perspective(700px) translate3d(${tx.toFixed(1)}px, ${ty.toFixed(1)}px, 0) rotateX(${rx.toFixed(2)}deg) rotateY(${ry.toFixed(2)}deg) scale(${s})`;
    el.style.setProperty('--gx', (50 + (ry / MAX) * 50).toFixed(1) + '%');
    el.style.setProperty('--gy', (50 - (rx / MAX) * 50).toFixed(1) + '%');
    el.style.setProperty('--ga', Math.min(1, 0.45 + Math.hypot(rx, ry) / MAX).toFixed(2));
    el.style.setProperty('--sx', (-ry * 0.7).toFixed(1) + 'px');
    el.style.setProperty('--sy', (rx * 0.7 + 18).toFixed(1) + 'px');
    // 전설 카드 레이어 입체감(패럴랙스)용: -1 ~ 1
    el.style.setProperty('--px', (ry / MAX).toFixed(3));
    el.style.setProperty('--py', (-rx / MAX).toFixed(3));
  }
  const schedule = () => { if (!raf) raf = requestAnimationFrame(paint); };

  function start(el, x, y, pointerId, mode) {
    stop(true);
    const r = el.getBoundingClientRect();
    const insp = el.closest('.insp-card');
    if (insp) insp.classList.add('touched');
    cur = {
      el, x0: x, y0: y, w: r.width, pointerId, mode,
      rx: 0, ry: 0, tx: 0, ty: 0, s: insp ? 1.03 : 1.14, insp: !!insp,
    };
    el.classList.add('tilting');
    el.style.transition = 'transform .16s ease-out';
    setTimeout(() => { if (cur && cur.el === el) el.style.transition = 'none'; }, 160);
    if (pointerId != null) { try { el.setPointerCapture(pointerId); } catch (e) { /* 무시 */ } }
    schedule();
  }

  function move(x, y) {
    if (!cur) return;
    if (!cur.el.isConnected) { cur = null; return; }
    const dx = x - cur.x0, dy = y - cur.y0;
    const ref = clamp(cur.w, 150, 260);    // 작은 카드도 너무 예민하지 않게
    cur.ry = clamp((dx / ref) * 70, -MAX, MAX);
    cur.rx = clamp((-dy / ref) * 70, -MAX, MAX);
    const tm = cur.insp ? 0.05 : 0.14;      // 마우스를 따라 살짝 이동
    cur.tx = clamp(dx * tm, -26, 26);
    cur.ty = clamp(dy * tm, -26, 26);
    schedule();
  }

  function stop(immediate) {
    if (!cur) return;
    const el = cur.el;
    cur = null;
    lastEnd = Date.now();
    if (raf) { cancelAnimationFrame(raf); raf = 0; }
    el.classList.remove('tilting');
    el.style.transition = immediate ? 'none' : 'transform .75s cubic-bezier(.17,1.45,.4,1)';
    el.style.transform = '';
    el.style.removeProperty('--ga');
    el.style.setProperty('--px', '0');
    el.style.setProperty('--py', '0');
    setTimeout(() => { if (!el.classList.contains('tilting')) el.style.transition = ''; }, 800);
  }

  function clearLp() { if (lp) { clearTimeout(lp.timer); lp = null; } }

  // 포인터 아래의 '보이는' 카드를 찾는다. 개봉 더미에서는 앞면이 보일 때만 틸트한다.
  function cardAt(t) {
    if (!t || !t.closest) return null;
    const stk = t.closest('.stk');
    if (stk) return stk.classList.contains('flipped') ? stk.querySelector('.stk-front .card') : null;
    return t.closest('.card');
  }

  // 카드 위에서는 브라우저 우클릭 메뉴 / 길게 누르기 메뉴를 막는다
  document.addEventListener('contextmenu', e => {
    if (e.target.closest && e.target.closest('.card, .card-back, .stk, .pk-stack')) e.preventDefault();
  });

  document.addEventListener('pointerdown', e => {
    suppressClick = false;
    const el = cardAt(e.target);
    if (!el) return;
    const inInsp = !!el.closest('.insp-card');
    if (e.pointerType === 'mouse') {
      if (e.button === 2 || (e.button === 0 && inInsp)) {
        e.preventDefault();
        start(el, e.clientX, e.clientY, e.pointerId, 'mouse');
      }
      return;
    }
    if (inInsp) { start(el, e.clientX, e.clientY, e.pointerId, 'touch'); return; }
    clearLp();
    const p = { el, x0: e.clientX, y0: e.clientY, id: e.pointerId };
    p.timer = setTimeout(() => {
      if (lp !== p) return;
      lp = null;
      if (!p.el.isConnected) return;
      start(p.el, p.x0, p.y0, p.id, 'touch');
      suppressClick = true;
      vibrate(12);
    }, LONG_PRESS);
    lp = p;
  }, true);

  document.addEventListener('pointermove', e => {
    if (lp && e.pointerId === lp.id && Math.hypot(e.clientX - lp.x0, e.clientY - lp.y0) > 10) clearLp();
    if (cur && e.pointerId === cur.pointerId) move(e.clientX, e.clientY);
  }, true);

  const up = e => {
    if (lp && e.pointerId === lp.id) clearLp();
    if (cur && e.pointerId === cur.pointerId) stop(false);
  };
  document.addEventListener('pointerup', up, true);
  document.addEventListener('pointercancel', up, true);
  window.addEventListener('blur', () => { clearLp(); stop(false); });

  // 모바일에서 틸트 중에는 화면이 스크롤되지 않게
  document.addEventListener('touchmove', e => { if (cur && cur.mode === 'touch') e.preventDefault(); }, { passive: false });
  // 길게 눌러 틸트한 뒤 손을 떼면서 생기는 클릭은 무시
  document.addEventListener('click', e => {
    if (suppressClick) { suppressClick = false; e.preventDefault(); e.stopPropagation(); }
  }, true);

  return { active: () => !!cur, lastEnd: () => lastEnd };
})();
