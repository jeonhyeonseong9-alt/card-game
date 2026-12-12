class_name CardView
extends Control
# ===== 카드 한 장 그리기 (웹판 cardHTML) =====
# 크기 w만 주면 비율(1:1.4)대로 테두리·그림·비용·파워·이름·능력·홀로를 배치한다.
# 우클릭 드래그(모바일: 길게 누르기)로 3D 틸트, 왼쪽 클릭은 pressed 신호.

signal pressed

const FRAME := {
	"C": [Color("#F7F9FC"), Color("#E2E7F0"), Color("#CDD4E2"), 0.0],
	"U": [Color("#EAFBF0"), Color("#BCEBCB"), Color("#8EDBA9"), 0.0],
	"R": [Color("#F2F7FF"), Color("#9EC0FF"), Color("#6C98FF"), 0.0],
	"E": [Color("#EBDDFF"), Color("#9B6BFF"), Color("#F4ECFF"), 0.06],
	"L": [Color("#FFF6D6"), Color("#FFC93D"), Color("#FFAA14"), 0.1],
	"locked": [Color("#E9ECF3"), Color("#D9DEE8"), Color("#C9CFDC"), 0.0],
}
const LONG_PRESS := 0.33

var id := ""
var w := 116.0
var opts := {}
var c: Dictionary
var locked := false
var shiny := false
var drag_tilt := false   # true면 왼쪽 드래그로 바로 틸트 (카드 상세 보기)
var tilt_enabled := true
var layers: Array = []   # 전설 패럴랙스 레이어 [노드, 세기, 확대]
var _press: Dictionary = {}
var _lp_timer: SceneTreeTimer

static func make(card_id: String, width: float, o: Dictionary = {}) -> CardView:
	var v := CardView.new()
	v.id = card_id
	v.w = width
	v.opts = o
	v._build()
	return v

func clone(width: float) -> CardView:
	return CardView.make(id, width, opts)

func _build() -> void:
	c = Data.CARD_MAP[id]
	locked = opts.get("locked", false)
	shiny = opts.get("shiny", false)
	var rar: String = c.rar
	var size_v := Vector2(w, round(w * 1.4))
	custom_minimum_size = size_v
	size = size_v
	pivot_offset = size_v / 2.0
	mouse_filter = Control.MOUSE_FILTER_PASS
	var xs := w < 70.0
	var sm := w < 100.0 and not xs
	var ol := 1.5 if xs else (3.0 if w >= 200.0 else 2.0)
	var pad := 2.0 if xs else w * 0.035
	var radius := 7.0 if xs else w * 0.075

	# 아래 그림자
	var sh := Panel.new()
	sh.add_theme_stylebox_override("panel", UI.sbox(Color(0.133, 0.149, 0.29, 0.22), radius + ol, 0))
	sh.position = Vector2(-ol, -ol + w * 0.035)
	sh.size = size_v + Vector2(ol * 2, ol * 2)
	_add(sh)
	# 테두리 (등급색 그라데이션, 영웅·전설은 흐름)
	var fr: Array = FRAME["locked" if locked else rar]
	var frame := UI.grad_rect(fr[0], fr[1], fr[2], radius + ol, ol, 160.0 if rar != "R" else 150.0)
	frame.position = Vector2(-ol, -ol)
	frame.size = size_v + Vector2(ol * 2, ol * 2)
	(frame.material as ShaderMaterial).set_shader_parameter("size", frame.size)
	(frame.material as ShaderMaterial).set_shader_parameter("shift_speed", fr[3])
	_add(frame)
	if rar == "L" and not locked:
		var halo := Panel.new()
		var hs := StyleBoxFlat.new()
		hs.bg_color = Color(0, 0, 0, 0)
		hs.shadow_color = Color(1.0, 0.7, 0.0, 0.45)
		hs.shadow_size = int(w * 0.12)
		hs.set_corner_radius_all(int(radius))
		halo.add_theme_stylebox_override("panel", hs)
		halo.size = size_v
		halo.show_behind_parent = true
		_add(halo)
		move_child(halo, 0)

	# 안쪽 흰 판 (그림·글은 이 안에서 잘린다)
	var inner := Panel.new()
	var isb := UI.sbox(Color("#241640") if rar == "L" and not locked else Color.WHITE, 5.0 if xs else w * 0.05, 0)
	inner.add_theme_stylebox_override("panel", isb)
	inner.position = Vector2(pad, pad)
	inner.size = size_v - Vector2(pad, pad) * 2.0
	inner.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_add(inner)
	var iw := inner.size.x
	var ih := inner.size.y
	var full_art := rar == "L" and not locked
	var art_h := ih if (xs or full_art) else ih * (0.75 if sm else 0.54)

	# 그림
	var art := Control.new()
	art.size = Vector2(iw, art_h)
	art.clip_contents = not full_art
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(art)
	if full_art:
		var sc := [[1.12, -0.04], [1.06, -0.014], [1.0, 0.035], [1.1, 0.08]]
		var names := ["bg", "mid", "ch", "fg"]
		for i in 4:
			var t := _art_rect("res://assets/art/%s_%s.svg" % [id, names[i]], Vector2(iw, ih))
			t.scale = Vector2.ONE * sc[i][0]
			t.pivot_offset = Vector2(iw, ih) / 2.0
			if xs:
				t.scale *= 1.15
				t.pivot_offset = Vector2(iw / 2.0, ih * 0.35)
			art.add_child(t)
			layers.append([t, sc[i][1] * w, t.position])
	else:
		var paths := ["res://assets/art/%s.svg" % id]
		if rar == "L":  # 미보유 전설: 레이어 그림을 일반 그림 칸에 맞춰 보여 준다
			paths = ["res://assets/art/%s_bg.svg" % id, "res://assets/art/%s_mid.svg" % id, "res://assets/art/%s_ch.svg" % id]
		for path in paths:
			var t := _art_rect(path, art.size)
			if rar == "L":
				t.size = Vector2(iw, iw * 1.4)
				t.position.y = -iw * 0.22
			if locked:
				var m := ShaderMaterial.new()
				m.shader = preload("res://shaders/locked.gdshader")
				t.material = m
			if xs:
				t.scale = Vector2(1.25, 1.25)
				t.pivot_offset = Vector2(iw / 2.0, art_h * 0.62)
			art.add_child(t)
		if not xs:
			var line := ColorRect.new()
			line.color = Color(0.133, 0.149, 0.29, 0.55)
			line.position = Vector2(0, art_h - maxf(1.0, w * 0.012))
			line.size = Vector2(iw, maxf(1.0, w * 0.012))
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			art.add_child(line)
	if locked:
		var q := UI.dt("?", int(w * 0.24), Color.WHITE, maxf(1.5, w * 0.012), 0)
		q.size = art.size
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		art.add_child(q)

	# 홀로그램
	if not locked:
		var fk := -1
		var fmask := 0.55
		var flow := 0.0
		var fstr := 0.0
		if rar == "R":
			fk = 0; fstr = 0.5; fmask = 0.53 if not sm else 0.74
		elif rar == "E" or rar == "L":
			fk = 1; fstr = 0.16 if rar == "E" else 0.18; fmask = 0.55 if rar == "E" else 0.6; flow = 0.25
		if xs:
			fmask = 1.1
		if fk >= 0:
			_foil(inner, fk, fstr, fmask, flow)
		if shiny:
			_foil(inner, 2, 0.55, 1.1, 1.0)

	# 이름 · 능력 · 하단
	if not xs:
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 0)
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fs := w * 0.07
		if full_art:
			var bh := ih * (0.25 if sm else 0.41)
			var fade := TextureRect.new()
			var g := Gradient.new()
			g.set_color(0, Color(1, 0.988, 0.94, 0))
			g.set_color(1, Color(1, 0.988, 0.94, 0.96))
			g.add_point(0.24, Color(1, 0.988, 0.94, 0.9))
			var gt := GradientTexture2D.new()
			gt.gradient = g
			gt.fill_from = Vector2(0, 0)
			gt.fill_to = Vector2(0, 1)
			gt.width = 4
			gt.height = 64
			fade.texture = gt
			fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fade.stretch_mode = TextureRect.STRETCH_SCALE
			fade.position = Vector2(0, ih - bh)
			fade.size = Vector2(iw, bh)
			fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(fade)
			body.position = Vector2(0, ih - bh + fs * (0.4 if sm else 0.9))
			body.size = Vector2(iw, bh - fs * 0.9)
		else:
			body.position = Vector2(0, art_h)
			body.size = Vector2(iw, ih - art_h)
		inner.add_child(body)
		var name_l := UI.dtp("???" if locked else c.name, int(round(fs * (1.35 if sm else 1.15))),
			UI.FAINT if locked else (Color("#5A3A00") if full_art else UI.INK))
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if sm:
			name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			body.alignment = BoxContainer.ALIGNMENT_CENTER
			body.add_child(UI.margin(name_l, int(fs * 0.4), 0, int(fs * 0.4), 0))
		else:
			body.add_child(UI.margin(name_l, int(fs * 0.7), int(fs * 0.5), int(fs * 0.7), int(fs * 0.2)))
			var ab := UI.rich("" if locked else Data.ability_text(c), maxi(5, int(round(fs * 0.88))), Color("#4E5576"))
			ab.add_theme_constant_override("line_separation", int(fs * 0.12))
			ab.size_flags_vertical = Control.SIZE_EXPAND_FILL
			ab.fit_content = false
			ab.clip_contents = true
			var abm := UI.margin(ab, int(fs * 0.85), 0, int(fs * 0.85), 0)
			abm.size_flags_vertical = Control.SIZE_EXPAND_FILL
			body.add_child(abm)
			var foot := UI.hbox(int(fs * 0.4))
			foot.add_child(UI.el_icon(c.el, fs * 0.76 * 1.5))
			foot.add_child(UI.txt(Data.ELEMENTS[c.el].name, maxi(5, int(fs * 0.76)), UI.SUB, true))
			foot.add_child(UI.spacer())
			foot.add_child(UI.txt("%03d/%d" % [c.no, Data.CARDS.size()], maxi(5, int(fs * 0.76)), UI.FAINT, true))
			var gem := Panel.new()
			gem.add_theme_stylebox_override("panel", UI.sbox(Data.RARITY[rar].color, 2, 1))
			gem.custom_minimum_size = Vector2(fs * 0.8, fs * 0.8)
			gem.rotation_degrees = 45
			gem.pivot_offset = gem.custom_minimum_size / 2
			gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			foot.add_child(gem)
			body.add_child(UI.margin(foot, int(fs * 0.75), int(fs * 0.3), int(fs * 0.85), int(fs * 0.55)))

	# 영웅·전설 테두리 장식
	if (rar == "E" or rar == "L") and not locked:
		var orn := TextureRect.new()
		orn.texture = UI.tex("res://assets/ui/orn_%s.svg" % rar)
		orn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		orn.stretch_mode = TextureRect.STRETCH_SCALE
		orn.size = size_v
		orn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_add(orn)

	# 비용 · 파워
	var cost: int = opts.get("cost", c.cost)
	var pw: int = opts.get("pow", c.pow)
	var bs := 20.0 if xs else w * 0.21
	var top := 2.0 if xs else w * 0.045
	var cost_col := Color("#B9FFCF") if cost < c.cost else Color.WHITE
	_badge_num(str(cost), Vector2(2.0 if xs else w * 0.045, top), Vector2(bs, bs), Color("#4A80F5"), bs / 2.0, cost_col)
	var pc: String = opts.get("powCls", "")
	var pow_col := Color("#B9FFCF") if pc == "up" else (Color("#FFCACA") if pc == "down" else Color.WHITE)
	var pbs := 21.0 if xs else bs
	_badge_num(str(pw), Vector2(w - (2.0 if xs else w * 0.045) - pbs, top), Vector2(pbs, pbs), Color("#F0603A"), pbs * 0.28, pow_col)
	if locked:
		for n in get_children().slice(-2):
			n.modulate = Color(1, 1, 1, 0.6)

	var badge: String = opts.get("badge", "")
	if badge != "" and not xs:
		var b := UI.panel(UI.pad(UI.sbox(UI.RED, 8, 2, UI.INK, 2), 6, 1, 6, 3), UI.dt(badge, maxi(9, int(w * 0.085)), Color.WHITE, 2, 0))
		b.position = Vector2(w * 0.62, -w * 0.06)
		b.rotation_degrees = 8
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_add(b)

func _add(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(n)

func _art_rect(path: String, sz: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UI.tex(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.size = sz
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _foil(parent: Control, kind: int, strength: float, mask_end: float, low: float) -> void:
	var f := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/foil.gdshader")
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("mask_end", mask_end)
	m.set_shader_parameter("mask_low", low)
	f.material = m
	f.size = parent.size
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(f)

func _badge_num(t: String, pos: Vector2, sz: Vector2, col: Color, r: float, text_col: Color) -> void:
	var p := Panel.new()
	var bw := 1.5 if w < 70 else maxf(1.5, w * 0.016)
	p.add_theme_stylebox_override("panel", UI.sbox(col, r, bw))
	p.position = pos
	p.size = sz
	var hl := Panel.new()
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color(1, 1, 1, 0.28)
	hs.corner_radius_top_left = int(r)
	hs.corner_radius_top_right = int(r)
	hs.anti_aliasing = true
	hl.add_theme_stylebox_override("panel", hs)
	hl.position = Vector2(bw, bw)
	hl.size = Vector2(sz.x - bw * 2, (sz.y - bw * 2) * 0.45)
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(hl)
	var fs := (13 if sz.x <= 20 else 14) if w < 70 else int(w * 0.112)
	var l := UI.dt(t, fs, text_col, maxf(1.0, w * 0.009) if w >= 70 else 1.2, 0)
	l.size = sz
	l.position = Vector2(0, -sz.y * 0.02)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	_add(p)

# 전설 레이어 입체감: px, py는 -1 ~ 1
func set_parallax(px: float, py: float) -> void:
	for L in layers:
		var k: float = L[1]
		L[0].position = L[2] + Vector2(px * k, -py * k)

# ---------- 입력: 클릭 · 틸트 ----------
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and tilt_enabled:
			if mb.pressed:
				Tilt.begin(self, mb.global_position)
			else:
				Tilt.finish()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press = {"pos": mb.global_position, "t": Time.get_ticks_msec(), "tilt": false}
				if drag_tilt and tilt_enabled:
					_press.tilt = true
					Tilt.begin(self, mb.global_position)
				elif tilt_enabled:
					var stamp: int = _press.t
					get_tree().create_timer(LONG_PRESS).timeout.connect(func():
						if is_instance_valid(self) and not _press.is_empty() and _press.t == stamp and not _press.get("moved", false):
							_press.tilt = true
							Tilt.begin(self, _press.pos))
			else:
				if _press.is_empty():
					return
				var was_tilt: bool = _press.tilt
				var moved: bool = _press.get("moved", false)
				_press = {}
				if was_tilt:
					Tilt.finish()
				elif not moved:
					pressed.emit()
	elif e is InputEventMouseMotion:
		if Tilt.is_active_for(self):
			Tilt.move((e as InputEventMouseMotion).global_position)
		elif not _press.is_empty() and (e as InputEventMouseMotion).global_position.distance_to(_press.pos) > 10:
			_press.moved = true
