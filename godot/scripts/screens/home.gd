class_name HomeScreen
extends Control
# ===== 홈: 가운데 팩을 밀어서 바로 개봉 (웹판 renderHome + attachCut) =====

const PW := 216.0
var free_lbl: Label
var free_bar: Control
var stack: Control
var top_part: Control
var cut_fill: ColorRect
var g := {}
var cutting := false

func _ready() -> void:
	var S := Game.S
	var n := Game.pack_count()
	var full_free: bool = S.freeCharge >= Game.FREE_CAP
	var first: bool = S.stats.opened == 0
	var pg := App.page()
	add_child(pg[0])
	var v: VBoxContainer = pg[1]
	v.add_theme_constant_override("separation", 10)

	# 위쪽: 상점·확률 / 세트 리본 / 무료 팩
	var top := UI.hbox(6)
	var left := UI.vbox(8)
	left.add_child(side_btn("shop", "상점", "orange", _show_shop))
	left.add_child(side_btn("info", "확률", "blue", show_rates))
	top.add_child(left)
	var mid := UI.vbox(0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rib := UI.hbox(7)
	var no := UI.panel(UI.pad(UI.sbox(Color("#FFD43B"), 6, 2), 6, 1, 6, 2), UI.dtp("1탄", 12))
	rib.add_child(no)
	rib.add_child(UI.dt("원소의 각성", 18, Color.WHITE, 3, 2))
	var ribp := UI.panel(UI.pad(UI.sbox(Color("#7C5CF6"), 11, 2.5, UI.INK, 3), 13, 5, 13, 8), rib)
	ribp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mid.add_child(UI.margin(ribp, 0, 6, 0, 0))
	top.add_child(mid)
	var right := UI.vbox(8)
	var fb := GButton.make("", "green", 74, 12)
	fb.custom_minimum_size = Vector2(62, 74)
	var fv := UI.vbox(1, BoxContainer.ALIGNMENT_CENTER)
	fv.add_child(_center_icon("gift", 24))
	var fl := UI.dt("무료 %d/%d" % [S.freeCharge, Game.FREE_CAP], 12, Color.WHITE, 2.5, 0)
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fv.add_child(fl)
	free_lbl = UI.dt("가득" if full_free else UI.fmt_time(Game.free_remain_ms()), 10, Color.WHITE, 0, 1)
	free_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fv.add_child(free_lbl)
	free_bar = UI.pbar(1.0 if full_free else 1.0 - Game.free_remain_ms() / float(Game.FREE_INTERVAL), "", 7, Color("#FFE36E"), Color("#FFE36E"))
	free_bar.custom_minimum_size = Vector2(46, 7)
	free_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fv.add_child(free_bar)
	fb.add_content(fv)
	fb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(fb)
	top.add_child(right)
	v.add_child(top)

	# 가운데 팩
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(0, PW * 1.6 + 40)
	v.add_child(wrap)
	var glow := App.rays_rect(Color("#FFD36B") if n > 0 else UI.FAINT, 0.25, 0.12)
	glow.size = Vector2(560, 560)
	wrap.add_child(glow)
	for side in [-1, 1]:
		var back := card_back(PW * 0.76)
		back.rotation_degrees = 12 * side
		back.pivot_offset = back.size * Vector2(0.5, 1.0)
		back.set_meta("dx", side * PW * 0.26)
		wrap.add_child(back)
	stack = Control.new()
	stack.size = Vector2(PW, PW * 1.55)
	stack.mouse_filter = Control.MOUSE_FILTER_STOP
	stack.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.add_child(stack)
	var body_clip := Control.new()
	body_clip.clip_contents = true
	body_clip.position = Vector2(-10, PW * 1.55 * 0.15)
	body_clip.size = Vector2(PW + 20, PW * 1.55 * 0.85 + 10)
	var pb := pack_view(PW)
	pb.position = Vector2(10, -PW * 1.55 * 0.15)
	body_clip.add_child(pb)
	stack.add_child(body_clip)
	top_part = Control.new()
	top_part.clip_contents = true
	top_part.position = Vector2(-10, -10)
	top_part.size = Vector2(PW + 20, PW * 1.55 * 0.15 + 10)
	var pt := pack_view(PW)
	pt.position = Vector2(10, 10)
	top_part.add_child(pt)
	top_part.pivot_offset = Vector2(PW, PW * 0.2)
	stack.add_child(top_part)
	var cut_y := PW * 1.55 * 0.15
	var cut_line := ColorRect.new()
	cut_line.color = Color(1, 1, 1, 0.35)
	cut_line.position = Vector2(4, cut_y - 1)
	cut_line.size = Vector2(PW - 8, 2)
	cut_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(cut_line)
	cut_fill = ColorRect.new()
	cut_fill.color = Color("#FFE36E")
	cut_fill.position = Vector2(0, cut_y - 3)
	cut_fill.size = Vector2(0, 6)
	cut_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(cut_fill)
	if n > 0:
		var hint := Panel.new()
		hint.add_theme_stylebox_override("panel", UI.sbox(Color(1, 1, 1, 0.9), 11, 2.5))
		hint.size = Vector2(22, 22)
		hint.position = Vector2(10, cut_y - 11)
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(hint)
		var tw := hint.create_tween().set_loops()
		tw.tween_property(hint, "position:x", PW - 32, 1.1).from(10.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(hint, "modulate:a", 0.0, 1.1).from(1.0).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.5)
		var badge := UI.panel(UI.pad(UI.sbox(UI.RED, 14, 2.5, UI.INK, 2), 8, 0, 8, 2), UI.dt("×%d" % n, 18, Color.WHITE, 3, 0))
		badge.position = Vector2(PW - 30, -12)
		badge.rotation_degrees = 8
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(badge)
	else:
		var lock := UI.panel(UI.pad(UI.sbox(Color(0.133, 0.149, 0.29, 0.85), 12, 2), 14, 6, 14, 8), UI.dt("충전 중", 18, Color.WHITE, 3, 0))
		lock.position = Vector2(PW / 2 - 50, PW * 0.7)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(lock)
		stack.modulate = Color(0.75, 0.75, 0.8)
	stack.gui_input.connect(_on_pack_input)
	# 팩이 살짝 떠다닌다
	var fl_tw := stack.create_tween().set_loops()
	fl_tw.tween_property(stack, "rotation_degrees", 1.2, 1.6).set_trans(Tween.TRANS_SINE)
	fl_tw.tween_property(stack, "rotation_degrees", -1.2, 1.6).set_trans(Tween.TRANS_SINE)
	stack.pivot_offset = stack.size / 2
	wrap.resized.connect(func():
		var cx := wrap.size.x / 2.0
		stack.position = Vector2(cx - PW / 2.0, 22)
		glow.position = Vector2(cx, 22 + PW * 0.78) - glow.size / 2.0
		for b in wrap.get_children():
			if b.has_meta("dx"):
				b.position = Vector2(cx - b.size.x / 2.0 + b.get_meta("dx"), 22 + PW * 0.2))

	var hint_txt := ""
	if n > 0:
		hint_txt = ("환영 선물로 팩 [b]%d[/b]개가 도착했어요!\n" % n if first else "") + "팩을 탭하거나 윗부분을 옆으로 밀어서 뜯어보세요"
	else:
		hint_txt = "팩이 없어요 · 무료 팩 충전을 기다리거나 [b]상점[/b]에서 구매하세요"
	v.add_child(UI.rich(hint_txt, 14, UI.SUB, true))

	if Game.TEST_MODE:
		var tb := UI.vbox(6)
		tb.add_child(UI.txt("테스트 · 다음 팩 마지막 카드", 12, UI.SUB, true))
		var seg := UI.hbox(4)
		for opt in [["", "랜덤"], ["R", "희귀"], ["E", "영웅"], ["L", "전설"]]:
			var on: bool = S.get("testLast", "") == opt[0]
			var k := "def"
			if on:
				k = {"": "navy", "R": "blue", "E": "purple", "L": "cta"}[opt[0]]
			var b := GButton.make(opt[1], k, 36, 14)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var val: String = opt[0]
			b.pressed.connect(func(): _set_test_last(val))
			seg.add_child(b)
		tb.add_child(seg)
		var tbox := UI.panel(UI.pad(UI.sbox(Color("#F6F8FC"), 14, 2, Color("#C9D0E2")), 12, 8, 12, 10), tb)
		v.add_child(tbox)

	var pity := UI.vbox(8)
	var R: Dictionary = Data.PACK_RATES
	pity.add_child(_pity_row("영웅 확정", float(S.pity.e) / R.pityE, "%d팩 남음" % (R.pityE - S.pity.e), Color("#9B5CFF"), Color("#CDAEFF")))
	pity.add_child(_pity_row("전설 확정", float(S.pity.l) / R.pityL, "%d팩 남음" % (R.pityL - S.pity.l), Color("#FFB300"), Color("#FFE36E")))
	v.add_child(pity)

func _pity_row(label: String, ratio: float, text: String, c: Color, c2: Color) -> Control:
	var h := UI.hbox(10)
	var l := UI.dtp(label, 14, UI.INK)
	l.custom_minimum_size = Vector2(70, 0)
	h.add_child(l)
	h.add_child(UI.pbar(ratio, text, 22, c, c2))
	return h

static func _center_icon(name: String, sz: float, col: Color = Color.WHITE) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(sz, sz)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := UI.icon(name, sz, UI.INK)
	sh.position = Vector2(0, 1.5)
	c.add_child(sh)
	c.add_child(UI.icon(name, sz, col))
	return c

static func side_btn(icon: String, label: String, kind: String, cb: Callable) -> GButton:
	var b := GButton.make("", kind, 58, 12)
	var sv := UI.vbox(1, BoxContainer.ALIGNMENT_CENTER)
	sv.add_child(_center_icon(icon, 24))
	var l := UI.dt(label, 12, Color.WHITE, 2.5, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(l)
	b.add_content(sv)
	b.custom_minimum_size = Vector2(62, 58)
	b.pressed.connect(cb)
	return b

func tick() -> void:
	if is_instance_valid(free_lbl) and Game.S.freeCharge < Game.FREE_CAP:
		free_lbl.text = UI.fmt_time(Game.free_remain_ms())

func _set_test_last(v: String) -> void:
	Game.S.testLast = v
	Game.save()
	App.I.toast(("다음 팩 마지막 카드: [b]%s[/b]" % Data.RARITY[v].name) if v != "" else "마지막 카드: 랜덤")
	App.I.refresh()

# ---------- 팩 그래픽 ----------
static func pack_view(pw: float) -> Control:
	var root := Control.new()
	root.size = Vector2(pw, pw * 1.55)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := UI.grad_rect(Color("#7B4DFF"), Color("#3A1F8F"), Color("#1C1450"), 16, 3)
	(face.material as ShaderMaterial).set_shader_parameter("radial", true)
	face.size = root.size
	(face.material as ShaderMaterial).set_shader_parameter("size", face.size)
	root.add_child(face)
	var inner := Control.new()
	inner.position = Vector2(3, 3)
	inner.size = root.size - Vector2(6, 6)
	inner.clip_contents = true
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(inner)
	var warm := TextureRect.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.75, 0.35, 0.55))
	gr.set_color(1, Color(1.0, 0.75, 0.35, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	warm.texture = gt
	warm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	warm.size = Vector2(pw * 0.95, pw * 0.9)
	warm.position = Vector2(pw * 0.025, pw * 1.55 * 0.42 - pw * 0.45)
	warm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(warm)
	for y in [0.0, 1.0]:
		var cr := ColorRect.new()
		cr.color = Color(1, 1, 1, 0.2)
		var hh := pw * 1.55 * 0.065
		cr.size = Vector2(inner.size.x, hh)
		cr.position = Vector2(0, 0 if y == 0.0 else inner.size.y - hh)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(cr)
		var ln := ColorRect.new()
		ln.color = Color(0.133, 0.149, 0.29, 0.6)
		ln.size = Vector2(inner.size.x, 2)
		ln.position = Vector2(0, hh if y == 0.0 else inner.size.y - hh - 2)
		ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(ln)
		for k in int(inner.size.x / 10.0) + 1:
			var tooth := ColorRect.new()
			tooth.color = Color(1, 1, 1, 0.18)
			tooth.size = Vector2(5, hh)
			tooth.position = Vector2(k * 10, cr.position.y)
			tooth.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(tooth)
	var col := UI.vbox(2)
	col.position = Vector2(0, pw * 1.55 * 0.2)
	col.size = Vector2(inner.size.x, inner.size.y * 0.75)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(col)
	var brand := UI.dt("ELEMENTAL", int(pw * 0.11), Color("#FFE27A"), 4, 3)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(brand)
	var st := UI.dt("원소의 각성", int(pw * 0.068), Color.WHITE, 3, 0)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(st)
	var hero := TextureRect.new()
	hero.texture = UI.tex("res://assets/art/pack_hero.svg")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.custom_minimum_size = Vector2(pw * 0.7, pw * 0.62)
	hero.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hero)
	var orbs := UI.hbox(6, BoxContainer.ALIGNMENT_CENTER)
	for el in Data.EL_ORDER:
		orbs.add_child(UI.el_icon(el, pw * 0.1))
	col.add_child(orbs)
	var cnt := UI.dt("카드 5장", int(pw * 0.06), Color.WHITE, 2.5, 0)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(UI.margin(cnt, 0, 4, 0, 0))
	return root

static func card_back(w: float) -> Control:
	var root := Control.new()
	root.size = Vector2(w, round(w * 1.4))
	root.custom_minimum_size = root.size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var xs := w < 70
	var ol := 1.5 if xs else (3.0 if w >= 200 else 2.5)
	var frame := UI.grad_rect(Color("#F7F9FC"), Color("#E2E7F0"), Color("#CDD4E2"), w * 0.075 + ol, ol, 160)
	frame.position = Vector2(-ol, -ol)
	frame.size = root.size + Vector2(ol, ol) * 2
	(frame.material as ShaderMaterial).set_shader_parameter("size", frame.size)
	root.add_child(frame)
	var p := 2.0 if xs else w * 0.035
	var inner := UI.grad_rect(Color("#4A3FA8"), Color("#2C2A78"), Color("#1C1450"), w * 0.05, 0, 160)
	(inner.material as ShaderMaterial).set_shader_parameter("radial", true)
	inner.position = Vector2(p, p)
	inner.size = root.size - Vector2(p, p) * 2
	(inner.material as ShaderMaterial).set_shader_parameter("size", inner.size)
	root.add_child(inner)
	var rim := Panel.new()
	var rs := UI.sbox(Color(0, 0, 0, 0), w * 0.035, maxf(1.0, w * 0.012), Color(1.0, 0.83, 0.42, 0.5))
	rs.draw_center = false
	rim.add_theme_stylebox_override("panel", rs)
	rim.position = inner.position + inner.size * 0.06
	rim.size = inner.size * 0.88
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rim)
	var emb := TextureRect.new()
	emb.texture = UI.tex("res://assets/ui/emblem.svg")
	emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emb.size = Vector2(w * 0.46, w * 0.46)
	emb.position = Vector2(w * 0.27, root.size.y * 0.5 - w * 0.3)
	emb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	emb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(emb)
	if not xs:
		var word := UI.dtp("ELEMENTAL", int(w * 0.065), Color("#FFD36B"))
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.size = Vector2(w, w * 0.1)
		word.position = Vector2(0, root.size.y * 0.5 + w * 0.2)
		root.add_child(word)
	return root

# ---------- 팩 뜯기 제스처 (윗부분을 옆으로 밀기 / 탭하면 자동) ----------
func _on_pack_input(e: InputEvent) -> void:
	if cutting:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			g = {"x0": e.position.x, "t0": Time.get_ticks_msec(), "max": 0.0}
		elif not g.is_empty():
			var gg := g
			g = {}
			if gg.max < 10 and Time.get_ticks_msec() - gg.t0 < 600:
				auto_cut()
			else:
				create_tween().tween_property(cut_fill, "size:x", 0.0, 0.25)
	elif e is InputEventMouseMotion and not g.is_empty():
		var dx: float = e.position.x - g.x0
		g.max = maxf(g.max, absf(dx))
		if not Game.can_open_pack():
			return
		var a: float = clampf(g.x0, 0, PW)
		var b: float = clampf(e.position.x, 0, PW)
		cut_fill.position.x = minf(a, b)
		cut_fill.size.x = absf(b - a)
		if absf(dx) > PW * 0.55:
			g = {}
			cut_fill.position.x = 0
			cut_fill.size.x = PW
			do_cut()

func auto_cut() -> void:
	if cutting:
		return
	if not Game.can_open_pack():
		no_pack_toast()
		return
	cutting = true
	cut_fill.position.x = 0
	var tw := create_tween()
	tw.tween_property(cut_fill, "size:x", PW, 0.32).from(0.0).set_ease(Tween.EASE_IN)
	await tw.finished
	cutting = false
	do_cut()

static func no_pack_toast() -> void:
	if Game.S.gold >= Game.PACK_PRICE:
		App.I.toast("열 수 있는 팩이 없어요 · 골드로 구매할 수 있어요")
	else:
		App.I.toast("다음 무료 팩까지 %s" % UI.fmt_time(Game.free_remain_ms()))

func do_cut() -> void:
	if cutting:
		return
	if not Game.can_open_pack():
		no_pack_toast()
		return
	cutting = true
	Game.consume_pack()
	var res := Game.open_pack()
	App.I.render_header()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(top_part, "position", top_part.position + Vector2(120, -90), 0.6).set_ease(Tween.EASE_IN)
	tw.tween_property(top_part, "rotation_degrees", 28.0, 0.6)
	tw.tween_property(top_part, "modulate:a", 0.0, 0.6)
	await get_tree().create_timer(0.64).timeout
	cutting = false
	App.I.open_overlay(PackStage.new(res))

# ---------- 상점 · 확률 ----------
func _show_shop() -> void:
	show_shop()

static func show_shop() -> void:
	var v := UI.vbox(10)
	var t := UI.dt("상점", 26, Color.WHITE, 4, 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(UI.rich("보유 [b]%s[/b] 골드 · 팩 1개 %d골드" % [UI.fmt_num(Game.S.gold), Game.PACK_PRICE], 14, UI.SUB, true))
	var row := UI.hbox(10)
	for opt in [[1, ""], [10, "인기"], [50, "대량"]]:
		var n: int = opt[0]
		var b := GButton.make("", "def", 150, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = Game.S.gold < n * Game.PACK_PRICE
		var iv := UI.vbox(6, BoxContainer.ALIGNMENT_CENTER)
		var art := Control.new()
		art.custom_minimum_size = Vector2(60, 56)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var k := mini(3, n)
		for i in k:
			var mp := UI.grad_rect(Color("#7B4DFF"), Color("#3A1F8F"), Color("#1C1450"), 5, 2, 180)
			mp.size = Vector2(32, 46)
			mp.position = Vector2(14 + (i - (k - 1) / 2.0) * 12, 6)
			mp.rotation_degrees = (i - (k - 1) / 2.0) * 10
			mp.pivot_offset = Vector2(16, 46)
			(mp.material as ShaderMaterial).set_shader_parameter("size", mp.size)
			art.add_child(mp)
		var ac := UI.center(art)
		ac.mouse_filter = Control.MOUSE_FILTER_IGNORE
		iv.add_child(ac)
		var nl := UI.dtp("팩 %d개" % n, 17)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		iv.add_child(nl)
		var price := UI.hbox(4, BoxContainer.ALIGNMENT_CENTER)
		price.add_child(UI.cicon("coin", 20))
		price.add_child(UI.dtp(UI.fmt_num(n * Game.PACK_PRICE), 15))
		iv.add_child(price)
		b.add_content(iv)
		if opt[1] != "":
			var tag := UI.panel(UI.pad(UI.sbox(UI.RED, 8, 2), 7, 0, 7, 2), UI.dt(opt[1], 12, Color.WHITE, 2, 0))
			tag.position = Vector2(-6, -8)
			tag.rotation_degrees = -8
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(tag)
		b.pressed.connect(func():
			App.I.close_sheet()
			if Game.buy_pack(n):
				App.I.toast("팩 %d개를 구매했어요" % n)
				App.I.refresh()
			else:
				App.I.toast("골드가 부족해요 · 대전과 미션으로 모을 수 있어요"))
		row.add_child(b)
	v.add_child(row)
	App.I.open_sheet(v)

static func show_rates() -> void:
	var R: Dictionary = Data.PACK_RATES
	var v := UI.vbox(10)
	var t := UI.dt("확률 정보", 26, Color.WHITE, 4, 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 8)
	grid.add_child(UI.txt("", 12))
	for k in Data.RAR_ORDER:
		var hl := UI.hbox(3)
		var d := Panel.new()
		d.add_theme_stylebox_override("panel", UI.sbox(Data.RARITY[k].color, 4, 1.5))
		d.custom_minimum_size = Vector2(9, 9)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hl.add_child(d)
		hl.add_child(UI.txt(Data.RARITY[k].name, 12, UI.INK, true))
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(hl)
	for row in [["1~3번째", R.slot123], ["4번째", R.slot4], ["5번째", R.slot5], ["갓팩", R.godSlot]]:
		grid.add_child(UI.txt(row[0], 12, UI.SUB, true))
		for k in Data.RAR_ORDER:
			var w: Dictionary = row[1]
			grid.add_child(UI.txt(("%.1f%%" % (w[k] * 100.0)) if w.has(k) else "–", 13, UI.INK, true))
	v.add_child(UI.box(grid, 12))
	var notes := [
		"모든 카드는 [b]%.1f%%[/b] 확률로 [b]반짝이[/b]로 나와요" % (R.shiny * 100.0),
		"[b]%.1f%%[/b] 확률로 5장 모두 희귀 이상인 [b]갓팩[/b]이 나와요" % (R.god * 100.0),
		"[b]천장[/b] %d팩 안에 영웅 이상, %d팩 안에 전설 확정" % [R.pityE, R.pityL],
		"[b]중복 방지[/b] 덱 최대 수량(일반~영웅 2장, 전설 1장)을 채우기 전엔 다른 카드가 먼저 나와요",
		"넘치는 중복은 자동으로 [b]가루[/b]가 되고, 가루로 원하는 카드를 만들 수 있어요",
	]
	for nt in notes:
		v.add_child(UI.rich("• " + nt, 13, UI.SUB))
	v.add_child(UI.rich(Game.pity_text(), 14, UI.INK, true))
	var close := GButton.make("닫기", "def", 50, 17)
	close.pressed.connect(App.I.close_sheet)
	v.add_child(close)
	App.I.open_sheet(v)
