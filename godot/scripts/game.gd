extends Node
# ===== 저장 데이터 / 재화 / 일일 미션 / 팩 확률 (웹판 js/state.js + pack.js 규칙) =====

signal changed  # 재화·컬렉션이 바뀌면 상단바 등을 다시 그린다

const SAVE_PATH := "user://save.json"
const FREE_INTERVAL := 2 * 60 * 60 * 1000  # 무료 팩 충전 2시간 (ms)
const FREE_CAP := 2
const PACK_PRICE := 100
# 테스트용: 게임을 열 때마다 골드를 이 값까지 채워 준다. 정식 버전에서는 0으로.
const TEST_GOLD := 50000
const TEST_MODE := TEST_GOLD > 0
const DECK_SIZE := 12
const STARTER := ["f01", "f01", "f03", "f03", "f05", "f05", "g02", "g02", "g03", "g03", "g05", "g05"]

const MISSIONS := [
	{"id": "open", "text": "팩 2개 개봉하기",  "goal": 2,  "reward": {"gold": 60}},
	{"id": "win",  "text": "대전 1회 승리하기", "goal": 1,  "reward": {"tickets": 1}},
	{"id": "play", "text": "카드 15장 내기",    "goal": 15, "reward": {"gold": 40}},
]
const MILESTONES := [
	{"need": 16, "tickets": 1},
	{"need": 28, "tickets": 2},
	{"need": 40, "tickets": 3},
	{"need": 48, "tickets": 5},
]

var S: Dictionary = {}
var no_save := false  # 테스트 실행 중에는 저장하지 않음

func _ready() -> void:
	load_state()

static func now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)

static func today_str() -> String:
	var d := Time.get_date_dict_from_system()
	return "%d-%d-%d" % [d.year, d.month, d.day]

static func ms_to_midnight() -> int:
	var t := Time.get_time_dict_from_system()
	return ((23 - t.hour) * 3600 + (59 - t.minute) * 60 + (60 - t.second)) * 1000

func new_state() -> Dictionary:
	var coll := {}
	for id in STARTER:
		if not coll.has(id):
			coll[id] = {"n": 0, "s": false}
		coll[id].n += 1
	return {
		"v": 1, "gold": TEST_GOLD if TEST_GOLD > 0 else 150, "dust": 0, "tickets": 3,
		"freeCharge": 1, "freeTs": now_ms(),
		"coll": coll, "deck": STARTER.duplicate(),
		"level": 1, "xp": 0,
		"pity": {"e": 0, "l": 0},
		"stats": {"opened": 0, "wins": 0, "losses": 0, "draws": 0, "played": 0},
		"daily": {"date": today_str(), "prog": {}, "claimed": {}},
		"milestones": {},
		"newIds": [],
		"testLast": "",
	}

# JSON은 숫자를 모두 float로 돌려주므로 정수로 되돌린다
static func _intify(v):
	if v is float and v == floor(v) and abs(v) < 9.0e15:
		return int(v)
	if v is Dictionary:
		for k in v.keys():
			v[k] = _intify(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _intify(v[i])
	return v

func load_state() -> void:
	S = new_state()
	if FileAccess.file_exists(SAVE_PATH):
		var raw = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if raw is Dictionary:
			raw = _intify(raw)
			for k in raw:
				S[k] = raw[k]
	if TEST_GOLD > 0 and S.gold < TEST_GOLD:
		S.gold = TEST_GOLD
		save()
	tick_free()
	check_daily()

func save() -> void:
	if no_save:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(S))

func reset_save() -> void:
	S = new_state()
	save()
	changed.emit()

# ---------- 무료 팩 / 일일 미션 ----------
func tick_free() -> void:
	var now := now_ms()
	if S.freeCharge >= FREE_CAP:
		S.freeTs = now
		return
	while S.freeCharge < FREE_CAP and now - S.freeTs >= FREE_INTERVAL:
		S.freeCharge += 1
		S.freeTs += FREE_INTERVAL
	if S.freeCharge >= FREE_CAP:
		S.freeTs = now

func free_remain_ms() -> int:
	if S.freeCharge >= FREE_CAP:
		return 0
	return maxi(0, FREE_INTERVAL - (now_ms() - S.freeTs))

func check_daily() -> void:
	if S.daily.date != today_str():
		S.daily = {"date": today_str(), "prog": {}, "claimed": {}}

func add_progress(key: String, n: int = 1) -> void:
	check_daily()
	S.daily.prog[key] = int(S.daily.prog.get(key, 0)) + n

func mission_prog(id: String) -> int:
	return int(S.daily.prog.get(id, 0))

func mission_claimable() -> bool:
	check_daily()
	for m in MISSIONS:
		if not S.daily.claimed.get(m.id, false) and mission_prog(m.id) >= m.goal:
			return true
	return false

func claim_mission(id: String) -> bool:
	for m in MISSIONS:
		if m.id == id and not S.daily.claimed.get(id, false) and mission_prog(id) >= m.goal:
			S.daily.claimed[id] = true
			grant_reward(m.reward)
			save()
			changed.emit()
			return true
	return false

func milestone_claimable() -> bool:
	var u := unique_owned()
	for i in MILESTONES.size():
		if not S.milestones.get(str(i), false) and u >= MILESTONES[i].need:
			return true
	return false

func claim_milestone(i: int) -> bool:
	var m: Dictionary = MILESTONES[i]
	if S.milestones.get(str(i), false) or unique_owned() < m.need:
		return false
	S.milestones[str(i)] = true
	S.tickets += m.tickets
	save()
	changed.emit()
	return true

# ---------- 컬렉션 ----------
func owned(id: String) -> int:
	return int(S.coll[id].n) if S.coll.has(id) else 0

func has_shiny(id: String) -> bool:
	return S.coll.has(id) and bool(S.coll[id].s)

func playset(id: String) -> int:
	return 1 if Data.CARD_MAP[id].rar == "L" else 2

func unique_owned() -> int:
	var n := 0
	for c in Data.CARDS:
		if owned(c.id) > 0:
			n += 1
	return n

static func xp_need(l: int) -> int:
	return 60 + l * 20

func add_xp(n: int) -> int:
	S.xp += n
	var ups := 0
	while S.xp >= xp_need(S.level):
		S.xp -= xp_need(S.level)
		S.level += 1
		S.tickets += 1
		ups += 1
	return ups

func grant_reward(r: Dictionary) -> void:
	S.gold += int(r.get("gold", 0))
	S.tickets += int(r.get("tickets", 0))
	S.dust += int(r.get("dust", 0))

func craft_card(id: String) -> bool:
	var r: Dictionary = Data.RARITY[Data.CARD_MAP[id].rar]
	if owned(id) >= playset(id) or S.dust < r.craft:
		return false
	S.dust -= r.craft
	if not S.coll.has(id):
		S.coll[id] = {"n": 0, "s": false}
	S.coll[id].n += 1
	save()
	changed.emit()
	return true

# 분해: 덱에 넣은 수가 보유 수를 넘으면 덱에서도 1장 뺀다. 덱에서 빠졌으면 true
func dust_card(id: String) -> bool:
	var e = S.coll.get(id)
	if e == null or e.n <= 0:
		return false
	e.n -= 1
	if e.n == 0:
		e.s = false
	S.dust += Data.RARITY[Data.CARD_MAP[id].rar].dust
	var removed := false
	if S.deck.count(id) > e.n:
		S.deck.erase(id)
		removed = true
	save()
	changed.emit()
	return removed

# ---------- 팩 ----------
func can_open_pack() -> bool:
	tick_free()
	return S.freeCharge > 0 or S.tickets > 0

func pack_count() -> int:
	tick_free()
	return S.freeCharge + S.tickets

func consume_pack() -> bool:
	tick_free()
	if S.freeCharge > 0:
		if S.freeCharge >= FREE_CAP:
			S.freeTs = now_ms()
		S.freeCharge -= 1
		return true
	if S.tickets > 0:
		S.tickets -= 1
		return true
	return false

func buy_pack(n: int) -> bool:
	if S.gold < PACK_PRICE * n:
		return false
	S.gold -= PACK_PRICE * n
	S.tickets += n
	save()
	changed.emit()
	return true

static func roll_w(w: Dictionary) -> String:
	var r := randf()
	var acc := 0.0
	for k in w:
		acc += w[k]
		if r < acc:
			return k
	return w.keys()[-1]

# 중복 방지: 덱 최대 수량을 못 채운 카드를 먼저 뽑는다
func pick_card(rar: String) -> Dictionary:
	var pool := Data.CARDS.filter(func(c): return c.rar == rar)
	var not_full := pool.filter(func(c): return owned(c.id) < playset(c.id))
	var src: Array = not_full if not_full.size() > 0 else pool
	return src[randi() % src.size()]

func grant_card(id: String, shiny: bool) -> Dictionary:
	if not S.coll.has(id):
		S.coll[id] = {"n": 0, "s": false}
	var e: Dictionary = S.coll[id]
	var is_new: bool = e.n == 0
	var full: bool = e.n >= playset(id)
	var dust := 0
	var new_shiny := false
	if not full:
		e.n += 1
	if shiny and not e.s:
		e.s = true
		new_shiny = true
	elif full:
		dust = Data.RARITY[Data.CARD_MAP[id].rar].dust * (4 if shiny else 1)
	S.dust += dust
	if is_new and not S.newIds.has(id):
		S.newIds.append(id)
	return {"id": id, "shiny": shiny, "isNew": is_new, "newShiny": new_shiny, "dust": dust}

func open_pack() -> Dictionary:
	var R: Dictionary = Data.PACK_RATES
	var god: bool = randf() < R.god
	var rars: Array = []
	if god:
		for i in 5:
			rars.append(roll_w(R.godSlot))
		if not (rars.has("E") or rars.has("L")):
			rars[4] = "E"
	else:
		rars = [roll_w(R.slot123), roll_w(R.slot123), roll_w(R.slot123), roll_w(R.slot4), roll_w(R.slot5)]
	var pity_hit := ""
	var has_l := rars.has("L")
	var has_e := has_l or rars.has("E")
	if not has_l and S.pity.l + 1 >= R.pityL:
		rars[4] = "L"
		pity_hit = "L"
	elif not has_e and S.pity.e + 1 >= R.pityE:
		rars[4] = "E"
		pity_hit = "E"
	# 테스트: 마지막 카드 등급 고정 (다른 칸은 그 등급을 넘지 않게)
	var force: String = S.get("testLast", "") if TEST_MODE else ""
	if force != "" and Data.RARITY.has(force):
		var ord: int = Data.RARITY[force].order
		for i in rars.size():
			if Data.RARITY[rars[i]].order > ord:
				rars[i] = force
		rars[4] = force
	S.pity.l = 0 if rars.has("L") else S.pity.l + 1
	S.pity.e = 0 if (rars.has("E") or rars.has("L")) else S.pity.e + 1

	var cards: Array = []
	for r in rars:
		cards.append(grant_card(pick_card(r).id, randf() < R.shiny))
	# 가장 좋은 카드가 마지막에 나오도록 (등급 → 반짝이 순 오름차순)
	var score := func(c): return Data.RARITY[Data.CARD_MAP[c.id].rar].order * 2 + (1 if c.shiny else 0)
	cards.sort_custom(func(a, b): return score.call(a) < score.call(b))
	S.stats.opened += 1
	add_progress("open")
	save()
	changed.emit()
	return {"cards": cards, "god": god, "pityHit": pity_hit}

func pity_text() -> String:
	return "영웅 확정까지 [b]%d[/b]팩 · 전설 확정까지 [b]%d[/b]팩" % [
		Data.PACK_RATES.pityE - S.pity.e, Data.PACK_RATES.pityL - S.pity.l]

# ---------- 덱 ----------
func deck_add(id: String) -> String:
	if S.deck.size() >= DECK_SIZE:
		return "덱이 가득 찼어요 (%d장)" % DECK_SIZE
	if S.deck.count(id) >= mini(owned(id), playset(id)):
		return "더 넣을 수 있는 카드가 없어요"
	S.deck.append(id)
	save()
	changed.emit()
	return ""

func deck_remove(id: String) -> void:
	S.deck.erase(id)
	save()
	changed.emit()

func clear_deck() -> void:
	S.deck = []
	save()
	changed.emit()

static func card_score(c: Dictionary) -> float:
	return c.pow + Data.RARITY[c.rar].order * 1.6 + (1.0 if c.ab != "none" else 0.0) - c.cost * 0.4

func auto_deck() -> void:
	var el_score := {}
	for c in Data.CARDS:
		if owned(c.id) > 0:
			el_score[c.el] = el_score.get(c.el, 0.0) + mini(owned(c.id), playset(c.id)) * (1 + Data.RARITY[c.rar].order)
	var els := el_score.keys()
	els.sort_custom(func(a, b): return el_score[a] > el_score[b])
	var top := els.slice(0, 2)
	var pool: Array = []
	for c in Data.CARDS:
		for k in mini(owned(c.id), playset(c.id)):
			pool.append(c)
	var by_score := func(a, b): return card_score(a) > card_score(b)
	var prim := pool.filter(func(c): return top.has(c.el))
	prim.sort_custom(by_score)
	var rest := pool.filter(func(c): return not top.has(c.el))
	rest.sort_custom(by_score)
	var deck: Array = []
	# 비용 곡선 목표: 1코 2 · 2코 3 · 3코 3 · 4코 2 · 5코 1 · 6코 1
	var CURVE := {1: 2, 2: 3, 3: 3, 4: 2, 5: 1, 6: 1}
	var try_add := func(list: Array, respect: bool):
		for c in list:
			if deck.size() >= DECK_SIZE:
				return
			if respect and deck.filter(func(x): return x.cost == c.cost).size() >= CURVE[c.cost]:
				continue
			if deck.count(c) < pool.count(c):
				deck.append(c)
	try_add.call(prim, true)
	try_add.call(rest, true)
	try_add.call(prim + rest, false)
	S.deck = deck.map(func(c): return c.id)
	save()
	changed.emit()
