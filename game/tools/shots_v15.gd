## Capturas de la v0.15 (no es parte del juego): las canchas (partido y menú), la cámara cerca/normal/lejos y
## los efectos de jugada. Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v15.tscn -- --out=DIR [--what=courts,menu,camera,fx]
extends Node
var out := "/tmp"
var what: PackedStringArray = ["courts", "menu", "camera", "fx"]
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--what="): what = a.substr(7).split(",")
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["login"] = {"day": Time.get_date_string_from_system(), "index": 1}   # sin ventana del premio diario
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	if "courts" in what:
		for cid in Db.court_ids():
			await _match_shot(cid, "normal", "v15_%s_partido" % cid)
	if "menu" in what:
		for cid in Db.court_ids():
			Save.set_setting("court", cid)
			app.show_menu("main")
			await _frames(40)
			_snap("v15_%s_portada" % cid)
		app.show_menu("play")
		await _frames(30)
		_snap("v15_menu_partido")
		Save.set_setting("court", "block7")
	if "camera" in what:
		for c in ["near", "far"]:
			await _match_shot("block7", c, "v15_camara_" + c)
	if "fx" in what:
		await _fx_shot()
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

## Partido 3x3 de IA unos segundos en la cancha pedida y con la distancia de cámara pedida.
func _match_shot(cid: String, camera: String, name: String) -> void:
	Save.set_setting("camera", camera)
	app.start_match({"mode": "match", "human": "kai", "format": 3, "seed": 11, "minutes": 3.0, "court": cid, "no_ai_skills": true})
	await _frames(60)
	var m = app.current
	m.controlled.human = false
	m.set_physics_process(false)
	for i in 330:
		m.step(1.0 / 60.0)
		await get_tree().process_frame
	_snap(name)
	m.set_physics_process(true)
	Save.set_setting("camera", "normal")

## Efecto de mate: se fuerza un mate del jugador y se captura en el impacto.
func _fx_shot() -> void:
	Save.set_setting("fx", "high")
	app.start_match({"mode": "match", "human": "rocco", "format": 1, "seed": 4, "minutes": 3.0, "court": "pier9", "no_ai_skills": true})
	await _frames(80)
	var m = app.current
	m.set_physics_process(false)
	m.phase = "live"
	m.rules.need_clear = false
	var me = m.controlled
	for p in m.players:
		p.frozen = p != me
	m.teams[1][0].position = Vector3(-6, 0, 9)
	me.position = Vector3(0.3, 0, 2.2)
	me.vel = Vector3.ZERO
	me.cancel_to_free()
	me.yaw = PI
	m.ball.give(me)
	await _frames(5)
	if m.fx != null:
		m.fx.burst("dunk", Court.rim() + Vector3(0, -0.15, 0.12), Color("#ff6a1a"))
		m.fx.burst("land", me.flat_pos(), Color("#ff6a1a"))
	for i in 7:
		m.step(1.0 / 60.0)
		await get_tree().process_frame
	_snap("v15_fx_mate")
	Save.set_setting("fx", "normal")
	m.set_physics_process(true)
