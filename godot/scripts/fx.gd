class_name Fx
# ===== 연출: 입자 폭발 · 화면 섬광 · 충격파 고리 · 큰 글자 · 금가루 =====

static var _dot: Texture2D

static func dot_tex() -> Texture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.7, Color(1, 1, 1, 1))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_dot = t
	return _dot

static func _free_later(n: Node, sec: float) -> void:
	n.get_tree().create_timer(sec).timeout.connect(n.queue_free)

# 사방으로 튀는 동그란 입자
static func burst(parent: Control, pos: Vector2, color: Color, n: int, speed: float = 1.0) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.texture = dot_tex()
	p.amount = maxi(1, n)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 1.0
	p.direction = Vector2.RIGHT
	p.spread = 180.0
	p.gravity = Vector2(0, 140)
	p.initial_velocity_min = 140.0 * speed
	p.initial_velocity_max = 320.0 * speed
	p.damping_min = 120.0
	p.damping_max = 220.0
	p.scale_amount_min = 0.16
	p.scale_amount_max = 0.38
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	ramp.add_point(0.6, color)
	p.color_ramp = ramp
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	_free_later(p, 1.4)

# 화면 전체 흰 섬광
static func flash(parent: Control, color: Color = Color.WHITE, dur: float = 0.9) -> void:
	var f := ColorRect.new()
	f.color = color
	UI.full(f)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "modulate:a", 0.0, dur).from(0.95).set_ease(Tween.EASE_IN)
	tw.tween_callback(f.queue_free)

# 퍼져 나가는 고리
static func shock(parent: Control, pos: Vector2, color: Color, delays: Array, big: bool = false, small: bool = false) -> void:
	for d in delays:
		var r := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(color, 0.12)
		s.border_color = color
		s.set_border_width_all(6 if big else 4)
		s.set_corner_radius_all(200)
		s.anti_aliasing = true
		r.add_theme_stylebox_override("panel", s)
		var sz := 120.0 if not small else 80.0
		r.size = Vector2(sz, sz)
		r.pivot_offset = r.size / 2.0
		r.position = pos - r.size / 2.0
		r.scale = Vector2(0.2, 0.2)
		r.modulate.a = 0.0
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(r)
		var end := 5.5 if big else (2.6 if small else 4.0)
		var tw := r.create_tween().set_parallel(true)
		tw.tween_property(r, "modulate:a", 1.0, 0.05).set_delay(d / 1000.0)
		tw.tween_property(r, "scale", Vector2(end, end), 0.8).set_delay(d / 1000.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "modulate:a", 0.0, 0.6).set_delay(d / 1000.0 + 0.25)
		tw.chain().tween_callback(r.queue_free)

# 가운데에 크게 튀어나오는 글자 (전설! 영웅! 반짝이!)
static func pop_label(parent: Control, text: String, kind: String, ms: int = 1500) -> void:
	var cols := {"L": Color("#FFC21A"), "E": Color("#A774FF"), "S": Color("#5FE3F0")}
	var big := kind.contains("big")
	var l := UI.dt(text, 64 if big else 48, cols.get(kind.substr(0, 1), Color.WHITE), 5, 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 0.2
	l.anchor_bottom = 0.2
	parent.add_child(l)
	await l.get_tree().process_frame
	if not is_instance_valid(l):
		return
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.3, 0.3)
	l.rotation_degrees = -6
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(ms / 1000.0 - 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)

# 위에서 쏟아지는 금가루 (전설)
static func confetti(parent: Control, n: int = 40) -> void:
	var p := CPUParticles2D.new()
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.7
	p.lifetime = 3.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(parent.size.x / 2.0, 4)
	p.position = Vector2(parent.size.x / 2.0, -10)
	p.direction = Vector2.DOWN
	p.spread = 25.0
	p.gravity = Vector2(0, 260)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 160.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color("#FFE07A"))
	ramp.set_color(1, Color(1.0, 0.7, 0.1, 0.0))
	ramp.add_point(0.75, Color("#FFC93D"))
	p.color_ramp = ramp
	parent.add_child(p)
	p.emitting = true
	_free_later(p, 3.6)
