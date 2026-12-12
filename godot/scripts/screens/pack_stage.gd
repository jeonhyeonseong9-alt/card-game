class_name PackStage
extends Control
# ===== 팩 개봉 무대: 카드 더미 → 한 장씩 넘기기 → 마지막 카드 피날레 → 결과 (웹판 pack.js) =====

const FINALE_MS := {"E": 1.6, "L": 2.9}

var res: Dictionary
var cards: Array
var reveal_i := 0
var cw := 250.0
var bg: ColorRect
var stage: Control      # 카드 더미 영역
var rays: ColorRect
var dim: ColorRect
var pile: Control       # 카드들
var items: Array = []   # [{root, front, back, glow, down}]
var dots: HBoxContainer
var tip: RichTextLabel
var g := {}
var charging := false
var popping := false
var shake_t := 0.0
var shake_amp := 0.0
var shake_node: Control
var shake_base := Vector2.ZERO

func _init(r: Dictionary) -> void:
	res = r
	cards = r.cards

func _ready() -> void:
	bg = UI.grad_rect(Color.WHITE, Color("#F3F6FC"), Color("#E4E9F4"), 0, 0)
	(bg.material as ShaderMaterial).set_shader_parameter("radial", true)
	UI.full(bg)
	add_child(bg)
	_build_stack()

func _build_stack() -> void:
	cw = minf(250.0, size.x * 0.62) if size.x > 0 else 250.0
	if size.y > 0 and size.y < 720:
		cw = minf(210.0, size.x * 0.56)
	var col := UI.vbox(0)
	UI.full(col)
	add_child(col)
	var top := UI.hbox(6)
	dots = UI.hbox(6)
	dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(dots)
	top.add_child(UI.spacer())
	var all_btn := GButton.make("모두 보기", "def", 36, 14)
	all_btn.pressed.connect(show_summary)
	top.add_child(all_btn)
	col.add_child(UI.margin(top, 16, 18, 16, 0))
	if res.god:
		col.add_child(UI.center(UI.panel(UI.pad(UI.sbox(Color("#FFC21A"), 10, 2.5, UI.INK, 3), 14, 3, 14, 6), UI.dt("갓팩! 전부 희귀 이상", 19, Color.WHITE, 3, 0))))
	elif res.pityHit != "":
		col.add_child(UI.center(UI.panel(UI.pad(UI.sbox(Color("#8B5CFF"), 10, 2.5, UI.INK, 3), 14, 3, 14, 6), UI.dt("천장 발동 · %s 확정" % Data.RARITY[res.pityHit].name, 16, Color.WHITE, 2.5, 0))))
	stage = Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	col.add_child(stage)
	tip = UI.rich("", 14, UI.SUB, true)
	col.add_child(UI.margin(tip, 16, 4, 16, 30))

	rays = App.rays_rect(Color("#9AA4B5"), 0.34, 0.21)
	rays.size = Vector2(760, 760)
	stage.add_child(rays)
	dim = ColorRect.new()
	dim.color = Color(0.08, 0.06, 0.18, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(dim)
	pile = Control.new()
	pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(pile)

	for i in cards.size():
		dots.add_child(Panel.new())
	# 뒤 카드부터 추가해야 앞 카드가 위에 그려진다
	var nodes := []
	for i in cards.size():
		nodes.append(_make_item(i))
	for i in range(cards.size() - 1, -1, -1):
		pile.add_child(nodes[i].root)
	items = nodes
	stage.gui_input.connect(_on_input)
	for it in items:
		it.root.modulate.a = 0.0
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_layout()
	stage.resized.connect(_layout)
	# 등장 연출
	for i in items.size():
		var r: Control = items[i].root
		r.modulate.a = 0.0
		var tw := r.create_tween().set_parallel(true)
		tw.tween_property(r, "modulate:a", 1.0, 0.3).set_delay(i * 0.07)
		tw.tween_property(r, "position:y", r.position.y, 0.6).from(r.position.y + cw).set_delay(i * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _make_item(i: int) -> Dictionary:
	var r: Dictionary = cards[i]
	var c: Dictionary = Data.CARD_MAP[r.id]
	var last := i == cards.size() - 1
	var down: bool = last and (c.rar == "E" or c.rar == "L")
	var root := Control.new()
	root.size = Vector2(cw, round(cw * 1.4))
	root.pivot_offset = root.size / 2.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow := Panel.new()
	var gs := StyleBoxFlat.new()
	gs.bg_color = Color("#DCE6FF")
	gs.set_corner_radius_all(int(cw * 0.09))
	gs.shadow_color = Color(0.59, 0.69, 0.9, 0.65)
	gs.shadow_size = 40
	gs.anti_aliasing = true
	glow.add_theme_stylebox_override("panel", gs)
	glow.position = Vector2(-7, -7)
	glow.size = root.size + Vector2(14, 14)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.visible = down
	root.add_child(glow)
	var back := HomeScreen.card_back(cw)
	back.visible = down
	root.add_child(back)
	var badge := "NEW" if r.isNew else ("반짝 NEW" if r.newShiny else "")
	var front := CardView.make(r.id, cw, {"shiny": r.shiny, "badge": badge})
	front.visible = not down
	root.add_child(front)
	if r.dust > 0:
		var dt := UI.panel(UI.pad(UI.sbox(Color("#8B5CFF"), 10, 2, UI.INK, 2), 9, 2, 9, 4), UI.dt("중복 · 가루 +%d" % r.dust, 13, Color.WHITE, 2, 0))
		dt.position = Vector2(cw / 2 - 60, root.size.y - 10)
		dt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		front.add_child(dt)
	if down:
		var gt := glow.create_tween().set_loops()
		gt.tween_property(glow, "modulate:a", 0.55, 0.55).set_trans(Tween.TRANS_SINE)
		gt.tween_property(glow, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	return {"root": root, "front": front, "back": back, "glow": glow, "down": down, "gone": false}

func _center() -> Vector2:
	return Vector2(stage.size.x / 2.0, stage.size.y * 0.47)

func _layout() -> void:
	var cpos := _center()
	rays.position = cpos - rays.size / 2.0
	dim.position = Vector2(-20, -400)
	dim.size = stage.size + Vector2(40, 800)
	restack(true)

func top_item():
	return items[reveal_i] if reveal_i < items.size() else null

func restack(instant: bool = false) -> void:
	var cpos := _center()
	for i in items.size():
		var it: Dictionary = items[i]
		if it.gone:
			continue
		var rel := i - reveal_i
		var r: Control = it.root
		var pos := cpos - r.size / 2.0 + Vector2(0, rel * 12)
		var sc := Vector2.ONE * (1.0 - rel * 0.045)
		if instant:
			r.position = pos
			r.scale = sc
		else:
			var tw := r.create_tween().set_parallel(true)
			tw.tween_property(r, "position", pos, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(r, "scale", sc, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in dots.get_child_count():
		var d: Panel = dots.get_child(i)
		var on := i == reveal_i
		d.custom_minimum_size = Vector2(30 if on else 12, 12)
		d.add_theme_stylebox_override("panel", UI.sbox(UI.YELLOW if on else (Color("#9DB6F5") if i < reveal_i else Color.WHITE), 6, 2))
	var t = top_item()
	if t:
		var rar: String = Data.CARD_MAP[cards[reveal_i].id].rar
		var hidden: bool = t.down
		_set_rays(Color("#AFC2E8") if hidden else Data.RARITY[rar].color, rar if not hidden else "N")
		if hidden:
			tip.text = "[center][b]마지막 카드![/b] 탭해서 뒤집어 보세요[/center]"
		else:
			tip.text = "[center]클릭하거나 옆으로 넘기기 · [b]우클릭 드래그(모바일: 길게 누르기)로 3D[/b][/center]"
	else:
		tip.text = ""

func _set_rays(col: Color, rar: String) -> void:
	var m := rays.material as ShaderMaterial
	m.set_shader_parameter("ray_color", Color("#FFB300") if rar == "L" else col)
	m.set_shader_parameter("alpha", 0.5 if rar == "L" else 0.34)
	m.set_shader_parameter("speed", 0.7 if rar == "L" else (0.39 if rar == "E" else 0.21))

# ---------- 넘기기 제스처 ----------
func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if reveal_i >= items.size():
				return
			g = {"x0": e.position.x, "moved": false}
		elif not g.is_empty():
			var gg := g
			g = {}
			if Tilt.is_active() or Time.get_ticks_msec() - Tilt.last_end < 80:
				return
			var t = top_item()
			if t == null:
				return
			var dx: float = e.position.x - gg.x0
			if not gg.moved:
				advance(-1)
			elif absf(dx) > 70 and not t.down:
				advance(int(signf(dx)))
			else:
				restack()
				var tw: Tween = t.root.create_tween()
				tw.tween_property(t.root, "rotation_degrees", 0.0, 0.3)
	elif e is InputEventMouseMotion and not g.is_empty():
		if Tilt.is_active():
			g = {}
			return
		var dx: float = e.position.x - g.x0
		if not g.moved and absf(dx) > 10:
			g.moved = true
		var t = top_item()
		if g.moved and t and not t.down:
			t.root.position.x = _center().x - t.root.size.x / 2.0 + dx
			t.root.rotation_degrees = dx / 16.0

func advance(dir: int) -> void:
	var total := items.size()
	if reveal_i >= total:
		return
	var t: Dictionary = items[reveal_i]
	if t.down:
		if charging:
			return
		finale_reveal(reveal_i)
		return
	if popping:
		return
	var r: Control = t.root
	t.gone = true
	var tw := r.create_tween().set_parallel(true)
	tw.tween_property(r, "position", r.position + Vector2(dir * cw * 1.35, -cw * 0.08), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(r, "rotation_degrees", dir * 24.0, 0.42)
	tw.tween_property(r, "modulate:a", 0.0, 0.42)
	tw.chain().tween_callback(func(): r.visible = false)
	reveal_i += 1
	restack()
	if reveal_i >= total:
		await get_tree().create_timer(0.38).timeout
		if is_inside_tree():
			show_summary()
		return
	var nt: Dictionary = items[reveal_i]
	var rr: Dictionary = cards[reveal_i]
	var rar: String = Data.CARD_MAP[rr.id].rar
	if nt.down:
		return
	var idx := reveal_i
	await get_tree().create_timer(0.26 if (idx == total - 1 and rar == "R") else 0.3).timeout
	if not is_inside_tree() or reveal_i != idx:
		return
	if idx == total - 1 and rar == "R":
		finale_rare(nt, rr)
	elif rar == "E" or rar == "L":
		Fx.burst(self, _card_center(nt), Color("#FFC93D") if rar == "L" else Color("#A774FF"), 14)
	elif rr.shiny:
		Fx.burst(self, _card_center(nt), Color("#5FE3F0"), 16)
		Fx.pop_label(self, "반짝이!", "S")

func _card_center(it: Dictionary) -> Vector2:
	var r: Control = it.root
	return r.get_global_rect().get_center() - get_global_rect().position

# ---------- 마지막 카드 피날레 (등급마다 무게가 다르게) ----------
func finale_rare(it: Dictionary, r: Dictionary) -> void:
	popping = true
	var col: Color = Data.RARITY.R.color
	var root: Control = it.root
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector2.ONE * 1.08, 0.28).set_trans(Tween.TRANS_SINE)
	tw.tween_property(root, "scale", Vector2.ONE, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.28).timeout
	if not is_inside_tree():
		return
	var p := _card_center(it)
	Fx.burst(self, p, col, 16)
	Fx.burst(self, p, Color.WHITE, 8)
	Fx.shock(self, p, col, [0], false, true)
	if r.shiny:
		Fx.burst(self, p, Color("#5FE3F0"), 14)
		Fx.pop_label(self, "반짝이!", "S")
	await get_tree().create_timer(0.44).timeout
	popping = false

func finale_reveal(i: int) -> void:
	var r: Dictionary = cards[i]
	var rar: String = Data.CARD_MAP[r.id].rar
	var tier := "L" if rar == "L" else "E"
	var dur: float = FINALE_MS[tier]
	var col: Color = Color("#FFB300") if tier == "L" else Data.RARITY[rar].color
	var it: Dictionary = items[i]
	var root: Control = it.root
	charging = true
	tip.text = "[center][font_size=20][b]%s[/b][/font_size][/center]" % ("엄청난 기운이 느껴진다…!" if tier == "L" else "마지막 카드!")
	_set_rays(col, rar)
	# 빛: 중립색 → 등급색으로 점점 강하게
	var glow: Panel = it.glow
	var gs := (glow.get_theme_stylebox("panel") as StyleBoxFlat)
	var gtw := glow.create_tween().set_parallel(true)
	gtw.tween_method(func(v: float):
		gs.bg_color = Color("#DCE6FF").lerp(col.lightened(0.35), v)
		gs.shadow_color = Color(0.59, 0.69, 0.9, 0.65).lerp(Color(col, 0.9), v)
		gs.shadow_size = int(40 + v * (70 if tier == "L" else 45)), 0.0, 1.0, dur).set_ease(Tween.EASE_IN)
	# 어두워짐
	var dtw := dim.create_tween()
	dtw.tween_property(dim, "color:a", 0.78 if tier == "L" else 0.55, dur * 0.8).set_ease(Tween.EASE_OUT)
	# 빨려드는 고리
	var rings := Control.new()
	rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rings)
	var center := _card_center(it)
	_spawn_charge_rings(rings, center, col, dur)
	# 전설: 금 간 카드 + 뒤에서 뻗는 빛줄기 + 화면 떨림
	var extras: Array = [rings]
	if tier == "L":
		var cracks := _cracks(root.size, col)
		root.add_child(cracks)
		extras.append(cracks)
		var beams := App.rays_rect(Color("#FFE07A"), 0.0, 1.6)
		beams.size = Vector2(900, 900)
		beams.position = _center() - beams.size / 2.0
		stage.add_child(beams)
		stage.move_child(beams, 1)
		(beams.material as ShaderMaterial).set_shader_parameter("count", 6.0)
		var btw := beams.create_tween()
		btw.tween_method(func(v): (beams.material as ShaderMaterial).set_shader_parameter("alpha", v), 0.0, 0.6, dur)
		extras.append(beams)
	shake_node = root
	shake_base = root.position
	shake_t = 0.0
	shake_amp = 0.0
	var stw := create_tween()
	stw.tween_property(self, "shake_amp", 7.0 if tier == "L" else 4.0, dur).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(dur).timeout
	if not is_inside_tree():
		return
	shake_node = null
	root.position = shake_base
	for n in extras:
		if is_instance_valid(n):
			n.queue_free()
	glow.visible = false
	# 섬광에 가려진 순간 바로 앞면으로
	it.back.visible = false
	it.front.visible = true
	it.down = false
	var ftw := dim.create_tween()
	if tier == "L":
		ftw.tween_interval(0.9)
		ftw.tween_property(dim, "color:a", 0.0, 1.4)
	else:
		ftw.tween_property(dim, "color:a", 0.0, 0.6)
	_blast(it, col, tier, r)
	charging = false
	restack()

func _spawn_charge_rings(parent: Control, center: Vector2, col: Color, dur: float) -> void:
	var n := int(dur / 0.45)
	for k in n:
		var ring := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0, 0, 0, 0)
		s.border_color = Color(col, 0.8)
		s.set_border_width_all(4)
		s.set_corner_radius_all(400)
		s.anti_aliasing = true
		ring.add_theme_stylebox_override("panel", s)
		ring.size = Vector2(cw * 1.1, cw * 1.1)
		ring.pivot_offset = ring.size / 2.0
		ring.position = center - ring.size / 2.0
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.scale = Vector2(2.6, 2.6)
		ring.modulate.a = 0.0
		parent.add_child(ring)
		var tw := ring.create_tween().set_parallel(true)
		var d := k * 0.45
		tw.tween_property(ring, "modulate:a", 1.0, 0.2).set_delay(d)
		tw.tween_property(ring, "scale", Vector2(0.9, 0.9), 0.7).set_delay(d).set_ease(Tween.EASE_IN)
		tw.tween_property(ring, "modulate:a", 0.0, 0.2).set_delay(d + 0.55)

func _cracks(sz: Vector2, col: Color) -> Control:
	var c := Control.new()
	c.size = sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paths := [
		[[50, 70], [38, 52], [42, 34], [30, 14]], [[50, 70], [66, 56], [62, 38], [76, 20]],
		[[50, 70], [34, 82], [22, 80], [8, 96]], [[50, 70], [64, 88], [80, 90], [92, 112]],
		[[50, 70], [48, 96], [56, 116], [50, 138]], [[42, 34], [54, 26]], [[66, 56], [82, 60]],
	]
	var k := 0
	for p in paths:
		var ln := Line2D.new()
		for pt in p:
			ln.add_point(Vector2(pt[0] / 100.0 * sz.x, pt[1] / 140.0 * sz.y))
		ln.width = 3.0
		ln.default_color = col.lightened(0.5)
		ln.joint_mode = Line2D.LINE_JOINT_ROUND
		ln.modulate.a = 0.0
		c.add_child(ln)
		ln.create_tween().tween_property(ln, "modulate:a", 1.0, 0.4).set_delay(0.6 + k * 0.25)
		k += 1
	return c

func _process(dt: float) -> void:
	if shake_node and is_instance_valid(shake_node):
		shake_t += dt
		shake_node.position = shake_base + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amp
		shake_node.rotation_degrees = sin(shake_t * 40.0) * shake_amp * 0.25

func _blast(it: Dictionary, col: Color, tier: String, r: Dictionary) -> void:
	var big := tier == "L"
	var p := _card_center(it)
	Fx.shock(self, p, col, [0, 110, 240, 400] if big else [0, 140, 300], big)
	var fl := ColorRect.new()
	fl.color = Color(col.lightened(0.6), 0.9)
	UI.full(fl)
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fl)
	fl.create_tween().tween_property(fl, "modulate:a", 0.0, 0.9 if big else 0.6).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(1.0).timeout.connect(fl.queue_free)
	Fx.burst(self, p, col, 70 if big else 40, 1.4 if big else 1.1)
	Fx.burst(self, p, Color.WHITE, 32 if big else 24, 1.2)
	var root: Control = it.root
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector2.ONE * (1.18 if big else 1.12), 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", Vector2.ONE, 0.6 if big else 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	shake_node = stage
	shake_base = stage.position
	shake_amp = 9.0 if big else 5.0
	var stw := create_tween()
	stw.tween_property(self, "shake_amp", 0.0, 1.0 if big else 0.6)
	stw.tween_callback(func(): if shake_node == stage: shake_node = null; stage.position = shake_base; stage.rotation_degrees = 0)
	if big:
		Fx.flash(self)
		Fx.burst(self, p, Color("#FF8A3D"), 26, 1.2)
		get_tree().create_timer(0.32).timeout.connect(func(): if is_inside_tree(): Fx.burst(self, p, Color("#FFE07A"), 40, 1.3))
		var glow := App.rays_rect(Color("#FFD24A"), 0.5, 0.5)
		glow.size = Vector2(620, 620)
		glow.position = _center() - glow.size / 2.0
		stage.add_child(glow)
		stage.move_child(glow, 1)
		var gtw := glow.create_tween()
		gtw.tween_interval(1.6)
		gtw.tween_property(glow, "modulate:a", 0.0, 2.0)
		gtw.tween_callback(glow.queue_free)
		Fx.confetti(self, 40)
	# 등급 글자
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree():
		return
	if tier == "L":
		Fx.pop_label(self, "전설!", "L big", 2400)
	else:
		Fx.pop_label(self, "영웅!", "E")
	if r.shiny:
		Fx.burst(self, p, Color("#5FE3F0"), 18)

# ---------- 결과 ----------
func show_summary() -> void:
	reveal_i = cards.size()
	shake_node = null
	for c in get_children():
		if c != bg:
			c.queue_free()
	var new_cnt := cards.filter(func(r): return r.isNew).size()
	var dust := 0
	var best := ""
	for r in cards:
		dust += r.dust
		var rr: String = Data.CARD_MAP[r.id].rar
		if best == "" or Data.RARITY[rr].order > Data.RARITY[best].order:
			best = rr
	var pg := App.page()
	add_child(pg[0])
	var v: VBoxContainer = pg[1]
	v.add_theme_constant_override("separation", 14)
	v.add_child(UI.spacer(0, 14))
	var head := UI.ribbon("획득한 카드", "gold", 26)
	head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(head)
	v.add_child(UI.rich("신규 [b]%d[/b]장 · 최고 등급 [b][color=#%s]%s[/color][/b]%s" % [
		new_cnt, Data.RARITY[best].color.to_html(false), Data.RARITY[best].name,
		(" · 가루 [b]+%d[/b]" % dust) if dust > 0 else ""], 15, UI.SUB, true))
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 18)
	var i := 0
	for r in cards:
		var cv := CardView.make(r.id, 106, {"shiny": r.shiny, "badge": "NEW" if r.isNew else ""})
		var rid: String = r.id
		var rsh: bool = r.shiny
		cv.pressed.connect(func(): App.I.inspect_card(rid, {"shiny": rsh, "readOnly": true}))
		var holder := Control.new()
		holder.custom_minimum_size = cv.size + Vector2(0, 10)
		holder.add_child(cv)
		holder.mouse_filter = Control.MOUSE_FILTER_PASS
		if r.dust > 0:
			var tag := UI.panel(UI.pad(UI.sbox(Color("#8B5CFF"), 8, 2), 6, 0, 6, 2), UI.dt("가루 +%d" % r.dust, 11, Color.WHITE, 2, 0))
			tag.position = Vector2(10, cv.size.y - 6)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(tag)
		grid.add_child(holder)
		cv.modulate.a = 0.0
		cv.scale = Vector2(0.7, 0.7)
		var tw := cv.create_tween().set_parallel(true)
		tw.tween_property(cv, "modulate:a", 1.0, 0.25).set_delay(i * 0.06)
		tw.tween_property(cv, "scale", Vector2.ONE, 0.4).set_delay(i * 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1
	v.add_child(grid)
	var tipl := UI.hbox(6, BoxContainer.ALIGNMENT_CENTER)
	tipl.add_child(UI.icon("rotate", 16, UI.SUB))
	tipl.add_child(UI.txt("카드를 우클릭한 채 움직이면 3D로 볼 수 있어요", 13, UI.SUB, true))
	v.add_child(tipl)
	v.add_child(UI.rich(Game.pity_text(), 14, UI.INK, true))
	var row := UI.hbox(10, BoxContainer.ALIGNMENT_CENTER)
	var ok := GButton.make("확인", "def", 56, 20)
	ok.custom_minimum_size.x = 130
	ok.pressed.connect(App.I.close_overlay)
	row.add_child(ok)
	if Game.can_open_pack():
		var more := GButton.make("한 팩 더", "cta", 56, 20)
		var cnt := UI.panel(UI.pad(UI.sbox(UI.RED, 14, 2.5), 8, 0, 8, 2), UI.dt(str(Game.pack_count()), 16, Color.WHITE, 2.5, 0))
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		more.add_content(cnt)
		more.custom_minimum_size.x = 170
		more.pressed.connect(_open_another)
		row.add_child(more)
	v.add_child(row)

func _open_another() -> void:
	var app := App.I
	app.close_overlay()
	await app.get_tree().create_timer(0.52).timeout
	if app.screen is HomeScreen:
		(app.screen as HomeScreen).auto_cut()
