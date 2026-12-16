## Capturas de revisión de la v0.8 (no es parte del juego): portada nueva del menú y páginas a las que lleva.
## Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v08.tscn -- --out=/ruta [--pages=main,play]
extends Node
var out := "/tmp"
var pages := ["main"]
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--pages="):
			pages = a.substr(8).split(",")
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["selected"] = "kai"
	Save.data["coins"] = 1250
	Save.data["profile"]["level"] = 4
	Save.data["profile"]["xp"] = 520
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(40)
	for pg in pages:
		if pg == "news":
			# (v0.10) la ventana de NOVEDADES encima de la portada
			app.show_menu("main")
			await _frames(30)
			app.current._popup("NOVEDADES", app.current.NEWS_V08)
		else:
			app.show_menu(pg)
		await _frames(45)
		_snap("v08_menu_" + pg)
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	get_tree().quit()

func _frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func _snap(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("captura ", name)
