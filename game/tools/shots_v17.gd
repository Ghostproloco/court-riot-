## Capturas de la v0.17 (no es parte del juego): STREET RECRUITMENT (ficha, confirmación, presentación y sorpresa),
## inventario, probador, progresión con estrellas y VEX / MIRA en la cancha. Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v17.tscn -- --out=DIR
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
	Save.data["gems"] = 650
	Save.data["profile"]["level"] = 12
	Save.data["bag"] = {"drink_s": 6, "drink_l": 2, "ball": 3, "manual": 1}
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	var menu = app.current
	menu.rec_sel = "mira"
	menu.go("sign")
	await _frames(70)
	_snap("v17_fichajes_mira")
	menu.rec_sel = "vex"
	menu.go("sign")
	await _frames(40)
	menu._sign_ask("vex", "gems")
	await _frames(6)
	_snap("v17_confirmar")
	menu.page.find_child("Yes", true, false).pressed.emit()
	await _frames(30)
	_snap("v17_presentacion_silueta")
	await _frames(150)
	_snap("v17_presentacion_final")
	menu.go("sign")
	await _frames(10)
	menu._surprise_ask()
	await _frames(6)
	_snap("v17_sorpresa")
	menu.ward_cid = "kai"
	menu.inv_sel = "drink_l"
	menu.go("inventory")
	await _frames(10)
	_snap("v17_inventario")
	menu.inv_sel = "manual"
	menu.go("inventory")
	await _frames(10)
	_snap("v17_inventario_manual")
	menu.ward_cid = "vex"
	menu.ward_sel = ""
	menu.ward_zoom = 1.0
	menu.go("wardrobe")
	await _frames(40)
	_snap("v17_probador_cerca")
	Save.data["char_xp"]["kai"] = {"level": 10, "xp": 0}
	Save.data["coins"] = 2500
	menu.ward_cid = "kai"
	menu.go("progress")
	await _frames(20)
	_snap("v17_progresion")
	menu.go("main")
	await _frames(30)
	_snap("v17_portada")
	app.start_match({"mode": "match", "human": "vex", "format": 3, "seed": 7, "lineup_seed": 3, "minutes": 3.0, "court": "block7"})
	await _frames(200)
	_snap("v17_partido_vex")
	app.start_match({"mode": "training", "human": "mira", "trial": true, "court": "block7"})
	await _frames(120)
	_snap("v17_prueba_mira")
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	get_tree().quit()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _snap(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
