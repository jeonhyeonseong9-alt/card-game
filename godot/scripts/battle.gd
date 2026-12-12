class_name Battle
extends RefCounted
# ===== 대전 규칙: 3개 지역 쟁탈, 6턴, 동시 공개 (웹판 js/battle.js) =====

signal updated
signal finished(result: Dictionary)

const MAX_TURN := 6
const LANE_CAP := 4
const HAND_MAX := 7
static var uid_seq := 0

var turn := 0
var ai: Dictionary
var lanes: Array = []      # [{t, cards: [[나], [상대]]}]
var hands: Array = [[], []]
var decks: Array = [[], []]
var energy := [0, 0]
var surge := [0, 0]
var staged: Array = []     # [{inst, lane}]
var ai_staged: Array = []
var busy := false
var over := false
var sel := -1
var fx := {}               # uid -> {text, kind, until}
var msg := ""
var played := 0
var result: Dictionary = {}

static func mk_inst(id: String, side: int) -> Dictionary:
	uid_seq += 1
	return {"uid": uid_seq, "id": id, "side": side, "buff": 0, "costMod": 0, "revealed": false, "justRevealed": 0}

static func build_ai_deck() -> Dictionary:
	var all_els: Array = Data.EL_ORDER.duplicate()
	all_els.shuffle()
	var els := all_els.slice(0, 1 if randf() < 0.5 else 2)
	var lvl: int = Game.S.level
	var allowed := ["C", "U"] if lvl < 3 else (["C", "U", "R"] if lvl < 6 else ["C", "U", "R", "E", "L"])
	var pool := Data.CARDS.filter(func(c): return els.has(c.el) and allowed.has(c.rar))
	var deck: Array = []
	var cnt := {}
	var guard := 0
	while deck.size() < Game.DECK_SIZE and guard < 1000:
		guard += 1
		var c: Dictionary = pool[randi() % pool.size()]
		if cnt.get(c.id, 0) < Game.playset(c.id):
			cnt[c.id] = cnt.get(c.id, 0) + 1
			deck.append(c.id)
	var titles := ["견습", "숙련된", "베테랑", "마스터"]
	var tier := mini(titles.size() - 1, (lvl - 1) / 3)
	var names := els.map(func(e): return Data.ELEMENTS[e].name)
	return {"deck": deck, "els": els, "tier": tier, "name": "%s %s 조련사" % [titles[tier], "·".join(names)]}

func _init(ai_deck: Dictionary) -> void:
	ai = ai_deck
	var ter: Array = Data.TERRAINS.duplicate()
	ter.shuffle()
	for t in ter.slice(0, 3):
		lanes.append({"t": t, "cards": [[], []]})
	var d0: Array = Game.S.deck.map(func(id): return mk_inst(id, 0))
	var d1: Array = ai.deck.map(func(id): return mk_inst(id, 1))
	d0.shuffle()
	d1.shuffle()
	decks = [d0, d1]
	draw_cards(0, 3)
	draw_cards(1, 3)
	start_turn()

static func inst_cost(i: Dictionary) -> int:
	return maxi(0, Data.CARD_MAP[i.id].cost + i.costMod)

func lane_cap(L: Dictionary) -> int:
	return L.t.get("cap", LANE_CAP)

func eff_power(inst: Dictionary, li: int, side: int) -> int:
	var c: Dictionary = Data.CARD_MAP[inst.id]
	var L: Dictionary = lanes[li]
	var t: Dictionary = L.t
	var p: int = c.pow + inst.buff
	if t.get("el", "") == c.el:
		p += 2
	p += t.get("all", 0)
	if t.has("heavy") and c.cost >= 4:
		p += t.heavy
	for o in L.cards[side]:
		if o != inst and o.revealed and Data.CARD_MAP[o.id].ab == "aura":
			p += Data.CARD_MAP[o.id].val
	return maxi(0, p)

# 속성 공명: 한 지역에 같은 속성 아군 3장 이상이면 지역 파워 +3
func resonance(li: int, side: int) -> String:
	var cnt := {}
	for o in lanes[li].cards[side]:
		if o.revealed:
			var el: String = Data.CARD_MAP[o.id].el
			cnt[el] = cnt.get(el, 0) + 1
			if cnt[el] >= 3:
				return el
	return ""

func lane_total(li: int, side: int) -> int:
	var sum := 0
	for o in lanes[li].cards[side]:
		if o.revealed:
			sum += eff_power(o, li, side)
	if resonance(li, side) != "":
		sum += 3
	return sum

func draw_cards(side: int, n: int) -> void:
	for k in n:
		if decks[side].is_empty() or hands[side].size() >= HAND_MAX:
			return
		hands[side].append(decks[side].pop_back())

func start_turn() -> void:
	turn += 1
	for s in [0, 1]:
		energy[s] = turn + surge[s]
		surge[s] = 0
		draw_cards(s, 1)
	staged = []
	sel = -1
	if turn == MAX_TURN:
		msg = "마지막 턴! 남은 에너지를 모두 쓰세요"
	else:
		msg = "턴 %d · %s 먼저 공개돼요" % [turn, "내 카드가" if turn % 2 == 1 else "상대 카드가"]

# ---------- 플레이어 조작 ----------
func select(uid: int) -> void:
	if busy or over:
		return
	sel = -1 if sel == uid else uid
	updated.emit()

func find_hand(uid: int) -> Dictionary:
	for i in hands[0]:
		if i.uid == uid:
			return i
	return {}

# 성공하면 "" · 실패하면 알림 문구
func stage(uid: int, li: int) -> String:
	if busy or over:
		return ""
	var inst := find_hand(uid)
	if inst.is_empty():
		return ""
	var L: Dictionary = lanes[li]
	if inst_cost(inst) > energy[0]:
		return "에너지가 부족해요"
	if L.cards[0].size() >= lane_cap(L):
		return "이 지역은 가득 찼어요"
	hands[0].erase(inst)
	L.cards[0].append(inst)
	staged.append({"inst": inst, "lane": li})
	energy[0] -= inst_cost(inst)
	sel = -1
	updated.emit()
	return ""

func unstage(uid: int) -> void:
	if busy or over:
		return
	for k in staged.size():
		var s: Dictionary = staged[k]
		if s.inst.uid == uid:
			staged.remove_at(k)
			lanes[s.lane].cards[0].erase(s.inst)
			hands[0].append(s.inst)
			energy[0] += inst_cost(s.inst)
			updated.emit()
			return

# ---------- 상대 AI ----------
func ai_choose_lane(inst: Dictionary) -> int:
	var c: Dictionary = Data.CARD_MAP[inst.id]
	var best := -1
	var bs := -INF
	for i in lanes.size():
		var L: Dictionary = lanes[i]
		if L.cards[1].size() >= lane_cap(L):
			continue
		var pending := 0
		for s in ai_staged:
			if s.lane == i:
				pending += Data.CARD_MAP[s.inst.id].pow
		var diff := lane_total(i, 1) + pending - lane_total(i, 0)
		var sc := randf() * 3.0
		if diff < -10: sc -= 3
		elif diff <= 4: sc += 4
		elif diff > 10: sc -= 3
		if L.t.get("el", "") == c.el: sc += 3
		if L.t.has("heavy") and c.cost >= 4: sc -= 3
		if L.t.has("all"): sc += 1
		var foes: int = L.cards[0].filter(func(o): return o.revealed).size()
		var mine: int = L.cards[1].size()
		if ["burn", "snipe", "destroy"].has(c.ab): sc += (3 + foes) if foes > 0 else -3
		if c.ab == "lone": sc += 5 if mine == 0 else -5
		if ["rally", "swarm", "tide"].has(c.ab): sc += mine * 2
		if c.ab == "aura": sc += mine
		if c.ab == "terrain" and L.t.get("el", "") == c.el: sc += 5
		if sc > bs:
			bs = sc
			best = i
	return best

func ai_play() -> void:
	ai_staged = []
	var e: int = energy[1]
	var hand: Array = hands[1]
	var cands: Array = hand.duplicate()
	cands.shuffle()
	cands.sort_custom(func(a, b): return inst_cost(a) > inst_cost(b))
	for inst in cands:
		var cost := inst_cost(inst)
		if cost > e:
			continue
		if Data.CARD_MAP[inst.id].ab == "late" and turn < MAX_TURN and randf() < 0.85:
			continue
		var li := ai_choose_lane(inst)
		if li < 0:
			continue
		hand.erase(inst)
		lanes[li].cards[1].append(inst)
		ai_staged.append({"inst": inst, "lane": li})
		e -= cost
	energy[1] = e

# ---------- 공개 & 능력 ----------
func pick_by(list: Array, li: int, side: int, stronger: bool):
	var best = null
	var bp := 0
	for o in list:
		var p := eff_power(o, li, side)
		if best == null or (p > bp if stronger else p < bp):
			best = o
			bp = p
	return best

func add_fx(inst: Dictionary, text: String, kind: String) -> void:
	fx[inst.uid] = {"text": text, "kind": kind, "until": Time.get_ticks_msec() + 1100}

func apply_reveal(inst: Dictionary, li: int, side: int) -> void:
	var c: Dictionary = Data.CARD_MAP[inst.id]
	var v: int = c.val
	var L: Dictionary = lanes[li]
	var en := 1 - side
	var mine: Array = L.cards[side].filter(func(o): return o != inst and o.revealed)
	var foes: Array = L.cards[en].filter(func(o): return o.revealed)
	var buff := func(o: Dictionary, n: int):
		o.buff += n
		add_fx(o, ("+%d" % n) if n > 0 else str(n), "up" if n > 0 else "down")
	match c.ab:
		"rally":
			for o in mine: buff.call(o, v)
		"kin":
			for LL in lanes:
				for o in LL.cards[side]:
					if o != inst and o.revealed and Data.CARD_MAP[o.id].el == c.el:
						buff.call(o, v)
		"burn":
			for o in foes: buff.call(o, -v)
		"burn_all":
			for LL in lanes:
				for o in LL.cards[en]:
					if o.revealed: buff.call(o, -v)
		"draw":
			draw_cards(side, v)
			add_fx(inst, "드로우 %d" % v, "up")
		"surge":
			surge[side] += v
			add_fx(inst, "에너지 +%d" % v, "up")
		"terrain":
			if L.t.get("el", "") == c.el: buff.call(inst, v)
		"late":
			if turn == MAX_TURN: buff.call(inst, v)
		"snipe":
			var t = pick_by(foes, li, en, true)
			if t: buff.call(t, -v)
		"chain":
			for i in lanes.size():
				var t = pick_by(lanes[i].cards[en].filter(func(o): return o.revealed), i, en, true)
				if t: buff.call(t, -v)
		"lone":
			if L.cards[side].size() == 1: buff.call(inst, v)
		"swarm":
			var n: int = L.cards[side].size() - 1
			if n > 0: buff.call(inst, n * v)
		"destroy":
			var t = pick_by(foes, li, en, false)
			if t:
				L.cards[en].erase(t)
				msg = "%s이(가) %s을(를) 파괴했어요!" % [c.name, Data.CARD_MAP[t.id].name]
		"tide":
			for o in mine:
				var p := eff_power(o, li, side)
				if p > 0:
					o.buff += p
					add_fx(o, "×2", "up")

static func _wait(sec: float) -> void:
	await (Engine.get_main_loop() as SceneTree).create_timer(sec).timeout

func end_turn() -> void:
	if busy or over:
		return
	busy = true
	sel = -1
	ai_play()
	played += staged.size()
	var mine_q: Array = staged.map(func(s): return {"inst": s.inst, "lane": s.lane, "side": 0})
	var ai_q: Array = ai_staged.map(func(s): return {"inst": s.inst, "lane": s.lane, "side": 1})
	var order: Array = (mine_q + ai_q) if turn % 2 == 1 else (ai_q + mine_q)
	msg = ("상대가 카드 %d장을 냈어요 · 공개!" % ai_q.size()) if ai_q.size() > 0 else "상대는 이번 턴에 카드를 내지 않았어요"
	updated.emit()
	for p in order:
		await _wait(0.52)
		if over:
			return
		p.inst.revealed = true
		p.inst.justRevealed = Time.get_ticks_msec()
		apply_reveal(p.inst, p.lane, p.side)
		updated.emit()
	await _wait(0.38)
	var grew := false
	for L in lanes:
		for s in [0, 1]:
			for o in L.cards[s]:
				var c: Dictionary = Data.CARD_MAP[o.id]
				if o.revealed and c.ab == "grow":
					o.buff += c.val
					add_fx(o, "+%d" % c.val, "up")
					grew = true
	if grew:
		updated.emit()
		await _wait(0.45)
	if over:
		return
	if turn >= MAX_TURN:
		finish()
		return
	start_turn()
	busy = false
	updated.emit()

func finish(surrendered: bool = false) -> void:
	over = true
	busy = false
	var w := 0
	var l := 0
	var t0 := 0
	var t1 := 0
	for i in lanes.size():
		var a := lane_total(i, 0)
		var b := lane_total(i, 1)
		t0 += a
		t1 += b
		if a > b: w += 1
		elif b > a: l += 1
	var res := "win" if w > l else ("lose" if l > w else ("win" if t0 > t1 else ("lose" if t1 > t0 else "draw")))
	if surrendered:
		res = "lose"
	var R: Dictionary = {"win": {"gold": 30, "xp": 25}, "draw": {"gold": 15, "xp": 12}, "lose": {"gold": 10, "xp": 8}}[res].duplicate()
	if surrendered:
		R = {"gold": 0, "xp": 3}
	var S := Game.S
	S.gold += R.gold
	var ups := Game.add_xp(R.xp)
	if res == "win":
		S.stats.wins += 1
		Game.add_progress("win")
	elif res == "lose":
		S.stats.losses += 1
	else:
		S.stats.draws += 1
	S.stats.played += played
	Game.add_progress("play", played)
	Game.save()
	Game.changed.emit()
	result = {"result": res, "w": w, "l": l, "t0": t0, "t1": t1, "gold": R.gold, "xp": R.xp, "ups": ups, "surrendered": surrendered}
	updated.emit()
	finished.emit(result)
