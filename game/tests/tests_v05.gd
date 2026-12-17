## Pruebas de la v0.5 (entrega 1): regates, enlaces, defensa contra el regate e IA que regatea.
## Cada prueba mide un resultado (mano, metros, tiempos, probabilidades, decisiones), no solo que algo exista.
extends Node

var h

func run(host) -> void:
	h = host
	print("== regates: dirección del joystick → movimiento (por mano y posición)")
	test_classify()
	print("== regates: mano final, desplazamiento propio de cada uno y coste")
	test_moves()
	print("== regates: enlaces (regate → tiro / pase / regate) y cola de entrada")
	await test_chain()
	print("== defensa: desequilibrio solo por mala lectura (sin azar), robo según exposición, sin atravesar")
	test_defense()
	print("== IA: elige el regate según su defensor y cada posición regatea distinto")
	test_ai()
	print("== entrenamiento: ejercicios REGATES y ENLACES (detectan el regate y explican el fallo)")
	test_drills()

# ------------------------------------------------------------------ utilidades

func _m1(hcid := "kai", dcid := "nova", cfg := {}) -> Match:
	VInput.clear()
	var c := {"format": 1, "human": hcid, "seed": 11, "drive_input": true}
	c.merge(cfg, true)
	var m: Match = h._hm(c)
	m.phase = "live"
	m.rules.need_clear = false
	return m

func _place(p, pos: Vector3, yaw_to := Court.rim()) -> void:
	p.position = pos
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	p.energy = 1.0
	var d := yaw_to - pos
	p.yaw = atan2(d.x, d.z)
	p.hist.clear()

func _rival_away(m: Match) -> void:
	for d in m.teams[1]:
		_place(d, Vector3(-7.0, 0, 11.0))
		d.frozen = true

## Dirección del joystick hacia la que sale cada regate (lo que haría un dedo: mantenerlo hacia la salida).
func _exit_stick(me, mv: String) -> Vector2:
	var f: Vector3 = me.drib_basis()[0]
	var bs: Vector3 = me.ball_side()
	var v: Vector3 = {"cross": -bs, "legs": (-bs - f).normalized(), "behind": (f - bs).normalized(), "hesi": f,
		"spin": (bs + f).normalized(), "retreat": -f, "inout": (bs + f * 0.5).normalized()}[mv]
	return Vector2(v.x, v.z)

## Ejecuta un regate desde parado (balón en la mano indicada) con el joystick hacia su salida.
func _run_move(m: Match, me, mv: String, hand := "R", pos := Vector3(0, 0, 6.5)) -> Dictionary:
	_place(me, pos)
	m.ball.give(me)
	me.hand = hand
	var p0: Vector3 = me.position
	VInput.stick = _exit_stick(me, mv)
	me.intent.drib_dir = VInput.stick
	var ok: bool = me.begin_dribble(mv)
	var t0: float = m.sim_time
	var max_v := 0.0
	var sell_v := 0.0
	var t_cut := -1.0
	var p_cut := Vector3.ZERO
	while me.state == Player.DRIB and m.sim_time - t0 < 2.0:
		h._tick(m)
		var v := Vector2(me.vel.x, me.vel.z).length()
		max_v = maxf(max_v, v)
		if me.state == Player.DRIB and not me.st["cut_done"]:
			sell_v = maxf(sell_v, v)
		elif t_cut < 0.0:
			t_cut = m.sim_time - t0
			p_cut = me.position
	VInput.stick = Vector2.ZERO
	var dp: Vector3 = me.position - p0
	var f: Vector3 = (Court.rim() - p0)
	f.y = 0
	f = f.normalized()
	var r := Vector3(-f.z, 0, f.x)
	return {"ok": ok, "hand": me.hand, "fwd": dp.dot(f), "right": dp.dot(r), "dur": m.sim_time - t0, "max_v": max_v,
		"sell_v": sell_v, "has": me.has_ball, "cut_right": (p_cut - p0).dot(r) if t_cut >= 0.0 else 0.0}

# ------------------------------------------------------------------ clasificación

func test_classify() -> void:
	var m := _m1()
	var me = m.controlled
	_rival_away(m)
	_place(me, Vector3(0, 0, 6.5))          # mirando al aro (-Z): su derecha es +X
	m.ball.give(me)
	me.hand = "R"
	var cases := {Vector2(0, -1): "hesi", Vector2(-0.7, -0.7): "behind", Vector2(-1, 0): "cross",
		Vector2(-0.7, 0.7): "legs", Vector2(0, 1): "retreat", Vector2(0.7, 0.7): "spin", Vector2(1, 0): "inout",
		Vector2(0.7, -0.7): "inout", Vector2.ZERO: "cross"}
	var bad := []
	for st in cases:
		if me.pick_dribble(st) != cases[st]:
			bad.append("%s→%s (esperado %s)" % [str(st), me.pick_dribble(st), cases[st]])
	h.ok(bad.is_empty(), "base, balón en la derecha: 9 direcciones dan el regate previsto %s" % str(bad))
	me.hand = "L"           # con la izquierda, la mano libre es la derecha: el espejo
	h.ok(me.pick_dribble(Vector2(1, 0)) == "cross" and me.pick_dribble(Vector2(-1, 0)) == "inout"
		and me.pick_dribble(Vector2(-0.7, 0.7)) == "spin"
		and me.pick_dribble(Vector2(0.7, 0.7)) == "legs" and me.pick_dribble(Vector2(0.7, -0.7)) == "behind",
		"balón en la izquierda: crossover a la derecha, amago y giro a la izquierda (espejo)")
	# en el lateral derecho (x=6) la referencia es el aro, no la pantalla: «hacia el aro» es -X
	_place(me, Vector3(6.0, 0, 1.0))
	me.hand = "R"
	h.ok(me.pick_dribble(Vector2(-1, 0)) == "hesi", "desde la esquina, joystick hacia el aro = hesitación (marco relativo al aro)")
	m.queue_free()
	# posiciones: el pívot no tiene entre piernas ni por detrás (salen crossover), el escolta no gira
	var m2 := _m1("rocco")
	var c = m2.controlled
	_rival_away(m2)
	_place(c, Vector3(0, 0, 6.5))
	m2.ball.give(c)
	c.hand = "R"
	h.ok(c.pick_dribble(Vector2(-0.7, 0.7)) == "cross" and c.pick_dribble(Vector2(-0.7, -0.7)) == "cross",
		"pívot: entre piernas y por detrás no están en su repertorio (sale crossover)")
	h.ok(c.pick_dribble(Vector2(1, 0)) == "spin", "pívot: sin amago de crossover (hacia la mano del balón sale giro)")
	c.skills["x_manos"] = 1
	h.ok(c.pick_dribble(Vector2(-0.7, 0.7)) == "legs", "pívot con «Manos de base» equipada: ya puede entre piernas")
	m2.queue_free()
	var m3 := _m1("nova")
	var sg = m3.controlled
	_rival_away(m3)
	_place(sg, Vector3(0, 0, 6.5))
	m3.ball.give(sg)
	sg.hand = "R"
	h.ok(sg.pick_dribble(Vector2(1, 0)) == "inout" and sg.pick_dribble(Vector2(0.7, 0.7)) == "hesi",
		"escolta: amago de crossover sí; sin giro (en su sector sale hesitación)")
	m3.queue_free()

# ------------------------------------------------------------------ movimientos

func test_moves() -> void:
	var m := _m1()
	var me = m.controlled
	_rival_away(m)
	var r := {}
	for mv in ["cross", "legs", "behind", "hesi", "spin", "retreat", "inout"]:
		r[mv] = _run_move(m, me, mv)
		h.ok(r[mv]["ok"] and r[mv]["has"], "%s: se ejecuta y conserva el balón" % mv)
	print("    desplazamiento (m) y mano final: ", JSON.stringify(r))
	# con el balón en la derecha (+X), la mano libre es la izquierda (-X): «right» negativo = lado libre
	h.ok(r["cross"]["hand"] == "L" and r["cross"]["right"] < -0.6, "crossover: acaba en la izquierda y sale %.2f m hacia la mano libre" % -r["cross"]["right"])
	h.ok(r["legs"]["hand"] == "L" and r["legs"]["fwd"] < -0.25, "entre piernas: acaba en la izquierda y retrocede %.2f m (separación)" % -r["legs"]["fwd"])
	h.ok(r["behind"]["hand"] == "L" and r["behind"]["fwd"] > 0.5 and r["behind"]["right"] < -0.4,
		"por detrás: acaba en la izquierda, avanza %.2f m y se abre %.2f m" % [r["behind"]["fwd"], -r["behind"]["right"]])
	h.ok(r["hesi"]["hand"] == "R" and r["hesi"]["sell_v"] < 0.5 and r["hesi"]["fwd"] > 0.6,
		"hesitación: misma mano, se para (%.2f m/s) y arranca %.2f m hacia el aro" % [r["hesi"]["sell_v"], r["hesi"]["fwd"]])
	h.ok(r["spin"]["hand"] == "R" and r["spin"]["right"] > 0.3 and r["spin"]["fwd"] > 0.3,
		"giro: sale por el lado de la mano del balón (%.2f m) avanzando %.2f m" % [r["spin"]["right"], r["spin"]["fwd"]])
	h.ok(r["retreat"]["hand"] == "R" and r["retreat"]["fwd"] < -0.7, "retroceso: misma mano y gana %.2f m hacia atrás" % -r["retreat"]["fwd"])
	h.ok(r["inout"]["hand"] == "R" and r["inout"]["cut_right"] < -0.03 and r["inout"]["right"] > 0.4 and r["inout"]["fwd"] > 0.2,
		"amago de crossover: vende hacia la mano libre (%.2f m) y sale por el lado del balón (%.2f m, avanza %.2f m) con la misma mano"
		% [-r["inout"]["cut_right"], r["inout"]["right"], r["inout"]["fwd"]])
	# ninguno es «el mismo desplazamiento lateral con otro nombre»: direcciones distintas
	var dirs := []
	for mv in r:
		dirs.append(Vector2(r[mv]["right"], r[mv]["fwd"]).normalized())
	var min_ang := 999.0
	for i in dirs.size():
		for j in range(i + 1, dirs.size()):
			min_ang = minf(min_ang, rad_to_deg(dirs[i].angle_to(dirs[j])) if true else 0.0)
	var dur_ok := true
	for mv in r:
		dur_ok = dur_ok and r[mv]["dur"] > 0.3 and r[mv]["dur"] < 0.7
	h.ok(dur_ok, "cada regate dura entre 0,3 y 0,7 s (sin bloquear el control mucho tiempo)")
	# espejo: con la izquierda el crossover va hacia la derecha
	var rl := _run_move(m, me, "cross", "L")
	h.ok(rl["hand"] == "R" and rl["right"] > 0.6, "crossover desde la izquierda: acaba en la derecha y sale %.2f m hacia ella" % rl["right"])
	# ritmo por posición: el base es más rápido que el pívot con el mismo regate
	m.queue_free()
	var mc := _m1("rocco")
	_rival_away(mc)
	var rc := _run_move(mc, mc.controlled, "cross")
	h.ok(rc["dur"] > r["cross"]["dur"] + 0.04, "el pívot hace el crossover más despacio (%.2f s) que el base (%.2f s)" % [rc["dur"], r["cross"]["dur"]])
	# coste y fatiga por abuso
	var c = mc.controlled
	_place(c, Vector3(0, 0, 6.5))
	mc.ball.give(c)
	c.drib_log.clear()
	var c1: float = c.drib_cost("cross")
	c.drib_log = [mc.sim_time, mc.sim_time]
	var c3: float = c.drib_cost("cross")
	h.ok(absf(c3 - c1 * 2.0) < 0.001, "fatiga: el tercer regate seguido cuesta el doble (%.3f → %.3f)" % [c1, c3])
	c.drib_log.clear()
	c.energy = c1 * 0.5
	h.ok(not c.begin_dribble("cross") and c.state == Player.FREE, "sin energía suficiente no hay regate (y no se queda bloqueado)")
	mc.queue_free()
	var mp := _m1("kai")
	h.ok(mp.controlled.drib_cost("cross") < 0.06, "el base gasta menos energía por regate (%.3f)" % mp.controlled.drib_cost("cross"))
	mp.queue_free()

# ------------------------------------------------------------------ enlaces

func test_chain() -> void:
	# regate → tiro en la ventana de enlace: sale ya (antes de acabar la animación) y como tiro tras regate
	var m := _m1()
	var me = m.controlled
	_rival_away(m)
	_place(me, Vector3(0, 0, 6.8))
	m.ball.give(me)
	me.begin_dribble("cross")
	var len: float = float(me.st["len"]) / float(me.st["tempo"])
	while not me.drib_can_chain():
		h._tick(m)
	var t_chain: float = me.t / float(me.st["tempo"])
	me.intent.shoot_down = true
	me._dribble(1.0 / 60.0)
	h.ok(me.state == Player.SHOOT and str(me.st["mods"].get("from_drib", "")) == "pullup",
		"crossover → tiro: en la ventana (%.2f s de %.2f) sale un tiro tras regate" % [t_chain, len])
	m.queue_free()
	# entre piernas → paso atrás con un defensor cerca y el joystick hacia atrás
	var m2 := _m1()
	var me2 = m2.controlled
	var d2 = m2.teams[1][0]
	_place(me2, Vector3(0, 0, 6.8))
	_place(d2, Vector3(0, 0, 5.4), me2.position)
	d2.frozen = true
	m2.ball.give(me2)
	me2.begin_dribble("legs")
	while me2.state == Player.DRIB and not me2.drib_can_chain():
		h._tick(m2)
	me2.intent.shoot_down = true
	me2.intent.move = Vector2(0, 1)
	me2._dribble(1.0 / 60.0)
	h.ok(me2.state == Player.SHOOT and str(me2.st["mods"].get("from_drib", "")) == "stepback" and (me2.st["back"] as Vector3).length() > 0.5,
		"entre piernas → paso atrás: retrocede %.2f m y la presión baja a ×%.2f" % [(me2.st["back"] as Vector3).length(), float(me2.st["mods"].get("contest_mult", 1.0))])
	m2.queue_free()
	# retroceso → pase en la ventana
	var m3 := _m1("kai", "nova", {"format": 2})
	var me3 = m3.controlled
	for d in m3.teams[1]:
		_place(d, Vector3(-7, 0, 11))
		d.frozen = true
	var mate = m3.teams[0][1]
	_place(mate, Vector3(4.5, 0, 5.0))
	_place(me3, Vector3(0, 0, 6.5))
	m3.ball.give(me3)
	me3.begin_dribble("retreat")
	while not me3.drib_can_chain():
		h._tick(m3)
	me3.intent.pass_down = true
	me3._dribble(1.0 / 60.0)
	h.ok(me3.state == Player.PASS, "retroceso → pase: sale el pase en la ventana de enlace")
	m3.queue_free()
	# cola de entrada real (toque en el táctil): REGATE pulsado ANTES de la ventana se guarda y sale en ella
	VInput.clear()
	var m4: Match = h._hm({"format": 1, "human": "kai", "seed": 3, "drive_input": true})
	m4.phase = "live"
	m4.rules.need_clear = false
	var me4 = m4.controlled
	_rival_away(m4)
	_place(me4, Vector3(0, 0, 6.5))
	m4.ball.give(me4)
	VInput.stick = Vector2(-1, 0)            # crossover hacia la mano libre
	VInput.press("action")
	h._tick(m4, 2)
	h._rel("action", 0.03)
	h._tick(m4, 1)
	var first: String = str(me4.st.get("move", ""))
	VInput.stick = Vector2(0, 1)             # ahora la mano del balón es la izquierda: atrás = retroceso
	h._tick(m4, 3)
	VInput.press("action")                   # pulsado a los ~0,08 s: antes de la ventana de enlace
	h._tick(m4, 2)
	h._rel("action", 0.03)
	var second := ""
	var t_second := -1.0
	for i in 60:
		h._tick(m4)
		if me4.state == Player.DRIB and str(me4.st.get("move", "")) != first and second == "":
			second = str(me4.st["move"])
			t_second = float(i) / 60.0
	VInput.stick = Vector2.ZERO
	var res: Dictionary = h._results(m4)
	h.ok(first == "cross" and second == "retreat" and res["lost"] == 0 and res["dup"] == 0,
		"cola: crossover y un REGATE pulsado antes de tiempo → retroceso en cuanto se puede (%.2f s después), 0 perdidas, 0 duplicadas (%s → %s)" % [t_second, first, second])
	# PEDIR no se convierte en TIRO al recibir (arreglo de v0.3 conservado)
	h.ok(HumanInput.semantic("shoot", "offense", false) == "call" and not HumanInput.valid_now("call", "ball"),
		"una pulsación PEDIR empezada sin balón nunca se convierte en TIRO")
	m4.queue_free()
	VInput.clear()

# ------------------------------------------------------------------ defensa

func test_defense() -> void:
	# desequilibrio: SOLO si el defensor va rápido hacia el lado equivocado y está cerca
	var m := _m1()
	var me = m.controlled
	var d = m.teams[1][0]
	_place(me, Vector3(0, 0, 6.5))
	m.ball.give(me)
	me.hand = "R"
	var exit_dir := Vector3(-1, 0, 0)             # crossover hacia la izquierda
	_place(d, Vector3(0, 0, 5.3), me.position)
	me.begin_dribble("cross")
	me.st["q"] = 0.6
	d.vel = Vector3(0, 0, 0)
	m.on_drib_cut(me, "cross", exit_dir)
	h.ok(d.state != Player.STUN, "defensor quieto delante: no pierde el equilibrio por pulsar un botón")
	d.vel = Vector3(1.0, 0, 0)                    # acompaña un poco el amago
	m.on_drib_cut(me, "cross", exit_dir)
	h.ok(d.state != Player.STUN, "defensor que se inclina poco (1 m/s): tampoco")
	d.vel = Vector3(2.8, 0, 0)                    # muerde el amago: va fuerte hacia el lado contrario
	m.on_drib_cut(me, "cross", exit_dir)
	h.ok(d.state == Player.STUN and d.st.get("stumble", false), "defensor que muerde el amago (2,8 m/s al lado contrario, 1,2 m): pierde el equilibrio")
	var dur: float = float(d.st.get("dur", 9.0))
	h.ok(dur <= 0.6, "y se recompone en %.2f s (recuperación razonable)" % dur)
	d.cancel_to_free()
	d.vel = Vector3(2.8, 0, 0)
	m.on_drib_cut(me, "cross", exit_dir)
	h.ok(d.state != Player.STUN, "no puede volver a desequilibrarse antes de 5 s (excepcional)")
	d.broke_t = -99.0
	_place(d, Vector3(0, 0, 4.4), me.position)    # mismo error, pero lejos (2,1 m)
	d.vel = Vector3(2.8, 0, 0)
	m.on_drib_cut(me, "cross", exit_dir)
	h.ok(d.state != Player.STUN, "a 2,1 m el mismo error no le desequilibra (contrajuego: dejar distancia)")
	# amago de crossover: castiga al que se tira a la mano libre (sale por el lado del balón, +X)
	d.broke_t = -99.0
	_place(d, Vector3(0, 0, 5.3), me.position)
	_place(me, Vector3(0, 0, 6.5))
	m.ball.give(me)
	me.hand = "R"
	me.begin_dribble("inout")
	me.st["q"] = 0.6
	d.vel = Vector3(1.0, 0, 0)                    # va hacia el lado del balón: lee bien
	m.on_drib_cut(me, "inout", Vector3(1, 0, 0))
	h.ok(d.state != Player.STUN, "amago de crossover: el defensor que no muerde (va al lado del balón) no cae en él")
	d.vel = Vector3(-2.8, 0, 0)                   # muerde el amago hacia la mano libre
	m.on_drib_cut(me, "inout", Vector3(1, 0, 0))
	h.ok(d.state == Player.STUN, "amago de crossover: el que se tira a la mano libre (2,8 m/s) pierde el equilibrio")
	m.queue_free()
	# robo según exposición: crossover pegado (balón por delante) frente a por detrás (cuerpo en medio)
	var rates := {}
	for mv in ["cross", "behind"]:
		var ms := _m1("kai", "nova", {"seed": 21})
		var hh = ms.controlled
		var dd = ms.teams[1][0]
		var got := 0
		var n := 160
		for i in n:
			_place(hh, Vector3(0, 0, 6.5))
			ms.ball.give(hh)
			hh.hand = "R"
			hh.drib_used.clear()      # (v0.12) cada intento es independiente: sin enfriamiento entre ellos
			hh.begin_dribble(mv)
			# instante de máxima exposición de cada regate
			hh.t = 0.2 if mv == "cross" else 0.25
			_place(dd, hh.position + Vector3(0.2, 0, -0.85), hh.position)
			if ms.try_steal(dd) == 1:
				got += 1
		rates[mv] = float(got) / float(n)
		ms.queue_free()
	h.ok(rates["cross"] > rates["behind"] + 0.1, "robo: crossover pegado al defensor %d %% frente a por detrás %d %% (exposición del balón)" % [int(rates["cross"] * 100), int(rates["behind"] * 100)])
	# no se atraviesa al defensor: hesitación y arrancada contra un defensor plantado delante
	var mb := _m1("kai", "rocco")
	var hb = mb.controlled
	var db = mb.teams[1][0]
	_place(hb, Vector3(0, 0, 6.5))
	_place(db, Vector3(0, 0, 5.75), hb.position)
	db.frozen = true
	mb.ball.give(hb)
	hb.hand = "R"
	hb.intent.drib_dir = Vector2(0, -1)
	hb.begin_dribble("hesi")
	var min_gap := 9.0
	var crossed := false
	for i in 50:
		h._tick(mb)
		min_gap = minf(min_gap, hb.dist_to(db))
		if hb.position.z < db.position.z - 0.05 and absf(hb.position.x - db.position.x) < 0.3:
			crossed = true
	h.ok(not crossed and min_gap > Player.RADIUS * 2.0 - 0.08, "arrancar contra un defensor plantado no lo atraviesa (distancia mínima %.2f m)" % min_gap)
	mb.queue_free()
	# la IA defensora no sabe el botón: con el amago del crossover va primero al lado equivocado
	var mr := _m1("kai", "nova", {"difficulty": "normal"})
	var hr = mr.controlled
	var dr = mr.teams[1][0]
	_place(hr, Vector3(0, 0, 6.6))
	_place(dr, Vector3(0, 0, 5.3), hr.position)
	mr.ball.give(hr)
	hr.hand = "R"
	h._tick(mr, 40)            # el defensor se asienta
	var x0: float = dr.position.x
	VInput.stick = _exit_stick(hr, "cross")
	hr.begin_dribble("cross")
	var min_x := 9.0
	var max_x := -9.0
	var gap_end := 0.0
	for i in 40:
		h._tick(mr)
		min_x = minf(min_x, dr.position.x - x0)
		max_x = maxf(max_x, dr.position.x - x0)
	gap_end = absf(hr.position.x - dr.position.x)
	VInput.stick = Vector2.ZERO
	h.ok(max_x > 0.03, "IA defensora: primero se va %.2f m hacia el amago (lado del balón), porque ve con %.2f s de retraso" % [max_x, mr.ai[1].read_delay])
	h.ok(gap_end > 0.5, "el crossover deja %.2f m de ventaja lateral al acabar" % gap_end)
	mr.queue_free()
	# repetir el mismo regate: la IA lo lee antes (patrón visible, no botón)
	var mt := _m1()
	var ht = mt.controlled
	_place(ht, Vector3(0, 0, 6.5))
	mt.ball.give(ht)
	var ai1 = mt.ai[1]
	ht.begin_dribble("cross")
	var d_first: float = ai1._read_delay_for(ht)
	ai1.on_rival_dribble(ht, "cross")
	ai1.on_rival_dribble(ht, "cross")
	var d_rep: float = ai1._read_delay_for(ht)
	h.ok(d_rep < d_first * 0.7, "abusar del mismo regate: la IA lo lee antes (%.2f s → %.2f s)" % [d_first, d_rep])
	mt.queue_free()

# ------------------------------------------------------------------ IA

func test_ai() -> void:
	# situaciones concretas: dónde va el defensor decide el regate
	var m := _m1("kai", "nova", {"seed": 4})
	var me = m.controlled
	var d = m.teams[1][0]
	var ai0 = m.ai[0]
	_place(me, Vector3(0, 0, 6.5))
	m.ball.give(me)
	me.hand = "R"
	_place(d, Vector3(0, 0, 5.2), me.position)
	d.vel = Vector3(1.5, 0, 0)                    # se va hacia mi mano del balón (+X)
	var a: Dictionary = ai0._pick_dribble(me, d)
	h.ok(a["move"] in ["cross", "behind"], "IA: defensor yéndose a la mano del balón → cambio de mano (%s)" % a["move"])
	d.vel = Vector3(-1.5, 0, 0)                   # se va a mi mano libre
	a = ai0._pick_dribble(me, d)
	h.ok(a["move"] in ["inout", "spin", "hesi"], "IA: defensor yéndose a la mano libre → amago de crossover, giro o hesitación hacia el otro lado (%s)" % a["move"])
	d.vel = Vector3.ZERO
	_place(d, Vector3(0, 0, 4.4), me.position)    # me deja 2,1 m
	a = ai0._pick_dribble(me, d)
	h.ok(a["move"] == "hesi", "IA: defensor lejos → cambio de ritmo (hesitación) para atacar")
	var retreats := 0
	_place(d, Vector3(0, 0, 5.65), me.position)   # pegado (0,85 m)
	for i in 40:
		if ai0._pick_dribble(me, d)["move"] == "retreat":
			retreats += 1
	h.ok(retreats >= 15, "IA: defensor pegado → suele retroceder para ganar espacio (%d de 40)" % retreats)
	# el joystick que elige la IA produce el regate que quería (usa las mismas reglas que el humano)
	var okdir := true
	for v in [Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3.ZERO]:
		_place(d, Vector3(0, 0, 5.2), me.position)
		d.vel = v
		var pick: Dictionary = ai0._pick_dribble(me, d)
		okdir = okdir and me.pick_dribble(pick["dir"]) == pick["move"]
	h.ok(okdir, "IA: la dirección que pulsa da exactamente el regate elegido")
	m.queue_free()
	# partidos IA contra IA: cada posición regatea distinto (base mucho más que pívot) y se usan los seis
	var by_pos := {}
	var by_move := {}
	var n_pos := {}
	var breaks := 0
	for sd in 4:
		var ms: Match = h._hm({"mode": "match", "ai_only": true, "format": 3, "seed": 100 + sd, "minutes": 2.0,
			"difficulty": ["easy", "normal", "hard", "normal"][sd]})
		for p in ms.players:
			n_pos[p.position_id] = n_pos.get(p.position_id, 0) + 1
		ms.log_listener = func(k: String, info: Dictionary):
			if k == "drib":
				var pl = ms.get_node_or_null(NodePath(str(info["p"])))
				if pl != null:
					by_pos[pl.position_id] = by_pos.get(pl.position_id, 0) + 1
				by_move[info["move"]] = by_move.get(info["move"], 0) + 1
			elif k == "ankle":
				breaks += 1
		var t := 0.0
		while ms.phase != "over" and t < 150.0:
			ms.step(1.0 / 60.0)
			t += 1.0 / 60.0
		ms.queue_free()
	print("    regates por posición: ", by_pos, " · por tipo: ", by_move, " · desequilibrios: ", breaks)
	var pg_rate: float = float(by_pos.get("PG", 0)) / maxf(n_pos.get("PG", 1), 1)
	var c_rate: float = float(by_pos.get("C", 0)) / maxf(n_pos.get("C", 1), 1)
	h.ok(pg_rate > c_rate * 1.5, "el base regatea más que el pívot (%.1f frente a %.1f por jugador y partido)" % [pg_rate, c_rate])
	h.ok(by_move.size() >= 5, "la IA usa al menos 5 de los 6 regates en partido (%d)" % by_move.size())
	var total := 0
	for k in by_move:
		total += by_move[k]
	h.ok(breaks <= maxi(2, total / 6), "los desequilibrios son excepcionales (%d en %d regates)" % [breaks, total])

# ------------------------------------------------------------------ ejercicios de regate

## Joystick en el centro del sector del regate (como lo pondría alguien que sigue la explicación).
func _sector_stick(me, mv: String) -> Vector2:
	for sc in Db.dribbles_doc["sectors"]:
		if sc["move"] == mv:
			var a := deg_to_rad((float(sc["from"]) + float(sc["to"])) * 0.5)
			var f: Vector3 = me.drib_basis()[0]
			var fs: Vector3 = -me.ball_side()
			var v: Vector3 = f * cos(a) + fs * sin(a)
			return Vector2(v.x, v.z).normalized()
	return Vector2.ZERO

func test_drills() -> void:
	var t4 = load("res://tests/tests_v04.gd").new()
	t4.h = h
	# REGATES (base: los seis) ----------------------------------------
	var m: Match = t4._drill("regates", "kai")
	var sc = m.scenario
	var me = m.controlled
	h.ok(sc.goal == 7 and sc.steps.size() == 7, "regates (base): 7 pasos, uno por regate (%d)" % sc.goal)
	# un fallo de dirección: pide el primero y empujo hacia el aro
	h._tick(m, 10)
	var first: String = sc.steps[0]
	var wrong := "hesi" if first != "hesi" else "cross"
	VInput.stick = _sector_stick(me, wrong)
	t4._tap(m, "action")
	t4._wait(m, func(): return sc.tries > 0, 1.5)
	VInput.stick = Vector2.ZERO
	t4._result(m, "regates: dirección equivocada", false)
	h.ok(sc.feedback.contains("°") and sc.feedback.contains(str(Db.drib(first)["name"])), "el fallo explica ángulo y regate pedido")
	t4._next_rep(m)
	# sin energía
	h._tick(m, 10)
	me.energy = 0.02
	VInput.stick = _sector_stick(me, first)
	t4._tap(m, "action")
	t4._wait(m, func(): return sc.tries > 1, 1.0)
	VInput.stick = Vector2.ZERO
	t4._result(m, "regates: sin energía", false)
	h.ok(sc.feedback.contains("Sin energía"), "el fallo dice que falta energía y cuánto")
	t4._next_rep(m)
	var names := []
	for i in 7:
		h._tick(m, 10)
		var want: String = sc.steps[sc.ok_count]
		VInput.stick = _sector_stick(me, want)
		var n0: int = sc.tries
		t4._tap(m, "action")
		t4._wait(m, func(): return sc.tries > n0, 1.5)
		VInput.stick = Vector2.ZERO
		if not sc.feedback_ok:
			print("      fallo en %s: %s" % [want, sc.feedback])
		names.append(want + ("✓" if sc.feedback_ok else "✗"))
		if sc.done:
			break
		t4._next_rep(m)
	h.ok(sc.done and sc.won and sc.ok_count == 7, "regates: los siete con la dirección explicada (%s)" % ", ".join(names))
	m.queue_free()
	# habilidad «Manos rápidas»: el pívot gana entre piernas y por detrás, y el regate cuesta menos
	var mb: Match = _m1("brick", "nova")
	var pb = mb.controlled
	var c0: float = pb.drib_cost("cross")
	var no_legs: bool = not "legs" in pb.drib_allowed()
	pb.skills["x_manos"] = 1
	h.ok(no_legs and "legs" in pb.drib_allowed() and "behind" in pb.drib_allowed() and pb.drib_cost("cross") < c0,
		"Manos rápidas: desbloquea entre piernas y por detrás y abarata (%.3f → %.3f)" % [c0, pb.drib_cost("cross")])
	mb.queue_free()
	# el pívot solo tiene 4 regates en el ejercicio
	m = t4._drill("regates", "brick")
	h.ok(m.scenario.goal == m.controlled.drib_allowed().size() and not "legs" in m.scenario.steps, "regates (pívot): solo los de su posición (%s)" % str(m.scenario.steps))
	m.queue_free()
	# ENLACES (base: siete enlaces) -------------------------------------
	m = t4._drill("enlaces", "kai")
	sc = m.scenario
	me = m.controlled
	h.ok(sc.goal == 7, "enlaces (base): 7 enlaces")
	var got := []
	var guard := 0
	while not sc.done and guard < 11:
		guard += 1
		h._tick(m, 10)
		var c: Array = sc.steps[sc.ok_count % sc.steps.size()]
		var mv: String = c[0] if c[0] != "" else "cross"
		var nxt: String = c[1]
		VInput.stick = _sector_stick(me, mv)
		var n0: int = sc.tries
		t4._tap(m, "action")
		var rim := Vector3(0, 0, 0)
		match nxt:
			"drive":
				VInput.press("sprint")
				t4._wait(m, func():
					if me.state != Player.DRIB or me.drib_can_chain():
						t4._stick_to(m, me, rim)
					return sc.tries > n0, 2.5)
				VInput.release("sprint")
			"stepback", "pullup", "layup":
				t4._wait(m, func(): return me.drib_can_chain() or me.state == Player.FREE, 1.0)
				if nxt == "stepback":
					var aw: Vector3 = -me.drib_basis()[0]
					VInput.stick = Vector2(aw.x, aw.z)
				elif nxt == "layup":
					t4._stick_to(m, me, rim)
				else:
					VInput.stick = Vector2.ZERO
				t4._tap(m, "shoot", 0.4)
				t4._wait(m, func(): return sc.tries > n0, 2.0)
			"pass":
				t4._wait(m, func(): return me.drib_can_chain() or me.state == Player.FREE, 1.0)
				var tm: Vector3 = sc.mate.position - me.position
				VInput.stick = Vector2(tm.x, tm.z).normalized()
				t4._tap(m, "pass")
				t4._wait(m, func(): return sc.tries > n0, 1.5)
		VInput.stick = Vector2.ZERO
		got.append("%s→%s %s" % [c[0], nxt, "✓" if sc.feedback_ok else "✗"])
		if not sc.feedback_ok:
			print("      fallo en %s→%s: %s" % [c[0], nxt, sc.feedback])
		if sc.done:
			break
		t4._next_rep(m)
	h.ok(sc.done and sc.won, "enlaces: los seis enlaces detectados (%s)" % ", ".join(got))
	m.queue_free()
	VInput.clear()
	t4.free()
