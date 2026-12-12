extends Node
# 화면 점검용: godot --path . -- --test [단계...]
# 각 화면을 돌며 tests/out/*.png 로 스크린샷을 저장한다. 저장 데이터는 건드리지 않는다.

var out_dir := ""
var steps: Array = []

func _ready() -> void:
	out_dir = ProjectSettings.globalize_path("res://tests/out/")
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.no_save = true
	Game.S = Game.new_state()
	var args := OS.get_cmdline_user_args()
	steps = args.slice(args.find("--test") + 1)
	if steps.is_empty():
		steps = ["screens", "pack", "battle"]
	_run.call_deferred()

func shot(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir + name + ".png")
	print("SHOT ", name)

func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _run() -> void:
	var app := App.I
	await wait(0.3)
	if steps.has("screens"):
		await shot("01_home")
		app.go("collection")
		await shot("02_collection")
		app.go("deck")
		await shot("03_deck")
		app.go("battle")
		await shot("04_battle_lobby")
		app.go("missions")
		await shot("05_missions")
		app.go("home")
		HomeScreen.show_shop()
		await wait(0.4)
		await shot("06_shop")
		app.close_sheet()
		HomeScreen.show_rates()
		await wait(0.4)
		await shot("07_rates")
		app.close_sheet()
		for id in ["f12", "w11", "t09"]:
			Game.grant_card(id, id == "t09")
		app.inspect_card("f12")
		await wait(0.3)
		await shot("08_inspect_L")
		# 틸트
		var cv := _find_card(app.inspect_layer)
		if cv:
			var c := cv.get_global_rect().get_center()
			Tilt.begin(cv, c)
			await wait(0.2)
			Tilt.move(c + Vector2(70, -50))
			await wait(0.1)
			await shot("09_tilt")
			Tilt.finish()
			await wait(0.9)
		app.close_inspect()
		app.go("collection")
		await wait(0.2)
		await shot("10_collection_more")
	if steps.has("pack"):
		app.go("home")
		Game.S.testLast = "L"
		await wait(0.2)
		(app.screen as HomeScreen).do_cut()
		await wait(1.6)
		await shot("20_stack")
		var st: PackStage = app.overlay.get_child(0)
		for i in 4:
			st.advance(1)
			await wait(0.7)
		await shot("21_last_down")
		st.advance(-1)
		await wait(1.6)
		await shot("22_charging")
		await wait(1.45)
		await shot("23_blast")
		await wait(2.0)
		await shot("24_revealed")
		st.show_summary()
		await wait(0.8)
		await shot("25_summary")
		app.close_overlay()
		Game.S.testLast = "R"
		await wait(0.2)
		(app.screen as HomeScreen).do_cut()
		await wait(1.4)
		st = app.overlay.get_child(0)
		for i in 4:
			st.advance(1)
			await wait(0.7)
		await shot("26_rare_last")
		app.close_overlay()
	if steps.has("battle"):
		app.go("battle")
		await wait(0.2)
		(app.screen as BattleScreen).start_battle()
		await wait(1.8)
		await shot("30_battle")
		var B := BattleScreen.B
		var h: Array = B.hands[0]
		for inst in h.duplicate():
			if Battle.inst_cost(inst) <= B.energy[0]:
				B.select(inst.uid)
				await wait(0.1)
				await shot("31_selected")
				B.stage(inst.uid, 1)
				break
		await wait(0.2)
		await shot("32_staged")
		for t in 5:
			for inst in B.hands[0].duplicate():
				if Battle.inst_cost(inst) <= B.energy[0]:
					for li in 3:
						if B.stage(inst.uid, li) == "":
							break
			B.end_turn()
			while B.busy:
				await wait(0.2)
			if t == 1:
				await shot("33_mid")
		for inst in B.hands[0].duplicate():
			for li in 3:
				if B.stage(inst.uid, li) == "":
					break
		B.end_turn()
		await wait(5.0)
		await shot("34_result")
	if steps.has("input"):
		app.close_modal()
		BattleScreen.B = null
		app.battle_mode = false
		Game.S.testLast = "E"
		app.go("home")
		await wait(0.3)
		var home := app.screen as HomeScreen
		var c := home.stack.get_global_rect().get_center()
		home.stack.gui_input.connect(func(e): print("INPUT stack got ", e.as_text()))
		await move(c, 0)
		print("INPUT rect=", home.stack.get_global_rect(), " hovered=", get_viewport().gui_get_hovered_control())
		await click(c)
		await wait(1.6)
		print("INPUT overlay_open=", app.overlay.visible)
		var st: PackStage = app.overlay.get_child(0)
		var sc := st.stage.get_global_rect().get_center()
		# 첫 카드: 우클릭 드래그 3D 틸트
		await mouse(sc, MOUSE_BUTTON_RIGHT, true)
		await move(sc + Vector2(60, 40), MOUSE_BUTTON_MASK_RIGHT)
		await wait(0.2)
		print("INPUT tilt_active=", Tilt.is_active())
		await shot("40_input_tilt")
		await mouse(sc + Vector2(60, 40), MOUSE_BUTTON_RIGHT, false)
		await wait(0.9)
		# 옆으로 밀어 넘기기
		await mouse(sc, MOUSE_BUTTON_LEFT, true)
		for k in 6:
			await move(sc + Vector2(20 * (k + 1), 0), MOUSE_BUTTON_MASK_LEFT)
		await mouse(sc + Vector2(120, 0), MOUSE_BUTTON_LEFT, false)
		await wait(0.6)
		print("INPUT after_swipe reveal_i=", st.reveal_i)
		for k in 3:
			await click(sc)
			await wait(0.6)
		print("INPUT before_finale reveal_i=", st.reveal_i, " down=", st.items[4].down)
		await click(sc)
		await wait(3.2)
		print("INPUT finale_done down=", st.items[4].down)
		await click(sc)
		await wait(1.0)
		await shot("41_input_summary")
	print("TEST DONE")
	get_tree().quit()

func mouse(p: Vector2, btn: int, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.global_position = p
	e.button_index = btn
	e.pressed = down
	e.button_mask = (MOUSE_BUTTON_MASK_LEFT if btn == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame

func move(p: Vector2, mask: int) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.button_mask = mask
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame

func click(p: Vector2) -> void:
	await move(p, 0)
	await mouse(p, MOUSE_BUTTON_LEFT, true)
	await mouse(p, MOUSE_BUTTON_LEFT, false)

func _find_card(n: Node) -> CardView:
	if n is CardView:
		return n
	for c in n.get_children():
		var r := _find_card(c)
		if r:
			return r
	return null
