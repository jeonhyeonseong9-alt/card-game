// ===== 저장 데이터 / 재화 / 일일 미션 =====

const SAVE_KEY = 'elemental-packs-save-v1';
const FREE_INTERVAL = 2 * 60 * 60 * 1000; // 무료 팩 충전 2시간
const FREE_CAP = 2;                        // 최대 2개까지 쌓임
const PACK_PRICE = 100;
// 테스트용: 게임을 열 때마다 골드를 이 값까지 채워 준다. 정식 버전에서는 0으로 바꾸면 꺼진다.
const TEST_GOLD = 50000;
// 테스트 모드: 홈에 '다음 팩 마지막 카드 등급' 선택 버튼이 나온다 (TEST_GOLD를 0으로 하면 함께 꺼짐)
const TEST_MODE = TEST_GOLD > 0;
const DECK_SIZE = 12;
const STARTER = ['f01', 'f01', 'f03', 'f03', 'f05', 'f05', 'g02', 'g02', 'g03', 'g03', 'g05', 'g05'];

const MISSIONS = [
  { id: 'open', text: '팩 2개 개봉하기',  goal: 2,  reward: { gold: 60 },   label: '🪙 60' },
  { id: 'win',  text: '대전 1회 승리하기', goal: 1,  reward: { tickets: 1 }, label: '🎫 팩 1개' },
  { id: 'play', text: '카드 15장 내기',    goal: 15, reward: { gold: 40 },   label: '🪙 40' },
];

// 수집 마일스톤 (종류 수 기준)
const MILESTONES = [
  { need: 16, tickets: 1 },
  { need: 28, tickets: 2 },
  { need: 40, tickets: 3 },
  { need: 48, tickets: 5 },
];

let S;

function todayStr() {
  const d = new Date();
  return `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;
}

function msToMidnight() {
  const d = new Date();
  const m = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1);
  return m - d;
}

function newState() {
  const coll = {};
  STARTER.forEach(id => { coll[id] = coll[id] || { n: 0, s: false }; coll[id].n++; });
  return {
    v: 1, gold: TEST_GOLD || 150, dust: 0, tickets: 3,
    freeCharge: 1, freeTs: Date.now(),
    coll, deck: [...STARTER],
    level: 1, xp: 0,
    pity: { e: 0, l: 0 },
    stats: { opened: 0, wins: 0, losses: 0, draws: 0, played: 0 },
    daily: { date: todayStr(), prog: {}, claimed: {} },
    milestones: {},
    newIds: [],
    tutorialDone: false,
  };
}

function loadState() {
  try {
    const raw = localStorage.getItem(SAVE_KEY);
    S = raw ? Object.assign(newState(), JSON.parse(raw)) : newState();
  } catch (e) {
    S = newState();
  }
  if (TEST_GOLD && S.gold < TEST_GOLD) { S.gold = TEST_GOLD; save(); }
  tickFree();
  checkDaily();
}

function save() {
  try { localStorage.setItem(SAVE_KEY, JSON.stringify(S)); } catch (e) { /* 저장 불가 환경 */ }
}

function resetSave() {
  S = newState();
  save();
}

function tickFree() {
  const now = Date.now();
  if (S.freeCharge >= FREE_CAP) { S.freeTs = now; return; }
  while (S.freeCharge < FREE_CAP && now - S.freeTs >= FREE_INTERVAL) {
    S.freeCharge++;
    S.freeTs += FREE_INTERVAL;
  }
  if (S.freeCharge >= FREE_CAP) S.freeTs = now;
}

function freeRemainMs() {
  if (S.freeCharge >= FREE_CAP) return 0;
  return Math.max(0, FREE_INTERVAL - (Date.now() - S.freeTs));
}

function checkDaily() {
  if (S.daily.date !== todayStr()) S.daily = { date: todayStr(), prog: {}, claimed: {} };
}

function addProgress(key, n = 1) {
  checkDaily();
  S.daily.prog[key] = (S.daily.prog[key] || 0) + n;
}

function owned(id) { return S.coll[id] ? S.coll[id].n : 0; }
function hasShiny(id) { return !!(S.coll[id] && S.coll[id].s); }
function playset(id) { return CARD_MAP[id].rar === 'L' ? 1 : 2; }
function uniqueOwned() { return CARDS.filter(c => owned(c.id) > 0).length; }

function xpNeed(l) { return 60 + l * 20; }
function addXp(n) {
  S.xp += n;
  let ups = 0;
  while (S.xp >= xpNeed(S.level)) {
    S.xp -= xpNeed(S.level);
    S.level++;
    S.tickets++;
    ups++;
  }
  return ups;
}

function grantReward(r) {
  if (r.gold) S.gold += r.gold;
  if (r.tickets) S.tickets += r.tickets;
  if (r.dust) S.dust += r.dust;
}
