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
	# (v0.11) algo de progreso de ejemplo para la página MISIONES
	Quests.refresh()
	var ms: Dictionary = Save.data["missions"]
	if ms["list"].size() >= 3:
		var d0 := Quests.mission_def(ms["list"][0])
		ms["progress"][ms["list"][0]] = int(d0["goal"])
		var d1 := Quests.mission_def(ms["list"][1])
		ms["progress"][ms["list"][1]] = maxi(1, int(d1["goal"]) / 2)
	Save.data["stats"] = {"pts": 340, "ast": 41, "reb": 66, "stl": 12, "blk": 6, "dunks": 22, "alleys": 4, "moves": 37,
		"threes": 18, "ankles": 5, "perfects": 31, "wins": 9, "games": 17, "drill_ok": 44, "missions_done": 6, "actives": 3}
	Save.data["achievements"] = {"a_pts": 1, "a_games": 1, "a_drill": 1}
	if "career2" in pages:
		# (v0.11) capítulo 1 superado y el 2 empezado, para ver las pestañas de capítulo
		for c in Career.challenges():
			if str(c.get("chapter", "c1")) == "c1" or c["id"] == "c2_1":
				Save.data["career"][c["id"]] = {"done": true, "tries": 1}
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
		elif pg == "career2":
			app.show_menu("main")
			await _frames(10)
			app.current.career_sel = Career.in_chapter("c2")[1]
			app.current.go("career")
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
