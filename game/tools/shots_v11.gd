## Capturas de revisión de la v0.11 (no es parte del juego): desafío 2-1 de la carrera (POR EL AIRE) jugado por
## la IA con «tu» jugador: el compañero iluminado (ayuda de alley-oop), el alley-oop y el resultado con el aviso
## de misión. La IA pasa en cuanto se ilumina, como haría alguien que sigue la ayuda.
## Guarda y restaura la partida guardada.
## Como la simulación va más rápida que el reloj real, oculta los rótulos que en el juego ya se habrían borrado.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v11.tscn -- --out=/ruta
extends Node
var out := "/tmp"
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["selected"] = "kai"
	for c in Career.challenges():
		if str(c.get("chapter", "c1")) == "c1":
			Save.data["career"][c["id"]] = {"done": true, "tries": 1}
	# misión de hoy que se cumple con el desafío (para ver el aviso)
	Quests.refresh()
	Save.data["missions"]["list"] = ["m_alley", "m_dunk", "m_games"]
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(30)
	var cfg := Career.match_cfg("c2_1")
	cfg["seed"] = 101
	app.start_match(cfg)
	await _frames(20)
	var m = app.current
	m.set_physics_process(false)
	var me = m.controlled
	me.human = false
	_press_start(m.hud)
	var lit := false
	var slow := 0          # fotogramas renderizados uno a uno (tras el pase de alley-oop)
	var shots := 0
	var guard := 0
	while m.phase != "over" and guard < 40000:
		guard += 1
		m.step(1.0 / 60.0)
		# la simulación va más deprisa que los rótulos (que se borran con el reloj real): se ocultan los que en el
		# juego ya habrían desaparecido (más de 1,3 s de juego en vivo)
		if m.phase == "live" and m.phase_t > 1.3:
			m.hud.banner_l.modulate.a = 0.0
			m.hud.toast_l.modulate.a = 0.0
		if me.has_ball and not me.busy():
			for q in m.teams[0]:
				if q != me and m.alley_ok(me, q):
					var clean: bool = m.phase_t > 2.0     # lejos del saque (sin rótulos)
					if not lit and clean:
						await _frames(2)
						_snap("v11_c21_aro_iluminado")
						lit = true
					me.begin_pass(q)
					if shots < 4 and clean:
						slow = 75
					break
		if slow > 0:
			slow -= 1
			await get_tree().process_frame
			if slow in [50, 40, 30, 20]:
				_snap("v11_c21_alley_%d" % (75 - slow))
				print("  fase ", m.phase, " t ", m.phase_t, " reloj ", m.rules.time_left, " marcador ", m.rules.score, " pausa ", m.paused)
				shots += 1
		elif guard % 40 == 0:
			await get_tree().process_frame
	await _frames(8)
	_snap("v11_c21_resultado_aviso")
	await _frames(60)
	_snap("v11_c21_resultado")
	print("desafío: ", m.scenario.why, " ", m.scenario.counters)
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	get_tree().quit()

## Pulsa EMPEZAR en la introducción del desafío (como haría la persona).
func _press_start(n: Node) -> void:
	for c in n.get_children():
		if c is Button and c.text == "EMPEZAR":
			c.pressed.emit()
			return
		_press_start(c)

func _frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func _snap(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("captura ", name)
