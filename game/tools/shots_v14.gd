## Capturas de la v0.14 (no es parte del juego): el medidor de tiro con la barra de PRESIÓN, el veredicto tras
## soltar (momento + por qué era difícil + probabilidad) y la pantalla final con valoración, MVP y premios.
## Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v14.tscn -- --out=DIR
extends Node
var out := "/tmp"
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	await _shot("solo", false, 0.0, "v14_tiro_solo")
	await _shot("defendido", true, 0.12, "v14_tiro_defendido")
	await _results()
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	get_tree().quit()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## Tiro del jugador: se mantiene TIRAR y se suelta `late` s después del punto ideal. Foto a mitad (medidor) y tras soltar.
func _shot(tag: String, defended: bool, late: float, name: String) -> void:
	app.start_match({"mode": "match", "human": "nova", "format": 1, "seed": 4, "no_ai_skills": true, "minutes": 5.0})
	await _frames(100)
	var m = app.current
	m.phase = "live"
	m.rules.need_clear = false
	var me = m.controlled
	for p in m.players:
		p.frozen = p != me
	var d = m.teams[1][0]
	d.position = Vector3(0.55, 0, 5.75) if defended else Vector3(-7, 0, 11)
	d.yaw = 0.0
	me.position = Vector3(0, 0, 6.6)
	me.vel = Vector3.ZERO
	me.cancel_to_free()
	me.yaw = PI
	m.ball.give(me)
	m.set_physics_process(false)
	VInput.active = true
	await _frames(10)
	VInput.press("shoot", "ball")
	var rel := Db.ev("shoot", "release")
	var shot_mid := false
	for i in 120:
		m.step(1.0 / 60.0)
		await get_tree().process_frame
		if me.state == Player.SHOOT and not shot_mid and me.t > rel * 0.75:
			shot_mid = true
			get_viewport().get_texture().get_image().save_png("%s/%s_medidor.png" % [out, name])
		if me.state == Player.SHOOT and me.t >= rel + late and VInput.is_held("shoot"):
			VInput.release("shoot")
		if m.ball.state == Ball.S.SHOT and m.ball.air_time > 0.12:
			break
	await _frames(4)
	get_viewport().get_texture().get_image().save_png("%s/%s_veredicto.png" % [out, name])
	VInput.active = false
	m.set_physics_process(true)

## Partido rápido de IA hasta el final para ver la pantalla de resultados (valoración, MVP y premios).
func _results() -> void:
	app.start_match({"mode": "match", "human": "rocco", "format": 3, "seed": 21, "minutes": 1.5, "target": 11, "ai_only": false})
	await _frames(60)
	var m = app.current
	m.controlled.human = false        # la IA juega también con «tu» jugador
	m.set_physics_process(false)
	for i in int(400.0 * 60.0):
		m.step(1.0 / 60.0)
		if m.phase == "over":
			break
	await _frames(30)
	get_viewport().get_texture().get_image().save_png("%s/v14_resultados.png" % out)
