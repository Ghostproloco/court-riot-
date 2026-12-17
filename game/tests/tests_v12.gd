## Pruebas de la v0.12: enfriamiento de los regates, regate desconocido, la IA respeta el enfriamiento, y el
## balón DIBUJADO de cada regate bota cerca del cuerpo y llega a la palma (modelo con cinco dedos).
extends Node

var h

func run(host) -> void:
	h = host
	print("== v0.12: enfriamiento de regates")
	test_cooldown()
	print("== v0.12: la IA respeta el enfriamiento")
	test_ai_cooldown()
	print("== v0.12: manos y balón dibujado")
	await test_visual()
	print("== v0.12: errores encontrados con partidos simulados")
	await test_results_screen()
	test_rebound_drill_call()

func _m1() -> Match:
	VInput.clear()
	var m: Match = h._hm({"format": 1, "human": "kai", "seed": 11, "drive_input": true})
	m.phase = "live"
	m.rules.need_clear = false
	return m

func _ready_with_ball(m: Match):
	var me = m.controlled
	me.position = Vector3(0, 0, 6.5)
	me.vel = Vector3.ZERO
	me.cancel_to_free()
	me.energy = 1.0
	me.yaw = PI
	for d in m.teams[1]:
		d.position = Vector3(-7, 0, 11)
		d.frozen = true
	m.ball.give(me)
	me.hand = "R"
	return me

func _run(m: Match, secs: float) -> void:
	for i in int(secs * 60.0):
		m.step(1.0 / 60.0)

func test_cooldown() -> void:
	for mv in Db.dribbles_doc["moves"]:
		h.ok(float(Db.drib(mv).get("cd", 0.0)) >= 1.0, "%s tiene enfriamiento (%.1f s)" % [mv, float(Db.drib(mv).get("cd", 0.0))])
	var m := _m1()
	var me = _ready_with_ball(m)
	h.ok(me.drib_cd_left("cross") == 0.0, "al empezar, el crossover está listo")
	h.ok(me.begin_dribble("cross"), "primer crossover: sale")
	var cd0: float = me.drib_cd_left("cross")
	h.ok(cd0 > 1.3, "recién hecho, faltan %.2f s para repetirlo" % cd0)
	_run(m, 0.6)
	me.energy = 1.0
	h.ok(me.state != Player.DRIB or me.drib_can_chain(), "el crossover ha terminado o está en su ventana de enlace")
	h.ok(not me.begin_dribble("cross"), "crossover otra vez enseguida: NO sale (enfriamiento)")
	var pv := HumanInput.drib_preview(m, me, Vector2.ZERO) if me.state != Player.DRIB else {}
	if not pv.is_empty() and pv["move"] == "cross":
		h.ok(not pv["ok"] and float(pv["cd"]) > 0.0 and pv["energy_ok"], "la vista previa del botón dice que está recargando (%.1f s)" % float(pv["cd"]))
	h.ok(me.begin_dribble("legs"), "otro regate distinto sí sale (combo): entre las piernas")
	_run(m, 1.2)
	me.energy = 1.0
	h.ok(me.drib_cd_left("cross") == 0.0, "pasado su tiempo, el crossover vuelve a estar listo")
	h.ok(me.drib_cd_left("legs") > 0.0, "…y entre las piernas aún recarga (%.2f s)" % me.drib_cd_left("legs"))
	if me.state == Player.DRIB:
		_run(m, 0.6)
	me.energy = 1.0
	h.ok(me.begin_dribble("cross"), "crossover de nuevo tras el enfriamiento: sale")
	# regate desconocido: no rompe nada
	_run(m, 0.7)
	h.ok(not me.begin_dribble("crossover"), "un nombre de regate desconocido no hace nada (antes daba error)")
	h.ok(me.has_ball, "y el jugador sigue con el balón")
	m.queue_free()

func test_ai_cooldown() -> void:
	var m: Match = h._hm({"format": 1, "human": "kai", "seed": 3})
	m.phase = "live"
	var ai = m.teams[1][0]
	var ctrl = m.ai[1]
	m.ball.give(ai)
	var near = m.controlled
	near.position = ai.position + (ai.drib_basis()[0] as Vector3) * 1.0
	var allowed: Array = ai.drib_allowed()
	# todos en recarga menos uno: la IA solo puede elegir ese
	var keep: String = allowed[allowed.size() - 1]
	for mv in allowed:
		if mv != keep:
			ai.drib_used[mv] = m.sim_time
	var bad := 0
	for i in 40:
		var r: Dictionary = ctrl._pick_dribble(ai, near)
		if r.get("kind", "") == "drib" and r["move"] != keep:
			bad += 1
	h.ok(bad == 0, "con todo en recarga salvo «%s», la IA no elige otro (%d de 40 mal)" % [keep, bad])
	ai.drib_used[keep] = m.sim_time
	var r2: Dictionary = ctrl._pick_dribble(ai, near)
	h.ok(r2.get("kind", "") != "drib", "con todos en recarga, la IA no regatea (espera)")
	m.queue_free()

## Con el modelo y las animaciones reales: dónde bota y dónde se recoge el balón dibujado.
func test_visual() -> void:
	var m := Match.new()
	m.configure({"mode": "match", "headless": false, "seed": 3, "human": "kai", "format": 1, "control": "single",
		"difficulty": "normal", "minutes": 3.0, "target": 21, "lineup_seed": 0, "no_skills": true})
	add_child(m)
	m.set_physics_process(false)
	m.set_process(false)
	m.phase = "live"
	var me = _ready_with_ball(m)
	var vis = me.visual
	h.ok(vis.five_fingers, "KAI tiene cinco dedos por mano (huesos de índice a meñique)")
	for i in 12:
		m.step(1.0 / 60.0)
		m._process(1.0 / 60.0)
	# bote parado: en lo alto del ciclo, la palma mira al suelo y toca el balón
	var best := 9.0
	var down := 0.0
	for i in 40:
		m.step(1.0 / 60.0)
		m._process(1.0 / 60.0)
		var pr: Array = vis.palm("R")
		var dd: float = m.ball.visual_pos.distance_to(pr[0])
		if dd < best:
			best = dd
			down = -(pr[1] as Vector3).y
	h.ok(best < 0.2 and down > 0.6, "bote parado: la palma llega al balón (%.2f m) mirando al suelo (%.2f)" % [best, down])
	for mv in ["cross", "legs", "behind", "hesi", "inout", "retreat"]:
		me = _ready_with_ball(m)
		me.drib_used.clear()
		for i in 20:
			m.step(1.0 / 60.0)
			m._process(1.0 / 60.0)
		me.begin_dribble(mv)
		var lowest := 9.0
		var far_at_floor := 0.0
		var f := 0
		while me.state == Player.DRIB and f < 90:
			m.step(1.0 / 60.0)
			m._process(1.0 / 60.0)
			var bp: Vector3 = m.ball.visual_pos
			if bp.y < lowest:
				lowest = bp.y
				far_at_floor = Vector2(bp.x - me.position.x, bp.z - me.position.z).length()
			f += 1
		var hold := 9.0
		for k in 4:
			m.step(1.0 / 60.0)
			m._process(1.0 / 60.0)
			var hs: String = me.hand
			hold = minf(hold, m.ball.visual_pos.distance_to(vis.palm(hs)[0]))
		h.ok(lowest < 0.2, "%s: el balón toca el suelo (altura mínima %.2f m)" % [mv, lowest])
		h.ok(far_at_floor < 0.62, "%s: bota cerca del cuerpo (%.2f m del jugador)" % [mv, far_at_floor])
		h.ok(hold < 0.2, "%s: al acabar, el balón está en la palma (%.2f m)" % [mv, hold])
	m.queue_free()
	await get_tree().process_frame

## La pantalla de resultados se dibuja entera (antes un error de script la cortaba: comparaba números con texto).
func test_results_screen() -> void:
	var bk: Dictionary = Save.data.duplicate(true)
	var m := Match.new()
	m.configure({"mode": "match", "headless": false, "seed": 4, "human": "kai", "format": 1, "minutes": 1.0, "target": 21})
	add_child(m)
	m.set_physics_process(false)
	m.set_process(false)
	var result := {"score": [21, 15], "winner": 0, "players": []}
	for p in m.players:
		var st: Dictionary = p.stats.duplicate()
		st["pts"] = 7
		st["fga"] = 5
		st["fgm"] = 3
		result["players"].append({"cid": p.cid, "team": p.team, "stats": st, "human": p == m.controlled})
	m.hud.show_results(result)
	var texts := []
	_collect(m.hud.results_panel, texts)
	h.ok("REPETIR" in texts and "MENÚ" in texts, "resultados: se dibujan hasta los botones REPETIR y MENÚ")
	var xp_line := false
	for tx in texts:
		if "XP" in str(tx):
			xp_line = true
	h.ok(xp_line, "resultados: la línea de experiencia está")
	m.queue_free()
	await get_tree().process_frame
	Save.data = bk
	Save.save_game()

func _collect(n: Node, out: Array) -> void:
	if n == null:
		return
	if n is Label or n is Button:
		out.append(n.text)
	for c in n.get_children():
		_collect(c, out)

## Ejercicio de rebote: si el jugador pulsa PEDIR, la compañera tira igual (antes se quedaba con el balón).
func test_rebound_drill_call() -> void:
	VInput.clear()
	var m: Match = h._hm({"mode": "drill", "drill": "rebote", "human": "kai", "seed": 8039, "drive_input": true, "format": 3})
	var shot := false
	for i in int(6.0 * 60):
		if i % 20 == 2:
			VInput.press("shoot")         # sin balón y atacando: PEDIR (una y otra vez)
		if i % 20 == 6:
			VInput.release("shoot")
		VInput._physics_process(1.0 / 60.0)
		m.step(1.0 / 60.0)
		for e in m.log_events:
			if e[1] == "shot_start":
				shot = true
		if shot:
			break
	h.ok(shot, "rebote: aunque pidas el balón, la compañera tira y empieza la jugada")
	VInput.clear()
	m.queue_free()
