class_name BattleScreen
extends Control
# ===== 대전 화면: 로비(상대 · 규칙 · 내 덱) / 대전판(3지역 · 손패 · 턴 종료) =====

static var B: Battle = null
static var NEXT_AI: Dictionary = {}

var root: Control
var drag := {}
var drag_ghost: Control
var lane_nodes: Array = []

func _ready() -> void:
	if App.I.battle_mode != (B != null):
		App.I.set_battle_mode(B != null)
	if B == null:
		_lobby()
	else:
		if not B.updated.is_connected(_render):
			B.updated.connect(_render)
		if not B.finished.is_connected(_on_finished):
			B.finished.connect(_on_finished)
		_render()

func _exit_tree() -> void:
	if B and B.updated.is_connected(_render):
		B.updated.disconnect(_render)
	if B and B.finished.is_connected(_on_finished):
		B.finished.disconnect(_on_finished)

# ---------- 로비 ----------
func _lobby() -> void:
	if NEXT_AI.is_empty():
		NEXT_AI = Battle.build_ai_deck()
	var ai := NEXT_AI
	var S := Game.S
	var deck_ok: bool = S.deck.size() == Game.DECK_SIZE
	var pg := App.page()
	add_child(pg[0])
	var v: VBoxContainer = pg[1]
	var head := UI.hbox(10)
	head.add_child(UI.page_title("대전"))
	head.add_child(UI.spacer())
	head.add_child(UI.txt("%d승 %d패 %d무" % [S.stats.wins, S.stats.losses, S.stats.draws], 14, UI.SUB, true))
	v.add_child(head)

	var mode := UI.vbox(4)
	mode.add_child(UI.dt("3지역 점령전", 22, Color.WHITE, 3.5, 2))
	mode.add_child(UI.txt("6턴 · 3곳 중 2곳을 이기면 승리", 13, Color.WHITE, true))
	var mrow := UI.hbox(6)
	for el in Data.EL_ORDER:
		mrow.add_child(UI.el_icon(el, 26))
	mode.add_child(mrow)
	var mp := UI.panel(UI.pad(UI.sbox(Color("#5A6BEF"), 18, 2.5, UI.INK, 4), 16, 14, 16, 18), mode)
	v.add_child(mp)

	var vs := UI.hbox(8)
	vs.add_child(_vs_side(_avatar_me(52), "나", "Lv.%d" % S.level))
	var mid := UI.dt("VS", 34, Color("#FFC21A"), 4, 3)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.add_child(mid)
	var stars := "★".repeat(ai.tier + 1) + "☆".repeat(3 - mini(3, ai.tier + 1))
	vs.add_child(_vs_side(_avatar_ai(ai.els, 52), ai.name, stars))
	v.add_child(UI.box(vs))

	var how := UI.hbox(8)
	for st in [["1", "배치", "에너지만큼 카드를 지역에 놓아요"], ["2", "공개", "턴이 끝나면 양쪽이 동시에 공개"], ["3", "점령", "6턴 뒤 3곳 중 2곳을 이기면 승리"]]:
		var sv := UI.vbox(4)
		var num := UI.panel(UI.pad(UI.sbox(UI.NAVY, 12, 2), 7, 0, 7, 2), UI.dt(st[0], 14, Color.WHITE, 2, 0))
		num.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sv.add_child(num)
		var t := UI.dtp(st[1], 16)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(t)
		var d := UI.txt(st[2], 11, UI.SUB, true, true)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(d)
		var bx := UI.box(sv, 8)
		bx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		how.add_child(bx)
	v.add_child(how)

	var dv := UI.vbox(10)
	var dh := UI.hbox(8)
	dh.add_child(UI.txt("내 덱", 16, UI.INK, true))
	dh.add_child(UI.txt("%d/%d" % [S.deck.size(), Game.DECK_SIZE], 14, UI.GREEN if deck_ok else UI.RED, true))
	dh.add_child(UI.spacer())
	var edit := GButton.make("편집", "def", 32, 13)
	edit.pressed.connect(App.I.go.bind("deck"))
	dh.add_child(edit)
	dv.add_child(dh)
	var cards := HFlowContainer.new()
	cards.add_theme_constant_override("h_separation", 4)
	cards.add_theme_constant_override("v_separation", 6)
	var sorted: Array = S.deck.duplicate()
	sorted.sort_custom(func(a, b): return Data.CARD_MAP[a].cost < Data.CARD_MAP[b].cost or (Data.CARD_MAP[a].cost == Data.CARD_MAP[b].cost and a < b))
	for id in sorted:
		var cv := CardView.make(id, 50, {"shiny": Game.has_shiny(id)})
		var cid: String = id
		cv.pressed.connect(func(): App.I.inspect_card(cid))
		cards.add_child(cv)
	dv.add_child(cards)
	v.add_child(UI.box(dv))
	var start := GButton.make("대전 시작", "cta", 62, 24)
	start.disabled = not deck_ok
	start.pressed.connect(start_battle)
	v.add_child(start)
	var fine := UI.txt("승리 30골드 · 패배 10골드 · 같은 속성 3장이 한 지역에 모이면 공명 +3", 12, UI.SUB, true, true)
	fine.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(fine)

static func _vs_side(av: Control, name: String, sub: String) -> Control:
	var s := UI.vbox(4, BoxContainer.ALIGNMENT_CENTER)
	s.custom_minimum_size = Vector2(110, 0)
	av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.add_child(av)
	var n := UI.txt(name, 14, UI.INK, true, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_child(n)
	var sl := UI.txt(sub, 13, Color("#E3A200") if sub.contains("★") else UI.SUB, true)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_child(sl)
	return s

static func _avatar_me(sz: float) -> Control:
	var p := UI.panel(UI.sbox(UI.BLUE, sz * 0.3, 2.5, UI.INK, 3), UI.center(UI.icon("user", sz * 0.55, Color.WHITE)))
	p.custom_minimum_size = Vector2(sz, sz)
	return p

static func _avatar_ai(els: Array, sz: float) -> Control:
	var h := UI.hbox(0, BoxContainer.ALIGNMENT_CENTER)
	for e in els:
		h.add_child(UI.el_icon(e, sz * (0.48 if els.size() > 1 else 0.6)))
	var p := UI.panel(UI.sbox(Color("#F23F4D"), sz * 0.3, 2.5, UI.INK, 3), UI.center(h))
	p.custom_minimum_size = Vector2(sz, sz)
	return p

func start_battle() -> void:
	if Game.S.deck.size() != Game.DECK_SIZE:
		App.I.toast("덱을 %d장으로 맞춰 주세요" % Game.DECK_SIZE)
		App.I.go("deck")
		return
	var ai := NEXT_AI if not NEXT_AI.is_empty() else Battle.build_ai_deck()
	NEXT_AI = {}
	B = Battle.new(ai)
	App.I.battle_mode = true
	App.I.go("battle")
	App.I.screen.call_deferred("_vs_intro")

func _vs_intro() -> void:
	var layer := Control.new()
	UI.full(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dimr := ColorRect.new()
	dimr.color = Color(0.133, 0.149, 0.29, 0.75)
	UI.full(dimr)
	layer.add_child(dimr)
	var row := UI.hbox(14, BoxContainer.ALIGNMENT_CENTER)
	UI.full(row)
	var me := _vs_side(_avatar_me(70), "나", "")
	var opp := _vs_side(_avatar_ai(B.ai.els, 70), B.ai.name, "")
	for s in [me, opp]:
		for l in s.get_children():
			if l is Label:
				l.add_theme_color_override("font_color", Color.WHITE)
	row.add_child(me)
	var vs := UI.dt("VS", 56, Color("#FFC21A"), 5, 4)
	row.add_child(vs)
	row.add_child(opp)
	layer.add_child(row)
	App.I.add_child(layer)
	me.position.x -= 300
	var tw := layer.create_tween().set_parallel(true)
	tw.tween_property(me, "position:x", me.position.x + 300, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(layer, "modulate:a", 0.0, 0.4).set_delay(1.2)
	tw.chain().tween_callback(layer.queue_free)

# ---------- 대전판 ----------
func _render() -> void:
	if not is_inside_tree() or B == null:
		return
	if root:
		remove_child(root)
		root.queue_free()
	lane_nodes = []
	root = UI.vbox(6)
	UI.full(root)
	add_child(root)
	var inner := UI.vbox(6)
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(UI.margin(inner, 10, 10, 10, 0))
	root.get_child(0).size_flags_vertical = Control.SIZE_EXPAND_FILL

	var head := UI.hbox(8)
	head.add_child(_avatar_ai(B.ai.els, 40))
	var oi := UI.vbox(0)
	oi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var on := UI.txt(B.ai.name, 13, UI.INK, true)
	on.clip_text = true
	oi.add_child(on)
	oi.add_child(UI.txt("손패 %d · 덱 %d" % [B.hands[1].size(), B.decks[1].size()], 11, UI.SUB, true))
	head.add_child(oi)
	var last := B.turn == Battle.MAX_TURN
	head.add_child(UI.panel(UI.pad(UI.sbox(UI.RED if last else UI.NAVY, 12, 2.5, UI.INK, 3), 12, 3, 12, 6), UI.dt("턴 %d/%d" % [B.turn, Battle.MAX_TURN], 16, Color.WHITE, 3, 0)))
	head.add_child(App.icon_btn("flag", _surrender, 38))
	inner.add_child(head)
	var msg := UI.txt(B.msg, 13, UI.SUB, true)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(msg)

	var lanes := UI.hbox(6)
	lanes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in B.lanes.size():
		lanes.add_child(_lane(i))
	inner.add_child(lanes)

	# 아래: 에너지 · 설명 · 턴 종료 · 손패
	var bottom := UI.vbox(4)
	var ctrl := UI.hbox(10)
	var en := UI.panel(UI.sbox(Color("#3D9BFF"), 26, 2.5, UI.INK, 3), null)
	en.custom_minimum_size = Vector2(52, 52)
	var ev := UI.vbox(-4, BoxContainer.ALIGNMENT_CENTER)
	var e1 := UI.dt(str(B.energy[0]), 24, Color.WHITE, 3, 2)
	e1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(e1)
	var e2 := UI.txt("에너지", 9, Color.WHITE, true)
	e2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(e2)
	en.add_child(ev)
	ctrl.add_child(en)
	var sel_inst := B.find_hand(B.sel)
	var info := ""
	if not sel_inst.is_empty():
		var sc: Dictionary = Data.CARD_MAP[sel_inst.id]
		info = "[b]%s[/b] · %s" % [sc.name, Data.ability_text(sc)]
	elif B.over:
		info = "대전이 끝났어요"
	elif B.busy:
		info = "카드를 공개하는 중…"
	else:
		info = "카드를 탭하고, 놓을 지역을 탭하세요"
	var il := UI.rich(info, 12, UI.SUB)
	il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl.add_child(il)
	var end_txt := "공개 중" if B.busy else ("최종 공개" if last else "턴 종료")
	var end := GButton.make(end_txt, "cta", 52, 18)
	end.disabled = B.busy or B.over
	end.pressed.connect(func(): B.end_turn())
	ctrl.add_child(end)
	bottom.add_child(UI.margin(ctrl, 12, 0, 12, 0))
	var hand := Control.new()
	hand.custom_minimum_size = Vector2(0, 142)
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(hand)
	var foot := UI.txt("내 덱 %d장 남음" % B.decks[0].size(), 11, UI.SUB, true)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(foot)
	var bp := UI.panel(UI.pad(UI.sbox(Color.WHITE, 22, 3, UI.INK, 0), 0, 10, 0, 10), bottom)
	(bp.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_bottom_left = 0
	(bp.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_bottom_right = 0
	root.add_child(bp)
	hand.resized.connect(func(): _layout_hand(hand))

func _lane(i: int) -> Control:
	var L: Dictionary = B.lanes[i]
	var a := B.lane_total(i, 0)
	var b := B.lane_total(i, 1)
	var can_drop: bool = B.sel >= 0 and not B.busy and L.cards[0].size() < B.lane_cap(L)
	var lane := Button.new()
	lane.flat = false
	lane.focus_mode = Control.FOCUS_NONE
	lane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ls := UI.sbox(Color("#E6F7EC") if can_drop else Color(0.933, 0.945, 0.973, 0.85), 18, 2, UI.GREEN if can_drop else Color("#CDD3E3"))
	for s in ["normal", "hover", "pressed", "focus"]:
		lane.add_theme_stylebox_override(s, ls)
	lane.pressed.connect(func():
		if B.sel >= 0:
			var err := B.stage(B.sel, i)
			if err != "":
				App.I.toast(err))
	var v := UI.vbox(6)
	UI.full(v)
	v.offset_left = 3
	v.offset_right = -3
	v.offset_top = 4
	v.offset_bottom = -4
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.add_child(v)
	v.add_child(_side_cards(L.cards[1], i, 1, false))
	# 지형
	var loc := UI.vbox(1, BoxContainer.ALIGNMENT_CENTER)
	var lp_e := _lane_pow(b, b > a, B.resonance(i, 1) != "", true)
	loc.add_child(lp_e)
	if L.t.has("el"):
		var ic := UI.el_icon(L.t.el, 22)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		loc.add_child(ic)
	var nm := UI.dtp(L.t.name, 13)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loc.add_child(nm)
	var tx := UI.txt(L.t.text, 10, UI.SUB, true)
	tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loc.add_child(tx)
	loc.add_child(_lane_pow(a, a > b, B.resonance(i, 0) != "", false))
	var lp := UI.panel(UI.pad(UI.sbox(L.t.tint, 14, 2.5, UI.INK, 3), 4, 4, 4, 6), loc)
	lp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(lp)
	var mine := _side_cards(L.cards[0], i, 0, can_drop)
	v.add_child(mine)
	lane_nodes.append(lane)
	return lane

func _lane_pow(n: int, win: bool, reso: bool, enemy: bool) -> Control:
	var h := UI.hbox(2, BoxContainer.ALIGNMENT_CENTER)
	var col := (UI.RED if enemy else UI.BLUE) if win else Color("#8A90AE")
	var p := UI.panel(UI.pad(UI.sbox(col, 10, 2, UI.INK, 2), 9, 0, 9, 2), UI.dt(str(n), 17, Color.WHITE, 2.5, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(p)
	if reso:
		h.add_child(UI.dt("+3", 12, Color("#FFC21A"), 2, 0))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h

func _side_cards(list: Array, li: int, side: int, can_drop: bool) -> Control:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for inst in list:
		g.add_child(_mini(inst, li, side))
	if can_drop:
		var slot := Panel.new()
		var ss := UI.sbox(Color(0.18, 0.8, 0.4, 0.12), 7, 2, UI.GREEN)
		slot.add_theme_stylebox_override("panel", ss)
		slot.custom_minimum_size = Vector2(48, 67)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pl := UI.dt("+", 26, UI.GREEN, 0, 0)
		UI.full(pl)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_child(pl)
		g.add_child(slot)
	if list.is_empty() and not can_drop:
		var e := Control.new()
		e.custom_minimum_size = Vector2(48, 67)
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.add_child(e)
	if side == 1:
		var wrap := VBoxContainer.new()
		wrap.alignment = BoxContainer.ALIGNMENT_END
		wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.size_flags_vertical = Control.SIZE_SHRINK_END
		wrap.add_child(g)
		return wrap
	return g

func _mini(inst: Dictionary, li: int, side: int) -> Control:
	var w := 48.0
	if not inst.revealed and side == 1:
		var bk := HomeScreen.card_back(w)
		return bk
	var c: Dictionary = Data.CARD_MAP[inst.id]
	var p := B.eff_power(inst, li, side)
	var pc := "up" if p > c.pow else ("down" if p < c.pow else "")
	var shiny := side == 0 and Game.has_shiny(inst.id)
	var cv := CardView.make(inst.id, w, {"pow": p, "powCls": pc, "shiny": shiny})
	var pending: bool = not inst.revealed
	if pending:
		cv.modulate = Color(1, 1, 1, 0.7)
		var x := UI.panel(UI.pad(UI.sbox(UI.RED, 9, 2), 5, -2, 5, 0), UI.dt("×", 14, Color.WHITE, 2, 0))
		x.position = Vector2(w - 12, -6)
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(x)
		var uid: int = inst.uid
		cv.pressed.connect(func(): B.unstage(uid))
	else:
		var id: String = inst.id
		cv.pressed.connect(func(): App.I.inspect_card(id, {"readOnly": true, "shiny": shiny}))
	var now := Time.get_ticks_msec()
	if inst.justRevealed > 0 and now - inst.justRevealed < 600:
		cv.scale = Vector2(1.35, 1.35)
		cv.create_tween().tween_property(cv, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var f = B.fx.get(inst.uid)
	if f and f.until > now:
		var fl := UI.dt(f.text, 15, Color("#7CF2A2") if f.kind == "up" else Color("#FF8A8A"), 3, 2)
		fl.position = Vector2(0, 16)
		fl.size = Vector2(w, 20)
		fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(fl)
		var tw := fl.create_tween().set_parallel(true)
		tw.tween_property(fl, "position:y", -6.0, 1.0).set_ease(Tween.EASE_OUT)
		tw.tween_property(fl, "modulate:a", 0.0, 0.5).set_delay(0.6)
	return cv

# ---------- 손패 (부채꼴) ----------
func _layout_hand(hand: Control) -> void:
	for c in hand.get_children():
		c.queue_free()
	var list: Array = B.hands[0]
	var n := list.size()
	if n == 0:
		var e := UI.txt("손패가 없어요", 13, UI.SUB, true)
		e.size = hand.size
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hand.add_child(e)
		return
	var W := minf(hand.size.x, 520.0) - 28.0
	var cw := 74.0 if W < 350 else 84.0
	var step := minf(cw + 6.0, (W - cw) / maxf(1.0, n - 1)) if n > 1 else 0.0
	for idx in n:
		var inst: Dictionary = list[idx]
		var cost := Battle.inst_cost(inst)
		var playable: bool = not B.busy and not B.over and cost <= B.energy[0]
		var off := idx - (n - 1) / 2.0
		var sel: bool = B.sel == inst.uid
		var cv := CardView.make(inst.id, cw, {"cost": cost, "shiny": Game.has_shiny(inst.id)})
		cv.position = Vector2(hand.size.x / 2.0 + off * step - cw / 2.0, 18 + absf(off) * 2.5 - (22 if sel else 0))
		cv.rotation_degrees = off * 2.5
		if not playable:
			cv.modulate = Color(0.8, 0.8, 0.85)
		if sel:
			var ring := Panel.new()
			var rs := UI.sbox(Color(0, 0, 0, 0), cw * 0.09, 3, Color("#FFC21A"))
			rs.draw_center = false
			ring.add_theme_stylebox_override("panel", rs)
			ring.position = Vector2(-4, -4)
			ring.size = cv.size + Vector2(8, 8)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(ring)
		var uid: int = inst.uid
		cv.pressed.connect(func(): B.select(uid))
		cv.gui_input.connect(_hand_drag.bind(uid, cv, playable))
		hand.add_child(cv)
		if sel:
			cv.z_index = 2

# 손패 카드를 끌어 지역에 놓기
func _hand_drag(e: InputEvent, uid: int, cv: CardView, playable: bool) -> void:
	if not playable or B == null:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			drag = {"uid": uid, "start": e.global_position, "on": false}
		elif not drag.is_empty():
			var was_on: bool = drag.on
			drag = {}
			if is_instance_valid(drag_ghost):
				drag_ghost.queue_free()
			if was_on:
				cv.modulate.a = 1.0
				for i in lane_nodes.size():
					if lane_nodes[i].get_global_rect().has_point(e.global_position):
						var err := B.stage(uid, i)
						if err != "":
							App.I.toast(err)
						return
				B.updated.emit()
	elif e is InputEventMouseMotion and not drag.is_empty() and drag.uid == uid:
		if Tilt.is_active():
			drag = {}
			return
		if not drag.on and e.global_position.distance_to(drag.start) > 14:
			drag.on = true
			drag_ghost = cv.clone(cv.w)
			drag_ghost.tilt_enabled = false
			drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
			drag_ghost.rotation_degrees = -4
			App.I.add_child(drag_ghost)
			cv.modulate.a = 0.3
		if drag.on and is_instance_valid(drag_ghost):
			drag_ghost.global_position = e.global_position - drag_ghost.size / 2.0

func _surrender() -> void:
	if B == null or B.over:
		return
	App.I.ask_confirm("항복할까요?", "이번 대전은 패배로 기록되고 보상이 거의 없어요.", "항복", func(): B.finish(true), true)

# ---------- 결과 ----------
func _on_finished(r: Dictionary) -> void:
	if not r.surrendered:
		await get_tree().create_timer(0.6).timeout
	var res: String = r.result
	var v := UI.vbox(12)
	var rays := App.rays_rect(Color("#FFC21A") if res == "win" else UI.FAINT, 0.3)
	var title: String = {"win": "승리!", "lose": "패배", "draw": "무승부"}[res]
	var rib := UI.ribbon(title, "gold" if res == "win" else ("blue" if res == "draw" else "gray"), 34)
	rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rc := Control.new()
	rc.custom_minimum_size = Vector2(0, 64)
	rc.add_child(rays)
	rays.size = Vector2(420, 420)
	rays.position = Vector2(140 - 210, 32 - 210)
	rc.add_child(UI.center(rib))
	rc.get_child(1).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_child(rc)
	var sub := "항복했어요" if r.surrendered else ("지역 %d : %d%s" % [r.w, r.l, (" · 총 파워 %d : %d" % [r.t0, r.t1]) if r.w == r.l else ""])
	var sl := UI.txt(sub, 15, UI.SUB, true)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sl)
	var rw := UI.hbox(10, BoxContainer.ALIGNMENT_CENTER)
	rw.add_child(_rw_tile(UI.cicon("coin", 34), "+%d" % r.gold, "골드"))
	rw.add_child(_rw_tile(UI.dt("XP", 18, Color("#3D74FF"), 2.5, 0), "+%d" % r.xp, "경험치"))
	if r.ups > 0:
		rw.add_child(_rw_tile(UI.cicon("ticket", 34), "+%d" % r.ups, "레벨 업 팩"))
	v.add_child(rw)
	if r.ups > 0:
		var lv := UI.dt("레벨 업! Lv.%d" % Game.S.level, 22, Color("#FFC21A"), 3.5, 2)
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lv)
	var row := UI.hbox(10)
	var out := GButton.make("나가기", "def", 52, 18)
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.pressed.connect(func(): App.I.close_modal(); exit_battle())
	var again := GButton.make("다시 대전", "cta", 52, 18)
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.pressed.connect(func(): App.I.close_modal(); B = null; App.I.battle_mode = false; start_battle())
	row.add_child(out)
	row.add_child(again)
	v.add_child(row)
	App.I.show_modal(v, false)
	if res == "win":
		Fx.confetti(App.I, 50)

static func _rw_tile(ic: Control, val: String, label: String) -> Control:
	var v := UI.vbox(2, BoxContainer.ALIGNMENT_CENTER)
	v.custom_minimum_size = Vector2(80, 0)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if ic is Label:
		(ic as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ic)
	var a := UI.dtp(val, 20)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(a)
	var b := UI.txt(label, 11, UI.SUB, true)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	return UI.panel(UI.pad(UI.sbox(UI.WELL, 14, 2), 8, 8, 8, 8), v)

func exit_battle() -> void:
	B = null
	App.I.battle_mode = false
	App.I.go("battle")
