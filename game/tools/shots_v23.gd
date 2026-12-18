## Capturas de la v0.23 (menú de ÓRDENES, compañero que pide el balón en verde, «¡TOBILLOS ROTOS!»,
## mate que se sale). Las situaciones se preparan a mano para que salgan en la foto. No es parte del juego.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v23.tscn -- --out=DIR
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
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	app.start_match({"format": 3, "human": Save.data["selected"], "seed": 7})
	await _frames(30)
	var m = app.current
	_close_intro(m)
	var k := 0
	while m.phase != "live" and k < 600:
		await _frames(1)
		k += 1
	m.ball.give(m.controlled)
	m.rules.possession = m.controlled.team
	await _frames(5)
	# menú de órdenes abierto
	m.touch.orders_open = true
	m.touch.orders_t = 3.0
	await _frames(8)
	_snap("v23_ordenes")
	m.touch.give_order("cut")
	await _frames(20)
	_snap("v23_orden_corte")
	# compañero que pide el balón (anillo verde)
	var mate = m.teams[m.controlled.team][1]
	for i in 30:
		mate.wants_ball_t = m.sim_time
		await _frames(1)
	_snap("v23_pide_balon")
	# tobillos rotos (grado 3): el defensor pierde el peso
	var p = m.controlled
	var d = m.teams[1 - p.team][0]
	d.position = p.position + Vector3(0.6, 0, -0.9)
	d.lose_balance(1.5, Vector3(1, 0, 0), 3)
	m._toast("¡TOBILLOS ROTOS!", Color("#ffb21a"), 1.4)
	await _frames(22)
	_snap("v23_tobillos_rotos")
	# mate que se sale
	await _frames(60)
	p.position = Vector3(0.3, 0, 1.0)
	m.ball.give(p)
	await _frames(3)
	m._dunk_miss(p, false, 0.8)
	await _frames(12)
	_snap("v23_mate_se_sale")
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
