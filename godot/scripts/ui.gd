class_name UI
# ===== 공통 UI 부품: 색 · 글꼴 · 패널 · 글자 · 아이콘 · 게이지 · 리본 =====
# 웹판 v3 캐주얼 아케이드 문법: 흰 바탕, 굵은 남색 외곽선, 흰 글자 + 진한 테두리, 아래로 두꺼운 그림자

const INK := Color("#22264A")
const INK2 := Color("#3A3F6E")
const NAVY := Color("#2C3163")
const PAGE := Color("#E6EAF3")
const WELL := Color("#EEF1F8")
const TRACK := Color("#D9DFEC")
const LINE := Color("#DCE1EC")
const SUB := Color("#6B7194")
const FAINT := Color("#A3A8C3")
const BLUE := Color("#3D74FF")
const YELLOW := Color("#FFC21A")
const GREEN := Color("#2FCB66")
const RED := Color("#F23F4D")
const PURPLE := Color("#8B5CFF")
const GOLD := Color("#FFB300")

const F_DISP := preload("res://assets/fonts/BlackHanSans-Regular.ttf")
const F_BODY := preload("res://assets/fonts/Pretendard-SemiBold.otf")
const F_BOLD := preload("res://assets/fonts/Pretendard-ExtraBold.otf")

const RRECT := preload("res://shaders/rrect.gdshader")

static func tex(path: String) -> Texture2D:
	return load(path) as Texture2D

# ---------- 스타일 박스 ----------
# drop: 아래로 깔리는 단단한 그림자 두께 (웹판 box-shadow: 0 Npx 0 ink)
static func sbox(bg: Color, r: float = 14.0, bw: float = 2.5, bc: Color = INK, drop: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(int(r))
	s.border_color = bc
	s.set_border_width_all(int(round(bw)))
	s.border_width_bottom = int(round(bw + drop))
	s.anti_aliasing = true
	s.corner_detail = 10
	return s

static func pad(s: StyleBox, l: float, t: float, r: float, b: float) -> StyleBox:
	s.content_margin_left = l
	s.content_margin_top = t
	s.content_margin_right = r
	s.content_margin_bottom = b
	return s

# ---------- 글자 ----------
# 흰 글자 + 진한 테두리 + 아래 그림자 (게임 UI 공통 문법)
static func dt(text: String, size: int, color: Color = Color.WHITE, stroke: float = 3.0, shadow: float = 2.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", F_DISP)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if stroke > 0:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", int(round(stroke * 2.0)))
	if shadow > 0:
		l.add_theme_color_override("font_shadow_color", INK)
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", int(shadow))
		l.add_theme_constant_override("shadow_outline_size", int(round(stroke * 2.0)))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# 디스플레이 글꼴, 테두리 없이 (남색 글자)
static func dtp(text: String, size: int, color: Color = INK) -> Label:
	return dt(text, size, color, 0.0, 0.0)

static func txt(text: String, size: int = 14, color: Color = INK, bold: bool = false, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", F_BOLD if bold else F_BODY)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func rich(bbcode: String, size: int = 14, color: Color = INK, center: bool = false) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_theme_font_override("normal_font", F_BODY)
	r.add_theme_font_override("bold_font", F_BOLD)
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.text = ("[center]%s[/center]" % bbcode) if center else bbcode
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# ---------- 아이콘 ----------
static func icon(name: String, size: float = 24.0, color: Color = INK) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex("res://assets/ui/ic_%s.svg" % name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.modulate = color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return t

# 색이 들어간 아이콘 (코인 · 가루 · 팩권)
static func cicon(name: String, size: float = 24.0) -> TextureRect:
	return icon(name, size, Color.WHITE)

static func el_icon(el: String, size: float = 20.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex("res://assets/ui/el_%s.svg" % el)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return t

# ---------- 배치 도우미 ----------
static func hbox(sep: int = 8, align: int = BoxContainer.ALIGNMENT_BEGIN) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	b.alignment = align
	return b

static func vbox(sep: int = 8, align: int = BoxContainer.ALIGNMENT_BEGIN) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	b.alignment = align
	return b

static func margin(child: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	if child:
		m.add_child(child)
	return m

static func center(child: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.add_child(child)
	return c

static func spacer(w: float = 0.0, h: float = 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if w == 0.0 and h == 0.0:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func panel(style: StyleBox, child: Control = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	if child:
		p.add_child(child)
	return p

# 흰 상자 (웹판 .box)
static func box(child: Control, padding: int = 13) -> PanelContainer:
	return panel(pad(sbox(Color.WHITE, 18, 2.5, INK, 4), padding + 1, padding, padding + 1, padding + 4), child)

# 그라데이션 둥근 사각형 (셰이더) — 크기가 바뀌면 자동으로 따라감
static func grad_rect(c0: Color, c1: Color, c2: Color, r: float = 12.0, bw: float = 2.5, angle: float = 180.0) -> ColorRect:
	var cr := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = RRECT
	m.set_shader_parameter("c0", c0)
	m.set_shader_parameter("c1", c1)
	m.set_shader_parameter("c2", c2)
	m.set_shader_parameter("radius", r)
	m.set_shader_parameter("border", bw)
	m.set_shader_parameter("border_color", INK)
	m.set_shader_parameter("angle", angle)
	cr.material = m
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.resized.connect(func(): m.set_shader_parameter("size", cr.size))
	return cr

static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

# ---------- 게이지 ----------
# 초록 게이지 + 가운데 흰 글자 (웹판 .pbar)
static func pbar(ratio: float, text: String = "", h: float = 22.0, fill: Color = GREEN, fill_top: Color = Color("#8AF3AC")) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(40, h)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var track := Panel.new()
	track.add_theme_stylebox_override("panel", sbox(TRACK, h / 2.0, 2.5))
	full(track)
	track.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	root.add_child(track)
	var f := Control.new()
	track.add_child(f)
	f.anchor_bottom = 1.0
	f.anchor_right = clampf(ratio, 0.0, 1.0)
	var lo := ColorRect.new()
	lo.color = fill
	full(lo)
	f.add_child(lo)
	var hi := ColorRect.new()
	hi.color = fill_top
	f.add_child(hi)
	hi.anchor_right = 1.0
	hi.anchor_bottom = 0.45
	var edge := ColorRect.new()
	edge.color = INK
	f.add_child(edge)
	edge.anchor_left = 1.0
	edge.anchor_right = 1.0
	edge.anchor_bottom = 1.0
	edge.offset_left = -2
	edge.visible = ratio > 0.0 and ratio < 1.0
	var border := Panel.new()
	var bs := sbox(Color(0, 0, 0, 0), h / 2.0, 2.5)
	bs.draw_center = false
	border.add_theme_stylebox_override("panel", bs)
	full(border)
	root.add_child(border)
	if text != "":
		var l := dt(text, int(h * 0.62), Color.WHITE, 2.5, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		full(l)
		root.add_child(l)
	for c in [track, border]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root

# ---------- 리본 (남색 제목 띠) ----------
static func ribbon(text: String, kind: String = "navy", size: int = 16) -> PanelContainer:
	var cols := {"navy": NAVY, "blue": Color("#3D74FF"), "gold": Color("#FFB300"), "gray": Color("#8A90AE")}
	var p := panel(pad(sbox(cols.get(kind, NAVY), 9, 2.5, INK, 3), 14, 3, 14, 7), dt(text, size))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func page_title(text: String) -> Label:
	return dt(text, 32, Color.WHITE, 4.5, 3)

static func fmt_num(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

static func fmt_time(ms: int) -> String:
	var s := maxi(0, ceili(ms / 1000.0))
	var h := s / 3600
	var m := (s % 3600) / 60
	var x := s % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, x]
	return "%d:%02d" % [m, x]

static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
