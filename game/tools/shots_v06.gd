## Capturas de revisión de la v0.6 (no es parte del juego): personajes nuevos en el menú y en la pista,
## postura de bote, rueda con el amago de crossover, secuencia del amago con un defensor que lo muerde y
## vídeo de amago → crossover. Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v06.tscn -- --out=/ruta [--video]
extends Node
var out := "/tmp"
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	Engine.max_physics_steps_per_frame = 1   # con render por software, 1 fotograma = 1 paso (si no, la física se adelanta)
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["selected"] = "kai"
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(60)
	_snap("v06_01_menu")
	app.show_menu("chars")
	await _frames(40)
	_snap("v06_02_personajes")
	# --- ejercicio REGATES: postura de bote y rueda con el amago ---
	app.start_match({"mode": "drill", "drill": "regates", "human": "kai", "seed": 3})
	await _frames(30)
	var m = app.current
	m.hud.intro_panel.queue_free()
	m.paused = false
	await _frames(40)
	var me = m.controlled
	var sc = m.scenario
	_snap("v06_03_postura_bote")
	m.touch.stick_on = true
	m.touch.stick_base = m.touch.layout()["stick"][0]
	m.paused = true
	VInput.stick = _sector(me, "inout")
	await _frames(4)
	_snap("v06_04_rueda_amago")
	m.paused = false
	VInput.stick = Vector2.ZERO
	# amago de crossover con el defensor mordiendo hacia la mano libre: secuencia
	sc.ok_count = sc.steps.find("inout")
	sc.goal = 99                                     # que el acierto no cierre el ejercicio: se ve la jugada entera
	sc._reset()
	await _frames(40)
	VInput.stick = _sector(me, "inout")
	await _frames(4)
	VInput.press("action")
	await _frames(2)
	VInput.release("action")
	var shots := 0
	for i in 40:
		if me.state == Player.DRIB and me.t < 0.2:
			sc.rival.vel = -me.ball_side() * 4.2        # el defensor se tira a la mano libre
		await _frames(1)
		if i in [3, 8, 13, 18, 24]:
			_snap("v06_1%d_amago_f%02d" % [shots, i])
			shots += 1
	VInput.stick = Vector2.ZERO
	await _frames(20)
	_snap("v06_05_amago_resultado")
	# --- partido 3x3: los seis personajes en pista ---
	app.start_match({"mode": "match", "human": "kai", "seed": 5, "format": 3, "minutes": 3.0, "target": 21, "difficulty": "normal"})
	await _frames(240)
	_snap("v06_06_partido")
	await _frames(240)
	_snap("v06_07_partido")
	if "--video" in OS.get_cmdline_user_args():
		app.start_match({"mode": "drill", "drill": "regates", "human": "kai", "seed": 4})
		await _frames(30)
		m = app.current
		m.hud.intro_panel.queue_free()
		m.paused = false
		me = m.controlled
		m.touch.stick_on = true
		m.touch.stick_base = m.touch.layout()["stick"][0]
		DirAccess.make_dir_recursive_absolute(out + "/video")
		var n := 0
		await _frames(10)
		VInput.stick = _sector(me, "inout")
		var did_cross := false
		for i in 120:
			if i == 8:
				VInput.press("action")
			if i == 10:
				VInput.release("action")
			if i > 10 and not did_cross and me.state == Player.DRIB and str(me.st.get("move")) == "inout" and me.drib_can_chain():
				VInput.stick = _sector(me, "cross")
				VInput.press("action")
				did_cross = true
			if did_cross and me.state == Player.DRIB and str(me.st.get("move")) == "cross":
				VInput.release("action")
			await _frames(1)
			var img := get_viewport().get_texture().get_image()
			img.save_png(out + "/video/f%04d.png" % n)
			n += 1
		VInput.clear()
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
	get_tree().quit()

func _sector(me, mv: String) -> Vector2:
	for s in HumanInput.drib_wheel(me):
		if s["move"] == mv:
			return s["dir"]
	return Vector2.ZERO

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	print("captura ", name)
