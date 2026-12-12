extends CanvasLayer
# ===== 3D 카드 틸트 (웹판 js/tilt.js) =====
# 카드를 화면 밖 SubViewport에 2배 크기로 다시 그리고, 그 그림을 원근 셰이더로 기울여 원래 자리에 겹쳐 그린다.
# 놓으면 탄성 있게 제자리로 돌아온다. 빛 반사와 그림자가 기울기를 따라 움직이고, 전설 카드는 레이어가 따로 움직인다.

const MAX := 32.0
const INSET := 0.25
const SHADER := preload("res://shaders/tilt.gdshader")

var src: CardView
var copy: CardView
var vp: SubViewport
var view: TextureRect
var shadow: Panel
var mat: ShaderMaterial
var origin := Vector2.ZERO
var base_rect := Rect2()
var rx := 0.0
var ry := 0.0
var tx := 0.0
var ty := 0.0
var s := 1.0
var target_s := 1.14
var active := false
var tween: Tween
var last_end := 0

func _ready() -> void:
	layer = 60

func is_active_for(c: CardView) -> bool:
	return active and src == c

func is_active() -> bool:
	return active

func begin(card: CardView, pos: Vector2) -> void:
	_cleanup()
	src = card
	active = true
	origin = pos
	base_rect = card.get_global_rect()
	var k := clampf(520.0 / card.w, 1.0, 2.5)
	vp = SubViewport.new()
	vp.transparent_bg = true
	vp.size = Vector2i(ceili(card.w * k), ceili(card.w * k * 1.4))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	copy = card.clone(card.w * k)
	copy.tilt_enabled = false
	vp.add_child(copy)
	shadow = Panel.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(0.133, 0.149, 0.29, 0.0)
	ss.shadow_color = Color(0.133, 0.149, 0.29, 0.32)
	ss.shadow_size = 30
	ss.set_corner_radius_all(int(base_rect.size.x * 0.08))
	shadow.add_theme_stylebox_override("panel", ss)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shadow)
	view = TextureRect.new()
	view.texture = vp.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("inset", INSET)
	view.material = mat
	add_child(view)
	target_s = 1.03 if card.drag_tilt else 1.14
	rx = 0.0; ry = 0.0; tx = 0.0; ty = 0.0; s = 1.0
	src.modulate.a = 0.0
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "s", target_s, 0.16).set_ease(Tween.EASE_OUT)
	_paint()

func move(pos: Vector2) -> void:
	if not active:
		return
	if not is_instance_valid(src) or not src.is_inside_tree():
		_cleanup()
		return
	var d := pos - origin
	var ref := clampf(base_rect.size.x, 150.0, 260.0)
	ry = clampf(d.x / ref * 70.0, -MAX, MAX)
	rx = clampf(-d.y / ref * 70.0, -MAX, MAX)
	var tm := 0.05 if src.drag_tilt else 0.14
	tx = clampf(d.x * tm, -26.0, 26.0)
	ty = clampf(d.y * tm, -26.0, 26.0)
	_paint()

func finish() -> void:
	if not active:
		return
	active = false
	last_end = Time.get_ticks_msec()
	if tween:
		tween.kill()
	tween = create_tween().set_parallel(true)
	for p in ["rx", "ry", "tx", "ty"]:
		tween.tween_property(self, p, 0.0, 0.75).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "s", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(_cleanup)

func _process(_dt: float) -> void:
	if view:
		if not is_instance_valid(src) or not src.is_inside_tree():
			_cleanup()
			return
		_paint()

func _paint() -> void:
	if not view:
		return
	var r := src.get_global_rect() if is_instance_valid(src) else base_rect
	var ext := r.size * INSET
	view.position = r.position - ext + Vector2(tx, ty)
	view.size = r.size + ext * 2.0
	mat.set_shader_parameter("rx", rx)
	mat.set_shader_parameter("ry", ry)
	mat.set_shader_parameter("zoom", s)
	mat.set_shader_parameter("glare_pos", Vector2(0.5 + ry / MAX * 0.5, 0.5 - rx / MAX * 0.5))
	var ga := minf(1.0, 0.45 + Vector2(rx, ry).length() / MAX) if active else maxf(0.0, Vector2(rx, ry).length() / MAX)
	mat.set_shader_parameter("glare_a", ga)
	copy.set_parallax(ry / MAX, -rx / MAX)
	var sw := r.size * (0.92 * s)
	shadow.size = sw
	shadow.position = r.get_center() - sw / 2.0 + Vector2(tx - ry * 0.7, ty + rx * 0.7 + 16.0 * (s - 1.0) / 0.14)
	shadow.modulate.a = clampf((s - 1.0) / 0.1, 0.0, 1.0)

func _cleanup() -> void:
	active = false
	if is_instance_valid(src):
		src.modulate.a = 1.0
	src = null
	for n in [view, shadow, vp]:
		if is_instance_valid(n):
			n.queue_free()
	view = null
	shadow = null
	vp = null
	copy = null
