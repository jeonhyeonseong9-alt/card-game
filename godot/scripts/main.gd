class_name App
extends Control
# ===== 앱 뼈대: 상단 상태바 · 화면 · 하단 탭바 · 오버레이(팩 개봉) · 카드 상세 · 시트 · 모달 · 토스트 =====

static var I: App

const TABS := [
	["collection", "도감", "book"],
	["deck", "덱", "cards"],
	["home", "팩", "pack"],
	["battle", "대전", "swords"],
	["missions", "미션", "check"],
]

var current := "home"
var status_bar: HBoxContainer
var content: Control
var tabbar: HBoxContainer
var overlay: Control
var inspect_layer: Control
var sheet_layer: Control
var modal_layer: Control
var toast_box: PanelContainer
var toast_label: RichTextLabel
var toast_tween: Tween
var screen: Control
var battle_mode := false
var show_new := {}   # 도감에서 NEW 표시할 카드

func _ready() -> void:
	I = self
	theme = _make_theme()
	var bg := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/stripes.gdshader")
	bg.material = m
	UI.full(bg)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var col := UI.vbox(0)
	UI.full(col)
	add_child(col)
	status_bar = UI.hbox(8)
	col.add_child(UI.margin(status_bar, 12, 10, 12, 6))
	content = Control.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.clip_contents = true
	col.add_child(content)
	var tb_wrap := Control.new()
	tb_wrap.custom_minimum_size = Vector2(0, 66)
	col.add_child(tb_wrap)
	var tb_bg := UI.grad_rect(Color("#3A4080"), Color("#333A72"), UI.NAVY, 0, 0, 180)
	UI.full(tb_bg)
	tb_wrap.add_child(tb_bg)
	var tb_line := ColorRect.new()
	tb_line.color = UI.INK
	tb_line.anchor_right = 1.0
	tb_line.offset_bottom = 3
	tb_wrap.add_child(tb_line)
	tabbar = UI.hbox(0)
	tabbar.anchor_right = 1.0
	tabbar.anchor_bottom = 1.0
	tabbar.offset_left = 6
	tabbar.offset_right = -6
	tb_wrap.add_child(tabbar)

	for n in ["overlay", "inspect_layer", "sheet_layer", "modal_layer"]:
		var c := Control.new()
		UI.full(c)
		c.visible = false
		add_child(c)
		set(n, c)
	_build_toast()

	# 화면 안의 장식용 노드가 클릭·스크롤을 삼키지 않도록: 새로 들어오는 노드는 입력을 부모에게도 넘긴다
	get_tree().node_added.connect(_on_node_added)
	Game.changed.connect(render_header)
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_tick)
	add_child(t)
	go("home")
	# 화면 점검 모드 (godot --path . -- --test)
	if OS.get_cmdline_user_args().has("--test"):
		var d: Node = load("res://tests/driver.gd").new()
		add_child(d)

func _on_node_added(n: Node) -> void:
	if n is Control and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP and is_ancestor_of(n):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = UI.F_BODY
	th.default_font_size = 14
	th.set_color("font_color", "Label", UI.INK)
	var sb := StyleBoxEmpty.new()
	th.set_stylebox("panel", "ScrollContainer", sb)
	return th

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		close_inspect()
		close_sheet()

# ---------- 화면 전환 ----------
func go(scr: String) -> void:
	if scr == "collection":
		show_new = {}
		for id in Game.S.newIds:
			show_new[id] = true
		Game.S.newIds = []
		Game.save()
	current = scr
	close_inspect()
	close_sheet()
	rerender()

func rerender() -> void:
	render_header()
	if screen:
		content.remove_child(screen)
		screen.queue_free()
	match current:
		"home": screen = HomeScreen.new()
		"collection": screen = CollectionScreen.new()
		"deck": screen = DeckScreen.new()
		"battle": screen = BattleScreen.new()
		"missions": screen = MissionsScreen.new()
	UI.full(screen)
	content.add_child(screen)

# 화면을 다시 만들되 스크롤 위치는 유지
func refresh() -> void:
	var sc := _find_scroll(screen)
	var v := sc.scroll_vertical if sc else 0
	rerender()
	if v > 0:
		await get_tree().process_frame
		var sc2 := _find_scroll(screen)
		if sc2:
			sc2.scroll_vertical = v

func _find_scroll(n: Node) -> ScrollContainer:
	if n == null:
		return null
	if n is ScrollContainer:
		return n
	for c in n.get_children():
		var r := _find_scroll(c)
		if r:
			return r
	return null

# 공통 페이지 틀: 스크롤 + 좌우 여백 + 세로 목록
static func page() -> Array:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	UI.full(sc)
	var v := UI.vbox(12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(UI.margin(v, 14, 4, 14, 24))
	sc.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return [sc, v]

# ---------- 상단 상태바 ----------
func render_header() -> void:
	render_status()
	render_tabbar()

func render_status() -> void:
	UI.clear(status_bar)
	if battle_mode:
		status_bar.get_parent().visible = false
		return
	status_bar.get_parent().visible = true
	var S := Game.S
	var need := Game.xp_need(S.level)
	var player := Button.new()
	player.flat = true
	player.focus_mode = Control.FOCUS_NONE
	player.pressed.connect(go.bind("missions"))
	var ph := UI.hbox(6)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(level_shield(S.level, 40))
	var pv := UI.vbox(3, BoxContainer.ALIGNMENT_CENTER)
	pv.add_child(UI.txt("컬렉터", 12, UI.INK, true))
	var xb := UI.pbar(float(S.xp) / need, "%d/%d" % [S.xp, need], 15, UI.BLUE, Color("#8FB0FF"))
	xb.custom_minimum_size = Vector2(78, 15)
	pv.add_child(xb)
	ph.add_child(pv)
	player.add_child(ph)
	player.custom_minimum_size = Vector2(128, 46)
	status_bar.add_child(player)
	status_bar.add_child(UI.spacer())
	status_bar.add_child(pill("coin", UI.fmt_num(S.gold)))
	status_bar.add_child(pill("dust", UI.fmt_num(S.dust)))
	status_bar.add_child(pill("ticket", str(Game.pack_count())))

static func level_shield(lv: int, sz: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(sz, sz * 1.1)
	var p := Panel.new()
	var s := UI.sbox(Color("#3D74FF"), 10, 2.5, UI.INK, 3)
	s.corner_radius_bottom_left = int(sz * 0.5)
	s.corner_radius_bottom_right = int(sz * 0.5)
	p.add_theme_stylebox_override("panel", s)
	UI.full(p)
	c.add_child(p)
	var l := UI.dt(str(lv), int(sz * 0.48), Color.WHITE, 3, 2)
	UI.full(l)
	l.offset_top = -3
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_child(l)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func pill(ic: String, val: String) -> Control:
	var c := Control.new()
	var l := UI.dt(val, 15, Color.WHITE, 2.5, 2)
	var p := UI.panel(UI.pad(UI.sbox(UI.NAVY, 10, 2, UI.INK, 2), 22, 2, 8, 4), l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(p)
	var i := UI.cicon(ic, 30)
	i.position = Vector2(-13, 0)
	c.add_child(i)
	p.custom_minimum_size.y = 30
	c.custom_minimum_size = Vector2(60, 32)
	p.resized.connect(func(): c.custom_minimum_size = Vector2(p.size.x, 32))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return UI.margin(c, 12, 0, 0, 0)

# ---------- 하단 탭바 (활성 탭이 솟아오름) ----------
func render_tabbar() -> void:
	UI.clear(tabbar)
	tabbar.get_parent().visible = not battle_mode
	var dots := {
		"collection": Game.S.newIds.size() > 0 or Game.milestone_claimable(),
		"deck": Game.S.deck.size() != Game.DECK_SIZE,
		"missions": Game.mission_claimable(),
	}
	var n := Game.pack_count()
	for t in TABS:
		var id: String = t[0]
		var active := current == id
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.45 if active else 1.0
		b.pressed.connect(go.bind(id))
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var wrap := Control.new()
		UI.full(wrap)
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(wrap)
		if active:
			var center_tab := id == "home"
			var bgc := UI.grad_rect(Color("#FFE36E") if center_tab else Color("#7FA6FF"),
				Color("#FFC21A") if center_tab else Color("#4B7DFF"),
				Color("#FFA800") if center_tab else Color("#3563EA"), 16, 3, 180)
			bgc.anchor_right = 1.0
			bgc.anchor_bottom = 1.0
			bgc.offset_top = -12
			bgc.offset_bottom = 20
			wrap.add_child(bgc)
		var v := UI.vbox(1, BoxContainer.ALIGNMENT_CENTER)
		UI.full(v)
		if active:
			v.offset_top = -14
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(v)
		var col := Color.WHITE if active else (Color("#FFD43B") if id == "home" else Color(1, 1, 1, 0.5))
		var ic_holder := Control.new()
		var isz := 34.0 if active else 28.0
		ic_holder.custom_minimum_size = Vector2(isz, isz)
		ic_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if active:
			var shadow := UI.icon(t[2], isz, UI.INK)
			shadow.position = Vector2(0, 2)
			ic_holder.add_child(shadow)
		ic_holder.add_child(UI.icon(t[2], isz, col))
		if dots.get(id, false):
			var d := Panel.new()
			d.add_theme_stylebox_override("panel", UI.sbox(UI.RED, 6, 2))
			d.size = Vector2(12, 12)
			d.position = Vector2(isz - 6, -3)
			d.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic_holder.add_child(d)
		if id == "home" and n > 0:
			var cnt := UI.panel(UI.pad(UI.sbox(UI.RED, 9, 2), 5, 0, 5, 1), UI.dt(str(n), 12, Color.WHITE, 2, 0))
			cnt.position = Vector2(isz - 8, -8)
			cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic_holder.add_child(cnt)
		v.add_child(ic_holder)
		if active:
			var l := UI.dt(t[1], 13, Color.WHITE, 2.5, 2)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		tabbar.add_child(b)

func set_battle_mode(on: bool) -> void:
	battle_mode = on
	render_header()

# ---------- 주기적 갱신 (무료 팩 충전 · 자정 초기화) ----------
func _tick() -> void:
	var before: int = Game.S.freeCharge
	Game.tick_free()
	if Game.S.freeCharge != before:
		Game.save()
		render_header()
		if current == "home" and not overlay.visible:
			rerender()
	if screen and screen.has_method("tick"):
		screen.tick()
	if Game.S.daily.date != Game.today_str():
		Game.check_daily()
		Game.save()
		render_header()
		if current == "missions":
			rerender()

# ---------- 토스트 ----------
func _build_toast() -> void:
	toast_label = UI.rich("", 14, Color.WHITE, true)
	toast_label.add_theme_color_override("default_color", Color.WHITE)
	toast_label.custom_minimum_size = Vector2(260, 0)
	toast_box = UI.panel(UI.pad(UI.sbox(Color(0.133, 0.149, 0.29, 0.94), 14, 0), 16, 10, 16, 10), toast_label)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.anchor_top = 1.0
	toast_box.anchor_bottom = 1.0
	toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_box.offset_bottom = -92
	toast_box.modulate.a = 0.0
	add_child(toast_box)

func toast(msg: String) -> void:
	toast_label.text = "[center]%s[/center]" % msg
	move_child(toast_box, get_child_count() - 1)
	if toast_tween:
		toast_tween.kill()
	toast_box.modulate.a = 0.0
	toast_tween = create_tween()
	toast_tween.tween_property(toast_box, "modulate:a", 1.0, 0.18)
	toast_tween.tween_interval(2.0)
	toast_tween.tween_property(toast_box, "modulate:a", 0.0, 0.3)

# ---------- 모달 ----------
func show_modal(body: Control, dismissible: bool = true) -> void:
	UI.clear(modal_layer)
	modal_layer.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0.133, 0.149, 0.29, 0.45)
	UI.full(dim)
	modal_layer.add_child(dim)
	if dismissible:
		dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close_modal())
	var boxp := UI.panel(UI.pad(UI.sbox(Color.WHITE, 24, 3, UI.INK, 6), 20, 24, 20, 26), body)
	boxp.custom_minimum_size = Vector2(320, 0)
	var cc := CenterContainer.new()
	UI.full(cc)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(boxp)
	modal_layer.add_child(cc)
	boxp.pivot_offset = boxp.get_combined_minimum_size() / 2.0
	boxp.scale = Vector2(0.85, 0.85)
	create_tween().tween_property(boxp, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func close_modal() -> void:
	modal_layer.visible = false
	UI.clear(modal_layer)

func ask_confirm(title: String, text: String, ok_label: String, on_ok: Callable, danger: bool = false) -> void:
	var v := UI.vbox(14)
	var t := UI.dtp(title, 22)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var p := UI.txt(text, 15, UI.SUB, false, true)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.custom_minimum_size = Vector2(270, 0)
	v.add_child(p)
	var row := UI.hbox(10, BoxContainer.ALIGNMENT_CENTER)
	var cancel := GButton.make("취소", "def", 50, 17)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(close_modal)
	var ok := GButton.make(ok_label, "red" if danger else "blue", 50, 17)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(func(): close_modal(); on_ok.call())
	row.add_child(cancel)
	row.add_child(ok)
	v.add_child(row)
	show_modal(v)

# ---------- 아래에서 올라오는 시트 ----------
func open_sheet(body: Control) -> void:
	UI.clear(sheet_layer)
	sheet_layer.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0.133, 0.149, 0.29, 0.4)
	UI.full(dim)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close_sheet())
	sheet_layer.add_child(dim)
	var s := UI.sbox(Color.WHITE, 26, 3, UI.INK, 0)
	s.corner_radius_bottom_left = 0
	s.corner_radius_bottom_right = 0
	s.border_width_bottom = 0
	var v := UI.vbox(10)
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 36)
	var handle := Panel.new()
	handle.add_theme_stylebox_override("panel", UI.sbox(UI.LINE, 3, 0))
	handle.anchor_left = 0.5
	handle.anchor_right = 0.5
	handle.offset_left = -22
	handle.offset_right = 22
	handle.offset_top = 0
	handle.offset_bottom = 6
	top.add_child(handle)
	var x := icon_btn("close", close_sheet, 34)
	x.anchor_left = 1.0
	x.anchor_right = 1.0
	x.offset_left = -36
	x.offset_top = 0
	top.add_child(x)
	v.add_child(top)
	v.add_child(body)
	var sheet := UI.panel(UI.pad(s, 18, 10, 18, 26), v)
	sheet.anchor_top = 1.0
	sheet.anchor_right = 1.0
	sheet.anchor_bottom = 1.0
	sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sheet_layer.add_child(sheet)
	sheet.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(sheet):
		return
	var final_y := sheet.position.y
	sheet.position.y = final_y + sheet.size.y
	sheet.modulate.a = 1.0
	create_tween().tween_property(sheet, "position:y", final_y, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func close_sheet() -> void:
	sheet_layer.visible = false
	UI.clear(sheet_layer)

# 네모 아이콘 버튼 (흰 바탕)
static func icon_btn(ic: String, cb: Callable, sz: float = 40.0) -> GButton:
	var b := GButton.make("", "def", sz, 14, UI.icon(ic, sz * 0.5, UI.INK))
	b.custom_minimum_size = Vector2(sz, sz)
	b.pressed.connect(cb)
	return b

# ---------- 오버레이 (팩 개봉 무대) ----------
func open_overlay(node: Control) -> void:
	UI.clear(overlay)
	overlay.visible = true
	UI.full(node)
	overlay.add_child(node)
	overlay.modulate.a = 0.0
	create_tween().tween_property(overlay, "modulate:a", 1.0, 0.25)

func close_overlay() -> void:
	overlay.visible = false
	UI.clear(overlay)
	rerender()

# ---------- 카드 상세 보기 (드래그로 3D 회전) ----------
func inspect_card(id: String, o: Dictionary = {}) -> void:
	UI.clear(inspect_layer)
	inspect_layer.visible = true
	var c: Dictionary = Data.CARD_MAP[id]
	var r: Dictionary = Data.RARITY[c.rar]
	var n := Game.owned(id)
	var ps := Game.playset(id)
	var ro: bool = o.get("readOnly", false)
	var locked := not ro and n == 0
	var shiny: bool = o.get("shiny", Game.has_shiny(id))
	var can_craft: bool = n < ps and Game.S.dust >= r.craft

	var dim := ColorRect.new()
	dim.color = Color(0.92, 0.94, 0.98, 0.96)
	UI.full(dim)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: close_inspect())
	inspect_layer.add_child(dim)
	var rays := rays_rect(r.color if not locked else UI.FAINT, 0.22)
	rays.size = Vector2(760, 760)
	inspect_layer.add_child(rays)

	var v := UI.vbox(10, BoxContainer.ALIGNMENT_CENTER)
	UI.full(v)
	v.offset_top = 40
	v.offset_bottom = -16
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspect_layer.add_child(v)
	var w := minf(290.0, size.x * 0.7)
	var card := CardView.make(id, w, {"shiny": shiny, "locked": locked})
	card.drag_tilt = true
	var holder := Control.new()
	holder.custom_minimum_size = card.size
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(card)
	v.add_child(holder)
	var hint := UI.hbox(6, BoxContainer.ALIGNMENT_CENTER)
	hint.add_child(UI.icon("rotate", 16, UI.SUB))
	hint.add_child(UI.txt("카드를 드래그해서 돌려보세요", 13, UI.SUB, true))
	v.add_child(hint)

	var pv := UI.vbox(8)
	var title := UI.hbox(8)
	title.add_child(UI.txt("아직 발견하지 못한 카드" if locked else c.name, 19, UI.INK, true))
	title.add_child(UI.panel(UI.pad(UI.sbox(r.color, 8, 2), 8, 1, 8, 2), UI.dt(r.name, 13, Color.WHITE, 2, 0)))
	pv.add_child(title)
	var meta := UI.hbox(6)
	meta.add_child(UI.el_icon(c.el, 20))
	meta.add_child(UI.txt("%s 속성 · 비용 %d · 파워 %d" % [Data.ELEMENTS[c.el].name, c.cost, c.pow], 14, UI.SUB, true))
	pv.add_child(meta)
	if not ro:
		pv.add_child(UI.rich("보유 [b]%d[/b] / %d장%s" % [n, ps, " · [color=#22A8C8]반짝이 보유[/color]" if Game.has_shiny(id) else ""], 14))
		var acts := UI.hbox(10)
		var cb := GButton.make("제작", "blue", 48, 16)
		cb.add_content(UI.cicon("dust", 20))
		cb.add_content(UI.dt(str(r.craft), 16, Color.WHITE, 2.5, 1))
		cb.disabled = not can_craft
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(func(): _craft(id))
		var db := GButton.make("분해 +%d" % r.dust, "def", 48, 16)
		db.disabled = n == 0
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.pressed.connect(func(): _dust(id))
		acts.add_child(cb)
		acts.add_child(db)
		pv.add_child(acts)
		if n < ps and Game.S.dust < r.craft:
			pv.add_child(UI.txt("제작하려면 가루가 %d 더 필요해요" % (r.craft - Game.S.dust), 13, UI.SUB, true))
		if n >= ps:
			pv.add_child(UI.txt("덱에 넣을 수 있는 최대 수량을 모았어요", 13, UI.SUB, true))
	var pbox := UI.box(pv, 14)
	pbox.custom_minimum_size = Vector2(minf(360, size.x - 28), 0)
	pbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pbox)

	var x := icon_btn("close", close_inspect, 42)
	x.position = Vector2(size.x - 56, 14)
	inspect_layer.add_child(x)
	await get_tree().process_frame
	if is_instance_valid(rays) and is_instance_valid(holder):
		rays.position = holder.get_global_rect().get_center() - rays.size / 2.0
	return

func close_inspect() -> void:
	inspect_layer.visible = false
	UI.clear(inspect_layer)

func _craft(id: String) -> void:
	if Game.craft_card(id):
		refresh()
		inspect_card(id)
		toast("%s 제작 완료!" % Data.CARD_MAP[id].name)
		await get_tree().process_frame
		Fx.burst(self, size / 2.0 - Vector2(0, 80), Data.RARITY[Data.CARD_MAP[id].rar].color, 24)

func _dust(id: String) -> void:
	var c: Dictionary = Data.CARD_MAP[id]
	ask_confirm("카드 분해", "%s 1장을 분해하고 가루 %d을(를) 받을까요?" % [c.name, Data.RARITY[c.rar].dust], "분해", func():
		if Game.dust_card(id):
			toast("덱에서도 1장 빠졌어요")
		refresh()
		inspect_card(id), true)

# 회전 광선 사각형
static func rays_rect(col: Color, alpha: float = 0.34, speed: float = 0.21) -> ColorRect:
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rays.gdshader")
	m.set_shader_parameter("ray_color", col)
	m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("speed", speed)
	r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
