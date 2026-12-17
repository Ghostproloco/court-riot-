## Capturas de la v0.18 (no es parte del juego): MODOS, KING OF THE COURT, RIOT CUP (elegir y cuadro), STREET LEAGUE,
## LAST SHOT, EVENTOS, RIVAL NIGHT, portada con MODOS, partido de liga, intro de LAST SHOT y resultados de modo.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v18.tscn -- --out=DIR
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
	_snap("v18_portada")
	menu.go("modes")
	await _frames(10)
	_snap("v18_modos")
	var ks := Modes.state("kotc")
	ks["streak"] = 4
	ks["best"] = 6
	Save.grant("kotc:m3", {})
	menu.go("kotc")
	await _frames(10)
	_snap("v18_kotc")
	menu.go("cup")
	await _frames(10)
	_snap("v18_copa_elegir")
	Modes.cup_start("normal", 42)
	Modes.on_result(Modes.cup_cfg(), {"winner": 0, "score": [15, 11], "players": []}, "s1")
	menu.go("cup")
	await _frames(10)
	_snap("v18_copa_cuadro")
	Modes.state("league")["div"] = 4
	Modes.state("league")["lp"] = 60
	menu.go("league")
	await _frames(10)
	_snap("v18_liga")
	menu.ls_sel = 1
	menu.go("lastshot")
	await _frames(10)
	_snap("v18_lastshot")
	Events.date_override = "2026-12-18"
	menu.go("events")
	await _frames(10)
	_snap("v18_eventos")
	Events.date_override = ""
	menu.rival_sel = "docks"
	menu.go("rival")
	await _frames(10)
	_snap("v18_rival")
	# partido de liga contra los gigantes
	var c := Modes.league_cfg()
	c["court"] = "pier9"
	app.start_match(c)
	await _frames(240)
	_snap("v18_partido_liga")
	# resultados de KING OF THE COURT
	var kc := Modes.kotc_cfg()
	kc["court"] = "block7"
	app.start_match(kc)
	await _frames(60)
	var m = app.current
	m.rules.score = [11, 8]
	m.rules._finish(0)
	await _frames(20)
	_snap("v18_resultado_kotc")
	# LAST SHOT: introducción y resultado
	var lc := Events.lastshot_cfg("ls02")
	lc["court"] = "skyline"
	app.start_match(lc)
	await _frames(40)
	_snap("v18_lastshot_intro")
	m = app.current
	m.hud.intro_panel.queue_free()
	m.hud.intro_panel = null
	m.paused = false
	await _frames(120)
	_snap("v18_lastshot_juego")
	m.scenario.on_match_over({"winner": -1, "score": [14, 14]})
	await _frames(10)
	_snap("v18_lastshot_resultado")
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
