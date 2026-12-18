## Capturas de la v0.28 (no es parte del juego): RIOT POWER de cada personaje (presentación, aura, efecto).
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v28.tscn -- --out=DIR [--cids=kai,brick]
extends Node
var out := "/tmp"
var cids := ["kai", "nova", "brick", "omen", "rocco", "vex", "ghost", "mira", "zuri"]
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--cids="): cids = Array(a.substr(7).split(","))
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["login"] = {"day": Time.get_date_string_from_system(), "index": 1}
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	if "--life" in OS.get_cmdline_user_args():
		# vida de los jugadores: 3c3 de IA, capturas grandes para ver la mirada y el gesto de pedir el balón
		var ml = await _start({"format": 3, "human": "kai", "seed": 11, "ai_only": true, "powers": false})
		var calls := 0
		for i in 8:
			await _frames(40)
			for q in ml.players:
				if q.visual.cur == "call_ball":
					calls += 1
			_snap("v28_vida_%d" % i)
		print("fotogramas con alguien pidiendo el balón: ", calls)
		get_tree().quit()
		return
	# botón PODER listo (jugador humano)
	var m0 = await _start({"format": 1, "human": "kai", "seed": 7, "powers": true})
	m0.controlled.power = 1.0
	m0.ball.give(m0.controlled)
	await _frames(30)
	_snap("v28_boton_listo")
	for cid in cids:
		var m = await _start({"format": 1, "human": cid, "seed": 7, "ai_only": true, "powers": true})
		var p = m.teams[0][0]
		var rv = m.teams[1][0]
		var rim := Court.rim() * Vector3(1, 0, 1)
		var kind := str(RiotPower.def(cid).get("kind", ""))
		m.rules.need_clear = false
		for q in m.players:
			q.cancel_to_free()
			q.vel = Vector3.ZERO
			q.power = 0.0
		rv.frozen = kind != "wall"
		match kind:
			"shot":
				_place(p, rim + Vector3(1.5, 0, 6.2), rim)
				_place(rv, rim + Vector3(1.3, 0, 5.3), p.position)
				m.ball.give(p)
			"dunk":
				_place(p, rim + Vector3(0, 0, 4.8), rim)
				_place(rv, rim + Vector3(0.4, 0, 1.2), p.position)
				m.ball.give(p)
			"dribble":
				_place(p, rim + Vector3(0, 0, 7.0), rim)
				_place(rv, rim + Vector3(0, 0, 5.6), p.position)
				m.ball.give(p)
			"steal":
				var gap := 4.5 if cid == "omen" else 1.9
				_place(rv, rim + Vector3(0, 0, 7.0), rim)
				_place(p, rim + Vector3(0, 0, 7.0 - gap), rv.position)
				m.ball.give(rv)
			"wall":
				_place(rv, rim + Vector3(0, 0, 4.6), rim)
				_place(p, rim + Vector3(0.5, 0, 2.2), rv.position)
				m.ball.give(rv)
		p.power = 1.0
		var k := 0
		while m.power.used.is_empty() and k < 240:
			await _frames(1)
			k += 1
		print(cid, " lanzado tras ", k, " fotogramas: ", not m.power.used.is_empty())
		if kind == "wall":
			rv.cancel_to_free()
			rv.begin_shot()
		await _frames(16)
		_snap("v28_%s_1corte" % cid)
		var waits := [24, 8, 8, 8, 12, 14, 20]
		for i in 7:
			await _frames(waits[i])
			_snap("v28_%s_%d" % [cid, i + 2])
	if backup != "":
		var fw := FileAccess.open(Save.PATH, FileAccess.WRITE)
		fw.store_string(backup)
		fw.close()
	get_tree().quit()

func _start(cfg: Dictionary):
	app.start_match(cfg)
	await _frames(30)
	var m = app.current
	if m.hud.intro_panel != null:
		m.hud.intro_panel.queue_free()
		m.hud.intro_panel = null
	m.paused = false
	var k := 0
	while m.phase != "live" and k < 600:
		await _frames(1)
		k += 1
	return m

func _place(q, pos: Vector3, look: Vector3) -> void:
	q.position = pos
	q.vel = Vector3.ZERO
	var to := look - pos
	q.yaw = atan2(to.x, to.z)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _snap(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
