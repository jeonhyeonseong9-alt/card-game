// ===== 카드 일러스트: 직접 그린 SVG 원본 캐릭터 48종 + 속성별 배경 =====
// 구조: 배경(먼 풍경) · 중경(언덕/산호/숲) · 캐릭터 · 전경(파티클)
// 전설 카드는 이 레이어를 카드 전체에 펼치고, 기울이면 레이어마다 다르게 움직여 깊이감이 생긴다.

// ---------- 색 도구 ----------
function hexRgb(h) { h = h.replace('#', ''); return [0, 2, 4].map(i => parseInt(h.substr(i, 2), 16)); }
function mixC(a, b, t) {
  const A = hexRgb(a), B = hexRgb(b);
  return '#' + A.map((v, i) => Math.round(v + (B[i] - v) * t).toString(16).padStart(2, '0')).join('');
}
const dk = (c, t = 0.45) => mixC(c, '#1A1030', t);
const lt = (c, t = 0.5) => mixC(c, '#FFFFFF', t);

// ---------- 도형 도구 (캐릭터 좌표계 200×200, 땅 y≈186) ----------
let INK = '#2B2140';
const E = (cx, cy, rx, ry = rx) => `M${cx - rx} ${cy}a${rx} ${ry} 0 1 0 ${2 * rx} 0a${rx} ${ry} 0 1 0 ${-2 * rx} 0Z`;
// 입체 도형: 바탕색 + 아래 그늘 + 위 하이라이트 + 외곽선
const V = (d, fill, w = 2.6) => `<path d="${d}" fill="${fill}"/><path d="${d}" fill="url(#aSh)"/><path d="${d}" fill="url(#aHl)"/><path d="${d}" fill="none" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>`;
const Fl = (d, fill, op = 1) => `<path d="${d}" fill="${fill}"${op < 1 ? ` opacity="${op}"` : ''}/>`;
const Ln = (d, w = 2.4, c = INK, op = 1) => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"${op < 1 ? ` opacity="${op}"` : ''}/>`;
const Pl = (d, fill, w = 2.4) => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round"/>`;
const G = (t, s) => `<g transform="${t}">${s}</g>`;
const both = s => s + `<g transform="matrix(-1 0 0 1 200 0)">${s}</g>`;
// 굵은 선으로 그리는 관(꼬리·몸통): 외곽선 → 색 → 밝은 등줄기
const tube = (d, w, fill) => Ln(d, w + 5, INK) + Ln(d, w, fill) + Ln(d, w * 0.35, lt(fill, 0.35), 0.55);

function eye(x, y, r, iris, o = {}) {
  if (o.closed) return Ln(`M${x - r * 0.8} ${y + 1}q${r * 0.8} ${r * 0.75} ${r * 1.6} 0`, 2.8);
  const rx = r * 0.78, ry = r;
  return `<path d="${E(x, y, rx, ry)}" fill="${INK}"/>`
    + `<path d="${E(x, y + r * 0.22, rx * 0.78, ry * 0.7)}" fill="${iris}"/>`
    + `<path d="${E(x, y + r * 0.36, rx * 0.4, ry * 0.38)}" fill="${dk(iris, 0.6)}"/>`
    + `<path d="${E(x - rx * 0.3, y - ry * 0.36, rx * 0.36, ry * 0.3)}" fill="#fff"/>`
    + `<path d="${E(x + rx * 0.34, y + ry * 0.42, rx * 0.15, ry * 0.12)}" fill="#fff" opacity=".9"/>`;
}
const eyes = (cx, y, gap, r, iris, o) => eye(cx - gap, y, r, iris, o) + eye(cx + gap, y, r, iris, o);
const blush = (cx, y, gap, c = '#FF6F8A') => Fl(E(cx - gap, y, 7, 4), c, 0.4) + Fl(E(cx + gap, y, 7, 4), c, 0.4);
const brows = (cx, y, gap, k = 1) => Ln(`M${cx - gap - 9} ${y - 5 * k}L${cx - gap + 7} ${y + 1}`, 3.4) + Ln(`M${cx + gap + 9} ${y - 5 * k}L${cx + gap - 7} ${y + 1}`, 3.4);
const mouthW = (x, y) => Ln(`M${x - 7} ${y}q3.5 4 7 0q3.5 4 7 0`, 2.2);
const smile = (x, y, w = 7) => Ln(`M${x - w} ${y}q${w} ${w * 0.9} ${2 * w} 0`, 2.4);
const fangs = (x, y) => Pl(`M${x - 8} ${y}l3 6 3-6z`, '#fff', 1.6) + Pl(`M${x + 2} ${y}l3 6 3-6z`, '#fff', 1.6);
const shadow = (cx = 100, cy = 187, rx = 52) => `<path d="${E(cx, cy, rx, 7)}" fill="#1A1030" opacity=".22"/>`;

// 속성 소품
const flame = (x, y, s, c1 = '#FF6A2A', c2 = '#FFD24A') => G(`translate(${x} ${y}) scale(${s})`,
  Pl('M0 0C-10-5-11-19-3-32C-2-23 3-21 5-28C12-17 11-5 0 0Z', c1, 2.2 / s) + Fl('M0-3C-5-6-5-13-1-19C0-14 3-13 4-16C6-10 5-5 0-3Z', c2));
const leaf = (x, y, s, rot, c = '#5DBB4A') => G(`translate(${x} ${y}) rotate(${rot}) scale(${s})`,
  Pl('M0 0C6-7 15-7 22 0C15 7 6 7 0 0Z', c, 2 / s) + Ln('M2 0H18', 1.4 / s, dk(c, 0.3)));
const bolt = (x, y, s, c = '#FFE14A') => G(`translate(${x} ${y}) scale(${s})`, Pl('M2-15L-7 2H-1L-4 15L7-3H1L5-15Z', c, 2 / s));
const drop = (x, y, s, c = '#7FD3FF') => G(`translate(${x} ${y}) scale(${s})`, Pl('M0-10C4-4 7 0 7 3A7 7 0 0 1-7 3C-7 0-4-4 0-10Z', c, 2 / s) + Fl(E(-2.5, 1, 1.8, 2.6), '#fff', 0.8));
const flower = (x, y, s, c = '#FF9EC4') => G(`translate(${x} ${y}) scale(${s})`,
  [0, 72, 144, 216, 288].map(a => G(`rotate(${a})`, Pl(E(0, -6, 4, 6), c, 1.4 / s))).join('') + Pl(E(0, 0, 3.4), '#FFE14A', 1.2 / s));
function spikes(cx, cy, r1, r2, n, fill, start = -90) {
  let d = '';
  for (let i = 0; i < n * 2; i++) {
    const a = (start + (i * 180) / n) * Math.PI / 180, r = i % 2 ? r1 : r2;
    d += (i ? 'L' : 'M') + (cx + Math.cos(a) * r).toFixed(1) + ' ' + (cy + Math.sin(a) * r).toFixed(1);
  }
  return V(d + 'Z', fill);
}

// ---------- 체형 템플릿 ----------
// 네발짐승 (정면 3/4, 큰 머리의 치비 비율)
function quad(o) {
  const b = o.body, be = o.belly || lt(b, 0.6), d2 = dk(b, 0.22), inner = o.earIn || '#FFB0BF';
  INK = o.ink || dk(b, 0.62);
  let s = shadow(100, 187, 60);
  s += o.behind || '';
  // 꼬리
  const T = {
    bushy: V('M134 150C168 152 188 124 178 94C174 82 160 80 158 94C156 112 150 128 130 138Z', b) + (o.tailTip ? Fl('M160 92C168 82 178 88 178 98C176 106 170 104 166 100C162 98 158 98 160 92Z', o.tailTip) : ''),
    curl: tube('M130 158C178 162 192 112 172 84C158 62 132 72 146 94', 24, b),
    thin: tube('M138 160C170 164 178 136 166 118', 7, b),
    lizard: V('M132 160C168 168 186 150 194 124C190 150 172 178 130 174Z', b),
    stub: V(E(146, 146, 10), be),
    none: '',
  };
  s += T[o.tail || 'none'] || '';
  if (o.tailFx) s += o.tailFx;
  // 뒷다리 · 몸통 · 앞다리
  s += V(E(64, 177, 12, 10), d2) + V(E(136, 177, 12, 10), d2);
  s += V(E(100, 152, 48, 30), b) + Fl(E(100, 161, 28, 17), be);
  if (o.bodyMarks) s += o.bodyMarks;
  s += V('M76 156v22a9 9 0 0 0 18 0v-22z', b) + V('M106 156v22a9 9 0 0 0 18 0v-22z', b);
  s += Ln('M82 187v-4M88 187v-4M112 187v-4M118 187v-4', 1.6);
  if (o.mane) s += o.mane;
  // 귀 (머리 뒤)
  const EAR = {
    pointy: both(V('M58 78L50 26L90 60Z', b) + Fl('M62 70L58 40L80 60Z', inner)),
    tipped: both(V('M58 78L50 26L90 60Z', b) + Fl('M54 46L50 26L66 38Z', o.earTip || d2) + Fl('M62 70L58 44L78 60Z', inner)),
    round: both(V(E(62, 60, 16), b) + Fl(E(62, 62, 8), inner)),
    long: both(V('M72 62C60 30 62 2 74 2C86 2 90 32 86 60Z', b) + Fl('M76 58C68 32 70 12 75 12C80 12 82 34 80 56Z', inner)),
    small: both(V('M64 70L60 44L84 60Z', b)),
    floppy: both(V('M58 68C36 70 32 100 44 108C54 104 62 90 70 76Z', d2)),
    none: '',
  };
  s += EAR[o.ear || 'pointy'];
  if (o.headBack) s += o.headBack;
  // 머리
  s += V(E(100, 98, 52, 44), b);
  if (o.face) s += Fl(o.face, be);
  if (o.headMarks) s += o.headMarks;
  // 주둥이
  if (o.snout === 'pig') s += V(E(100, 118, 17, 12), lt(b, 0.35)) + Fl(E(94, 118, 3, 4), INK) + Fl(E(106, 118, 3, 4), INK);
  else {
    s += Fl(E(100, 118, o.muzzleW || 20, 13), be);
    s += Pl('M93 110q7-5 14 0q-2 7-7 8q-5-1-7-8z', o.nose || INK, 1.6);
    s += Ln('M100 118v3M92 122q4 4 8 0q4 4 8 0', 2.1);
  }
  s += eyes(100, o.eyeY || 94, o.eyeGap || 24, o.eyeR || 10.5, o.iris || '#5A3A1A', o.eyeOpt);
  if (o.fierce) s += brows(100, 80, 24);
  if (!o.noBlush) s += blush(100, 110, 37);
  if (o.tusks) s += both(Pl('M84 122q-6 2-8-8q4 3 9 3z', '#FFF7E6', 1.6));
  s += o.top || '';
  return s;
}

// 새 (둥근 몸 하나로 머리+몸)
function bird(o) {
  const b = o.body, be = o.belly || lt(b, 0.6), w = o.wing || dk(b, 0.16);
  INK = o.ink || dk(b, 0.62);
  let s = shadow(100, 187, 44);
  if (o.spread) s += both(V('M64 120C36 108 14 84 6 56C20 64 30 64 38 60C38 72 48 76 56 74C56 88 66 96 78 104Z', w) + (o.wingTip || ''));
  s += V('M128 152L172 170L162 152L178 146L140 138Z', w);
  s += Ln('M88 172v12M80 187l8-4 8 4M112 172v12M104 187l8-4 8 4', 3.2, o.feet || '#E89A2A');
  if (o.crestBack) s += o.crestBack;
  s += V(E(100, 128, 50, 47), b) + Fl(E(100, 146, 30, 27), be);
  if (o.disc) s += Fl(E(80, 114, 19, 18), o.disc) + Fl(E(120, 114, 19, 18), o.disc);
  if (!o.spread) s += both(V('M54 114C34 126 36 158 58 170C58 150 62 132 72 120Z', w));
  s += eyes(100, 114, o.eyeGap || 20, o.eyeR || 10, o.iris || '#3A2A1A', o.eyeOpt);
  if (o.fierce) s += brows(100, 101, 20, 1.1);
  s += Pl(o.hook ? 'M91 126Q100 120 109 126Q108 138 98 144Q102 134 91 126Z' : 'M91 127L100 141L109 127Q100 121 91 127Z', o.beak || '#FFB23D', 2);
  if (!o.noBlush) s += blush(100, 128, 32);
  s += o.top || '';
  return s;
}

// 용 (앉은 치비 드래곤)
function dragon(o) {
  const b = o.body, be = o.belly || lt(b, 0.55), w = o.wing || dk(b, 0.2);
  INK = o.ink || dk(b, 0.62);
  let s = shadow(100, 187, 60);
  s += both(V('M72 116C42 86 22 64 14 38C30 48 40 46 50 42C46 58 56 64 64 62C62 76 70 86 84 100Z', w) + Ln('M50 42C58 66 66 84 78 100M64 62C68 78 74 90 82 102', 1.6, dk(w, 0.3)));
  s += V('M130 166C168 176 188 160 190 134L198 124L183 128C182 148 166 156 128 152Z', b);
  if (o.tailFx) s += o.tailFx;
  s += V('M62 187C54 150 70 124 100 124C130 124 146 150 138 187Z', b);
  s += Fl('M82 187C80 160 88 140 100 140C112 140 120 160 118 187Z', be) + Ln('M86 156h28M84 168h32M84 180h32', 1.6, dk(be, 0.3));
  s += V(E(76, 184, 15, 8), b) + V(E(124, 184, 15, 8), b);
  s += both(V('M68 146C60 152 60 162 68 166C76 162 80 154 80 146Z', b));
  if (o.headBack) s += o.headBack;
  s += both(V('M70 62L54 24L86 50Z', o.horn || '#F4E4C4'));
  s += V('M50 94C50 60 76 44 100 44C124 44 150 60 150 94C150 120 128 132 100 132C72 132 50 120 50 94Z', b);
  s += Fl(E(100, 114, 30, 15), be) + Fl(E(91, 110, 2.6, 3.2), INK) + Fl(E(109, 110, 2.6, 3.2), INK);
  s += eyes(100, 88, 25, 10.5, o.iris || '#FFB000', o.eyeOpt);
  s += brows(100, 74, 25, o.calm ? 0.4 : 1);
  s += Ln('M84 121q16 9 32 0', 2.4) + fangs(100, 121);
  s += o.top || '';
  return s;
}

// 사람형 (치비 인물)
function humanoid(o) {
  INK = '#2B2140';
  let s = shadow(100, 187, 42);
  s += o.behind || '';
  s += o.lower || V('M64 188C66 160 76 136 100 132C124 136 134 160 136 188Z', o.robe);
  if (o.trim) s += Fl('M64 188Q100 177 136 188L135 182Q100 171 65 182Z', o.trim);
  s += both(V('M72 146C62 154 60 166 64 174C72 172 78 162 82 152Z', o.sleeve || o.robe) + V(E(64, 174, 6.5), o.skin));
  if (o.hairBack) s += V(o.hairBack, o.hair);
  s += V(E(100, 96, 36, 34), o.skin);
  s += V(o.hairFront, o.hair);
  s += eyes(100, 102, 15, 8.5, o.iris || '#4A7BFF');
  s += blush(100, 113, 23) + smile(100, 114, 5);
  s += o.top || '';
  return s;
}

// ---------- 48종 캐릭터 ----------
const CHAR = {
  // ===== 불 =====
  f01: () => quad({ body: '#FF7A3D', belly: '#FFDCA0', ear: 'none', tail: 'lizard', iris: '#FFC21A',
    tailFx: flame(190, 128, 0.9), bodyMarks: Fl(E(80, 142, 5, 3), '#E85A20') + Fl(E(118, 140, 6, 3.4), '#E85A20'),
    headBack: V('M78 62L86 40L96 56L104 34L112 56L120 42L124 64Z', '#E8462A') }),
  f02: () => bird({ body: '#FF6B4A', belly: '#FFE2B6', iris: '#3A1A10',
    crestBack: flame(100, 84, 1.05) + flame(84, 90, 0.7) + flame(116, 90, 0.7), top: flame(166, 156, 0.75) }),
  f03: () => quad({ body: '#FF8A3D', belly: '#FFF2DC', ear: 'tipped', earTip: '#5A241A', tail: 'bushy', tailTip: '#FFF2DC', iris: '#7A3A10',
    face: 'M50 100Q66 132 100 128Q134 132 150 100Q134 120 100 116Q66 120 50 100Z', tailFx: flame(172, 86, 0.95) }),
  f04: () => quad({ body: '#D99A62', belly: '#FFE6C6', ear: 'round', earIn: '#F2B48A', tail: 'none', iris: '#3A2010',
    behind: spikes(100, 116, 52, 82, 11, '#7A2E24', -180) + [0, 1, 2, 3, 4, 5].map(i => flame(28 + i * 29, i % 5 ? 52 + Math.abs(2.5 - i) * 14 : 86, 0.55)).join('') }),
  f05: () => {
    INK = '#3A1A14';
    let s = shadow(100, 187, 66);
    s += V(E(48, 176, 13, 10), '#E8A05A') + V(E(152, 176, 13, 10), '#E8A05A');
    s += V('M24 168C22 118 58 84 104 84C150 84 182 118 178 168Z', '#6E3B30');
    s += Ln('M50 150l14-20 20 8 12-22 22 10 16-14M44 164l20-4 18 6 20-8 24 6 22-4', 3, '#FF9A3D') + Ln('M50 150l14-20 20 8 12-22 22 10 16-14', 1.2, '#FFE07A');
    s += V('M84 92L94 62H114L124 92Z', '#55291F') + Fl(E(104, 62, 10, 3.5), '#FFB23D') + flame(104, 62, 0.8) + Fl(E(98, 46, 7, 5), '#9A8A88', 0.6) + Fl(E(110, 34, 9, 6), '#9A8A88', 0.45);
    s += V('M14 156C6 144 10 128 24 128C40 128 46 146 38 160C32 168 20 166 14 156Z', '#F0AE66');
    s += eye(22, 142, 6.5, '#3A1A10') + eye(36, 142, 6.5, '#3A1A10') + smile(29, 154, 4);
    return s;
  },
  f06: () => quad({ body: '#9C4A3A', belly: '#E8B48E', ear: 'small', tail: 'thin', snout: 'pig', tusks: true, fierce: true, iris: '#FFB000',
    headBack: [72, 88, 104, 120].map((x, i) => flame(x + 4, 58 - (i % 2) * 6, 0.85)).join('') }),
  f07: () => quad({ body: '#C8323A', belly: '#F4C9AA', ear: 'pointy', earIn: '#7A1A24', tail: 'bushy', fierce: true, iris: '#FFD23D', noBlush: true,
    mane: spikes(100, 130, 34, 50, 9, '#8A1E2A', 0), face: 'M50 100Q66 132 100 128Q134 132 150 100Q134 120 100 116Q66 120 50 100Z', tailFx: flame(170, 88, 0.8) }),
  f08: () => {
    let s = bird({ body: '#FFB23D', belly: '#FFF2CC', iris: '#3A1A10', crestBack: flame(100, 86, 1.1) + flame(86, 90, 0.7, '#FF4A3A') + flame(114, 90, 0.7, '#FF4A3A') });
    INK = '#7A4A1A';
    s += V('M48 142L60 130L70 144L84 128L96 144L108 128L120 144L134 128L144 142L152 134C158 178 132 190 100 190C68 190 42 178 48 142Z', '#FFF6E6') + Ln('M62 168q8-6 16 0M118 172q8-6 16 0', 1.6, '#D8C2A0');
    return s;
  },
  f09: () => humanoid({ robe: '#C8323A', trim: '#FFD36B', skin: '#FFE2CC', hair: '#FF8A3D', iris: '#FF7A1A',
    behind: Ln('M150 72L136 188', 6, '#6B3A22') + Ln('M150 72L136 188', 3, '#9A5A32') + flame(152, 74, 1.25),
    hairFront: 'M64 96C62 70 80 56 100 56C120 56 138 70 136 96C128 86 120 82 114 76C108 86 92 88 82 80C76 88 70 92 64 96Z',
    top: V('M52 72Q100 54 148 72Q124 82 100 82Q76 82 52 72Z', '#8A1E2A') + V('M70 70C78 38 100 12 132 4C118 22 120 46 128 68Z', '#8A1E2A') + Fl('M72 66Q100 60 126 66L127 70Q100 64 71 70Z', '#FFD36B') + flame(132, 8, 0.5) }),
  f10: () => dragon({ body: '#E8462A', belly: '#FFD08A', wing: '#8A1E2A', iris: '#FFD23D', tailFx: flame(196, 124, 0.9),
    top: flame(64, 132, 0.6) + flame(136, 132, 0.6) }),
  f11: () => quad({ body: '#E8A23D', belly: '#FFE2B0', ear: 'round', earIn: '#C86A2A', tail: 'thin', fierce: true, iris: '#E8462A', noBlush: true,
    behind: both(V('M70 128C44 112 30 90 30 70C42 78 50 78 56 74C56 88 64 96 76 104Z', '#5A1E2A')),
    mane: spikes(100, 100, 52, 70, 12, '#E8462A', -90) + [0, 1, 2, 3, 4, 5, 6].map(i => flame(100 + Math.cos((-160 + i * 23) * Math.PI / 180) * 62, 104 + Math.sin((-160 + i * 23) * Math.PI / 180) * 62, 0.6)).join(''),
    tailFx: V(E(168, 116, 9, 7), '#6BAA3A') + eye(166, 114, 2.6, '#FFD23D') }),
  f12: () => quad({ body: '#FFC93D', belly: '#FFF2C4', ear: 'round', earIn: '#E8962A', tail: 'thin', fierce: true, iris: '#E8462A', noBlush: true, ink: '#6A3A10',
    mane: spikes(100, 98, 56, 80, 16, '#FF8A2A', -90) + spikes(100, 98, 48, 64, 16, '#FFB23D', -79) + [0, 1, 2, 3, 4, 5, 6, 7, 8].map(i => { const a = (-180 + i * 22.5) * Math.PI / 180; return flame(100 + Math.cos(a) * 74, 104 + Math.sin(a) * 74, 0.75); }).join(''),
    top: V('M74 58L80 40L90 52L100 34L110 52L120 40L126 58Z', '#FFE47A') + Fl(E(100, 50, 4), '#E8462A') + Fl(E(84, 54, 2.6), '#3D9BFF') + Fl(E(116, 54, 2.6), '#3D9BFF'),
    tailFx: flame(166, 116, 0.8) }),

  // ===== 물 =====
  w01: () => {
    INK = '#1E5A9A';
    let s = shadow(100, 187, 54);
    const d = 'M100 52C116 76 156 110 156 146C156 172 132 186 100 186C68 186 44 172 44 146C44 110 84 76 100 52Z';
    s += `<path d="${d}" fill="#6FC8FF" opacity=".88"/><path d="${d}" fill="url(#aSh)"/><path d="${d}" fill="url(#aHl)"/>` + Ln(d, 2.6);
    s += Fl('M70 110C76 92 88 80 94 76C88 92 82 104 78 118Z', '#fff', 0.6) + Fl(E(128, 166, 7), '#fff', 0.35) + Fl(E(66, 160, 4), '#fff', 0.35);
    s += eyes(100, 138, 20, 10, '#1E3A7A') + blush(100, 154, 32) + mouthW(100, 156);
    return s;
  },
  w02: () => {
    INK = '#5A3A6A';
    let s = shadow(100, 187, 60);
    s += Ln('M150 70L136 184', 5, '#8A6A4A') + Pl('M150 56L158 76L142 74Z', '#DDE8F0', 2);
    s += V('M40 150C40 110 66 88 100 88C134 88 160 110 160 150Z', '#F7B6D2') + Ln('M70 96L80 150M100 88V150M130 96L120 150', 2, '#D88AAE');
    s += V(E(100, 154, 46, 20), '#FFE9D6');
    s += Fl(E(100, 151, 12), '#fff') + Fl(E(96, 147, 4), '#fff');
    s += V('M40 152C40 176 66 186 100 186C134 186 160 176 160 152Z', '#F7B6D2') + Ln('M70 178L78 154M100 186V154M130 178L122 154', 2, '#D88AAE');
    s += eyes(100, 128, 18, 9, '#5A3A9A') + blush(100, 140, 30) + smile(100, 140, 5);
    s += V('M70 98Q100 84 130 98L126 108Q100 98 74 108Z', '#7FB8E8');
    return s;
  },
  w03: () => {
    INK = '#1E4A6A';
    let s = shadow(100, 187, 44);
    s += V('M146 120L182 92C186 116 186 136 182 152L146 128Z', '#FF8AA0');
    s += V('M96 74C110 56 128 58 132 70Z', '#FF8AA0') + V('M100 168C112 182 128 182 130 172Z', '#FF8AA0');
    s += V('M28 124C28 92 62 72 96 72C130 72 156 96 156 124C156 152 130 176 96 176C62 176 28 156 28 124Z', '#3DC8D8');
    s += Fl('M74 76C82 100 82 150 74 172C66 168 62 166 58 162C66 140 66 104 58 84C64 80 68 78 74 76Z', '#fff', 0.9) + Fl('M116 76C124 104 124 148 116 174C110 175 106 176 102 176C110 148 110 102 102 72C108 72 112 74 116 76Z', '#fff', 0.9);
    s += V('M84 130C70 136 66 150 74 158C84 152 90 144 92 134Z', '#FF8AA0');
    s += eye(48, 116, 10, '#1E2A5A') + blush(50, 134, 0) + smile(44, 140, 5);
    return s;
  },
  w04: () => quad({ body: '#9A6A4A', belly: '#ECD8BE', ear: 'round', earIn: '#C89A7A', tail: 'thin', iris: '#3A2010', muzzleW: 24,
    headMarks: Ln('M70 118h-18M70 124l-16 4M130 118h18M130 124l16 4', 1.6),
    top: V('M58 140Q100 156 142 140L140 152Q100 166 60 152Z', '#3D9BFF') + V('M124 150L140 176L124 174Z', '#3D9BFF') }),
  w05: () => {
    INK = '#3A4A6A';
    let s = shadow(100, 187, 62);
    s += Ln('M160 58L138 184', 5, '#8A6A4A') + Pl('M160 42L170 64L150 62Z', '#DDE8F0', 2);
    s += V('M40 186C30 160 40 112 78 98C112 86 150 104 152 140C154 168 140 186 120 186Z', '#8FA8C8');
    s += Fl('M60 186C58 160 70 132 96 126C120 122 136 142 134 170C134 178 130 186 126 186Z', '#E2ECF6');
    s += V('M40 176C24 180 14 172 16 164C28 166 36 166 44 162Z', '#7A90B0') + V('M120 150C140 160 152 158 156 150C146 146 138 142 128 138Z', '#7A90B0');
    s += V(E(96, 92, 40, 34), '#8FA8C8') + Fl(E(96, 108, 20, 12), '#E2ECF6');
    s += Pl('M90 102q6-4 12 0q-2 6-6 7q-4-1-6-7z', INK, 1.6) + Ln('M96 109v3M89 113q3.5 3 7 0q3.5 3 7 0', 2) + Ln('M76 108h-16M76 114l-14 3M116 108h16M116 114l14 3', 1.4);
    s += eyes(96, 88, 18, 9, '#2A1A3A');
    s += V('M54 84Q56 50 96 48Q136 50 138 84Q118 72 96 72Q74 72 54 84Z', '#FFD36B') + V('M92 48L96 28L100 48Z', '#FF6A6A');
    return s;
  },
  w06: () => {
    INK = '#6A3A9A';
    let s = shadow(100, 187, 40);
    [62, 82, 100, 118, 138].forEach((x, i) => { s += tube(`M${x} 112C${x - 10} 136 ${x + 12} 150 ${x - 2} 178`, 5, i % 2 ? '#B48CFF' : '#E2B8FF'); });
    s += Ln('M50 120C80 150 120 150 150 120', 4, '#FF9EC4') + Ln('M54 150C82 168 120 168 148 146', 3, '#7FD3FF');
    const d = 'M40 114C40 72 68 48 100 48C132 48 160 72 160 114C146 120 128 108 114 118C104 112 96 112 86 118C72 108 54 120 40 114Z';
    s += `<path d="${d}" fill="#D7B4FF" opacity=".92"/><path d="${d}" fill="url(#aSh)"/><path d="${d}" fill="url(#aHl)"/>` + Ln(d, 2.6);
    s += Fl('M60 76C68 62 80 56 88 54C80 64 72 74 68 86Z', '#fff', 0.6);
    s += eyes(100, 90, 18, 9, '#5A2A9A', { closed: true }) + blush(100, 100, 30) + smile(100, 100, 5);
    return s;
  },
  w07: () => {
    INK = '#1E4A8A';
    let s = Fl('M0 172Q30 160 60 172T120 172T200 168V200H0Z', '#4BA8F0', 0.7) + Ln('M0 172Q30 160 60 172T120 172T200 168', 3, '#fff', 0.8);
    s += V('M40 168C40 110 88 60 146 58L168 46L166 64C178 76 182 92 176 104L190 112L172 116C156 124 140 120 128 112C104 116 76 136 68 172Z', '#4B9BE8');
    s += Fl('M70 166C80 134 104 118 128 114C140 120 156 124 170 116C150 132 116 132 96 148C86 156 78 164 76 170Z', '#DDF0FF');
    s += V('M96 98C92 80 98 66 110 62C108 76 110 86 116 94Z', '#3A82D0') + V('M104 132C96 146 98 160 106 164C110 152 116 144 122 138Z', '#3A82D0');
    s += eye(150, 84, 8.5, '#1E2A5A') + smile(164, 104, 5) + Fl(E(150, 98, 6, 3.5), '#FF6F8A', 0.4);
    s += Fl('M24 160q6-14 0-24M184 150q8-10 4-22', '#fff', 0) + drop(28, 150, 0.8) + drop(186, 134, 0.7);
    return s;
  },
  w08: () => {
    INK = '#8A2A4A';
    let s = shadow(100, 187, 62);
    [[52, 150, 30, 182], [72, 158, 56, 188], [92, 160, 86, 190], [108, 160, 116, 190], [128, 158, 146, 188], [148, 150, 172, 180]].forEach(([x1, y1, x2, y2], i) => {
      s += tube(`M${x1} ${y1}C${x1 + (i < 3 ? -18 : 18)} ${y1 + 14} ${x2 + (i < 3 ? 14 : -14)} ${y2 - 6} ${x2} ${y2 - 10}`, 11, '#FF8AA8');
    });
    s += V('M44 120C44 70 70 42 100 42C130 42 156 70 156 120C156 150 132 162 100 162C68 162 44 150 44 120Z', '#FF8AA8');
    s += Fl(E(70, 70, 5), '#E8668A') + Fl(E(128, 62, 6), '#E8668A') + Fl(E(140, 90, 4), '#E8668A');
    s += eyes(100, 118, 20, 9.5, '#3A1A4A') + `<circle cx="80" cy="118" r="14" fill="#fff" fill-opacity=".18" stroke="${INK}" stroke-width="2.4"/><circle cx="120" cy="118" r="14" fill="#fff" fill-opacity=".18" stroke="${INK}" stroke-width="2.4"/>` + Ln('M94 116h12', 2.4);
    s += blush(100, 138, 32) + smile(100, 142, 6);
    return s;
  },
  w09: () => {
    INK = '#1A3A7A';
    let s = shadow(100, 188, 84);
    s += Ln('M74 54C70 40 76 28 84 22M74 54C78 40 90 34 98 34', 4, '#BFE8FF') + drop(84, 20, 0.7) + drop(100, 30, 0.6);
    s += V('M168 132L194 100C198 120 196 146 186 160L166 146Z', '#3B6FC8');
    s += V('M10 140C10 88 54 60 104 60C150 60 176 96 172 140C168 172 140 186 96 186C44 186 10 172 10 140Z', '#3B6FC8');
    s += Fl('M14 148C30 170 60 184 98 184C136 184 162 172 170 150C140 162 60 166 14 148Z', '#CDE6FF') + Ln('M30 160L36 174M50 166L54 180M72 170L74 184M94 172L94 186M116 172L114 186M138 168L134 182', 1.6, '#9ABCE0');
    s += V('M84 150C76 168 82 182 92 184C96 170 100 162 108 154Z', '#2F5DB0');
    s += eye(46, 126, 8, '#0E1A4A') + smile(28, 144, 5) + Fl(E(52, 140, 6, 3.4), '#FF6F8A', 0.35);
    s += Fl(E(120, 84, 5), '#6A92E0') + Fl(E(138, 98, 4), '#6A92E0') + Fl(E(104, 76, 3.4), '#6A92E0');
    return s;
  },
  w10: () => humanoid({ skin: '#FFE6D8', hair: '#4FC4D4', iris: '#2A8AE8', sleeve: '#FFFFFF',
    behind: Ln('M150 64L138 188', 5, '#E8C46A') + G('translate(150 54)', Pl('M0-16L4-4L12-12L8 2L-8 2L-12-12L-4-4Z', '#FFD36B', 2) + Fl(E(0, -2, 3), '#7FD3FF')),
    lower: V('M76 140C70 158 74 172 92 178C112 184 130 176 146 186L156 174L160 194L140 192C124 192 104 196 84 190C62 182 58 158 70 138Z', '#3DA8E8') + V('M70 132C70 120 84 112 100 112C116 112 130 120 130 132L124 150H76Z', '#FFFFFF') + Fl(E(100, 132, 8, 4), '#7FD3FF'),
    hairBack: 'M60 96C56 60 80 50 100 50C120 50 144 60 140 96C146 116 140 140 132 150C130 128 128 112 126 100H74C72 112 70 128 68 150C60 140 54 116 60 96Z',
    hairFront: 'M64 94C64 68 80 58 100 58C120 58 136 68 136 94C126 84 112 80 100 72C90 82 76 86 64 94Z',
    top: flower(122, 66, 0.7, '#FF9EC4') + Fl(E(78, 70, 4), '#fff', 0.5) }),
  w11: () => {
    INK = '#22164A';
    let s = Fl('M0 176Q40 164 80 176T160 174T200 172V200H0Z', '#2D5FB8', 0.8);
    [[30, 176, 18, 70, 44], [66, 178, 50, 92, 74], [134, 178, 152, 92, 126], [170, 176, 184, 70, 156]].forEach(([x, y, cx, ty, tx]) => {
      s += tube(`M${x} ${y}C${cx} 140 ${tx - 20} ${ty + 30} ${tx} ${ty}`, 14, '#6B4BC8');
      s += Fl(E(tx - 2, ty + 18, 2.6), '#E2B8FF') + Fl(E(tx - 6, ty + 34, 3), '#E2B8FF');
    });
    s += V('M52 176C46 118 70 74 100 74C130 74 154 118 148 176Z', '#5A3AB0');
    s += Fl(E(78, 98, 5), '#7A5AD0') + Fl(E(122, 92, 6), '#7A5AD0');
    s += `<path d="${E(80, 130, 12, 10)}" fill="#FFE14A"/><path d="${E(120, 130, 12, 10)}" fill="#FFE14A"/>` + Fl(E(80, 132, 4, 8), INK) + Fl(E(120, 132, 4, 8), INK) + brows(100, 116, 20, 1.2);
    s += Ln('M84 156q16 8 32 0', 2.6);
    s += Ln('M0 176Q40 164 80 176T160 174T200 172', 3, '#BFE8FF', 0.8);
    return s;
  },
  w12: () => {
    INK = '#123A72';
    let s = '';
    s += G('translate(150 30) rotate(16)', Ln('M0 0V170', 7, '#C89A2A') + Ln('M0 0V170', 3.5, '#FFE07A') + Pl('M0-30L5-8L14-24L12-2H-12L-14-24L-5-8Z', '#FFD36B', 2.2));
    s += tube('M30 196C10 160 60 136 96 156C132 176 176 156 168 120C160 92 120 96 112 72', 34, '#2F8FE0');
    s += Ln('M30 196C10 160 60 136 96 156C132 176 176 156 168 120C160 92 120 96 112 72', 12, '#BFE8FF', 0.55);
    [[52, 146], [96, 152], [140, 166], [166, 132]].forEach(([x, y]) => { s += V(`M${x} ${y - 12}L${x + 8} ${y - 30}L${x + 16} ${y - 10}Z`, '#7FE0FF'); });
    s += both(V('M80 50C64 30 58 16 62 4C72 14 82 20 92 30Z', '#7FE0FF'));
    s += V('M64 76C62 46 84 28 108 30C134 32 150 54 146 80C142 104 122 112 104 112C82 112 66 100 64 76Z', '#2F8FE0');
    s += Fl(E(104, 96, 24, 12), '#BFE8FF') + Fl(E(96, 94, 2.4, 3), INK) + Fl(E(112, 94, 2.4, 3), INK);
    s += eyes(104, 70, 20, 9.5, '#FFD23D') + brows(104, 58, 20, 0.8) + Ln('M90 104q14 6 28 0', 2.4);
    s += V('M80 40L86 22L96 34L106 16L116 34L126 22L132 40Z', '#FFD36B') + Fl(E(106, 32, 3.6), '#FF6A8A');
    return s;
  },

  // ===== 풀 =====
  g01: () => quad({ body: '#C8823D', belly: '#FFE8C8', ear: 'pointy', earIn: '#E8A86B', tail: 'curl', iris: '#3A2010',
    top: Ln('M100 56C100 46 102 40 104 34', 3, '#3A8A3A') + leaf(104, 36, 1.1, -60, '#6BCB4A') + leaf(102, 40, 0.9, -140, '#8ADB5A') }),
  g02: () => {
    INK = '#3A5A2A';
    let s = shadow(100, 187, 64);
    s += V('M24 186C20 168 36 156 60 160C90 164 120 170 150 168C170 166 180 176 176 186Z', '#B8E08A');
    s += V(E(110, 116, 52, 50), '#E8B86B');
    s += Ln('M110 116m0 0a12 12 0 1 1 12 12a26 26 0 1 1-26-26a40 40 0 1 1 40 40', 3.4, '#A8783A');
    s += Ln('M70 80C90 70 110 76 120 90C130 104 150 100 160 92', 4, '#4BA83A') + leaf(118, 86, 0.9, -30) + leaf(150, 96, 0.8, 30) + leaf(78, 82, 0.7, 200);
    s += V('M30 168C24 140 30 116 46 108C62 102 72 118 70 140C68 156 60 166 52 170Z', '#B8E08A');
    s += Ln('M44 110C42 94 38 86 32 80M58 108C60 92 64 86 70 80', 3, INK) + Fl(E(32, 80, 4), INK) + Fl(E(70, 80, 4), INK);
    s += eyes(50, 132, 10, 7.5, '#2A4A1A') + blush(50, 146, 16) + smile(50, 148, 4);
    return s;
  },
  g03: () => quad({ body: '#EDE2CE', belly: '#FFFFFF', ear: 'long', earIn: '#FFB8C8', tail: 'stub', iris: '#4A7A2A',
    bodyMarks: Fl(E(72, 142, 12, 6), '#7FC86B') + Fl(E(128, 138, 10, 5), '#7FC86B'),
    headMarks: Fl('M60 72C70 62 84 62 90 66C80 70 72 74 64 80Z', '#7FC86B') + flower(130, 62, 0.6, '#FFE14A') }),
  g04: () => {
    INK = '#2A5A3A';
    let s = shadow(100, 187, 40);
    s += both(V('M76 140C50 128 38 136 40 150C52 156 66 152 80 148Z', '#BFF2E0') );
    s += V('M70 188C70 160 82 136 100 136C118 136 130 160 130 188Z', '#FFF0D8');
    s += V('M24 112C24 64 60 34 100 34C140 34 176 64 176 112C150 122 50 122 24 112Z', '#5DBE84');
    s += Fl(E(66, 76, 11, 8), '#FFF6DC') + Fl(E(112, 58, 13, 9), '#FFF6DC') + Fl(E(146, 90, 9, 7), '#FFF6DC') + Fl(E(92, 96, 7, 5), '#FFF6DC');
    s += V(E(100, 150, 22, 16), '#FFF0D8');
    s += eyes(100, 148, 11, 7, '#2A5A3A') + blush(100, 158, 18) + smile(100, 160, 4);
    return s;
  },
  g05: () => quad({ body: '#8A5A3A', belly: '#E8CCA8', ear: 'round', earIn: '#C8946A', tail: 'stub', iris: '#2A1A10', muzzleW: 24,
    top: V('M72 60Q100 44 128 60Q122 66 100 64Q78 66 72 60Z', '#7A4A20') + Ln('M100 46v-8', 3, '#5A3A1A') + leaf(100, 40, 0.9, -80) + leaf(64, 150, 0.8, 200, '#4BA83A') + leaf(136, 150, 0.8, -20, '#4BA83A') }),
  g06: () => quad({ body: '#E8A86B', belly: '#FFF2DE', ear: 'small', tail: 'stub', iris: '#3A2010', nose: '#3A2010',
    bodyMarks: [[74, 140], [90, 134], [114, 136], [128, 144], [104, 142]].map(([x, y]) => Fl(E(x, y, 3.4), '#FFF6E8')).join(''),
    headBack: both(Ln('M78 60C70 40 64 30 52 22M70 44C62 42 56 44 50 48M64 32C64 24 60 18 56 14', 6, dk('#8A5A3A', 0.3)) + Ln('M78 60C70 40 64 30 52 22M70 44C62 42 56 44 50 48M64 32C64 24 60 18 56 14', 3, '#A87A4A')) + flower(52, 22, 0.8) + flower(148, 22, 0.8) + flower(50, 48, 0.6, '#FFFFFF') + flower(150, 48, 0.6, '#FFFFFF') + flower(64, 34, 0.5, '#FFE14A') }),
  g07: () => {
    INK = '#3A1A1A';
    let s = shadow(100, 187, 54);
    s += Ln('M150 86L174 40', 5, '#3A8A3A') + leaf(170, 46, 1.4, -62, '#6BCB4A');
    s += both(Ln('M66 158l-14 10M64 172l-12 12', 4));
    s += V('M40 150C40 104 66 80 100 80C134 80 160 104 160 150C160 172 134 186 100 186C66 186 40 172 40 150Z', '#E8463A');
    s += Ln('M100 82V186', 2.4) + Fl(E(72, 124, 9), INK) + Fl(E(128, 124, 9), INK) + Fl(E(76, 158, 7), INK) + Fl(E(124, 158, 7), INK) + Fl(E(100, 102, 6), INK);
    s += V(E(100, 78, 30, 24), '#2A2030') + Fl(E(84, 70, 6), '#fff') + Fl(E(116, 70, 6), '#fff') + Fl(E(86, 72, 3), INK) + Fl(E(114, 72, 3), INK);
    s += V('M68 62Q100 40 132 62L128 70Q100 56 72 70Z', '#4BA83A') + leaf(100, 46, 1, -90, '#6BCB4A');
    s += smile(100, 86, 5);
    return s;
  },
  g08: () => {
    INK = '#1E3A1E';
    let s = shadow(100, 187, 70);
    [[-1, 0], [1, 0]].forEach(([k]) => {
      [[72, 120, 28, 96, 14, 176], [70, 132, 24, 136, 10, 186], [74, 144, 34, 166, 24, 188], [80, 152, 50, 178, 46, 190]].forEach(([x1, y1, cx, cy, x2, y2]) => {
        const m = v => k < 0 ? v : 200 - v;
        s += tube(`M${m(x1)} ${y1}Q${m(cx)} ${cy - 30} ${m(x2)} ${y2}`, 5, '#3E6A3E');
      });
    });
    s += V(E(100, 112, 46, 40), '#4B7A4B') + Fl('M100 76C112 92 112 128 100 148C88 128 88 92 100 76Z', '#7FBF5A') + Ln('M100 80V146M100 96l-10 8M100 96l10 8M100 116l-12 8M100 116l12 8', 1.4, '#3A5A2A');
    s += V(E(100, 152, 30, 24), '#5A8A5A');
    s += eyes(100, 148, 12, 7, '#E8F04A') + eye(82, 136, 4, '#E8F04A') + eye(118, 136, 4, '#E8F04A');
    s += Ln('M92 166q8 5 16 0', 2) + blush(100, 160, 22);
    return s;
  },
  g09: () => {
    INK = '#3A3A1A';
    let s = shadow(100, 187, 40);
    s += V(E(86, 184, 10, 6), '#B88A5A') + V(E(114, 184, 10, 6), '#B88A5A');
    s += V('M58 150C58 118 78 100 100 100C122 100 142 118 142 150C142 172 124 186 100 186C76 186 58 172 58 150Z', '#D4A86E');
    s += Ln('M100 100C98 80 100 66 104 54', 4, '#5A8A2A');
    s += leaf(104, 58, 2.3, -150, '#6BCB4A') + leaf(102, 60, 2.2, -30, '#8ADB5A') + leaf(104, 54, 1.6, -95, '#5DBB4A');
    s += Fl(E(128, 22, 3), '#FFF6A8') + Fl(E(66, 30, 2.4), '#FFF6A8');
    s += eyes(100, 144, 14, 8, '#3A5A1A') + blush(100, 158, 24) + smile(100, 158, 5);
    return s;
  },
  g10: () => bird({ body: '#8A6A4A', belly: '#F2E2C4', wing: '#5DA84A', disc: '#E8D4B0', iris: '#FFB000', eyeR: 11.5, eyeGap: 21, hook: true, noBlush: true, beak: '#E8A23D',
    crestBack: both(V('M64 92L56 62L84 82Z', '#8A6A4A')),
    top: `<circle cx="79" cy="114" r="15" fill="none" stroke="${'#3A2A1A'}" stroke-width="2.6"/><circle cx="121" cy="114" r="15" fill="none" stroke="#3A2A1A" stroke-width="2.6"/>` + Ln('M94 112h12', 2.6, '#3A2A1A') + leaf(60, 146, 0.9, 120) + leaf(140, 146, 0.9, 60) }),
  g11: () => {
    INK = '#3A2A1A';
    let s = shadow(100, 188, 66);
    s += V('M56 188C60 160 62 120 70 96H130C138 120 140 160 144 188C132 182 120 186 112 178C104 186 96 186 88 178C80 186 68 182 56 188Z', '#8A6A4A');
    s += Ln('M78 110C76 130 80 150 76 176M120 112C124 132 120 156 124 176M100 140v36', 2, '#6A4A2A');
    s += both(tube('M70 120C50 116 38 102 30 86', 9, '#8A6A4A') + leaf(28, 84, 1.1, -120, '#5DBB4A'));
    s += V('M20 84C10 54 40 22 72 26C82 4 122 4 132 26C164 22 192 54 180 84C190 106 160 120 140 110C120 124 80 124 60 110C40 120 10 106 20 84Z', '#4BA85A');
    s += Fl(E(66, 52, 14, 9), '#6BCB6A', 0.8) + Fl(E(130, 46, 16, 9), '#6BCB6A', 0.8) + Fl(E(100, 30, 12, 6), '#7FDB7A', 0.8);
    s += flower(40, 70, 0.7) + flower(156, 64, 0.7, '#FFE14A') + flower(98, 18, 0.6, '#fff');
    s += `<path d="${E(84, 136, 8, 6)}" fill="#FFE14A"/><path d="${E(116, 136, 8, 6)}" fill="#FFE14A"/>` + Fl(E(84, 137, 3, 5), INK) + Fl(E(116, 137, 3, 5), INK) + Ln('M72 126l20 4M128 126l-20 4', 4) + Ln('M88 156q12 6 24 0', 2.6);
    return s;
  },
  g12: () => quad({ body: '#F7F3EA', belly: '#FFFFFF', ear: 'small', tail: 'stub', iris: '#3DBE84', nose: '#7A6A5A', ink: '#5A4A3A', eyeOpt: {},
    bodyMarks: Ln('M70 140q10-8 20 0t20 0t20 0', 2.4, '#7FCB8A'),
    headBack: both(Ln('M80 58C70 34 58 20 40 10M68 36C58 34 48 38 40 44M58 22C60 12 58 6 54 0M74 46C66 48 60 54 58 62', 7, '#8A6A4A') + Ln('M80 58C70 34 58 20 40 10M68 36C58 34 48 38 40 44M58 22C60 12 58 6 54 0M74 46C66 48 60 54 58 62', 3.4, '#C8A070'))
      + [[40, 10, '#FF9EC4'], [160, 10, '#FF9EC4'], [40, 44, '#FFFFFF'], [160, 44, '#FFFFFF'], [54, 2, '#FFE14A'], [146, 2, '#FFE14A'], [58, 62, '#FF9EC4'], [142, 62, '#FF9EC4'], [68, 34, '#FFFFFF'], [132, 34, '#FFFFFF']].map(([x, y, c]) => flower(x, y, 0.85, c)).join('') + leaf(46, 26, 0.9, 200) + leaf(154, 26, 0.9, -20),
    headMarks: Fl('M100 60L106 72L100 82L94 72Z', '#3DBE84') + Ln('M64 104q6 4 12 0M124 104q6 4 12 0', 2, '#7FCB8A'),
    top: [64, 82, 100, 118, 136].map((x, i) => flower(x, 140 + (i % 2) * 6, 0.7, i % 2 ? '#FFFFFF' : '#FF9EC4')).join('') }),

  // ===== 번개 =====
  t01: () => {
    INK = '#2A2440';
    let s = shadow(100, 187, 44);
    s += both(`<path d="${E(64, 82, 24, 16)}" transform="rotate(-30 64 82)" fill="#E8F6FF" opacity=".8" stroke="${INK}" stroke-width="2.4"/>`);
    s += Pl('M100 186L92 172H108Z', '#3B3550') + bolt(100, 192, 0.6);
    s += V(E(100, 130, 48, 46), '#FFD23D');
    s += Fl('M56 120Q100 112 144 120L146 134Q100 126 54 134Z', '#3B3550') + Fl('M60 152Q100 144 140 152L134 166Q100 158 66 166Z', '#3B3550');
    s += both(Ln('M88 86C84 70 76 62 68 60', 3) + Fl(E(66, 60, 4.5), '#FFE14A') + Ln('M66 60m-2-3l4 6', 1.4));
    s += eyes(100, 104, 18, 9, '#2A2440') + blush(100, 116, 30) + smile(100, 117, 5);
    return s;
  },
  t02: () => {
    INK = '#2A2440';
    let s = shadow(100, 187, 64);
    s += tube('M40 176C20 160 40 140 80 146C120 152 170 150 166 128C162 108 120 116 116 96', 22, '#F2C230');
    s += Ln('M40 176C20 160 40 140 80 146C120 152 170 150 166 128C162 108 120 116 116 96', 4, '#5A4AA8') ;
    s += Ln('M30 166l6-6 6 6 6-6M70 150l6-6 6 6 6-6M110 150l6-6 6 6 6-6M150 140l6-6 6 6', 2.4, '#5A4AA8');
    s += V('M86 92C82 66 100 52 118 54C138 56 148 74 142 92C136 108 104 112 86 92Z', '#F2C230');
    s += eye(108, 76, 7, '#5A4AA8') + eye(130, 76, 7, '#5A4AA8') + Ln('M110 98q10 5 20 0', 2.2);
    s += Ln('M120 104v8l-3 4M120 112l3 4', 2, '#FF5A6A') + bolt(150, 54, 0.8) + bolt(60, 128, 0.6);
    return s;
  },
  t03: () => quad({ body: '#F2EEE6', belly: '#FFFFFF', ear: 'floppy', tail: 'stub', iris: '#5A4AA8', nose: '#8A7A9A',
    behind: [[60, 140], [80, 128], [104, 126], [128, 130], [144, 144], [66, 158], [138, 160]].map(([x, y]) => V(E(x, y, 16), '#FFFFFF')).join('') + bolt(160, 130, 0.9),
    headBack: both(V('M76 66C60 40 34 44 34 64C34 80 50 82 54 72C50 62 62 56 70 74Z', '#9A8AC8')),
    top: Pl('M94 128q6 14 12 0z', '#E8E4DC', 1.8) }),
  t04: () => bird({ body: '#4B4580', belly: '#7A74B0', wing: '#353060', iris: '#FFD23D', fierce: true, noBlush: true, beak: '#3A3550', feet: '#3A3550',
    crestBack: bolt(100, 72, 1.3) + bolt(82, 80, 0.9) + bolt(118, 80, 0.9), top: bolt(170, 152, 0.8) }),
  t05: () => quad({ body: '#8A9AB8', belly: '#C8D2E2', ear: 'small', tail: 'thin', iris: '#FFD23D', fierce: true, noBlush: true, muzzleW: 26,
    bodyMarks: Fl('M74 136h12v20h-12zM94 136h12v20h-12zM114 136h12v20h-12z', '#FFE14A', 0.95) + Ln('M74 136h12v20h-12zM94 136h12v20h-12zM114 136h12v20h-12z', 1.6),
    top: V('M90 114L100 68L114 112Z', '#F2EAD8') + V('M110 100L118 82L122 102Z', '#F2EAD8') + bolt(104, 64, 0.5) }),
  t06: () => bird({ body: '#6A6AC8', belly: '#FFFFFF', wing: '#4A4AA0', iris: '#FFD23D', fierce: true, noBlush: true, hook: true, spread: true, beak: '#FFC21A',
    wingTip: bolt(10, 54, 0.8) + bolt(40, 62, 0.6),
    top: Fl('M60 104Q100 86 140 104Q132 92 100 88Q68 92 60 104Z', '#fff') }),
  t07: () => quad({ body: '#FFD23D', belly: '#FFF6D8', ear: 'round', earIn: '#E8A82A', tail: 'thin', iris: '#5A4AA8', fierce: true, noBlush: true,
    bodyMarks: [[72, 138], [88, 132], [110, 134], [128, 142], [96, 146], [118, 150]].map(([x, y]) => Fl(E(x, y, 4.5, 3.6), '#5A4AA8')).join(''),
    headMarks: [[64, 80], [136, 80], [72, 66], [128, 66], [100, 62]].map(([x, y]) => Fl(E(x, y, 3.4, 2.8), '#5A4AA8')).join(''),
    tailFx: bolt(168, 112, 1) }),
  t08: () => {
    INK = '#2A2A40';
    let s = shadow(100, 188, 60);
    s += V('M64 160h22v28H64zM114 160h22v28h-22z', '#7A8098');
    s += both(V('M40 104h22v52a11 11 0 0 1-22 0z', '#8A90A8'));
    s += V('M56 96H144V166H56Z', '#9AA0B8') + Ln('M60 100h80', 2, '#fff', 0.5);
    s += V('M80 112H120V150H80Z', '#2A2A40') + Fl('M84 138h32v8H84zM84 128h32v8H84z', '#FFE14A') + Fl('M84 118h32v8H84z', '#FFE14A', 0.35) + V('M94 106h12v6H94z', '#7A8098');
    s += V('M66 40H134V94H66Z', '#9AA0B8') + Fl('M74 56H126V80H74Z', '#2A2A40');
    s += Fl(E(88, 68, 7, 6), '#7FF0FF') + Fl(E(112, 68, 7, 6), '#7FF0FF') + Fl(E(86, 66, 2.4), '#fff') + Fl(E(110, 66, 2.4), '#fff');
    s += Ln('M100 40V24', 3) + Fl(E(100, 20, 5), '#FFE14A') + bolt(116, 18, 0.5);
    return s;
  },
  t09: () => quad({ body: '#FFFFFF', belly: '#F2F4FF', ear: 'small', tail: 'none', iris: '#5A4AA8', nose: '#C8B8E8', ink: '#4A3A7A',
    headBack: V('M60 110C40 90 44 60 64 50C60 70 66 86 78 96Z', '#FFE14A') + V('M140 110C160 90 156 60 136 50C140 70 134 86 122 96Z', '#FFE14A'),
    mane: V('M134 150C170 150 186 120 176 94C170 112 160 120 146 124Z', '#FFE14A'),
    top: V('M93 62L100 8L107 62Z', '#FFD23D') + Ln('M95 50l10-4M96 38l8-3M98 26l5-2', 1.6) + bolt(122, 22, 0.6) }),
  t10: () => {
    INK = '#2A2460';
    let s = '';
    s += Ln('M100 186C86 176 116 168 100 158C84 150 120 142 100 132', 10, '#B8B4E8', 0.8) + Ln('M100 186C86 176 116 168 100 158C84 150 120 142 100 132', 4, '#fff', 0.6);
    s += both(bolt(42, 120, 1.3) + Ln('M58 112C50 110 46 114 44 118', 3));
    s += V('M40 110C28 110 22 92 34 82C30 64 50 52 64 60C70 40 100 34 112 50C126 36 154 44 152 64C170 64 180 86 166 98C172 116 154 128 140 120C126 134 100 136 86 124C72 132 50 128 40 110Z', '#C2BEF2');
    s += Fl('M50 82C56 70 70 66 80 70C70 74 60 80 56 90Z', '#fff', 0.7);
    s += eyes(100, 94, 20, 9.5, '#FFD23D') + blush(100, 108, 32) + Ln('M92 110q8 6 16 0', 2.4);
    s += bolt(150, 150, 0.9) + bolt(56, 156, 0.7);
    return s;
  },
  t11: () => dragon({ body: '#FFD23D', belly: '#FFF2C4', wing: '#4B4590', iris: '#5A4AA8', horn: '#4B4590',
    headBack: [70, 86, 100, 114, 130].map((x, i) => V(`M${x - 6} ${52 - Math.abs(2 - i) * -2}L${x} ${34 - (i % 2) * 6}L${x + 6} ${52}Z`, '#4B4590')).join(''),
    top: Ln('M74 136l6 6-6 6M126 136l-6 6 6 6', 3, '#4B4590') + bolt(190, 124, 1) }),
  t12: () => bird({ body: '#3D4BB8', belly: '#FFE47A', wing: '#2E3A96', iris: '#FFE14A', fierce: true, noBlush: true, hook: true, spread: true, beak: '#FFC21A', ink: '#12185A',
    wingTip: bolt(8, 54, 1) + bolt(30, 60, 0.8) + bolt(50, 72, 0.6) + Ln('M20 70C34 76 46 84 58 94', 2, '#FFE47A'),
    crestBack: bolt(100, 66, 1.6) + bolt(78, 76, 1.1) + bolt(122, 76, 1.1),
    top: V('M80 82L86 66L94 76L100 60L106 76L114 66L120 82Z', '#FFE47A') + Fl(E(100, 74, 3), '#3DE0FF') }),
};

// ---------- 속성별 배경 (가로 200 × 세로 H, 지평선 hz) ----------
function bgParts(el, H, hz) {
  const P = {};
  if (el === 'fire') {
    P.far = `<rect width="200" height="${H}" fill="url(#skyFire)"/><circle cx="152" cy="${hz - 74}" r="34" fill="#FFF0B8" opacity=".55"/>`
      + `<path d="M36 ${hz}L90 ${hz - 64}Q100 ${hz - 70} 110 ${hz - 64}L164 ${hz}Z" fill="#C25440"/><path d="M90 ${hz - 64}Q100 ${hz - 58} 110 ${hz - 64}Q100 ${hz - 72} 90 ${hz - 64}Z" fill="#FFD36B"/>`
      + `<path d="M100 ${hz - 62}q-6 18-2 30q4 14-6 30" stroke="#FF9A3D" stroke-width="3" fill="none" opacity=".85"/><circle cx="96" cy="${hz - 82}" r="9" fill="#fff" opacity=".2"/><circle cx="108" cy="${hz - 96}" r="12" fill="#fff" opacity=".14"/>`;
    P.mid = `<path d="M0 ${hz - 16}Q30 ${hz - 34} 60 ${hz - 18}T120 ${hz - 14}T200 ${hz - 24}V${hz + 6}H0Z" fill="#963E35"/>`;
    P.ground = `<path d="M0 ${hz}Q100 ${hz - 10} 200 ${hz}V${H}H0Z" fill="#74302E"/><path d="M14 ${hz + 12}l18 6 14-4 20 8M118 ${hz + 18}l16-6 22 8 18-2" stroke="#FF9A3D" stroke-width="2.6" fill="none"/><path d="M14 ${hz + 12}l18 6 14-4 20 8M118 ${hz + 18}l16-6 22 8 18-2" stroke="#FFE07A" stroke-width="1" fill="none"/>`;
    P.fg = `<path d="M0 ${H}V${H - 16}Q16 ${H - 30} 32 ${H - 18}Q42 ${H - 10} 48 ${H}Z" fill="#4E1F24"/><path d="M200 ${H}V${H - 20}Q182 ${H - 32} 166 ${H - 18}Q158 ${H - 10} 152 ${H}Z" fill="#4E1F24"/>`;
  } else if (el === 'water') {
    P.far = `<rect width="200" height="${H}" fill="url(#skyWater)"/>`
      + `<path d="M24 0H54L34 ${hz}H-6Z" fill="#fff" opacity=".13"/><path d="M90 0H112L104 ${hz}H72Z" fill="#fff" opacity=".1"/><path d="M150 0H176L196 ${hz}H160Z" fill="#fff" opacity=".12"/>`
      + `<path d="M0 ${hz - 6}Q20 ${hz - 40} 40 ${hz - 12}Q56 ${hz - 32} 74 ${hz - 8}L74 ${hz}H0Z M130 ${hz}Q144 ${hz - 44} 164 ${hz - 16}Q180 ${hz - 34} 200 ${hz - 10}V${hz}Z" fill="#2E69BE" opacity=".55"/>`;
    P.mid = `<path d="M18 ${hz}V${hz - 30}M18 ${hz - 16}l-8-10M18 ${hz - 22}l8-10M178 ${hz}V${hz - 36}M178 ${hz - 18}l-10-10M178 ${hz - 26}l9-11" stroke="#FF8AA8" stroke-width="5" stroke-linecap="round" fill="none" opacity=".85"/><path d="M40 ${hz}c-6-10 6-16 0-26s6-16 0-24M160 ${hz}c6-10-6-16 0-26" stroke="#2EAA8A" stroke-width="4" fill="none" stroke-linecap="round"/>`;
    P.ground = `<path d="M0 ${hz}Q100 ${hz - 8} 200 ${hz}V${H}H0Z" fill="#A7DDF5"/><path d="M20 ${hz + 10}q14-4 28 0M120 ${hz + 14}q14-4 28 0M70 ${hz + 22}q14-4 28 0" stroke="#7FC0E8" stroke-width="2" fill="none"/>`;
    P.fg = `<path d="M6 ${H}c-6-12 6-18 0-30s6-18 0-26" stroke="#1E8A72" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M194 ${H}c6-12-6-18 0-30" stroke="#1E8A72" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M150 ${H}q8-14 22-10q10 4 6 10Z" fill="#E88AA8"/>`;
  } else if (el === 'grass') {
    P.far = `<rect width="200" height="${H}" fill="url(#skyGrass)"/><circle cx="36" cy="${Math.max(24, hz - 96)}" r="26" fill="#FFFBD8" opacity=".9"/><circle cx="36" cy="${Math.max(24, hz - 96)}" r="44" fill="#FFFBD8" opacity=".35"/>`
      + `<path d="M0 ${hz - 30}q15-26 30-6q14-24 32-2q16-22 34 0q14-26 34-4q16-20 34 2q14-18 36-2V${hz}H0Z" fill="#9CD69A"/>`;
    P.mid = `<path d="M-6 ${hz}Q4 ${hz - 40} 24 ${hz - 34}Q40 ${hz - 48} 52 ${hz - 26}Q60 ${hz - 14} 56 ${hz}Z M200 ${hz}Q206 ${hz - 44} 184 ${hz - 40}Q166 ${hz - 50} 154 ${hz - 28}Q146 ${hz - 14} 150 ${hz}Z" fill="#5FAE62"/>`;
    P.ground = `<path d="M0 ${hz}Q100 ${hz - 10} 200 ${hz}V${H}H0Z" fill="#A2DE72"/><circle cx="30" cy="${hz + 14}" r="2.4" fill="#fff"/><circle cx="62" cy="${hz + 24}" r="2.4" fill="#FFE14A"/><circle cx="150" cy="${hz + 16}" r="2.4" fill="#FF9EC4"/><circle cx="176" cy="${hz + 26}" r="2.4" fill="#fff"/>`;
    P.fg = `<path d="M0 ${H}l6-22 4 16 6-26 4 24 6-18 4 26Z M200 ${H}l-6-22-4 16-6-26-4 24-6-18-4 26Z" fill="#4E9E3E"/>`;
  } else {
    P.far = `<rect width="200" height="${H}" fill="url(#skyThunder)"/>`
      + `<path d="M120 0L108 ${hz * 0.35}H118L104 ${hz * 0.7}" stroke="#FFE57A" stroke-width="3" fill="none" opacity=".9"/><path d="M120 0L108 ${hz * 0.35}H118L104 ${hz * 0.7}" stroke="#fff" stroke-width="1" fill="none"/>`
      + `<g fill="#2E2A66"><circle cx="20" cy="8" r="26"/><circle cx="56" cy="2" r="24"/><circle cx="150" cy="4" r="26"/><circle cx="188" cy="14" r="24"/></g>`;
    P.mid = `<path d="M0 ${hz}V${hz - 26}H30L38 ${hz - 34}H62L70 ${hz - 22}V${hz}Z M130 ${hz}V${hz - 30}L140 ${hz - 40}H172L180 ${hz - 28}H200V${hz}Z" fill="#4B4685"/>`;
    P.ground = `<path d="M0 ${hz}Q100 ${hz - 10} 200 ${hz}V${H}H0Z" fill="#746EAE"/><path d="M30 ${hz + 12}l10 6 8-6 12 6M130 ${hz + 18}l12-6 10 6 14-4" stroke="#FFE57A" stroke-width="2" fill="none" opacity=".8"/>`;
    P.fg = `<path d="M0 ${H}V${H - 18}L14 ${H - 26}L30 ${H - 14}L36 ${H}Z M200 ${H}V${H - 22}L184 ${H - 30}L170 ${H - 14}L164 ${H}Z" fill="#3A3570"/>`;
  }
  return P;
}

// 떠다니는 입자 (결정적 난수로 카드마다 같은 배치)
function rng(seed) { let x = (seed * 9301 + 49297) % 233280; return () => (x = (x * 9301 + 49297) % 233280) / 233280; }
function particles(el, H, seed, n = 7) {
  const r = rng(seed);
  let s = '';
  for (let i = 0; i < n; i++) {
    const x = 8 + r() * 184, y = 8 + r() * (H * 0.7), k = 0.5 + r() * 0.7;
    if (el === 'fire') s += `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${(1.4 * k + 0.6).toFixed(1)}" fill="${r() > 0.5 ? '#FFD24A' : '#FF8A3D'}"/>`;
    else if (el === 'water') s += `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${(3 * k).toFixed(1)}" fill="#fff" fill-opacity=".18" stroke="#fff" stroke-opacity=".75" stroke-width="1.2"/>`;
    else if (el === 'grass') s += i % 2 ? `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="1.6" fill="#FFF6A8"/>` : G(`translate(${x.toFixed(1)} ${y.toFixed(1)}) rotate(${Math.round(r() * 360)}) scale(${(0.35 * k).toFixed(2)})`, '<path d="M0 0C6-7 15-7 22 0C15 7 6 7 0 0Z" fill="#7FCB5A"/>');
    else s += G(`translate(${x.toFixed(1)} ${y.toFixed(1)}) scale(${(0.35 * k).toFixed(2)})`, '<path d="M2-15L-7 2H-1L-4 15L7-3H1L5-15Z" fill="#FFE57A"/>');
  }
  return s;
}

// 속성 오라 (캐릭터 뒤 은은한 빛)
const AURA = { fire: '#FFB04A', water: '#9FE6FF', grass: '#E8FFB0', thunder: '#FFF07A' };

// ---------- 조립 ----------
const ART_CACHE = {};
const svgW = (vb, inner, par = 'xMidYMid slice') => `<svg viewBox="${vb}" preserveAspectRatio="${par}" aria-hidden="true">${inner}</svg>`;

function charSVG(id) {
  const k = 'c' + id;
  if (!ART_CACHE[k]) { INK = '#2B2140'; ART_CACHE[k] = (CHAR[id] || (() => ''))(); }
  return ART_CACHE[k];
}

// 일반 카드: 그림 칸 하나(배경 + 캐릭터 + 입자). 전설: 카드 전체를 4개 레이어로.
function artHTML(id) {
  const c = CARD_MAP[id];
  const full = c.rar === 'L';
  const k = (full ? 'F' : 'A') + id;
  if (ART_CACHE[k]) return ART_CACHE[k];
  const H = full ? 280 : 150, hz = full ? 196 : 122;
  const P = bgParts(c.el, H, hz);
  const ch = charSVG(id);
  const glow = `<circle cx="100" cy="${full ? 112 : 92}" r="${full ? 86 : 62}" fill="url(#aGlow-${c.el})"/>`;
  let html;
  if (full) {
    html = `<div class="a-l a-bg">${svgW(`0 0 200 ${H}`, P.far)}</div>`
      + `<div class="a-l a-mid">${svgW(`0 0 200 ${H}`, P.mid + P.ground + glow)}</div>`
      + `<div class="a-l a-ch">${svgW('0 0 200 200', ch, 'xMidYMax meet')}</div>`
      + `<div class="a-l a-fg">${svgW(`0 0 200 ${H}`, P.fg + particles(c.el, H, c.no, 12))}</div>`;
  } else {
    html = `<div class="a-l a-bg">${svgW(`0 0 200 ${H}`, P.far + P.mid + P.ground + glow)}</div>`
      + `<div class="a-l a-ch">${svgW('0 0 200 200', ch, 'xMidYMax meet')}</div>`
      + `<div class="a-l a-fg">${svgW(`0 0 200 ${H}`, particles(c.el, H, c.no, 6))}</div>`;
  }
  return (ART_CACHE[k] = html);
}

// 영웅/전설 테두리 장식 (카드 비율 1:1.4 그대로라 늘어나지 않음)
function ornHTML(rar) {
  const gold = rar === 'L' ? '#FFE07A' : '#F2D58A', deep = rar === 'L' ? '#B8860B' : '#7A4AD0';
  const corner = `<path d="M3 15V7Q3 3 7 3H15" fill="none" stroke="${gold}" stroke-width="1.1"/><path d="M5.5 12V8Q5.5 5.5 8 5.5H12" fill="none" stroke="${gold}" stroke-width=".6"/><path d="M3 3l3.4 0 0 3.4z" fill="${gold}"/><circle cx="9.4" cy="9.4" r="1.25" fill="${gold}" stroke="${deep}" stroke-width=".35"/>`;
  const corners = [`translate(0 0)`, `matrix(-1 0 0 1 100 0)`, `matrix(1 0 0 -1 0 140)`, `matrix(-1 0 0 -1 100 140)`].map(t => `<g transform="${t}">${corner}</g>`).join('');
  let s = `<rect x="2.2" y="2.2" width="95.6" height="135.6" rx="5" fill="none" stroke="${gold}" stroke-width=".5" opacity=".9"/>` + corners;
  if (rar === 'L') {
    s += `<path d="M42 2.4L50 .2L58 2.4L50 6.6Z" fill="${gold}" stroke="${deep}" stroke-width=".4"/><circle cx="50" cy="3.4" r="1.3" fill="#FF5A7A"/>`
      + `<path d="M.8 62L3 70L.8 78M99.2 62L97 70L99.2 78" fill="none" stroke="${gold}" stroke-width=".9"/><circle cx="2.4" cy="70" r="1" fill="#7FE8FF"/><circle cx="97.6" cy="70" r="1" fill="#7FE8FF"/>`
      + `<path d="M40 137.6L50 134.4L60 137.6" fill="none" stroke="${gold}" stroke-width=".9"/>`;
  } else {
    s += `<path d="M44 2.6L50 1L56 2.6L50 5Z" fill="${gold}"/>`;
  }
  return `<svg class="c-orn" viewBox="0 0 100 140" preserveAspectRatio="none" aria-hidden="true">${s}</svg>`;
}

// 공용 그라데이션 (문서에 한 번만)
function injectArtDefs() {
  const sky = (id, stops) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1">${stops.map(([o, c]) => `<stop offset="${o}" stop-color="${c}"/>`).join('')}</linearGradient>`;
  const defs = `<svg width="0" height="0" style="position:absolute" aria-hidden="true"><defs>
    <radialGradient id="aHl" cx=".32" cy=".24" r=".72"><stop offset="0" stop-color="#fff" stop-opacity=".62"/><stop offset=".42" stop-color="#fff" stop-opacity=".12"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
    <linearGradient id="aSh" x1="0" y1="0" x2=".25" y2="1"><stop offset=".42" stop-color="#1E1438" stop-opacity="0"/><stop offset="1" stop-color="#1E1438" stop-opacity=".36"/></linearGradient>
    ${Object.entries(AURA).map(([k, c]) => `<radialGradient id="aGlow-${k}"><stop offset="0" stop-color="${c}" stop-opacity=".75"/><stop offset=".55" stop-color="${c}" stop-opacity=".25"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></radialGradient>`).join('')}
    ${sky('skyFire', [[0, '#FF7A52'], [0.5, '#FFA95E'], [1, '#FFDB90']])}
    ${sky('skyWater', [[0, '#9CE6FF'], [0.55, '#4FA9F0'], [1, '#2C70D0']])}
    ${sky('skyGrass', [[0, '#A4E8FF'], [0.65, '#DDF8EA'], [1, '#F4FFE4']])}
    ${sky('skyThunder', [[0, '#35306E'], [0.55, '#6A5EB4'], [0.85, '#C6A6E6'], [1, '#FFE2A0']])}
  </defs></svg>`;
  document.body.insertAdjacentHTML('afterbegin', defs);
}
