## Pruebas de la v0.10: alley-oop por tipo (dos manos, una mano, molino, hachazo), pase por la espalda,
## gancho en carrera y ejercicios de entrenamiento de los movimientos nuevos. Cada prueba mide el efecto.
extends Node

var h

const NEW_ANIMS := ["alley_one", "alley_windmill", "alley_tomahawk", "pass_behind"]

func run(host) -> void:
	h = host
	print("== v0.10: animaciones y catálogo")
	test_catalog()
	print("== v0.10: alley-oop por tipo")
	test_alley_types()
	print("== v0.10: pase por la espalda")
	test_behind_pass()
	print("== v0.10: gancho en carrera")
	test_run_hook()
	print("== v0.10: ejercicio MOVIMIENTOS (jugado con el mando virtual)")
	test_moves_drill("kai")
	test_moves_drill("ghost")

# ------------------------------------------------------------------ ayudas

func _place(p, pos: Vector3, look := Court.rim()) -> void:
	p.position = pos
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	p.energy = 1.0
	var d := look - pos
	p.yaw = atan2(d.x, d.z)
	p.hist.clear()

func _m(hcid := "kai", skills := {}, fmt := 1, seed := 11) -> Match:
	VInput.clear()
	var m: Match = h._hm({"format": fmt, "human": hcid, "seed": seed, "drive_input": true, "force_skills": skills, "no_ai_skills": true})
	m.phase = "live"
	m.rules.need_clear = false
	for d in m.teams[1]:
		d.frozen = true
		_place(d, Vector3(-7.0, 0, 11.0))
	for q in m.teams[0]:
		if q != m.controlled:
			q.frozen = true
	return m

func _mate(m: Match):
	for q in m.teams[0]:
		if q != m.controlled:
			return q
	return null

func _events(m: Match, n0: int, kind: String) -> Array:
	var out := []
	for e in m.log_events.slice(n0):
		if e[1] == kind:
			out.append(e[2])
	return out

# ------------------------------------------------------------------ catálogo

func test_catalog() -> void:
	var bad := []
	for cid in Db.char_ids(true):
		var an: Dictionary = Db.anims.get(cid, {}).get("anims", {})
		for n in NEW_ANIMS:
			if not an.has(n):
				bad.append("%s:%s" % [cid, n])
	h.ok(bad.is_empty(), "las 4 animaciones nuevas existen en los 5 personajes %s" % str(bad.slice(0, 4)))
	var miss := []
	for n in ["alley_one", "alley_windmill", "alley_tomahawk"]:
		for e in ["takeoff", "catch", "slam", "release_rim", "land"]:
			if Db.ev(n, e) <= 0.0:
				miss.append(n + "." + e)
		# misma recepción que el alley de la v0.7: el pase llega a las manos en el mismo momento
		if not is_equal_approx(Db.ev(n, "catch"), Db.ev("alley", "catch")):
			miss.append(n + ".catch≠alley")
	if Db.ev("pass_behind", "release") <= 0.0:
		miss.append("pass_behind.release")
	h.ok(miss.is_empty(), "eventos de los alley-oop nuevos y del pase por la espalda %s" % str(miss))
	var nos := []
	for n in ["slam_big", "crowd_ooh", "skill_on", "pass_snap", "spin_whoosh"]:
		var st = load("res://assets/sfx/%s.wav" % n)
		if not (n in Sfx.NAMES) or st == null or st.get_length() < 0.05:
			nos.append(n)
	h.ok(nos.is_empty(), "sonidos nuevos generados, importados y registrados %s" % str(nos))
	h.ok(Db.skills.has("pa_espalda") and Db.skills.has("lay_gancho") and Db.skills.size() >= 33,
		"catálogo: %d habilidades con PASE POR LA ESPALDA y GANCHO EN CARRERA" % Db.skills.size())

# ------------------------------------------------------------------ alley-oop por tipo

func _alley_case(seed: int, recv_skills: Dictionary, run_v: float, front := false) -> Dictionary:
	var m := _m("kai", {}, 2, seed)
	var me = m.controlled
	var recv = _mate(m)
	_place(me, Vector3(0, 0, 8.2))
	m.ball.give(me)
	_place(recv, Vector3(0.4, 0, 4.4) if front else Vector3(3.4, 0, 3.2))
	var r: Vector3 = Court.rim() - recv.position
	r.y = 0
	recv.vel = r.normalized() * run_v
	recv.frozen = false
	recv.cut_t = 1.0
	recv.cutting_t = 1.8
	recv.skills = recv_skills.duplicate()
	var n0: int = m.log_events.size()
	me.begin_pass(recv)
	var out := {"move": "", "catch": false, "dunk": "", "score": false, "sync": 9.0}
	var had := false
	for i in 60 * 3:
		h._tick(m)
		if m.ball.holder == recv and not had and recv.state == Player.DUNK:
			out["sync"] = absf(recv.t - Db.ev(str(recv.st.get("an", "alley")), "catch"))
		had = m.ball.holder == recv
	for e in m.log_events.slice(n0):
		match e[1]:
			"alley_pass": out["move"] = str(e[2].get("move", ""))
			"alley_catch": out["catch"] = true
			"dunk": out["dunk"] = str(e[2].get("move", "")) if e[2].get("alley", false) else ""
			"score": out["score"] = true
	out["energy"] = 0.0
	m.queue_free()
	return out

func test_alley_types() -> void:
	var cases := [
		[{}, 4.5, "alley", "entrando de frente → alley a dos manos", true],
		[{}, 4.5, "alley_one", "entrando desde el ala y sin nadie → alley a una mano", false],
		[{"dk_molino": 1}, 4.5, "alley_windmill", "con MOLINO y sin nadie → alley con molino", false],
		[{"dk_tomahawk": 1}, 4.5, "alley_tomahawk", "con HACHAZO → alley con hachazo", false],
	]
	for c in cases:
		var n := 8
		var right := 0
		var full := 0
		var sync_max := 0.0
		for k in n:
			var res := _alley_case(60 + k, c[0], c[1], c[4])
			if res["move"] == c[2]:
				right += 1
			if res["catch"] and res["dunk"] == c[2] and res["score"]:
				full += 1
				sync_max = maxf(sync_max, float(res["sync"]))
		h.ok(right == n, "%s: sale «%s» en %d de %d" % [c[3], c[2], right, n])
		h.ok(full >= n - 2, "%s: lo coge arriba, machaca y anota en %d de %d (fallos por pérdida del pase: los de la v0.7)" % [c[2], full, n])
		h.ok(sync_max < 0.07, "%s: el balón llega a las manos en el fotograma de recepción (desfase máx. %.3f s)" % [c[2], sync_max])
	# molino en el alley: también da energía al equipo
	var m := _m("kai", {}, 2, 77)
	var me = m.controlled
	var recv = _mate(m)
	_place(me, Vector3(0, 0, 8.2))
	m.ball.give(me)
	_place(recv, Vector3(3.4, 0, 3.2))
	recv.vel = (Court.rim() * Vector3(1, 0, 1) - recv.position).normalized() * 3.0
	recv.frozen = false
	recv.cut_t = 1.0
	recv.cutting_t = 1.8
	recv.skills = {"dk_molino": 1}
	me.energy = 0.5
	me.begin_pass(recv)
	for i in 60 * 3:
		h._tick(m)
	h.ok(me.energy > 0.6, "alley con molino: el pasador recupera energía (%.2f)" % me.energy)
	m.queue_free()
	# con un defensor junto al punto de recepción no sale el molino
	m = _m("kai", {}, 2, 78)
	me = m.controlled
	recv = _mate(m)
	_place(me, Vector3(0, 0, 8.2))
	m.ball.give(me)
	_place(recv, Vector3(3.4, 0, 3.2))
	recv.vel = (Court.rim() * Vector3(1, 0, 1) - recv.position).normalized() * 3.0
	recv.frozen = false
	recv.cut_t = 1.0
	recv.cutting_t = 1.8
	recv.skills = {"dk_molino": 1}
	var at: Vector3 = m.alley_catch_point(recv)
	_place(m.teams[1][0], Vector3(at.x, 0, at.z) + Vector3(0.3, 0, 0.3))
	var n0 := m.log_events.size()
	me.begin_pass(recv)
	h._tick(m)
	for i in 20:
		h._tick(m)
	var ap := _events(m, n0, "alley_pass")
	h.ok(not ap.is_empty() and str(ap[0].get("move", "")) != "alley_windmill",
		"alley con un defensor en el punto de recepción: no hay molino (sale «%s»)" % (str(ap[0].get("move", "")) if not ap.is_empty() else "-"))
	m.queue_free()

# ------------------------------------------------------------------ pase por la espalda

## Pasador corriendo hacia +x a 4 m/s; compañero detrás y a un lado; un rival cerca de la línea.
func _behind_trial(skills: Dictionary, seed: int, rival := true, mate_front := false) -> Dictionary:
	var m := _m("kai", skills, 2, seed)
	var me = m.controlled
	var mate = _mate(m)
	_place(me, Vector3(-2.0, 0, 6.5), Vector3(5, 0, 6.5))
	me.yaw = atan2(1.0, 0.0)
	m.ball.give(me)
	_place(mate, Vector3(4.5, 0, 7.0) if mate_front else Vector3(-3.6, 0, 3.2))
	if rival:
		var mid: Vector3 = (me.position + mate.position) * 0.5
		_place(m.teams[1][0], mid + Vector3(0.55, 0, 0.0), me.position)
	me.vel = Vector3(4.0, 0, 0)
	var n0 := m.log_events.size()
	me.begin_pass(mate)
	var an := str(me.st.get("an", ""))
	var v_after: float = Vector2(me.vel.x, me.vel.z).length()
	for i in 60:
		h._tick(m)
	var ps := _events(m, n0, "pass")
	var res := {"an": an, "v": v_after, "inter": (not ps.is_empty()) and bool(ps[0].get("intercept", false)),
		"caught": m.ball.holder == mate, "move": str(ps[0].get("move", "")) if not ps.is_empty() else ""}
	m.queue_free()
	return res

func test_behind_pass() -> void:
	var a := _behind_trial({"pa_espalda": 1}, 5, false)
	var b := _behind_trial({}, 5, false)
	h.ok(a["an"] == "pass_behind" and b["an"] == "pass", "por la espalda: corriendo con el compañero detrás-al lado sale «pass_behind» (sin la habilidad, «pass»)")
	h.ok(float(a["v"]) > 3.0 and float(b["v"]) < 2.0, "por la espalda: no frena (%.1f m/s frente a %.1f del pase normal)" % [a["v"], b["v"]])
	h.ok(a["caught"] and a["move"] == "pass_behind", "por la espalda: el compañero lo recibe")
	var f := _behind_trial({"pa_espalda": 1}, 5, false, true)
	h.ok(f["an"] != "pass_behind", "con el compañero delante no sale por la espalda («%s»)" % f["an"])
	var n := 120
	var i_with := 0
	var i_without := 0
	for k in n:
		if _behind_trial({"pa_espalda": 3}, 200 + k)["inter"]:
			i_with += 1
		if _behind_trial({}, 200 + k)["inter"]:
			i_without += 1
	h.ok(i_with < i_without, "por la espalda: intercepciones %d de %d frente a %d (rival junto a la línea)" % [i_with, n, i_without])

# ------------------------------------------------------------------ gancho en carrera

func test_run_hook() -> void:
	var res := {}
	for with_sk in [false, true]:
		var m := _m("brick", {"lay_gancho": 1} if with_sk else {})
		var p = m.controlled
		var d = m.teams[1][0]
		var dir := Vector3(0, 0, 1)
		var start: Vector3 = Court.rim() * Vector3(1, 0, 1) + Vector3(0.6, 0, 0) + dir * 3.2
		_place(p, start)
		_place(d, start + Vector3(-1.0, 0, -0.4), p.position)
		m.ball.give(p)
		p.vel = -dir * 2.4
		# BRICK machaca desde lejos: se le quita el mate para probar la bandeja
		p.st = {}
		var n0 := m.log_events.size()
		p._start_layup()
		var c0: float = m.contest(p)
		var hook: bool = p.st.get("run_hook", false)
		for i in 90:
			h._tick(m)
		var sh := _events(m, n0, "shot")
		res[with_sk] = {"hook": hook, "c": c0, "move": str(sh[0].get("move", "")) if not sh.is_empty() else "",
			"rel_d": float(sh[0].get("d", 0.0)) if not sh.is_empty() else 0.0}
		m.queue_free()
	h.ok(res[true]["hook"] and res[true]["move"] == "hook_run" and not res[false]["hook"],
		"gancho en carrera: con la habilidad y un rival pegado sale el gancho («%s»; sin ella «%s»)" % [res[true]["move"], res[false]["move"]])
	h.ok(float(res[true]["c"]) < float(res[false]["c"]) * 0.7, "gancho en carrera: presión %.2f frente a %.2f de la bandeja" % [res[true]["c"], res[false]["c"]])
	# sin nadie cerca: bandeja normal
	var m2 := _m("brick", {"lay_gancho": 1})
	var p2 = m2.controlled
	_place(p2, Court.rim() * Vector3(1, 0, 1) + Vector3(0, 0, 3.0))
	m2.ball.give(p2)
	p2._start_layup()
	h.ok(not p2.st.get("run_hook", false), "gancho en carrera: sin rival cerca, bandeja normal")
	m2.queue_free()
	# la IA del pívot lo lleva de firma
	h.ok(str(Db.skills_doc.get("ai_extra", {}).get("C", "")) == "lay_gancho", "IA: el pívot rival lleva el gancho en carrera de firma")

# ------------------------------------------------------------------ ejercicio MOVIMIENTOS

func _stick_to(m: Match, at: Vector3) -> void:
	var d: Vector3 = at - m.controlled.position
	VInput.stick = Vector2(d.x, d.z).normalized()

## Juega un paso del ejercicio como lo haría una persona. Devuelve true si acertó.
func _play_step(m: Match, sc, alone := false) -> bool:
	var me = m.controlled
	var rv = sc.rival
	var mv: String = sc.s["mv"]
	var n0: int = sc.tries
	var R: Vector3 = Court.rim() * Vector3(1, 0, 1)
	match mv:
		"euro", "bombita", "molino", "hachazo":
			VInput.press("sprint")
			for i in 60 * 4:
				_stick_to(m, R)
				h._tick(m)
				var d: float = me.dist_rim()
				var rd: float = me.dist_to(rv)
				var go := false
				match mv:
					"euro": go = d < 3.2 and (rd < 2.0 or alone)
					"bombita": go = d < 4.4 and d > 3.0 and rd < 1.9
					"molino": go = me.can_dunk(d) and d < 3.0
					"hachazo": go = me.can_dunk(d) and rd < 2.3
				if go:
					break
			VInput.press("shoot")
			h._tick(m, 4)
			h._rel("shoot", 0.4)
			h._rel("sprint", 1.0)
		"fade":
			VInput.stick = Vector2.ZERO
			VInput.press("shoot")
			h._tick(m, 26)
			h._rel("shoot", 0.45)
		"picado":
			var mt = sc.mate
			_stick_to(m, mt.position)
			VInput.press("pass")
			h._tick(m, 3)
			h._rel("pass", 0.05)
		"espalda":
			var mt = sc.mate
			var run_to: Vector3 = me.position + Vector3(-signf(mt.position.x - R.x) * 8.0, 0, 0)
			VInput.press("sprint")
			for i in 45:
				_stick_to(m, run_to)
				h._tick(m)
			_stick_to(m, mt.position)
			VInput.press("pass")
			h._tick(m, 3)
			h._rel("pass", 0.05)
			h._rel("sprint", 1.0)
	VInput.stick = Vector2.ZERO
	for i in 60 * 4:
		if sc.tries > n0:
			break
		h._tick(m)
	print("    · %s → %s" % [mv, sc.feedback])
	var ok: bool = sc.tries > n0 and sc.feedback_ok
	VInput.clear()
	h._tick(m, int((Drill.PAUSE + 0.1) * 60.0))
	return ok

func test_moves_drill(cid: String) -> void:
	VInput.clear()
	var m: Match = h._hm({"mode": "drill", "drill": "movimientos", "human": cid, "drive_input": true, "seed": 9, "format": 2})
	var sc = m.scenario
	var want: Array = (["molino", "hachazo"] if cid == "ghost" else ["euro", "bombita"]) + ["fade", "picado", "espalda"]
	h.ok(sc is Drill and sc.steps == want, "MOVIMIENTOS (%s): pasos %s" % [cid.to_upper(), str(sc.steps)])
	var got := []
	for k in want.size():
		var mv: String = sc.s.get("mv", "")
		if _play_step(m, sc):
			got.append(mv)
	h.ok(got == want, "MOVIMIENTOS (%s): acertados jugando con el mando %s de %s" % [cid.to_upper(), str(got), str(want)])
	h.ok(sc.done, "MOVIMIENTOS (%s): el ejercicio se completa" % cid.to_upper())
	m.queue_free()
	# un fallo explicado: el europeo sin defensor delante
	if cid == "kai":
		VInput.clear()
		m = h._hm({"mode": "drill", "drill": "movimientos", "human": cid, "drive_input": true, "seed": 9, "format": 2})
		sc = m.scenario
		sc.rival.position = Vector3(-8, 0, 12)
		var n0: int = sc.tries
		_play_step(m, sc, true)
		h.ok(sc.tries > n0 and not sc.feedback_ok and sc.feedback.find("defensor estaba a") >= 0, "fallo explicado: %s" % sc.feedback)
		m.queue_free()
