## Capturas de la v0.19 (no es parte del juego): MODOS con 10 tarjetas, TRIPLE CONTEST (pantalla, juego y resultado),
## DUNK BATTLE (pantalla, elegir mate, mate y nota, resultado), SURVIVAL COURT (pantalla y partido cansado) y
## DRAFT CHALLENGE (cartas y partidos).
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v19.tscn -- --out=DIR
extends Node
var out := "/tmp"
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["login"] = {"day": Time.get_date_string_from_system(), "index": 1}
	Save.data["profile"]["level"] = 8
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	var menu = app.current
	menu.go("modes")
	await _frames(10)
	_snap("v19_modos")
	menu.contest_money = 2
	menu.go("contest")
	await _frames(10)
	_snap("v19_contest")
	menu.go("dunk")
	await _frames(10)
	_snap("v19_dunk")
	Modes.survival_start(5)
	var sv := Modes.state("survival")
	sv["wins"] = 3
	for cid in sv["team"]:
		sv["wear"][cid] = 0.12
	sv["wear"][sv["team"][0]] = 0.24
	menu.go("survival")
	await _frames(10)
	_snap("v19_survival")
	Modes.draft_start(21)
	Modes.draft_pick(Modes.draft_offer()[1])
	menu.go("draft")
	await _frames(10)
	_snap("v19_draft_cartas")
	Modes.draft_pick(Modes.draft_offer()[0])
	Modes.draft_pick(Modes.draft_offer()[2])
	menu.go("draft")
	await _frames(10)
	_snap("v19_draft_partidos")
	# TRIPLE CONTEST
	var cc := Modes.contest_cfg("normal", 4)
	cc["court"] = "block7"
	cc["human"] = "nova"
	app.start_match(cc)
	await _frames(30)
	_snap("v19_contest_intro")
	var m = app.current
	_close_intro(m)
	await _frames(20)
	var sc = m.scenario
	for k in 3:
		await _shoot(m)
	await _frames(25)
	_snap("v19_contest_juego")
	# siguiente posición: corre al ala
	while sc.rack == 0:
		await _shoot(m)
	await _frames(30)
	_snap("v19_contest_correr")
	sc.t = sc.time_total - 0.1
	await _frames(200)
	_snap("v19_contest_resultado")
	# DUNK BATTLE
	var dc := Modes.dunk_cfg("normal")
	dc["court"] = "skyline"
	app.start_match(dc)
	await _frames(30)
	_snap("v19_dunk_intro")
	m = app.current
	_close_intro(m)
	await _frames(20)
	_snap("v19_dunk_elegir")
	var db = m.scenario
	db.choose("dunk_windmill", false)
	db.begin_attempt()
	await _frames(10)
	var me = m.controlled
	me.position = Vector3(0.5, 0, 2.9)
	me.vel = Vector3(0, 0, -5.5)
	me._start_dunk()
	await _frames(22)
	_snap("v19_dunk_molino")
	await _frames(60)
	_snap("v19_dunk_nota")
	db.show_t = 0.0
	await _frames(5)
	for k in 3:
		db.choose(["dunk_tomahawk", "dunk_one", "dunk"][k], k == 0)
		db.begin_attempt()
		db._record(DunkBattle.judge("dunk_tomahawk", k == 0, Vector3(0, 0, 2.8), 5.5, 1, 4.0, 0, 0))
		db.show_t = 0.0
		await _frames(3)
	await _frames(10)
	_snap("v19_dunk_resultado")
	# SURVIVAL: partido con el equipo cansado y su resultado
	var svc := Modes.survival_cfg()
	svc["court"] = "pier9"
	app.start_match(svc)
	await _frames(200)
	_snap("v19_survival_partido")
	m = app.current
	m.rules.score = [11, 8]
	m.rules._finish(0)
	await _frames(20)
	_snap("v19_survival_resultado")
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	get_tree().quit()

func _close_intro(m) -> void:
	if m.hud.intro_panel != null:
		m.hud.intro_panel.queue_free()
		m.hud.intro_panel = null
	m.paused = false

## Un tiro del concurso: salta y suelta en el momento justo (sin dedo en la captura).
func _shoot(m) -> void:
	var me = m.controlled
	for i in 120:
		if m.ball.holder == me and me.state == Player.FREE:
			break
		if m.ball.holder != me and m.scenario.rack < 5:
			var to: Vector3 = m.scenario.spots[m.scenario.rack] - me.flat_pos()
			to.y = 0
			if to.length() > 0.3:
				me.position += to.normalized() * minf(to.length(), 0.09)
		await get_tree().process_frame
	if m.ball.holder == me:
		me.begin_shot()
		if me.state == Player.SHOOT:
			me.st["press_up"] = Db.ev("shoot", "release")
	await _frames(14)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _snap(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
