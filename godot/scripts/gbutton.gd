class_name GButton
extends Button
# 광택 있는 입체 버튼: 윗절반이 밝고, 아래로 두꺼운 남색 그림자. 누르면 가라앉는다.

const KINDS := {
	# [윗색, 아랫색, 글자색, 흰글자+테두리 여부]
	"def":    [Color("#FFFFFF"), Color("#ECEFF7"), UI.INK, false],
	"cta":    [Color("#FFE36E"), Color("#FFC21A"), Color.WHITE, true],
	"blue":   [Color("#8FB0FF"), Color("#3D74FF"), Color.WHITE, true],
	"green":  [Color("#8AF3AC"), Color("#2FCB66"), Color.WHITE, true],
	"red":    [Color("#FF959C"), Color("#F23F4D"), Color.WHITE, true],
	"orange": [Color("#FFC872"), Color("#FF8A1F"), Color.WHITE, true],
	"purple": [Color("#CDAEFF"), Color("#8B5CFF"), Color.WHITE, true],
	"navy":   [Color("#4A5193"), Color("#2C3163"), Color.WHITE, true],
	"gray":   [Color("#F1F3F8"), Color("#D9DFEC"), UI.FAINT, false],
}

var kind := "def"
var h := 50.0
var radius := 14.0
var drop := 4.0
var bw := 2.5
var fsize := 17
var bg: Panel
var gloss: Panel
var content: HBoxContainer
var label: Label
var _icon: Control

static func make(text: String, k: String = "def", height: float = 50.0, font_size: int = 17, ic: Control = null) -> GButton:
	var b := GButton.new()
	b.kind = k
	b.h = height
	b.fsize = font_size
	b.radius = clampf(height * 0.28, 8.0, 18.0)
	b.drop = 3.0 if height < 44 else (5.0 if height >= 60 else 4.0)
	b.bw = 2.0 if height < 40 else 2.5
	b._build(text, ic)
	return b

func _build(text: String, ic: Control) -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	bg = Panel.new()
	gloss = Panel.new()
	content = UI.hbox(5, BoxContainer.ALIGNMENT_CENTER)
	for c in [bg, gloss, content]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	if ic:
		_icon = ic
		content.add_child(ic)
	var spec: Array = KINDS[kind]
	if text != "":
		label = UI.dt(text, fsize, spec[2], 2.5 if spec[3] else 0.0, 1.5 if spec[3] else 0.0)
		content.add_child(label)
	_style()
	draw.connect(_sync)
	content.minimum_size_changed.connect(_fit)
	resized.connect(_sync)
	_fit()

func set_text_label(t: String) -> void:
	if label:
		label.text = t
		_fit()

func add_content(c: Control) -> void:
	content.add_child(c)
	_fit()

func _fit() -> void:
	var m := content.get_combined_minimum_size()
	custom_minimum_size = Vector2(maxf(custom_minimum_size.x, m.x + h * 0.5), maxf(custom_minimum_size.y, h))

func set_kind(k: String) -> void:
	kind = k
	_style()
	var spec: Array = KINDS[kind]
	if label:
		label.add_theme_color_override("font_color", spec[2])
		label.add_theme_constant_override("outline_size", 5 if spec[3] else 0)
		label.add_theme_constant_override("shadow_offset_y", 1 if spec[3] else 0)

func _style() -> void:
	var spec: Array = KINDS[kind]
	bg.add_theme_stylebox_override("panel", UI.sbox(spec[1], radius, bw, UI.INK, 0))
	var g := StyleBoxFlat.new()
	g.bg_color = spec[0]
	g.corner_radius_top_left = int(radius - bw)
	g.corner_radius_top_right = int(radius - bw)
	g.anti_aliasing = true
	gloss.add_theme_stylebox_override("panel", g)
	_sync()

func _sync() -> void:
	if not is_instance_valid(bg):
		return
	var pressed_now := get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
	var d := drop if not pressed_now else 1.0
	var y0 := drop - d
	var body_h := size.y - drop
	bg.position = Vector2(0, y0)
	bg.size = Vector2(size.x, body_h + d)
	# 그림자: 몸통 아래로 d만큼 남색 (sbox 아래 테두리를 두껍게)
	var sb := bg.get_theme_stylebox("panel") as StyleBoxFlat
	if sb:
		sb.border_width_bottom = int(round(bw + d))
	gloss.position = Vector2(bw, y0 + bw)
	gloss.size = Vector2(size.x - bw * 2, (body_h - bw * 2) * 0.48)
	content.position = Vector2(0, y0)
	content.size = Vector2(size.x, body_h)
	modulate = Color(1, 1, 1, 0.55) if disabled else Color.WHITE
