## Capturas de la v0.27 (no es parte del juego): página MOVIMIENTOS (tiros por nivel, regates y mates) y el
## acceso desde PERSONAJES. Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v27.tscn -- --out=DIR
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
	Save.data["char_xp"]["kai"] = {"level": 4, "xp": 0}
	Save.data["shot_form"] = {"kai": "quick"}
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	var menu = app.current
	menu.chars_view = "kai"
	menu.go("chars")
	await _frames(40)
	_snap("v27_personajes_boton")
	menu.moves_cid = "kai"
	menu.moves_tab = "shots"
	for f in ["base", "quick", "high"]:
		menu.moves_sel = f
		menu.go("moves")
		await _frames(50)
		_snap("v27_mov_tiro_%s" % f)
	menu.moves_tab = "dribbles"
	menu.moves_sel = "legs"
	menu.go("moves")
	await _frames(45)
	_snap("v27_mov_regates")
	menu.moves_tab = "dunks"
	menu.moves_sel = "dunk_windmill"
	menu.go("moves")
	await _frames(70)
	_snap("v27_mov_mates")
	# PROBAR en la forma RÁPIDO: abre STREET LAB y el jugador lleva esa forma
	menu.moves_tab = "shots"
	menu.moves_sel = "quick"
	menu.go("moves")
	await _frames(10)
	var probar: Button = null
	for b in menu.page.find_children("*", "Button", true, false):
		if b.text == "PROBAR":
			probar = b
	print("PROBAR encontrado: ", probar != null)
	if probar != null:
		probar.pressed.emit()
		await _frames(240)
		var m = app.current
		print("tras PROBAR: modo=", m.cfg.get("mode", "?") if m is Match else "no es partido", " forma=", m.controlled.shot_form if m is Match else "-")
		_snap("v27_probar_lab")
	if backup != "":
		var fw := FileAccess.open(Save.PATH, FileAccess.WRITE)
		fw.store_string(backup)
		fw.close()
	get_tree().quit()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _snap(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
