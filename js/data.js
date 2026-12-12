// ===== 게임 데이터: 속성 / 희귀도 / 카드 / 지형 / 확률 =====

const ELEMENTS = {
  fire: {
    name: '불', icon: '🔥', color: '#FF6B3D', light: '#FFE3C9', deep: '#FF8F52',
    pattern: '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40" fill="#fff" fill-opacity=".3"><path d="M10 3c.7 2.3 3.4 3.5 3.4 6.9a3.4 3.4 0 0 1-6.8 0c0-1.4.7-2.4 1.4-3.2.1 1.2.7 1.9 1.5 2.2-.7-1.9-.4-4 .5-5.9z"/><path d="M30 23c.7 2.3 3.4 3.5 3.4 6.9a3.4 3.4 0 0 1-6.8 0c0-1.4.7-2.4 1.4-3.2.1 1.2.7 1.9 1.5 2.2-.7-1.9-.4-4 .5-5.9z"/></svg>',
  },
  water: {
    name: '물', icon: '💧', color: '#3D9BFF', light: '#D8EEFF', deep: '#5CA9FF',
    pattern: '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40" fill="none" stroke="#fff" stroke-opacity=".38" stroke-width="2" stroke-linecap="round"><path d="M2 12c4-4 8-4 12 0s8 4 12 0 8-4 12 0"/><path d="M2 32c4-4 8-4 12 0s8 4 12 0 8-4 12 0"/></svg>',
  },
  grass: {
    name: '풀', icon: '🌿', color: '#34B864', light: '#DEF6D3', deep: '#63C77B',
    pattern: '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40" fill="#fff" fill-opacity=".32"><path d="M5 17C4.6 10 8.6 5.6 16 5c.4 7.4-3.8 11.6-11 12z"/><path d="M25 37c-.4-7 3.6-11.4 11-12 .4 7.4-3.8 11.6-11 12z"/></svg>',
  },
  thunder: {
    name: '번개', icon: '⚡', color: '#F2B300', light: '#FFF4C2', deep: '#FFC93D',
    pattern: '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40" fill="#fff" fill-opacity=".4"><path d="M11 2L5 11h4l-1 7 6-9h-4z"/><path d="M31 22l-6 9h4l-1 7 6-9h-4z"/></svg>',
  },
};

const RARITY = {
  C: { name: '일반', color: '#9AA4B5', dust: 5,   craft: 40,   order: 0 },
  U: { name: '고급', color: '#2FBF71', dust: 20,  craft: 100,  order: 1 },
  R: { name: '희귀', color: '#3D7BFF', dust: 50,  craft: 400,  order: 2 },
  E: { name: '영웅', color: '#9B5CFF', dust: 200, craft: 1600, order: 3 },
  L: { name: '전설', color: '#F0A500', dust: 800, craft: 3200, order: 4 },
};

// [id, 이름, 속성, 희귀도, 비용, 파워, 능력, 수치, 그림]
// 속성별 플레이 성향
//  불: 적 약화(burn)·막판 한 방(late)   물: 드로우·에너지·아군 강화(지원형)
//  풀: 성장(grow)·물량(swarm)·오라      번개: 저격(snipe)·고독(lone)·파괴
const CARD_DEFS = [
  ['f01', '불씨 도마뱀',     'fire', 'C', 1, 2, 'none', 0, '🦎'],
  ['f02', '불꽃 참새',       'fire', 'C', 1, 1, 'rally', 1, '🐦'],
  ['f03', '화염 여우',       'fire', 'C', 2, 3, 'none', 0, '🦊'],
  ['f04', '숯가시 고슴도치', 'fire', 'C', 2, 2, 'burn', 1, '🦔'],
  ['f05', '용암 거북',       'fire', 'C', 3, 5, 'none', 0, '🐢'],
  ['f06', '화산 멧돼지',     'fire', 'U', 3, 3, 'terrain', 3, '🐗'],
  ['f07', '홍염 늑대',       'fire', 'U', 4, 5, 'burn', 1, '🐺'],
  ['f08', '불사조 새끼',     'fire', 'U', 2, 1, 'late', 5, '🐣'],
  ['f09', '화염 마도사',     'fire', 'R', 4, 4, 'kin', 1, '🧙'],
  ['f10', '작열 드레이크',   'fire', 'R', 5, 6, 'burn', 2, '🐉'],
  ['f11', '지옥불 키메라',   'fire', 'E', 5, 5, 'burn', 3, '🦁'],
  ['f12', '태양왕 이그니스', 'fire', 'L', 6, 8, 'burn_all', 2, '☀️'],

  ['w01', '물방울 슬라임', 'water', 'C', 1, 2, 'none', 0, '🫧'],
  ['w02', '조개 수호병',   'water', 'C', 1, 1, 'draw', 1, '🐚'],
  ['w03', '산호 물고기',   'water', 'C', 2, 3, 'none', 0, '🐠'],
  ['w04', '수달 정찰병',   'water', 'C', 2, 2, 'rally', 1, '🦦'],
  ['w05', '물개 전사',     'water', 'C', 3, 5, 'none', 0, '🦭'],
  ['w06', '해파리 무희',   'water', 'U', 2, 2, 'surge', 1, '🪼'],
  ['w07', '파도 돌고래',   'water', 'U', 3, 3, 'rally', 2, '🐬'],
  ['w08', '문어 현자',     'water', 'U', 4, 4, 'draw', 2, '🐙'],
  ['w09', '심해 고래',     'water', 'R', 5, 6, 'terrain', 3, '🐋'],
  ['w10', '조류의 무녀',   'water', 'R', 3, 3, 'kin', 1, '🧜'],
  ['w11', '심연의 크라켄', 'water', 'E', 5, 5, 'aura', 2, '🦑'],
  ['w12', '해왕 티달',     'water', 'L', 6, 6, 'tide', 0, '🔱'],

  ['g01', '새싹 다람쥐',     'grass', 'C', 1, 0, 'grow', 1, '🐿️'],
  ['g02', '덩굴 달팽이',     'grass', 'C', 1, 2, 'none', 0, '🐌'],
  ['g03', '이끼 토끼',       'grass', 'C', 2, 3, 'none', 0, '🐇'],
  ['g04', '버섯 요정',       'grass', 'C', 2, 1, 'swarm', 1, '🍄'],
  ['g05', '참나무 곰',       'grass', 'C', 3, 5, 'none', 0, '🐻'],
  ['g06', '꽃사슴',          'grass', 'U', 3, 2, 'aura', 1, '🦌'],
  ['g07', '무당벌레 군단장', 'grass', 'U', 3, 3, 'grow', 1, '🐞'],
  ['g08', '숲 거미',         'grass', 'U', 4, 3, 'swarm', 1, '🕷️'],
  ['g09', '세계수 묘목',     'grass', 'R', 3, 0, 'grow', 2, '🌱'],
  ['g10', '부엉이 현자',     'grass', 'R', 4, 4, 'terrain', 3, '🦉'],
  ['g11', '고대 엔트',       'grass', 'E', 5, 5, 'grow', 3, '🌳'],
  ['g12', '대지모 실바',     'grass', 'L', 6, 7, 'kin', 2, '🌸'],

  ['t01', '스파크 벌',         'thunder', 'C', 1, 2, 'none', 0, '🐝'],
  ['t02', '전기 뱀',           'thunder', 'C', 1, 1, 'snipe', 2, '🐍'],
  ['t03', '천둥 염소',         'thunder', 'C', 2, 3, 'none', 0, '🐐'],
  ['t04', '폭풍 까마귀',       'thunder', 'C', 2, 2, 'lone', 2, '🐦‍⬛'],
  ['t05', '충전 코뿔소',       'thunder', 'C', 3, 5, 'none', 0, '🦏'],
  ['t06', '뇌운 매',           'thunder', 'U', 3, 2, 'snipe', 3, '🦅'],
  ['t07', '섬광 표범',         'thunder', 'U', 4, 4, 'lone', 3, '🐆'],
  ['t08', '축전 골렘',         'thunder', 'U', 3, 3, 'terrain', 3, '🤖'],
  ['t09', '번개 유니콘',       'thunder', 'R', 4, 4, 'snipe', 3, '🦄'],
  ['t10', '폭풍 정령',         'thunder', 'R', 5, 6, 'lone', 3, '🌪️'],
  ['t11', '천둥룡',            'thunder', 'E', 5, 5, 'destroy', 0, '🦖'],
  ['t12', '천공의 제왕 볼트라', 'thunder', 'L', 6, 7, 'chain', 3, '🌩️'],
];

const CARDS = CARD_DEFS.map(([id, name, el, rar, cost, pow, ab, val, emoji], i) =>
  ({ id, name, el, rar, cost, pow, ab, val, emoji, no: i + 1 }));
const CARD_MAP = Object.fromEntries(CARDS.map(c => [c.id, c]));

function abilityText(c) {
  const v = c.val, el = ELEMENTS[c.el].name;
  switch (c.ab) {
    case 'rally':    return `<b>등장</b> 이 지역의 다른 아군 카드 파워 +${v}`;
    case 'kin':      return `<b>등장</b> 모든 지역의 다른 아군 ${el} 카드 파워 +${v}`;
    case 'burn':     return `<b>등장</b> 이 지역의 적 카드 전부 파워 -${v}`;
    case 'burn_all': return `<b>등장</b> 모든 지역의 적 카드 전부 파워 -${v}`;
    case 'draw':     return `<b>등장</b> 카드 ${v}장 드로우`;
    case 'surge':    return `<b>등장</b> 다음 턴 에너지 +${v}`;
    case 'terrain':  return `<b>등장</b> 이 지역 지형이 ${el} 속성이면 파워 +${v}`;
    case 'late':     return `<b>등장</b> 마지막 턴에 내면 파워 +${v}`;
    case 'snipe':    return `<b>등장</b> 이 지역에서 가장 강한 적 파워 -${v}`;
    case 'chain':    return `<b>등장</b> 모든 지역에서 각각 가장 강한 적 파워 -${v}`;
    case 'lone':     return `<b>등장</b> 이 지역에 다른 아군이 없으면 파워 +${v}`;
    case 'swarm':    return `<b>등장</b> 이 지역의 다른 아군 1장당 파워 +${v}`;
    case 'destroy':  return `<b>등장</b> 이 지역에서 가장 약한 적 카드 1장 파괴`;
    case 'tide':     return `<b>등장</b> 이 지역의 다른 아군 카드 파워 2배`;
    case 'grow':     return `<b>턴 종료</b> 파워 +${v}`;
    case 'aura':     return `<b>지속</b> 이 지역의 다른 아군 카드 파워 +${v}`;
    default:         return '<i>능력 없음 · 기본 능력치가 높아요</i>';
  }
}

// 대전 지형 (판마다 규칙을 바꿔 매 판을 다르게)
const TERRAINS = [
  { id: 'volcano', name: '화산 지대',   icon: '🌋', text: '불 카드 +2',   el: 'fire',    tint: '#FFE4D4' },
  { id: 'lake',    name: '푸른 호수',   icon: '🌊', text: '물 카드 +2',   el: 'water',   tint: '#DCEEFF' },
  { id: 'forest',  name: '고대 숲',     icon: '🌲', text: '풀 카드 +2',   el: 'grass',   tint: '#DDF4E0' },
  { id: 'storm',   name: '뇌운 고원',   icon: '⛈️', text: '번개 카드 +2', el: 'thunder', tint: '#FFF3C8' },
  { id: 'plain',   name: '고요한 평원', icon: '🏞️', text: '효과 없음',                    tint: '#EEF1F6' },
  { id: 'narrow',  name: '좁은 협곡',   icon: '🏔️', text: '양쪽 2장까지', cap: 2,         tint: '#ECE7F8' },
  { id: 'altar',   name: '축복의 제단', icon: '⛩️', text: '모든 카드 +1', all: 1,         tint: '#FFF0D8' },
  { id: 'swamp',   name: '수렁 늪',     icon: '🪵', text: '비용 4+ 카드 -2', heavy: -2,   tint: '#E7ECDF' },
];

// 팩 확률 (공개 + 천장 + 중복 방지)
// v3.1 상향: 팩당 전설 약 5.5% → 약 14%, 영웅 이상 약 27% → 약 50%
const PACK_RATES = {
  slot123: { C: 0.70, U: 0.26, R: 0.04 },
  slot4:   { U: 0.50, R: 0.38, E: 0.10, L: 0.02 },
  slot5:   { R: 0.50, E: 0.38, L: 0.12 },
  godSlot: { R: 0.40, E: 0.40, L: 0.20 },
  shiny: 0.06,
  god: 0.02,
  pityE: 5,
  pityL: 25,
};
