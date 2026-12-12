class_name DeckScreen
extends Control
# ===== 덱: 12칸 슬롯 · 비용 곡선 · 속성 분포 · 보유 카드에서 넣고 빼기 · 자동 구성 =====

static var DF := "all"

func _ready() -> void:
	var S := Game.S
	var deck: Array = S.deck.duplicate()
	deck.sort_custom(func(a, b):
		var ca: int = Data.CARD_MAP[a].cost
		var cb: int = Data.CARD_MAP[b].cost
		return ca < cb or (ca == cb and a < b))
	var full: bool = deck.size() == Game.DECK_SIZE
	var pg := App.page()
	add_child(pg[0])
	var v: VBoxContainer = pg[1]

	var head := UI.hbox(10)
	head.add_child(UI.page_title("덱"))
	head.add_child(UI.dt("%d/%d" % [deck.size(), Game.DECK_SIZE], 20, UI.GREEN if full else Color.WHITE, 3, 2))
	head.add_child(UI.spacer())
	var clr := GButton.make("비우기", "def", 36, 14)
	clr.pressed.connect(func(): Game.clear_deck(); App.I.refresh())
	head.add_child(clr)
	var auto := GButton.make("자동 구성", "blue", 36, 14)
	auto.pressed.connect(func(): Game.auto_deck(); App.I.toast("보유 카드로 덱을 구성했어요"); App.I.refresh())
	head.add_child(auto)
	v.add_child(head)

	var bv := UI.vbox(10)
	var slots := GridContainer.new()
	slots.columns = 6
	slots.add_theme_constant_override("h_separation", 2)
	slots.add_theme_constant_override("v_separation", 8)
	for i in Game.DECK_SIZE:
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(52, 73)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i < deck.size():
			var id: String = deck[i]
			var cv := CardView.make(id, 52, {"shiny": Game.has_shiny(id)})
			cv.pressed.connect(func(): Game.deck_remove(id); App.I.refresh())
			cell.add_child(cv)
			cell.resized.connect(func(): cv.position.x = (cell.size.x - cv.size.x) / 2.0)
		else:
			var e := Panel.new()
			var es := UI.sbox(UI.WELL, 7, 2, UI.LINE)
			e.add_theme_stylebox_override("panel", es)
			e.size = Vector2(52, 73)
			cell.add_child(e)
			cell.resized.connect(func(): e.position.x = (cell.size.x - 52) / 2.0)
		slots.add_child(cell)
	bv.add_child(slots)
	var meta := UI.hbox(12)
	var curve := UI.hbox(5)
	var counts := []
	for k in range(1, 7):
		counts.append(deck.filter(func(id): return Data.CARD_MAP[id].cost == k).size())
	var max_c: int = maxi(2, counts.max())
	for k in 6:
		var cv := UI.vbox(2, BoxContainer.ALIGNMENT_END)
		cv.custom_minimum_size = Vector2(18, 62)
		var n_l := UI.txt(str(counts[k]) if counts[k] > 0 else "", 11, UI.SUB, true)
		n_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(n_l)
		var bar := Panel.new()
		bar.add_theme_stylebox_override("panel", UI.sbox(UI.BLUE, 3, 1.5))
		bar.custom_minimum_size = Vector2(14, maxf(3.0, 36.0 * counts[k] / max_c))
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bar.visible = counts[k] > 0
		cv.add_child(bar)
		var k_l := UI.dtp(str(k + 1), 12, UI.SUB)
		k_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(k_l)
		curve.add_child(cv)
	meta.add_child(curve)
	meta.add_child(UI.spacer())
	var els := UI.hbox(8)
	var el_cnt := {}
	for id in deck:
		el_cnt[Data.CARD_MAP[id].el] = el_cnt.get(Data.CARD_MAP[id].el, 0) + 1
	if el_cnt.is_empty():
		els.add_child(UI.txt("비어 있음", 13, UI.SUB, true))
	for el in Data.EL_ORDER:
		if el_cnt.has(el):
			var e := UI.hbox(3)
			e.add_child(UI.el_icon(el, 20))
			e.add_child(UI.txt(str(el_cnt[el]), 14, UI.INK, true))
			els.add_child(e)
	els.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta.add_child(els)
	bv.add_child(meta)
	bv.add_child(UI.txt("위의 카드를 탭하면 빠지고, 아래 카드를 탭하면 들어가요 · 비용 곡선은 1~6 에너지별 장수", 12, UI.SUB, false, true))
	v.add_child(UI.box(bv))

	v.add_child(CollectionScreen.el_seg(DF, func(x): DF = x; App.I.refresh()))
	var cnt := {}
	for id in deck:
		cnt[id] = cnt.get(id, 0) + 1
	var owned_cards := Data.CARDS.filter(func(c): return Game.owned(c.id) > 0 and (DF == "all" or c.el == DF))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 10)
	for c in owned_cards:
		var id: String = c.id
		var left: int = mini(Game.owned(id), Game.playset(id)) - cnt.get(id, 0)
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(84, 118)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		var cv := CardView.make(id, 80, {"shiny": Game.has_shiny(id)})
		cv.pressed.connect(func():
			var err := Game.deck_add(id)
			if err != "":
				App.I.toast(err)
			App.I.refresh())
		if left <= 0:
			cv.modulate = Color(1, 1, 1, 0.4)
		cell.add_child(cv)
		var info := GButton.make("", "def", 24, 12, UI.icon("info", 14, UI.INK))
		info.custom_minimum_size = Vector2(24, 24)
		info.pressed.connect(func(): App.I.inspect_card(id))
		cell.add_child(info)
		var badge: Control = null
		if left > 0:
			badge = UI.panel(UI.pad(UI.sbox(UI.RED, 10, 2), 6, 0, 6, 1), UI.dt(str(left), 12, Color.WHITE, 2, 0))
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(badge)
		cell.resized.connect(func():
			cv.position.x = (cell.size.x - cv.size.x) / 2.0
			info.position = Vector2(cv.position.x + cv.size.x - 20, cv.size.y - 22)
			if badge:
				badge.position = Vector2(cv.position.x - 4, -6))
		grid.add_child(cell)
	if owned_cards.is_empty():
		v.add_child(UI.txt("보유한 카드가 없어요", 15, UI.SUB, true))
	v.add_child(grid)
	if full:
		var go_b := GButton.make("이 덱으로 대전", "cta", 62, 23)
		go_b.pressed.connect(App.I.go.bind("battle"))
		v.add_child(UI.margin(go_b, 0, 8, 0, 0))
