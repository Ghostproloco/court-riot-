## Capturas de la v0.16 (no es parte del juego): bloqueo de rebote (botón BLOQUEAR, pose y empujón) y aviso de
## canasta con el nombre del equipo. Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v16.tscn -- --out=DIR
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
	await _box_shot()
	await _score_shot()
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

func _step(m, n: int) -> void:
	for i in n:
		m.step(1.0 / 60.0)
		await get_tree().process_frame

## KAI bloquea a ROCCO tras un triple del rival: botón BLOQUEAR mantenido, de espaldas, empujándolo.
func _box_shot() -> void:
	app.start_match({"mode": "match", "human": "kai", "format": 1, "seed": 4, "minutes": 3.0, "court": "block7", "no_ai_skills": true})
	await _frames(80)
	var m = app.current
	m.set_physics_process(false)
	m.phase = "live"
	m.rules.need_clear = false
	var me = m.controlled
	var rv = m.teams[1][0]
	var rim := Court.rim()
	m._place(me, Vector3(rim.x + 0.4, 0, rim.z + 1.7))
	m._place(rv, Vector3(rim.x - 0.1, 0, rim.z + 2.5))
	m.ball.give(rv)
	m.ball.launch_shot(Vector3(0, 2.6, 8.5), rim, 3.2, {"shooter": rv, "team": 1, "points": 3})
	m.ball.shot["t"] = m.sim_time
	m.last_shot = m.ball.shot
	await _frames(2)
	VInput.press("pass")
	await _step(m, 34)
	_snap("v16_bloqueo")
	print("bloqueo: box_on %s, rival a %.2f m del aro, yo a %.2f m, etiqueta %s" % [me.box_on, rv.dist_rim(), me.dist_rim(), HumanInput.labels(m, me).get("pass", "")])
	VInput.release("pass")
	m.set_physics_process(true)

## Aviso de canasta: «¡TRIPLE DE RIOT! +3» (equipo, no personaje).
func _score_shot() -> void:
	app.start_match({"mode": "match", "human": "kai", "format": 3, "seed": 4, "minutes": 3.0, "court": "block7", "no_ai_skills": true})
	await _frames(80)
	var m = app.current
	m.set_physics_process(false)
	m.phase = "live"
	m.rules.need_clear = false
	var me = m.controlled
	m.ball.give(me)
	m._on_scored({"shooter": me, "team": 0, "points": 3, "cleared": true})
	await _step(m, 20)
	_snap("v16_aviso_canasta")
	m.set_physics_process(true)
