## Pruebas de la v0.7: arco de defensa (y alley-oop cuando exista).
## Cada prueba mide un efecto (calidad, probabilidades, velocidades), no solo que algo exista.
extends Node

var h

func run(host) -> void:
	h = host
	print("== arco de defensa: calidad según distancia y línea, verde / rojo")
	test_arc_quality()
	print("== arco de defensa: efectos (tiro, robo, desequilibrio, penetración) y dibujo")
	test_arc_effects()
	print("== alley-oop: cuándo sale, recepción en el aire sincronizada, mate, fallo con defensor y con quién no")
	test_alley()
	print("== entrenamiento: ALLEY-OOP (pasar con el aro blanco = mate; pasar antes = fallo explicado)")
	await test_alley_drill()
	print("== entrenamiento: DEFENSA: ARCO (acierto colocándose bien, fallo explicado quedándose quieto)")
	test_def_drill()

func _m1(hcid := "kai", dcid := "nova", cfg := {}) -> Match:
	VInput.clear()
	var c := {"format": 1, "human": hcid, "seed": 11, "drive_input": true}
	c.merge(cfg, true)
	var m: Match = h._hm(c)
	m.phase = "live"
	m.rules.need_clear = false
	return m

func _place(p, pos: Vector3, look := Court.rim()) -> void:
	p.position = pos
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	p.energy = 1.0
	var d := look - pos
	p.yaw = atan2(d.x, d.z)
	p.hist.clear()

## Atacante en (0, 6.5) mirando al aro; el aro queda hacia −z.
func test_arc_quality() -> void:
	var m := _m1()
	var att = m.teams[1][0]
	var d = m.controlled
	_place(att, Vector3(0, 0, 6.5))
	var cases := [
		[Vector3(0, 0, 5.3), true, "entre él y el aro a 1,2 m"],
		[Vector3(0.5, 0, 5.4), true, "algo ladeado (25°) a 1,2 m"],
		[Vector3(0, 0, 4.9), true, "a 1,6 m, aún en el arco"],
		[Vector3(0, 0, 7.7), false, "detrás de él (no tapas el camino al aro)"],
		[Vector3(1.2, 0, 6.5), false, "a su lado (90°)"],
		[Vector3(0, 0, 3.6), false, "a 2,9 m (demasiado lejos)"],
		[Vector3(0, 0, 6.2), false, "pegado, a 0,3 m (te supera con un paso)"],
	]
	for c in cases:
		_place(d, c[0], att.position)
		var q: float = m.guard_q(d, att)
		h.ok(m.guard_green(q) == c[1], "arco %s: calidad %.2f → %s" % [c[2], q, "verde" if c[1] else "rojo"])
	_place(d, Vector3(0, 0, 5.3), att.position)
	d.lose_balance(0.55, Vector3(1, 0, 0))
	h.ok(m.guard_q(d, att) == 0.0, "desequilibrado: el arco cuenta 0 aunque esté bien situado")
	# cerca del aro cuenta solo la distancia (la línea al aro no se puede tapar)
	_place(att, Court.rim() + Vector3(0.4, -Court.rim().y, 0.3))
	_place(d, att.position + Vector3(1.0, 0, 0), att.position)
	h.ok(m.guard_green(m.guard_q(d, att)), "debajo del aro: a 1 m de lado ya es verde")
	m.queue_free()

func test_arc_effects() -> void:
	# --- tiro: misma distancia (1,3 m), delante o detrás-de-lado → la presión baja si estás mal colocado
	var m := _m1()
	var sh = m.teams[1][0]
	var d = m.controlled
	_place(sh, Vector3(0, 0, 6.5))
	_place(d, Vector3(0, 0, 5.2), sh.position)
	var c_good: float = m._raw_contest(sh)
	var ck: float = float(Db.rules["guard_arc"]["contest_k"])
	Db.rules["guard_arc"]["contest_k"] = 0.0
	var c_plain: float = m._raw_contest(sh)
	Db.rules["guard_arc"]["contest_k"] = ck
	h.ok(c_good > c_plain, "tiro: con el arco verde la presión sube (%.2f frente a %.2f sin arco)" % [c_good, c_plain])
	_place(d, Vector3(1.15, 0, 5.96), sh.position)   # 1,27 m, a 65°: fuera del arco
	var q_mid: float = m.guard_q(d, sh)
	var c_mid: float = m._raw_contest(sh)
	Db.rules["guard_arc"]["contest_k"] = 0.0
	var c_mid_plain: float = m._raw_contest(sh)
	Db.rules["guard_arc"]["contest_k"] = ck
	h.ok(q_mid < 0.55 and c_mid < c_mid_plain, "tiro: a 65° (arco rojo, %.2f) la mano llega tarde: %.2f frente a %.2f" % [q_mid, c_mid, c_mid_plain])
	m.queue_free()
	# --- robo: delante a 1,2 m (verde) frente a pegado a 0,5 m (rojo), mismo encare
	var rates := {}
	for dist in [1.2, 0.5]:
		var ms := _m1("kai", "nova", {"seed": 31})
		var me = ms.controlled
		var hh = ms.teams[1][0]
		var got := 0
		var n := 240
		for i in n:
			_place(hh, Vector3(0, 0, 6.5))
			ms.ball.give(hh)
			hh.hand = "R"
			_place(me, Vector3(0, 0, 6.5 - dist), hh.position)
			if ms.try_steal(me) == 1:
				got += 1
		rates[dist] = float(got) / n
		ms.queue_free()
	h.ok(rates[1.2] > rates[0.5], "robo: bien colocado (1,2 m) %.0f %% frente a pegado (0,5 m) %.0f %%" % [rates[1.2] * 100.0, rates[0.5] * 100.0])
	# --- desequilibrio: el mismo error (1,9 m/s al lado contrario) tumba al mal colocado y no al bien colocado
	m = _m1()
	var me2 = m.controlled
	var dd = m.teams[1][0]
	_place(me2, Vector3(0, 0, 6.5))
	m.ball.give(me2)
	me2.hand = "R"
	me2.begin_dribble("cross")
	me2.st["q"] = 0.6
	_place(dd, Vector3(0, 0, 5.3), me2.position)
	dd.vel = Vector3(1.9, 0, 0)
	m.on_drib_cut(me2, "cross", Vector3(-1, 0, 0))
	h.ok(dd.state != Player.STUN, "regate: con el arco verde, un error de 1,9 m/s no te desequilibra")
	_place(dd, Vector3(1.0, 0, 6.0), me2.position)  # a 1,1 m pero de lado (línea mala)
	dd.vel = Vector3(1.9, 0, 0)
	dd.broke_t = -99.0
	m.on_drib_cut(me2, "cross", Vector3(-1, 0, 0))
	h.ok(dd.state == Player.STUN, "regate: con el arco rojo, el mismo error sí (estabas mal colocado)")
	m.queue_free()
	# --- penetración: corriendo al aro con un defensor de arco verde delante → más despacio
	m = _m1()
	var at = m.controlled
	var df = m.teams[1][0]
	_place(at, Vector3(0, 0, 6.5))
	m.ball.give(at)
	at.vel = Vector3(0, 0, -4.0)
	_place(df, Vector3(0, 0, 5.5), at.position)
	var v_wall: float = at._max_speed()
	_place(df, Vector3(1.0, 0, 6.5), at.position)
	var v_free: float = at._max_speed()
	h.ok(m.drive_wall(at) == false and v_wall < v_free * 0.85, "penetración: defensor bien colocado en el camino frena (%.1f frente a %.1f m/s)" % [v_wall, v_free])
	m.queue_free()
	# --- dibujo: arco delante del rival que marcas, verde / rojo, se puede ocultar
	m = _m1()
	var mine = m.controlled
	var riv = m.teams[1][0]
	mine.defending = true
	mine.mark = riv
	_place(riv, Vector3(0, 0, 6.5))
	m.ball.give(riv)
	_place(mine, Vector3(0, 0, 5.3), riv.position)
	m._update_arc()
	var green_ok: bool = m.arc_node.visible and m.arc_green and m.arc_target == riv
	var pos_ok: bool = absf(m.arc_node.position.x - riv.position.x) < 0.01 and absf(m.arc_node.position.z - riv.position.z) < 0.01
	_place(mine, Vector3(0, 0, 7.7), riv.position)
	m._update_arc()
	h.ok(green_ok and pos_ok and m.arc_node.visible and not m.arc_green, "dibujo: arco en el rival con balón, verde delante y rojo detrás")
	var prev = Save.setting("guard_arc")
	Save.data["settings"]["guard_arc"] = false
	m._update_arc()
	h.ok(not m.arc_node.visible, "dibujo: el ajuste ARCO DE DEFENSA = NO lo oculta")
	Save.data["settings"]["guard_arc"] = prev
	m.ball.give(mine)
	mine.defending = false
	m._update_arc()
	h.ok(not m.arc_node.visible, "dibujo: en ataque no hay arco")
	m.queue_free()

func _def_drill() -> Match:
	VInput.clear()
	return h._hm({"mode": "drill", "drill": "defensa", "human": "kai", "drive_input": true, "no_skills": true, "seed": 7})

## Mueve el joystick hacia el punto bueno: entre el rival y el aro, a 1,15 m de él.
func _good_def(m: Match) -> void:
	var me = m.controlled
	var riv = m.scenario.rival
	var r: Vector3 = Court.rim() - riv.position
	r.y = 0
	var target: Vector3 = riv.position + r.normalized() * 1.15
	var d: Vector3 = target - me.position
	d.y = 0
	VInput.stick = Vector2(d.x, d.z).normalized() * clampf(d.length() / 0.5, 0.0, 1.0) if d.length() > 0.08 else Vector2.ZERO

func test_def_drill() -> void:
	var m := _def_drill()
	var sc = m.scenario
	h.ok(sc is Drill and sc.rival.has_ball and m.controlled.defending, "defensa: el rival tiene el balón y tú defiendes")
	var n0: int = sc.tries
	for i in 60 * 9:
		if sc.tries > n0:
			break
		_good_def(m)
		h._tick(m)
	h.ok(sc.tries > n0 and sc.feedback_ok, "defensa colocándose entre el rival y el aro: %s" % sc.feedback)
	print("    · bien colocado → %s" % sc.feedback)
	VInput.stick = Vector2.ZERO
	VInput.clear()
	h._tick(m, int((Drill.PAUSE + 0.1) * 60.0))
	n0 = sc.tries
	for i in 60 * 9:
		if sc.tries > n0:
			break
		h._tick(m)
	var why_ok: bool = sc.feedback.find("lejos") >= 0 or sc.feedback.find("pegado") >= 0 or sc.feedback.find("de lado") >= 0
	h.ok(sc.tries > n0 and not sc.feedback_ok and why_ok, "defensa quieto: falla y explica por qué: %s" % sc.feedback)
	print("    · quieto → %s" % sc.feedback)
	m.queue_free()

## Partido 2 contra 2 con KAI (pasa) y un compañero que machaca; los rivales lejos y quietos.
func _m2(seed := 11) -> Match:
	VInput.clear()
	var m: Match = h._hm({"format": 2, "human": "kai", "seed": seed, "drive_input": true, "no_skills": true})
	m.phase = "live"
	m.rules.need_clear = false
	for d in m.teams[1]:
		_place(d, Vector3(-7.0, 0, 11.0))
		d.frozen = true
	return m

func _mate(m: Match):
	for q in m.teams[0]:
		if q != m.controlled:
			return q
	return null

## Prepara el alley-oop: pasador en lo alto, receptor corriendo hacia el aro desde el ala.
func _setup_alley(m: Match, recv) -> void:
	var me = m.controlled
	_place(me, Vector3(0, 0, 8.2))
	m.ball.give(me)
	_place(recv, Vector3(3.4, 0, 3.2))
	var r: Vector3 = Court.rim() - recv.position
	r.y = 0
	recv.vel = r.normalized() * 4.5
	recv.frozen = false
	recv.cut_t = 1.0         # acaba de pulsar CORTE: la IA no lo frena antes del pase
	recv.cutting_t = 1.8

## Pasa (como el juego: begin_pass → release_pass) y espera a que termine la jugada.
func _do_alley(m: Match, recv) -> Dictionary:
	var me = m.controlled
	var n0: int = m.log_events.size()
	me.begin_pass(recv)
	var out := {"alley": false, "catch": false, "dunk": false, "score": false, "fail": false, "sync": 9.0}
	var had := false
	for i in 60 * 3:
		h._tick(m)
		if m.ball.holder == recv and not had and recv.state == Player.DUNK:
			out["sync"] = absf(recv.t - Db.ev("alley", "catch"))   # desfase entre llegada del balón y el fotograma «catch»
		had = m.ball.holder == recv
	for e in m.log_events.slice(n0):
		match e[1]:
			"alley_pass": out["alley"] = true
			"alley_catch": out["catch"] = true
			"alley_fail": out["fail"] = true
			"dunk": out["dunk"] = bool(e[2].get("alley", false))
			"score": out["score"] = true
	return out

func test_alley() -> void:
	var m := _m2()
	var me = m.controlled
	var recv = _mate(m)
	h.ok(recv != null and recv.a("dunk") >= 0.6, "alley-oop: el compañero (%s) machaca bien" % (recv.cid if recv != null else "-"))
	_setup_alley(m, recv)
	h.ok(m.alley_ok(me, recv), "alley-oop: corriendo al aro a 4,4 m, con el pasador a 5,6 m → sale alley-oop")
	recv.vel = Vector3.ZERO
	recv.cut_t = 0.0
	recv.cutting_t = 1.8
	h.ok(not m.alley_ok(me, recv), "parado (cortó antes pero se ha parado) → pase normal")
	recv.vel = (Court.rim() - recv.position).normalized() * 4.5
	recv.vel.y = 0
	recv.cutting_t = 0.0
	h.ok(not m.alley_ok(me, recv), "corriendo al aro pero sin cortar → pase normal (no se convierte por sorpresa)")
	_setup_alley(m, recv)
	_place(recv, Vector3(1.0, 0, 7.6))
	recv.vel = Vector3(0, 0, -4.5)
	recv.cut_t = 1.0
	recv.cutting_t = 1.8
	h.ok(not m.alley_ok(me, recv), "demasiado lejos del aro (7,7 m) → pase normal")
	m.queue_free()
	# con quién NO: KAI (mate 52) recibiendo
	m = _m2()
	var kai = m.controlled
	var other = _mate(m)
	other.cancel_to_free()
	m.ball.give(other)
	_place(other, Vector3(0, 0, 8.2))
	m.ball.give(other)
	_place(kai, Vector3(3.4, 0, 3.2))
	kai.vel = (Court.rim() - kai.position).normalized() * 4.5
	kai.vel.y = 0
	kai.cutting_t = 1.8
	h.ok(not m.alley_ok(other, kai), "KAI (mate 52) no remata alley-oops: pase normal")
	m.queue_free()
	# jugada completa sin defensa: pase alto, salta a tiempo, lo coge arriba y machaca
	var ok_n := 0
	var sync_max := 0.0
	var n := 12
	for k in n:
		var mm := _m2(40 + k)
		var rr = _mate(mm)
		_setup_alley(mm, rr)
		var res := _do_alley(mm, rr)
		if res["alley"] and res["catch"] and res["dunk"] and res["score"]:
			ok_n += 1

			sync_max = maxf(sync_max, float(res["sync"]))
		mm.queue_free()
	h.ok(ok_n >= n - 2, "sin defensa: %d de %d alley-oops terminan en mate y canasta" % [ok_n, n])
	h.ok(sync_max <= 0.05, "el balón llega a las manos en el fotograma de recepción (desfase máx. %.3f s)" % sync_max)
	print("    · sin defensa: %d/%d, desfase máx. %.3f s" % [ok_n, n, sync_max])
	# con un defensor saltando junto al punto de recepción se escapa mucho más
	var fails := 0
	var nd := 24
	for k in nd:
		var mm := _m2(70 + k)
		var rr = _mate(mm)
		_setup_alley(mm, rr)
		var dd = mm.teams[1][0]
		var at: Vector3 = mm.alley_catch_point(rr)
		_place(dd, Vector3(at.x + 0.3, 0, at.z - 0.2))
		dd.frozen = false
		dd.begin_jump("block")
		var res := _do_alley(mm, rr)
		if not res["score"]:
			fails += 1
		mm.queue_free()
	h.ok(fails >= 7, "con un defensor saltando junto a la recepción: %d de %d no acaban en canasta (sin defensa: %d de %d)" % [fails, nd, n - ok_n, n])
	print("    · con defensor: %d/%d fallan" % [fails, nd])

func _tap_pass(m: Match, toward) -> void:
	var me = m.controlled
	var d: Vector3 = toward.position - me.position
	VInput.stick = Vector2(d.x, d.z).normalized()
	VInput.press("pass")
	h._tick(m, 3)
	h._rel("pass", 0.05)
	h._tick(m, 1)
	VInput.stick = Vector2.ZERO

func test_alley_drill() -> void:
	VInput.clear()
	var m: Match = h._hm({"mode": "drill", "drill": "alley", "human": "kai", "drive_input": true, "no_skills": true, "seed": 7})
	var sc = m.scenario
	var mate = sc.mate
	h.ok(sc is Drill and m.controlled.has_ball and mate != null and mate.a("dunk") >= 0.6, "alley-oop: tú con balón y un compañero que machaca (%s)" % (mate.cid if mate != null else "-"))
	var n0: int = sc.tries
	var waited := 0
	while waited < 60 * 4 and not m.alley_ok(m.controlled, mate):
		h._tick(m)
		waited += 1
	h.ok(m.alley_ok(m.controlled, mate), "el compañero corta y entra en la ventana del alley-oop a los %.1f s (aro blanco)" % (waited / 60.0))
	_tap_pass(m, mate)
	for i in 60 * 4:
		if sc.tries > n0:
			break
		h._tick(m)
	h.ok(sc.tries > n0 and sc.feedback_ok, "pasar con el aro blanco: %s" % sc.feedback)
	print("    · a tiempo → %s" % sc.feedback)
	VInput.clear()
	h._tick(m, int((Drill.PAUSE + 0.1) * 60.0))
	n0 = sc.tries
	h._tick(m, 20)
	_tap_pass(m, mate)
	for i in 60 * 4:
		if sc.tries > n0:
			break
		h._tick(m)
	h.ok(sc.tries > n0 and not sc.feedback_ok and sc.feedback.find("antes de que cortara") >= 0, "pasar antes del corte: %s" % sc.feedback)
	print("    · pronto → %s" % sc.feedback)
	m.queue_free()
