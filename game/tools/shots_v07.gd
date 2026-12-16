## Capturas de revisión de la v0.7 (no es parte del juego): menú de entrenamiento con los ejercicios nuevos,
## arco de defensa verde y rojo, secuencia de un alley-oop y vídeo. Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v07.tscn -- --out=/ruta [--video]
extends Node
var out := "/tmp"
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["selected"] = "kai"
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(40)
	app.show_menu("train")
	await _frames(30)
	_snap("v07_01_entrenamiento")
	if "--solo-menu" in OS.get_cmdline_user_args():
		var sc0 = app.current.find_children("*", "ScrollContainer", true, false)
		if not sc0.is_empty():
			sc0[0].scroll_vertical = 400
			await _frames(5)
			_snap("v07_01b_entrenamiento_abajo")
		get_tree().quit()
		return
	# --- DEFENSA: ARCO: verde (bien colocado) y rojo (de lado) ---
	app.start_match({"mode": "drill", "drill": "defensa", "human": "kai", "seed": 3})
	await _frames(30)
	var m = app.current
	m.hud.intro_panel.queue_free()
	m.paused = false
	var sc = m.scenario
	sc.goal = 99
	var me = m.controlled
	var riv = sc.rival
	riv.frozen = true
	await _frames(110)     # que se vaya el rótulo de la cancha
	var r: Vector3 = Court.rim() - riv.position
	r.y = 0
	me.position = riv.position + r.normalized() * 1.2
	await _frames(6)
	_snap("v07_02_arco_verde")
	me.position = riv.position + Vector3(r.normalized().z, 0, -r.normalized().x) * 1.3
	await _frames(6)
	_snap("v07_03_arco_rojo")
	riv.frozen = false
	# --- ALLEY-OOP: pasar con el aro blanco; secuencia ---
	app.start_match({"mode": "drill", "drill": "alley", "human": "kai", "seed": 3})
	await _frames(30)
	m = app.current
	m.hud.intro_panel.queue_free()
	m.paused = false
	sc = m.scenario
	sc.goal = 99
	me = m.controlled
	var mate = sc.mate
	m.touch.stick_on = true
	m.touch.stick_base = m.touch.layout()["stick"][0]
	var waited := 0
	while waited < 300 and not m.alley_ok(me, mate):
		await _frames(1)
		waited += 1
	await _frames(2)
	_snap("v07_04_alley_ventana")
	var d: Vector3 = mate.position - me.position
	VInput.stick = Vector2(d.x, d.z).normalized()
	VInput.press("pass")
	await _frames(3)
	VInput.release("pass")
	VInput.stick = Vector2.ZERO
	var n := 0
	var catch_shot := false
	for i in 80:
		await _frames(1)
		if i in [8, 16] or (not catch_shot and m.ball.holder == mate) or (mate.state == Player.DUNK and str(mate.st.get("an", "")) == "alley" and absf(mate.t - Db.ev("alley", "slam")) < 0.02):
			if m.ball.holder == mate:
				catch_shot = true
			_snap("v07_1%d_alley_f%02d" % [n, i])
			n += 1
	await _frames(30)
	_snap("v07_05_alley_resultado")
	if "--video" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(out + "/video")
		app.start_match({"mode": "drill", "drill": "alley", "human": "kai", "seed": 5})
		await _frames(30)
		m = app.current
		m.hud.intro_panel.queue_free()
		m.paused = false
		m.scenario.goal = 99
		me = m.controlled
		mate = m.scenario.mate
		var passed := false
		for i in 150:
			if not passed and m.alley_ok(me, mate) and m.ball.holder == me:
				var dd: Vector3 = mate.position - me.position
				VInput.stick = Vector2(dd.x, dd.z).normalized()
				VInput.press("pass")
				passed = true
			elif passed:
				VInput.release("pass")
				VInput.stick = Vector2.ZERO
			await _frames(1)
			get_viewport().get_texture().get_image().save_png(out + "/video/f%04d.png" % i)
		VInput.clear()
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
	get_tree().quit()

func _frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func _snap(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("captura ", name)
