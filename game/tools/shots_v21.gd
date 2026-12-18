## Capturas de la v0.21 (STORY MODE: 8 capítulos, desafío con reglas, concurso de la historia con meta, final
## ajustado). No es parte del juego.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v21.tscn -- --out=DIR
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
	Save.data["profile"]["level"] = 12
	# capítulos 1 a 3 superados y el 4 empezado
	var cs: Array = Career.challenges()
	var upto: int = int(Career.in_chapter("c4")[4])
	for i in upto:
		Save.data["career"][cs[i]["id"]] = {"done": true, "tries": 1}
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	var menu = app.current
	_snap("v21_portada")
	menu.career_sel = upto
	menu.go("career")
	await _frames(10)
	_snap("v21_historia_c4")
	menu.career_sel = int(Career.in_chapter("c3")[2])
	menu.go("career")
	await _frames(10)
	_snap("v21_historia_c3")
	# concurso de la historia con su meta
	app.start_match(Career.match_cfg("c3_1"))
	await _frames(30)
	_snap("v21_concurso_intro")
	_close_intro(app.current)
	await _frames(60)
	_snap("v21_concurso_juego")
	# final ajustado: 9 a 11, 24 s
	app.start_match(Career.match_cfg("c3_3"))
	await _frames(30)
	_close_intro(app.current)
	await _frames(120)
	_snap("v21_final_ajustado")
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

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("captura ", name)
