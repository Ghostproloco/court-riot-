## Capturas de revisión de la v0.5 (no es parte del juego): ejercicios de regate, rueda de direcciones,
## indicador bajo REGATE, secuencia de un crossover, fallo explicado, enlace y desequilibrio.
## Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v05.tscn -- --out=/ruta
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
	app.show_menu("train")
	await _frames(30)
	_snap("v05_01_entrenamiento")
	# --- ejercicio REGATES ---
	app.start_match({"mode": "drill", "drill": "regates", "human": "kai", "seed": 3})
	await _frames(30)
	_snap("v05_02_regates_intro")
	var m = app.current
	m.hud.intro_panel.queue_free()
	m.paused = false
	await _frames(30)
	var me = m.controlled
	var sc = m.scenario
	var L: Dictionary = m.touch.layout()
	m.touch.stick_on = true
	m.touch.stick_base = L["stick"][0]
	# joystick hacia la mano libre: la rueda marca el crossover y bajo REGATE pone «CROSSOVER»
	m.paused = true                 # simulación quieta: solo se dibuja la rueda (si no, el jugador corre con el joystick)
	VInput.stick = _sector(me, "cross")
	await _frames(4)
	_snap("v05_03_rueda_crossover")
	VInput.stick = _sector(me, "legs")
	await _frames(4)
	_snap("v05_04_rueda_entre_piernas")
	m.paused = false
	# fallo explicado: pide crossover y empujo hacia el aro (hesitación)
	VInput.stick = _sector(me, "hesi")
	VInput.press("action")
	await _frames(3)
	VInput.release("action")
	await _frames(12)
	VInput.stick = Vector2.ZERO
	await _frames(20)
	_snap("v05_05_fallo_explicado")
	await _wait_rep(m)
	# crossover bueno, con el defensor yendo hacia el amago (pierde el equilibrio) y secuencia de fotogramas
	VInput.stick = _sector(me, "cross")
	await _frames(6)
	VInput.press("action")
	await _frames(2)
	VInput.release("action")
	var cam = m.cam
	var shots := 0
	for i in 40:
		if me.state == Player.DRIB and me.t < 0.16:
			sc.rival.vel = me.ball_side() * 4.2         # el defensor muerde el amago hacia la mano del balón
		await _frames(1)
		if i in [4, 9, 14, 19]:
			_snap("v05_1%d_crossover_f%02d" % [shots, i])
			shots += 1
	VInput.stick = Vector2.ZERO
	await _frames(20)
	_snap("v05_06_crossover_acierto")
	# --- ENLACES: entre piernas → paso atrás ---
	app.start_match({"mode": "drill", "drill": "enlaces", "human": "kai", "seed": 3})
	await _frames(30)
	m = app.current
	m.hud.intro_panel.queue_free()
	m.paused = false
	sc = m.scenario
	me = m.controlled
	sc.ok_count = 2                 # paso 3: entre piernas → paso atrás
	sc._reset()
	await _frames(30)
	m.touch.stick_on = true
	m.touch.stick_base = m.touch.layout()["stick"][0]
	_snap("v05_07_enlace_intro")
	VInput.stick = _sector(me, "legs")
	VInput.press("action")
	await _frames(3)
	VInput.release("action")
	for i in 40:
		await _frames(1)
		if me.drib_can_chain() or me.state == Player.FREE:
			break
	var aw: Vector3 = -me.drib_basis()[0]
	VInput.stick = Vector2(aw.x, aw.z)
	VInput.press("shoot")
	await _frames(8)
	_snap("v05_08_paso_atras")
	await _frames(16)
	VInput.release("shoot")
	VInput.stick = Vector2.ZERO
	await _frames(50)
	_snap("v05_09_enlace_resultado")
	# --- vídeo: crossover → entre piernas → paso atrás (un fotograma por paso de física) ---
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
		VInput.stick = _sector(me, "cross")
		for i in 150:
			if i == 8:
				VInput.press("action")
			if i == 10:
				VInput.release("action")
			if i > 10 and i < 60 and me.state == Player.DRIB and str(me.st.get("move")) == "cross" and me.drib_can_chain():
				VInput.stick = _sector(me, "legs")
				VInput.press("action")
			if i > 10 and me.state == Player.DRIB and str(me.st.get("move")) == "legs":
				VInput.release("action")
				if me.drib_can_chain() and not VInput.is_held("shoot"):
					var aw2: Vector3 = -me.drib_basis()[0]
					VInput.stick = Vector2(aw2.x, aw2.z)
					VInput.press("shoot")
			if VInput.is_held("shoot") and me.state == Player.SHOOT and me.t > 0.4:
				VInput.release("shoot")
				VInput.stick = Vector2.ZERO
			await _frames(1)
			var img := get_viewport().get_texture().get_image()
			img.save_png(out + "/video/f%04d.png" % n)
			n += 1
		VInput.clear()
	# restaurar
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

func _wait_rep(m) -> void:
	while not m.scenario.active or m.scenario.pause_t > 0.0:
		await get_tree().process_frame
	await _frames(20)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	print("captura ", name)
