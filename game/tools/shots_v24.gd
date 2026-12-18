## Capturas de la v0.24 (canchas nuevas, personajes ICON y SECRET, regates nuevos, prendas).
## No es parte del juego.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v24.tscn -- --out=DIR [--solo=canchas]
extends Node
var out := "/tmp"
var only := ""
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--solo="): only = a.substr(7)
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["login"] = {"day": Time.get_date_string_from_system(), "index": 1}
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	if only in ["", "canchas"]:
		await _courts()
	if only in ["", "personajes"] and has_method("_chars"):
		await call("_chars")
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	get_tree().quit()

func _courts() -> void:
	var menu = app.current
	menu.go("play")
	await _frames(10)
	_snap("v24_menu_canchas")
	for cid in ["underpass", "park", "beach"]:
		app.start_match({"format": 3, "human": Save.data["selected"], "seed": 4, "court": cid})
		await _frames(30)
		var m = app.current
		_close_intro(m)
		await _frames(150)
		_snap("v24_cancha_" + cid)
		app.show_menu("main")
		await _frames(10)

func _chars() -> void:
	var menu = app.current
	menu.rec_sel = "zuri"
	menu.go("sign")
	await _frames(40)
	_snap("v24_fichar_zuri")
	menu.rec_sel = "omen"
	menu.go("sign")
	await _frames(40)
	_snap("v24_fichar_omen")
	Save.data["stats"]["stl"] = 30
	Save.data["stats"]["ankles3"] = 2
	menu.go("sign")
	await _frames(40)
	_snap("v24_omen_retos")
	menu.go("chars")
	await _frames(30)
	_snap("v24_personajes")
	# partido: ZURI contra OMEN en la playa, y un doble cruce
	Save.data["unlocked"].append("zuri")
	app.start_match({"format": 1, "human": "zuri", "seed": 9, "court": "beach", "roster1": ["omen"]})
	await _frames(30)
	var m = app.current
	_close_intro(m)
	var k := 0
	while m.phase != "live" and k < 600:
		await _frames(1)
		k += 1
	var p = m.controlled
	m.ball.give(p)
	m.rules.possession = p.team
	p.skills["x_doble"] = 1
	await _frames(10)
	_snap("v24_partido_zuri")
	p.energy = 1.0
	p.begin_dribble("cross")
	await _frames(9)
	_snap("v24_doble_cruce_1")
	await _frames(12)
	_snap("v24_doble_cruce_2")
	app.show_menu("main")
	await _frames(10)

func _close_intro(m) -> void:
	if m.hud.intro_panel != null:
		m.hud.intro_panel.queue_free()
		m.hud.intro_panel = null
	m.paused = false

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("captura ", name)
