## Capturas de la v0.20 (STREET LAB, CUSTOM MATCH, MODOS con 12 tarjetas). Antes: capturas de la v0.19 (no es parte del juego): MODOS con 10 tarjetas, TRIPLE CONTEST (pantalla, juego y resultado),
## DUNK BATTLE (pantalla, elegir mate, mate y nota, resultado), SURVIVAL COURT (pantalla y partido cansado) y
## DRAFT CHALLENGE (cartas y partidos).
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v20.tscn -- --out=DIR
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
	_snap("v20_modos")
	var ls := Modes.state("lab")
	ls["cid"] = "vex"
	ls["skills"] = []
	for id in Db.skill_ids_for(Db.position_of("vex"), "vex"):
		if Db.skills[id]["activation"] != "estetica" and ls["skills"].size() < 2:
			ls["skills"].append(id)
	ls["lv"] = 2
	menu.go("streetlab")
	await _frames(10)
	_snap("v20_lab")
	menu.go("custommatch")
	await _frames(10)
	_snap("v20_custom")
	# laboratorio en juego
	var lc := Modes.lab_cfg("vex", ls["skills"], 2, "normal", "top", true)
	lc["court"] = "block7"
	app.start_match(lc)
	await _frames(30)
	_snap("v20_lab_intro")
	var m = app.current
	_close_intro(m)
	await _frames(40)
	var me = m.controlled
	m.on_dribble(me, "cross")
	await _frames(30)
	me.begin_shot()
	if me.state == Player.SHOOT:
		me.st["press_up"] = Db.ev("shoot", "release")
	await _frames(70)
	_snap("v20_lab_juego")
	# partido personalizado: 1 y 2, IA leyenda, estilo tiradores
	var c := Modes.state("custom")
	c["scoring"] = "12"
	c["style"] = "shooters"
	c["court"] = "skyline"
	app.start_match(Modes.custom_cfg(c))
	await _frames(150)
	_snap("v20_custom_partido")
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
