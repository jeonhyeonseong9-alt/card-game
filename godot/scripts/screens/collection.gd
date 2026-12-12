class_name CollectionScreen
extends Control
# ===== 도감: 수집 현황 · 마일스톤 · 속성/등급/보유 필터 · 등급별 카드 목록 =====

static var F := {"el": "all", "rar": "all", "own": "all"}

func _ready() -> void:
	var uniq := Game.unique_owned()
	var total := Data.CARDS.size()
	var pg := App.page()
	add_child(pg[0])
	var v: VBoxContainer = pg[1]
	v.add_child(UI.page_title("도감"))

	# 수집 현황
	var cv := UI.vbox(10)
	var row := UI.hbox(10)
	var big := UI.hbox(2)
	big.add_child(UI.dtp(str(uniq), 34))
	var tl := UI.dtp(" / %d" % total, 18, UI.SUB)
	tl.size_flags_vertical = Control.SIZE_SHRINK_END
	big.add_child(tl)
	row.add_child(big)
	row.add_child(UI.spacer())
	for el in Data.EL_ORDER:
		var e := UI.hbox(3)
		e.add_child(UI.el_icon(el, 20))
		e.add_child(UI.txt(str(Data.CARDS.filter(func(c): return c.el == el and Game.owned(c.id) > 0).size()), 14, UI.INK, true))
		row.add_child(e)
	cv.add_child(row)
	cv.add_child(UI.pbar(float(uniq) / total, "%d%%" % roundi(uniq * 100.0 / total), 22))
	var ms := UI.hbox(6)
	for i in Game.MILESTONES.size():
		var m: Dictionary = Game.MILESTONES[i]
		var got: bool = Game.S.milestones.get(str(i), false)
		var can: bool = uniq >= m.need and not got
		var b := GButton.make("", "cta" if can else ("gray" if got else "def"), 50, 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bv := UI.vbox(0, BoxContainer.ALIGNMENT_CENTER)
		var t1 := UI.dt("%d종" % m.need, 14, Color.WHITE if can else UI.INK, 2.5 if can else 0.0, 0)
		t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bv.add_child(t1)
		var t2 := UI.txt("받음" if got else ("받기!" if can else "팩 %d개" % m.tickets), 11, Color.WHITE if can else UI.SUB, true)
		t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bv.add_child(t2)
		b.add_content(bv)
		b.disabled = not can
		if got:
			b.modulate = Color(1, 1, 1, 0.6)
		var idx := i
		b.pressed.connect(func():
			if Game.claim_milestone(idx):
				App.I.toast("수집 보상 · 팩 %d개를 받았어요" % Game.MILESTONES[idx].tickets)
				App.I.refresh())
		ms.add_child(b)
	cv.add_child(ms)
	v.add_child(UI.box(cv))

	v.add_child(el_seg(F.el, func(x): F.el = x; App.I.refresh()))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	var rar_opts := [["all", "모든 등급"]]
	for k in Data.RAR_ORDER:
		rar_opts.append([k, Data.RARITY[k].name])
	for o in rar_opts:
		chips.add_child(chip(o[1], F.rar == o[0], func(): F.rar = o[0]; App.I.refresh()))
	for o in [["all", "전체"], ["have", "보유"], ["miss", "미보유"]]:
		chips.add_child(chip(o[1], F.own == o[0], func(): F.own = o[0]; App.I.refresh()))
	v.add_child(chips)
	var tip := UI.hbox(6)
	tip.add_child(UI.icon("rotate", 16, UI.SUB))
	tip.add_child(UI.txt("카드를 우클릭한 채 마우스를 움직이면 3D로 볼 수 있어요", 12, UI.SUB, true))
	v.add_child(tip)

	var list := Data.CARDS.filter(func(c):
		return (F.el == "all" or c.el == F.el) and (F.rar == "all" or c.rar == F.rar) \
			and (F.own == "all" or (Game.owned(c.id) > 0 if F.own == "have" else Game.owned(c.id) == 0)))
	var any := false
	for k in ["L", "E", "R", "U", "C"]:
		var sec := list.filter(func(c): return c.rar == k)
		if sec.is_empty():
			continue
		any = true
		var all := Data.CARDS.filter(func(c): return c.rar == k and (F.el == "all" or c.el == F.el))
		var have := all.filter(func(c): return Game.owned(c.id) > 0).size()
		var head := UI.hbox(8)
		var bar := Panel.new()
		bar.add_theme_stylebox_override("panel", UI.sbox(Data.RARITY[k].color, 3, 2))
		bar.custom_minimum_size = Vector2(8, 22)
		head.add_child(bar)
		head.add_child(UI.dt(Data.RARITY[k].name, 20, Color.WHITE, 3, 2))
		head.add_child(UI.dtp("%d/%d" % [have, all.size()], 15, UI.SUB))
		v.add_child(UI.margin(head, 0, 6, 0, 0))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 12)
		for c in sec:
			grid.add_child(cell(c, App.I.show_new.has(c.id)))
		v.add_child(grid)
	if not any:
		var e := UI.txt("조건에 맞는 카드가 없어요", 15, UI.SUB, true)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(UI.margin(e, 0, 30, 0, 30))

static func cell(c: Dictionary, is_new: bool) -> Control:
	var n := Game.owned(c.id)
	var col := UI.vbox(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var w := 108.0
	var cv := CardView.make(c.id, w, {"shiny": Game.has_shiny(c.id), "locked": n == 0, "badge": "NEW" if is_new else ""})
	var id: String = c.id
	cv.pressed.connect(func(): App.I.inspect_card(id))
	var holder := Control.new()
	holder.custom_minimum_size = cv.size
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.add_child(cv)
	col.add_child(holder)
	var sub := "%d / %d%s" % [n, Game.playset(c.id), " · 반짝이" if Game.has_shiny(c.id) else ""] if n > 0 else "미보유"
	var l := UI.txt(sub, 12, UI.INK if n > 0 else UI.FAINT, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	return col

# 속성 선택 막대 (전체/불/물/풀/번개)
static func el_seg(cur: String, cb: Callable) -> Control:
	var row := UI.hbox(3)
	var opts := [["all", "전체"]]
	for k in Data.EL_ORDER:
		opts.append([k, Data.ELEMENTS[k].name])
	for o in opts:
		var on: bool = cur == o[0]
		var b := Button.new()
		b.flat = false
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var st: StyleBox = UI.sbox(Color("#FFD43B"), 10, 2, UI.INK, 2) if on else StyleBoxEmpty.new()
		for s in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(s, st)
		var h := UI.hbox(4, BoxContainer.ALIGNMENT_CENTER)
		UI.full(h)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if o[0] != "all":
			h.add_child(UI.el_icon(o[0], 18))
		h.add_child(UI.dtp(o[1], 14, UI.INK if on else UI.SUB))
		b.add_child(h)
		var val: String = o[0]
		b.pressed.connect(func(): cb.call(val))
		row.add_child(b)
	return UI.panel(UI.pad(UI.sbox(UI.WELL, 14, 2.5), 3, 3, 3, 3), row)

static func chip(text: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var st := UI.pad(UI.sbox(UI.NAVY if on else Color.WHITE, 16, 2, UI.INK, 2), 12, 4, 12, 6)
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, st)
	b.text = text
	b.add_theme_font_override("font", UI.F_DISP)
	b.add_theme_font_size_override("font_size", 13)
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(s, Color.WHITE if on else UI.INK)
	b.pressed.connect(cb)
	return b
