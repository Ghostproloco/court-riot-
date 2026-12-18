## Pruebas de la v0.23: IA y juego. Con balón no se sale de la pista (los «triples desde detrás del tablero»),
## tocar el balón pisando fuera es fuera, los mates con defensa encima se pueden salir, la IA guarda energía,
## ÓRDENES a los compañeros (pantalla, corte, abrir), bloqueo y continuación de la IA, desequilibrio por grados,
## transiciones de animación y el peso del PF en la valoración.
extends Node

var h

func run(host) -> void:
	h = host
	print("== v0.23: con balón dentro de la pista y fueras")
	test_court()
	print("== v0.23: mates que se salen")
	test_dunk_miss()
	print("== v0.23: energía de la IA")
	test_energy()
	print("== v0.23: órdenes a los compañeros")
	test_orders()
	print("== v0.23: bloqueo y continuación de la IA")
	test_pnr()
	print("== v0.23: desequilibrio por grados y transiciones")
	test_grades()
	print("== v0.23: valoración del PF")
	test_rating()

func _hm(cfg: Dictionary) -> Match:
	return h._hm(cfg)

func _step(m: Match, secs: float) -> void:
	for i in int(secs * 60.0):
		m.step(1.0 / 60.0)

func _live(m: Match) -> void:
	# deja el partido en juego con el balón en las manos del humano
	for i in 600:
		m.step(1.0 / 60.0)
		if m.phase == "live":
			break
	m.ball.give(m.controlled)
	m.rules.possession = m.controlled.team

func test_court() -> void:
	var m := _hm({"format": 3, "seed": 11})
	_live(m)
	var p = m.controlled
	p.position = Vector3(-6.0, 0, -3.7)        # detrás del tablero, fuera de la línea de fondo
	VInput.clear()
	m.step(1.0 / 60.0)
	h.ok(Court.in_court(p.position, 0.0), "con balón no se queda fuera de la pista (%s)" % str(p.position))
	h.ok(p.position.z >= Court.baseline_z(), "ni detrás de la línea de fondo")
	# sin balón sí puede salir (a por un balón suelto, por ejemplo)
	var q = m.teams[p.team][1]
	q.position = Vector3(-6.0, 0, -3.5)
	m.step(1.0 / 60.0)
	h.ok(q.position.z < Court.baseline_z(), "sin balón se puede pisar fuera")
	# un balón suelto cogido pisando fuera: fuera, saque para el otro equipo
	m.ball.make_loose(q.reach_point(), Vector3.ZERO, p.team)
	m.ball.state = Ball.S.LOOSE
	var team_before: int = q.team
	var got: bool = m.try_grab(q, false)
	h.ok(got and m.ball.holder == null and m.phase == "dead", "coger el balón pisando fuera es fuera (fase %s)" % m.phase)
	h.ok(m.next_team == 1 - team_before, "el saque es del otro equipo")
	m.queue_free()
	# pase recibido pisando fuera
	var m2 := _hm({"format": 3, "seed": 12})
	_live(m2)
	var a = m2.controlled
	var b = m2.teams[a.team][1]
	b.position = Vector3(7.9, 0, 2.0)
	m2.request_pass(a, b)
	var out := false
	for i in 240:
		m2.step(1.0 / 60.0)
		b.position = Vector3(7.9, 0, 2.0)
		if m2.phase == "dead":
			out = true
			break
	h.ok(out and m2.next_team == 1 - a.team, "recibir un pase pisando fuera de banda es fuera")
	m2.queue_free()
	# triples previstos dentro: ya no se van por detrás del tablero (simulación corta IA contra IA)
	var bad := 0
	var good := 0
	for k in 6:
		var mm := Match.new()
		mm.configure({"mode": "match", "headless": true, "ai_only": true, "seed": 7100 + k, "minutes": 2.0, "target": 21,
			"difficulty": "normal", "human": ["kai", "nova", "ghost"][k % 3], "format": 3})
		add_child(mm)
		mm.set_physics_process(false)
		var cur := {}
		for i in int(300.0 * 60.0):
			mm.step(1.0 / 60.0)
			var bl: Ball = mm.ball
			if bl.state == Ball.S.SHOT and bl.shot.get("make_planned", false) and bool((bl.shot.get("info", {}) as Dictionary).get("three", false)) and cur != bl.shot:
				cur = bl.shot
				good += 1
				if bl.position.z < Court.baseline_z():
					bad += 1
			if mm.phase == "over":
				break
		mm.queue_free()
	h.ok(good > 10 and bad == 0, "ningún triple se lanza desde detrás de la línea de fondo (%d de %d)" % [bad, good])

func test_dunk_miss() -> void:
	var m := _hm({"format": 3, "seed": 13})
	var p = m.controlled
	var open_c: float = m.dunk_miss_chance(p, false, 0.0)
	var hard_c: float = m.dunk_miss_chance(p, false, 1.0)
	h.ok(open_c <= 0.05, "mate sin nadie: casi nunca se sale (%.2f)" % open_c)
	h.ok(hard_c >= 0.3 and hard_c <= 0.45, "mate con un defensor encima: se sale a menudo (%.2f)" % hard_c)
	h.ok(m.dunk_miss_chance(p, true, 0.5) > m.dunk_miss_chance(p, false, 0.5), "el alley-oop es algo más difícil")
	var big = null
	for q in m.players:
		if q.position_id == "C":
			big = q
	if big != null:
		h.ok(m.dunk_miss_chance(big, false, 0.6) <= m.dunk_miss_chance(p, false, 0.6) + 0.001 or big.a("dunk") + big.a("strength") < p.a("dunk") + p.a("strength"),
			"un pívot fuerte falla menos mates que un base con la misma defensa")
	_live(m)
	var fga0 := int(p.stats["fga"])
	var dnk0 := int(p.stats["dnk"])
	m._dunk_miss(p, false, 0.8)
	h.ok(m.ball.state == Ball.S.SHOT and m.ball.shot.get("touched_rim", false), "el mate que se sale toca el hierro (rebote en juego)")
	h.ok(not bool(m.ball.shot.get("make_planned", true)), "y no cuenta como canasta")
	h.ok(m.ball.vel.y > 1.0, "el balón salta hacia arriba")
	h.ok(int(p.stats["fga"]) == fga0 + 1 and int(p.stats["dnk"]) == dnk0, "cuenta como tiro fallado, no como mate")
	var scored := false
	for i in 180:
		m.step(1.0 / 60.0)
		if int(m.rules.score[p.team]) > 0:
			scored = true
	h.ok(not scored, "no suma puntos")
	m.queue_free()

func test_energy() -> void:
	var m := _hm({"format": 3, "seed": 14})
	_live(m)
	var ai0 = m.ai[1]
	var d = m.teams[1][0]
	m.rules.time_left = 120.0
	var r: float = ai0.reserve(d)
	h.ok(r >= 0.3 and r <= 0.45, "reserva normal entre 0,3 y 0,45 (%.2f)" % r)
	d.energy_cap = 0.5
	h.ok(ai0.reserve(d) < r * 0.6, "con la energía máxima al 50 %% la reserva baja (%.2f)" % ai0.reserve(d))
	d.energy_cap = 1.0
	d.energy = 0.2
	h.ok(ai0.tired(d), "con 0,2 de energía la IA está cansada")
	ai0._go(d, d.position + Vector3(0, 0, 8), 1.0, 2.0)
	h.ok(not d.intent.sprint, "cansada no esprinta para ir lejos")
	m.rules.time_left = 12.0
	h.ok(ai0.clutch() and ai0.reserve(d) < 0.1, "en los últimos 20 s gasta la reserva")
	ai0._go(d, d.position + Vector3(0, 0, 8), 1.0, 2.0)
	h.ok(d.intent.sprint, "y entonces sí esprinta")
	h.ok(not ai0.tired(d), "en los momentos decisivos no se considera cansada")
	m.rules.time_left = 120.0
	d.energy = 0.95
	ai0._go(d, d.position + Vector3(0, 0, 8), 1.0, 2.0)
	h.ok(d.intent.sprint, "con energía esprinta a lo lejos")
	# regatea menos cansada: misma situación, muchas decisiones
	var counts := []
	for e in [0.95, 0.2]:
		var n := 0
		for k in 400:
			var hd = m.teams[0][1]
			hd.energy = e
			m.ball.give(hd)
			hd.position = Vector3(0, 0, 7.5)
			var df = m.teams[1][0]
			df.position = hd.position + Vector3(0, 0, -1.2)
			df.vel = Vector3.ZERO
			var pl: Dictionary = m.ai[0]._decide(hd)
			if str(pl.get("kind", "")) == "drib":
				n += 1
		counts.append(n)
	h.ok(counts[1] < counts[0], "cansada regatea menos (%d → %d de 400)" % [counts[0], counts[1]])
	# recuperar en defensa: si me ganan la espalda, esprinta aunque gaste la reserva
	m.rules.time_left = 120.0
	var att = m.teams[0][1]
	m.ball.give(att)
	m.rules.possession = 0
	m.ai[1].marks[d] = att
	att.position = Vector3(0, 0, 2.0)
	d.position = Vector3(0, 0, 6.5)
	d.energy = 0.2
	d.state = Player.FREE
	m.ai[1]._defend(d, m.ball)
	h.ok(d.intent.sprint, "defensor superado: esprinta para recuperar aunque esté cansado")
	m.queue_free()

func test_orders() -> void:
	var m := _hm({"format": 3, "seed": 15})
	_live(m)
	var me = m.controlled
	var ai0 = m.ai[me.team]
	me.position = Vector3(0, 0, 7.6)
	h.ok(ai0.give_order("screen"), "orden PANTALLA aceptada")
	var who = ai0.order.get("who")
	h.ok(who != null and who != me and not who.human, "la pone un compañero")
	var mates: Array = []
	for q in m.teams[me.team]:
		if q != me:
			mates.append(q)
	var has_big := false
	for q in mates:
		if q.position_id in ["C", "PF"]:
			has_big = true
	if has_big:
		h.ok(who.position_id in ["C", "PF"], "la pantalla la pone el interior (%s)" % who.position_id)
	var screened := false
	var rolled := false
	var evs: Array = []
	m.log_listener = func(kind: String, info: Dictionary) -> void: evs.append(kind)
	for i in 60 * 6:
		VInput.clear()
		me.position = Vector3(0, 0, 7.6)
		me.vel = Vector3.ZERO
		m.step(1.0 / 60.0)
		if who.state == Player.SCREEN:
			screened = true
		if "roll" in evs or "pop" in evs:
			rolled = true
			break
	h.ok(screened, "el compañero llega y pone la pantalla")
	h.ok(rolled, "después rueda al aro o se abre al triple (%s)" % str(evs.filter(func(e): return e in ["order", "roll", "pop"])))
	# CORTE: el mejor finalizador corta al aro
	h.ok(ai0.give_order("cut"), "orden CORTE aceptada")
	var cutter = ai0.order.get("who")
	var cut := false
	for i in 60 * 2:
		me.position = Vector3(0, 0, 7.6)
		m.step(1.0 / 60.0)
		if cutter.cutting_t > 0.0:
			cut = true
			break
	h.ok(cut, "el compañero corta al aro (puede recibir un alley-oop)")
	# ABRIR: los compañeros se van a la línea de triple
	h.ok(ai0.give_order("spread"), "orden ABRIR aceptada")
	for i in 60 * 4:
		me.position = Vector3(0, 0, 7.6)
		m.step(1.0 / 60.0)
	var outside := 0
	for q in mates:
		if Court.floor_dist_to_rim(q.position) > 6.0 or absf(q.position.x) > 6.2:
			outside += 1
	h.ok(outside == mates.size(), "con ABRIR, los compañeros esperan fuera de la línea de triple (%d de %d)" % [outside, mates.size()])
	# en defensa no hay órdenes
	m.rules.possession = 1 - me.team
	h.ok(not ai0.give_order("screen"), "sin el balón no se dan órdenes")
	m.queue_free()
	# 1 contra 1: no hay compañeros
	var m1 := _hm({"format": 1, "seed": 16})
	_live(m1)
	h.ok(not m1.ai[m1.controlled.team].give_order("cut"), "en 1 contra 1 no hay a quién dar órdenes")
	m1.queue_free()

func test_pnr() -> void:
	var rolls := 0
	var passes := 0
	for k in 4:
		var mm := Match.new()
		mm.configure({"mode": "match", "headless": true, "ai_only": true, "seed": 7300 + k, "minutes": 2.0, "target": 21,
			"difficulty": "normal", "human": "kai", "format": 3})
		add_child(mm)
		mm.set_physics_process(false)
		var ev := {}
		mm.log_listener = func(kind: String, _i: Dictionary) -> void: ev[kind] = int(ev.get(kind, 0)) + 1
		for i in int(250.0 * 60.0):
			mm.step(1.0 / 60.0)
			if mm.phase == "over":
				break
		rolls += int(ev.get("roll", 0)) + int(ev.get("pop", 0))
		passes += int(ev.get("pnr_pass", 0))
		mm.queue_free()
	h.ok(rolls >= 4, "la IA hace bloqueo y continuación (%d en 4 partidos)" % rolls)
	h.ok(passes >= 1, "y a veces pasa al que sale de la pantalla (%d)" % passes)

func test_grades() -> void:
	var m := _hm({"format": 1, "seed": 17})
	_live(m)
	var p = m.controlled
	var d = m.teams[1][0]
	var exit_dir := Vector3(1, 0, 0)
	var grades := []
	for wrong in [2.3, 3.0, 5.0]:
		d.state = Player.FREE
		d.broke_t = -99.0
		d.position = p.position + Vector3(0, 0, -1.0)
		d.vel = -exit_dir * wrong
		p.st["q"] = 0.5
		var evs: Array = []
		m.log_listener = func(kind: String, info: Dictionary) -> void:
			if kind == "ankle":
				evs.append(int(info.get("grade", 0)))
		m.on_drib_cut(p, "cross", exit_dir)
		grades.append(evs[0] if not evs.is_empty() else 0)
		if not evs.is_empty():
			var want_dur: float = 0.55 * [0.7, 1.0, 1.65][int(evs[0]) - 1]
			h.ok(d.state == Player.STUN and int(d.st.get("grade", 0)) == int(evs[0]) and absf(float(d.st["dur"]) - want_dur) < 0.01,
				"grado %d: dura %.2f s" % [int(evs[0]), want_dur])
	h.ok(grades == [1, 2, 3], "más error del defensor, más desequilibrio (%s)" % str(grades))
	m.queue_free()
	# transiciones
	h.ok(PlayerVisual.blend_for("dunk", "run", 0.12) >= 0.24, "tras un mate la carrera entra despacio")
	h.ok(PlayerVisual.blend_for("run", "catch", 0.12) <= 0.07, "la recepción entra rápida")
	h.ok(PlayerVisual.blend_for("walk", "run", 0.1) >= 0.16, "andar → correr se funde suave")
	h.ok(PlayerVisual.blend_for("cel_flex", "idle", 0.12) >= 0.3, "al acabar una celebración vuelve despacio")
	h.ok(is_equal_approx(PlayerVisual.blend_for("idle", "shoot", 0.1), 0.1), "lo demás no cambia")

func test_rating() -> void:
	var line := {"pts": 6, "oreb": 3, "dreb": 4, "scr": 3, "bo": 2, "blk": 1, "fga": 5, "fgm": 3}
	var pf := Rating.value(line, "PF")
	var sf := Rating.value(line, "SF")
	h.ok(pf > sf + 2.0, "el mismo partido de trabajo vale más para un PF (%.1f) que para un SF (%.1f)" % [pf, sf])
	var c := Rating.value(line, "C")
	h.ok(absf(pf - c) < 4.0, "y parecido a un pívot (%.1f vs %.1f)" % [pf, c])
