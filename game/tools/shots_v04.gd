## Capturas de revisión de la v0.4 (no es parte del juego): vestuario en el menú y en el partido,
## progresión, carrera y ejercicios funcionando. Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v04.tscn -- --out=/ruta
extends Node
var out := "/tmp"
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	# estado de ejemplo: KAI con el conjunto alternativo comprado y equipado, 2 desafíos superados
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["selected"] = "kai"
	Save.add_coins(900)
	for slot in ["top", "bottom", "shoes", "acc"]:
		Save.buy_item(Db.item_id("kai", slot, "alt"))
		Save.equip_item(Db.item_id("kai", slot, "alt"))
	Save.add_char_xp("kai", 1400)
	var tl: Array = Db.talents_for("kai")
	Save.add_talent("kai", tl[0]["id"])
	Save.data["career"]["c1_1"] = {"done": true, "tries": 1}
	Save.data["career"]["c1_2"] = {"done": true, "tries": 3}
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(80)
	_snap("v04_01_menu")
	app.current.ward_cid = "kai"
	app.current.go("wardrobe")
	await _frames(70)
	_snap("v04_02_vestuario_kai")
	app.current.ward_cid = "nova"
	app.current.ward_sel = Db.item_id("nova", "top", "alt")
	app.current.go("wardrobe")
	await _frames(70)
	_snap("v04_03_vestuario_nova_vista_previa")
	app.current.ward_cid = "kai"
	app.current.go("progress")
	await _frames(10)
	_snap("v04_04_progresion")
	app.current.go("career")
	await _frames(10)
	_snap("v04_05_carrera")
	app.current.go("train")
	await _frames(10)
	_snap("v04_06_entrenamiento")
	# --- partido con vestuario alternativo (mis compañeros también, para verlo) ---
	app.start_match({"mode": "match", "seed": 5, "human": "kai", "lineup_seed": 1, "format": 3,
		"outfits": {"P0_1_rocco": _alt(), "P0_2_ghost": _alt(), "P1_0_nova": _alt(), "P1_1_brick": {"top": "alt", "shoes": "alt"}}})
	await _frames(30)
	var m = app.current
	m.controlled.human = false        # la IA juega por mí para ver acción
	var cam := Camera3D.new()
	cam.fov = 38.0
	m.add_child(cam)
	var shots := 0
	var seen := {}
	for k in 900:
		await get_tree().process_frame
		var p = m.teams[0][0]
		var st: String = p.state
		var key := ""
		if st in [Player.SHOOT, Player.DUNK, Player.LAYUP] and p.t > 0.25:
			key = st
		elif st == Player.FREE and Vector2(p.vel.x, p.vel.z).length() > 4.0 and k > 120:
			key = "run"
		if key != "" and not seen.has(key):
			seen[key] = true
			_closeup(cam, p)
			await _frames(1)
			_snap("v04_1%d_partido_kai_%s" % [shots, key])
			m.cam.current = true
			shots += 1
		if k == 200:
			_snap("v04_09_partido_general")
	# primer plano de todos en el saque
	m._start_check(0, false)
	await _frames(5)
	cam.position = Vector3(2.6, 1.7, 4.6)
	cam.look_at(Vector3(-0.2, 1.0, 8.0))
	cam.current = true
	await _frames(2)
	_snap("v04_08_partido_saque_vestuario")
	m.cam.current = true
	# --- carrera: introducción, objetivos en juego y resultado ---
	app.start_match(Career.match_cfg("c1_3"))
	await _frames(30)
	_snap("v04_20_carrera_intro")
	m = app.current
	m.hud.intro_panel.queue_free()
	m.paused = false
	m.controlled.human = false
	await _frames(400)
	_snap("v04_21_carrera_en_juego")
	m.scenario.counters["stops"] = 3
	m.rules.running = true
	m.rules.time_left = 0.02
	await _frames(20)
	_snap("v04_22_carrera_resultado")
	# --- ejercicio de pase: una repetición fallada y su explicación, luego una buena ---
	app.start_match({"mode": "drill", "drill": "pase", "human": "kai", "seed": 2})
	await _frames(30)
	_snap("v04_30_ejercicio_intro")
	m = app.current
	m.hud.intro_panel.queue_free()
	m.paused = false
	await _frames(20)
	var me = m.controlled
	var cov = m.scenario.s["covered"]
	VInput.stick = Vector2(cov.position.x - me.position.x, cov.position.z - me.position.z).normalized()
	VInput.press("pass")
	await _frames(3)
	VInput.release("pass")
	VInput.stick = Vector2.ZERO
	await _frames(40)
	_snap("v04_31_ejercicio_fallo_explicado")
	await _frames(20)
	while not m.scenario.active or m.scenario.pause_t > 0.0:
		await get_tree().process_frame
	await _frames(10)
	var op = m.scenario.s["open"]
	VInput.stick = Vector2(op.position.x - me.position.x, op.position.z - me.position.z).normalized()
	VInput.press("pass")
	await _frames(3)
	VInput.release("pass")
	VInput.stick = Vector2.ZERO
	await _frames(40)
	_snap("v04_32_ejercicio_acierto")
	m.scenario.ok_count = m.scenario.goal - 1
	m.scenario._ok("Pase al libre (captura de prueba).")
	await _frames(10)
	_snap("v04_33_ejercicio_completado")
	# restaurar
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
	get_tree().quit()

func _alt() -> Dictionary:
	return {"top": "alt", "bottom": "alt", "shoes": "alt", "acc": "alt"}

func _closeup(cam: Camera3D, p) -> void:
	var f: Vector3 = p.forward()
	var side := Vector3(f.z, 0, -f.x)
	cam.position = p.position + f * 3.2 + side * 1.6 + Vector3.UP * (1.3 + p.air)
	cam.look_at(p.position + Vector3.UP * (1.0 + p.air * 0.8))
	cam.current = true

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	print("captura ", name)
