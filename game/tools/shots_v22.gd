## Capturas de la v0.22 (RIOT PASS gratuito, perfil con historial, repetición de un mate, celebración nueva,
## ajustes de música). No es parte del juego.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v22.tscn -- --out=DIR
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
	Save.data["profile"]["level"] = 9
	Save.data["pass"]["xp"] = 350 * 7 + 120
	for n in [1, 2, 3]:
		Save.data["pass"]["claimed"].append(n)
	var modes := ["STREET LEAGUE", "RIOT CUP", "PARTIDO RÁPIDO", "STORY MODE", "KING OF THE COURT", "CUSTOM MATCH"]
	var rivals := ["PIER 9", "SKYLINE", "BLOCK 7", "LOS TEJADOS", "BLOCK 7", "PIER 9"]
	for i in 12:
		Save.add_history({"id": "s%d" % i, "date": "2026-12-%02d" % (17 - i), "mode": modes[i % 6], "cid": ["nova", "kai", "nova", "ghost"][i % 4],
			"won": i % 3 != 1, "score": [21 if i % 3 != 1 else 15 + i % 5, 13 + i % 7 if i % 3 != 1 else 21], "rival": rivals[i % 6], "fmt": 3 if i % 4 else 1,
			"mvp": i % 4 == 0, "pts": 6 + (i * 7) % 11, "reb": 2 + i % 4, "ast": 1 + i % 3, "stl": i % 2, "blk": i % 3 / 2})
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	var menu = app.current
	_snap("v22_portada")
	menu.go("riotpass")
	await _frames(10)
	_snap("v22_riotpass")
	menu.go("profile")
	await _frames(10)
	_snap("v22_perfil")
	menu.go("settings")
	await _frames(10)
	_snap("v22_ajustes")
	# repetición de un mate en el concurso de mates
	var cfg := Modes.dunk_cfg("normal")
	app.start_match(cfg)
	await _frames(30)
	var m = app.current
	_close_intro(m)
	await _frames(30)
	var sc = m.scenario
	if sc is DunkBattle:
		sc.choose("dunk_windmill", false)
		sc.begin_attempt()
		await _frames(20)
		var me = sc.me
		# carrera hacia el aro y mate (como el jugador con el joystick)
		me.position = Vector3(1.2, 0, 7.0)
		for i in 45:
			var to: Vector3 = Vector3(0.4, 0, 2.8) - me.position
			to.y = 0
			if to.length() < 0.15:
				break
			me.yaw = atan2(to.x, to.z)
			me.vel = to.normalized() * 5.5
			me.position += me.vel / 60.0
			await _frames(1)
		me._start_dunk()
		await _frames(18)
		_snap("v22_mate")
		var k := 0
		while not m.replay.playing and k < 400:
			await _frames(1)
			k += 1
		print("repetición empezada tras %d fotogramas: %s" % [k, str(m.replay.playing)])
		await _frames(25)
		var vc := get_viewport().get_camera_3d()
		print("cámara activa: ", vc, " ", vc.global_position if vc != null else "", " rim ", Court.rim(), " foco ", m.replay.focus.position if m.replay.focus != null else "null", " replay cam ", m.replay._cam)
		print("aro en pantalla: ", vc.unproject_position(Court.rim()), " delante: ", not vc.is_position_behind(Court.rim()), " fov ", vc.fov, " basis z ", vc.global_transform.basis.z, " target ", m.replay._target)
		print("jugadores: ", m.players.map(func(q): return [q.position, q.visual.global_position, q.visual.visible]))
		_snap("v22_repeticion_1")
		await _frames(45)
		_snap("v22_repeticion_2")
		var t := 0
		while m.replay.playing and t < 900:
			await _frames(1)
			t += 1
		print("repetición terminada tras %d fotogramas: %s · vistas %d" % [t, str(not m.replay.playing), m.replay.played])
		await _frames(10)
		_snap("v22_tras_repeticion")
	# celebración nueva (Corazón) en un partido
	Save.data["skills"]["cel_pecho"] = {"level": 1}
	Save.set_cosmetic(Save.data["selected"], "cel_pecho")
	app.start_match({"format": 1, "human": Save.data["selected"], "seed": 5})
	await _frames(30)
	var m2 = app.current
	_close_intro(m2)
	await _frames(20)
	m2.controlled.celebrate()
	await _frames(40)
	_snap("v22_celebracion")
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
