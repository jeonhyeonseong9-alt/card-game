extends Node
# ===== 게임 데이터: 속성 / 희귀도 / 카드 / 지형 / 확률 (웹판 js/data.js 그대로) =====

const ELEMENTS := {
	"fire":    {"name": "불",   "color": Color("#FF6B3D"), "light": Color("#FFE3C9"), "deep": Color("#FF8F52")},
	"water":   {"name": "물",   "color": Color("#3D9BFF"), "light": Color("#D8EEFF"), "deep": Color("#5CA9FF")},
	"grass":   {"name": "풀",   "color": Color("#34B864"), "light": Color("#DEF6D3"), "deep": Color("#63C77B")},
	"thunder": {"name": "번개", "color": Color("#F2B300"), "light": Color("#FFF4C2"), "deep": Color("#FFC93D")},
}
const EL_ORDER := ["fire", "water", "grass", "thunder"]

const RARITY := {
	"C": {"name": "일반", "color": Color("#9AA4B5"), "dust": 5,   "craft": 40,   "order": 0},
	"U": {"name": "고급", "color": Color("#2FBF71"), "dust": 20,  "craft": 100,  "order": 1},
	"R": {"name": "희귀", "color": Color("#3D7BFF"), "dust": 50,  "craft": 400,  "order": 2},
	"E": {"name": "영웅", "color": Color("#9B5CFF"), "dust": 200, "craft": 1600, "order": 3},
	"L": {"name": "전설", "color": Color("#F0A500"), "dust": 800, "craft": 3200, "order": 4},
}
const RAR_ORDER := ["C", "U", "R", "E", "L"]

# [id, 이름, 속성, 희귀도, 비용, 파워, 능력, 수치]
const CARD_DEFS := [
	["f01", "불씨 도마뱀",     "fire", "C", 1, 2, "none", 0],
	["f02", "불꽃 참새",       "fire", "C", 1, 1, "rally", 1],
	["f03", "화염 여우",       "fire", "C", 2, 3, "none", 0],
	["f04", "숯가시 고슴도치", "fire", "C", 2, 2, "burn", 1],
	["f05", "용암 거북",       "fire", "C", 3, 5, "none", 0],
	["f06", "화산 멧돼지",     "fire", "U", 3, 3, "terrain", 3],
	["f07", "홍염 늑대",       "fire", "U", 4, 5, "burn", 1],
	["f08", "불사조 새끼",     "fire", "U", 2, 1, "late", 5],
	["f09", "화염 마도사",     "fire", "R", 4, 4, "kin", 1],
	["f10", "작열 드레이크",   "fire", "R", 5, 6, "burn", 2],
	["f11", "지옥불 키메라",   "fire", "E", 5, 5, "burn", 3],
	["f12", "태양왕 이그니스", "fire", "L", 6, 8, "burn_all", 2],

	["w01", "물방울 슬라임", "water", "C", 1, 2, "none", 0],
	["w02", "조개 수호병",   "water", "C", 1, 1, "draw", 1],
	["w03", "산호 물고기",   "water", "C", 2, 3, "none", 0],
	["w04", "수달 정찰병",   "water", "C", 2, 2, "rally", 1],
	["w05", "물개 전사",     "water", "C", 3, 5, "none", 0],
	["w06", "해파리 무희",   "water", "U", 2, 2, "surge", 1],
	["w07", "파도 돌고래",   "water", "U", 3, 3, "rally", 2],
	["w08", "문어 현자",     "water", "U", 4, 4, "draw", 2],
	["w09", "심해 고래",     "water", "R", 5, 6, "terrain", 3],
	["w10", "조류의 무녀",   "water", "R", 3, 3, "kin", 1],
	["w11", "심연의 크라켄", "water", "E", 5, 5, "aura", 2],
	["w12", "해왕 티달",     "water", "L", 6, 6, "tide", 0],

	["g01", "새싹 다람쥐",     "grass", "C", 1, 0, "grow", 1],
	["g02", "덩굴 달팽이",     "grass", "C", 1, 2, "none", 0],
	["g03", "이끼 토끼",       "grass", "C", 2, 3, "none", 0],
	["g04", "버섯 요정",       "grass", "C", 2, 1, "swarm", 1],
	["g05", "참나무 곰",       "grass", "C", 3, 5, "none", 0],
	["g06", "꽃사슴",          "grass", "U", 3, 2, "aura", 1],
	["g07", "무당벌레 군단장", "grass", "U", 3, 3, "grow", 1],
	["g08", "숲 거미",         "grass", "U", 4, 3, "swarm", 1],
	["g09", "세계수 묘목",     "grass", "R", 3, 0, "grow", 2],
	["g10", "부엉이 현자",     "grass", "R", 4, 4, "terrain", 3],
	["g11", "고대 엔트",       "grass", "E", 5, 5, "grow", 3],
	["g12", "대지모 실바",     "grass", "L", 6, 7, "kin", 2],

	["t01", "스파크 벌",          "thunder", "C", 1, 2, "none", 0],
	["t02", "전기 뱀",            "thunder", "C", 1, 1, "snipe", 2],
	["t03", "천둥 염소",          "thunder", "C", 2, 3, "none", 0],
	["t04", "폭풍 까마귀",        "thunder", "C", 2, 2, "lone", 2],
	["t05", "충전 코뿔소",        "thunder", "C", 3, 5, "none", 0],
	["t06", "뇌운 매",            "thunder", "U", 3, 2, "snipe", 3],
	["t07", "섬광 표범",          "thunder", "U", 4, 4, "lone", 3],
	["t08", "축전 골렘",          "thunder", "U", 3, 3, "terrain", 3],
	["t09", "번개 유니콘",        "thunder", "R", 4, 4, "snipe", 3],
	["t10", "폭풍 정령",          "thunder", "R", 5, 6, "lone", 3],
	["t11", "천둥룡",             "thunder", "E", 5, 5, "destroy", 0],
	["t12", "천공의 제왕 볼트라", "thunder", "L", 6, 7, "chain", 3],
]

# 대전 지형 (판마다 규칙을 바꿔 매 판을 다르게)
const TERRAINS := [
	{"id": "volcano", "name": "화산 지대",   "text": "불 카드 +2",      "el": "fire",    "tint": Color("#FFE4D4")},
	{"id": "lake",    "name": "푸른 호수",   "text": "물 카드 +2",      "el": "water",   "tint": Color("#DCEEFF")},
	{"id": "forest",  "name": "고대 숲",     "text": "풀 카드 +2",      "el": "grass",   "tint": Color("#DDF4E0")},
	{"id": "storm",   "name": "뇌운 고원",   "text": "번개 카드 +2",    "el": "thunder", "tint": Color("#FFF3C8")},
	{"id": "plain",   "name": "고요한 평원", "text": "효과 없음",                        "tint": Color("#EEF1F6")},
	{"id": "narrow",  "name": "좁은 협곡",   "text": "양쪽 2장까지",    "cap": 2,         "tint": Color("#ECE7F8")},
	{"id": "altar",   "name": "축복의 제단", "text": "모든 카드 +1",    "all": 1,         "tint": Color("#FFF0D8")},
	{"id": "swamp",   "name": "수렁 늪",     "text": "비용 4+ 카드 -2", "heavy": -2,      "tint": Color("#E7ECDF")},
]

# 팩 확률 (공개 + 천장 + 중복 방지)
const PACK_RATES := {
	"slot123": {"C": 0.70, "U": 0.26, "R": 0.04},
	"slot4":   {"U": 0.50, "R": 0.38, "E": 0.10, "L": 0.02},
	"slot5":   {"R": 0.50, "E": 0.38, "L": 0.12},
	"godSlot": {"R": 0.40, "E": 0.40, "L": 0.20},
	"shiny": 0.06,
	"god": 0.02,
	"pityE": 5,
	"pityL": 25,
}

var CARDS: Array = []        # 카드 사전 목록 (도감 순서)
var CARD_MAP: Dictionary = {}

func _init() -> void:
	var i := 0
	for d in CARD_DEFS:
		i += 1
		var c := {"id": d[0], "name": d[1], "el": d[2], "rar": d[3], "cost": d[4], "pow": d[5], "ab": d[6], "val": d[7], "no": i}
		CARDS.append(c)
		CARD_MAP[c.id] = c

func card(id: String) -> Dictionary:
	return CARD_MAP[id]

func rar_order(r: String) -> int:
	return RARITY[r].order

# 카드 능력 설명 (RichTextLabel BBCode)
func ability_text(c: Dictionary) -> String:
	var v: int = c.val
	var el: String = ELEMENTS[c.el].name
	match c.ab:
		"rally":    return "[b]등장[/b] 이 지역의 다른 아군 카드 파워 +%d" % v
		"kin":      return "[b]등장[/b] 모든 지역의 다른 아군 %s 카드 파워 +%d" % [el, v]
		"burn":     return "[b]등장[/b] 이 지역의 적 카드 전부 파워 -%d" % v
		"burn_all": return "[b]등장[/b] 모든 지역의 적 카드 전부 파워 -%d" % v
		"draw":     return "[b]등장[/b] 카드 %d장 드로우" % v
		"surge":    return "[b]등장[/b] 다음 턴 에너지 +%d" % v
		"terrain":  return "[b]등장[/b] 이 지역 지형이 %s 속성이면 파워 +%d" % [el, v]
		"late":     return "[b]등장[/b] 마지막 턴에 내면 파워 +%d" % v
		"snipe":    return "[b]등장[/b] 이 지역에서 가장 강한 적 파워 -%d" % v
		"chain":    return "[b]등장[/b] 모든 지역에서 각각 가장 강한 적 파워 -%d" % v
		"lone":     return "[b]등장[/b] 이 지역에 다른 아군이 없으면 파워 +%d" % v
		"swarm":    return "[b]등장[/b] 이 지역의 다른 아군 1장당 파워 +%d" % v
		"destroy":  return "[b]등장[/b] 이 지역에서 가장 약한 적 카드 1장 파괴"
		"tide":     return "[b]등장[/b] 이 지역의 다른 아군 카드 파워 2배"
		"grow":     return "[b]턴 종료[/b] 파워 +%d" % v
		"aura":     return "[b]지속[/b] 이 지역의 다른 아군 카드 파워 +%d" % v
	return "[color=#A3A8C3]능력 없음 · 기본 능력치가 높아요[/color]"

# 지형 아이콘 대신 쓰는 속성 (아이콘 파일이 있는 경우)
func terrain_icon_el(t: Dictionary) -> String:
	return t.get("el", "")
