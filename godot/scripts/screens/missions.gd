class_name MissionsScreen
extends Control
# ===== 미션: 레벨 · 일일 미션 · 기록 · 데이터 초기화 =====

var reset_lbl: Label

func _ready() -> void:
	Game.check_daily()
	var S := Game.S
	var need := Game.xp_need(S.level)
	var pg := App.page()
	add_child(pg[0])
	var v: VBoxContainer = pg[1]
	v.add_child(UI.page_title("미션"))

	var lv := UI.hbox(12)
	lv.add_child(App.level_shield(S.level, 60))
	var lm := UI.vbox(6)
	lm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lr := UI.hbox(6)
	lr.add_child(UI.txt("레벨 %d까지" % (S.level + 1), 15, UI.INK, true))
	lr.add_child(UI.spacer())
	lr.add_child(UI.txt("레벨 업마다 팩 1개", 12, UI.SUB, true))
	lm.add_child(lr)
	lm.add_child(UI.pbar(float(S.xp) / need, "%d / %d XP" % [S.xp, need], 22, UI.BLUE, Color("#8FB0FF")))
	lv.add_child(lm)
	v.add_child(UI.box(lv))

	var sh := UI.hbox(8)
	sh.add_child(UI.ribbon("일일 미션", "blue", 16))
	sh.add_child(UI.spacer())
	reset_lbl = UI.txt("초기화까지 " + UI.fmt_time(Game.ms_to_midnight()), 12, UI.SUB, true)
	sh.add_child(reset_lbl)
	v.add_child(sh)
	var icons := {"open": "pack", "win": "swords", "play": "cards"}
	var ic_cols := {"open": Color("#8B5CFF"), "win": Color("#F23F4D"), "play": Color("#3D74FF")}
	for m in Game.MISSIONS:
		var p := mini(m.goal, Game.mission_prog(m.id))
		var done: bool = p >= m.goal
		var claimed: bool = S.daily.claimed.get(m.id, false)
		var row := UI.hbox(12)
		var ic := UI.panel(UI.sbox(ic_cols[m.id], 12, 2.5, UI.INK, 2), UI.center(UI.icon(icons[m.id], 26, Color.WHITE)))
		ic.custom_minimum_size = Vector2(46, 46)
		row.add_child(ic)
		var mm := UI.vbox(6)
		mm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mm.add_child(UI.txt(m.text, 15, UI.INK, true))
		mm.add_child(UI.pbar(float(p) / m.goal, "%d / %d" % [p, m.goal], 20))
		row.add_child(mm)
		if claimed:
			row.add_child(UI.dt("완료", 16, UI.GREEN, 3, 2))
		else:
			var rw: Dictionary = m.reward
			var b := GButton.make("", "cta" if done else "def", 42, 14)
			b.add_content(UI.cicon("coin" if rw.has("gold") else "ticket", 22))
			b.add_content(UI.dt(str(rw.get("gold", rw.get("tickets", 0))), 16, Color.WHITE if done else UI.INK, 2.5 if done else 0.0, 0))
			b.disabled = not done
			var mid: String = m.id
			b.pressed.connect(func():
				if Game.claim_mission(mid):
					App.I.toast("미션 보상을 받았어요")
					App.I.refresh())
			row.add_child(b)
		var card := UI.box(row, 11)
		if claimed:
			card.modulate = Color(1, 1, 1, 0.6)
		v.add_child(card)

	v.add_child(UI.ribbon("내 기록", "navy", 16))
	var stats := GridContainer.new()
	stats.columns = 4
	stats.add_theme_constant_override("h_separation", 8)
	for st in [[UI.fmt_num(S.stats.opened), "개봉한 팩"], [str(Game.unique_owned()), "수집 종류"], [str(S.stats.wins), "승리"], [str(S.stats.losses), "패배"]]:
		var sv := UI.vbox(2, BoxContainer.ALIGNMENT_CENTER)
		var a := UI.dtp(st[0], 22)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(a)
		var b := UI.txt(st[1], 12, UI.SUB, true)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(b)
		var bx := UI.box(sv, 8)
		bx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats.add_child(bx)
	v.add_child(stats)
	var reset := Button.new()
	reset.flat = true
	reset.text = "데이터 초기화"
	reset.focus_mode = Control.FOCUS_NONE
	reset.add_theme_color_override("font_color", UI.RED)
	reset.add_theme_font_override("font", UI.F_BOLD)
	reset.pressed.connect(func():
		App.I.ask_confirm("데이터 초기화", "모든 카드와 진행 상황이 지워지고 처음부터 시작해요.", "초기화", func():
			Game.reset_save()
			BattleScreen.B = null
			BattleScreen.NEXT_AI = {}
			App.I.go("home"), true))
	v.add_child(UI.center(reset))

func tick() -> void:
	if is_instance_valid(reset_lbl):
		reset_lbl.text = "초기화까지 " + UI.fmt_time(Game.ms_to_midnight())
