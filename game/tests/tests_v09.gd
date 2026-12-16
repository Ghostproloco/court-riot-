## Pruebas de la v0.9: mates, bandejas, tiros y pases nuevos, y catálogo de 30+ habilidades
## (contextual / pasiva / activa / estética). Cada prueba mide el efecto, no solo que exista.
extends Node

var h

const NEW_ANIMS := ["dunk_one", "dunk_tomahawk", "dunk_windmill", "euro", "floater", "fadeaway", "pass_bounce",
	"pass_nolook", "cel_sky", "cel_cool"]

func run(host) -> void:
	h = host
	print("== v0.9: catálogo de habilidades y animaciones nuevas")
	test_catalog()
	print("== v0.9: mates (dos manos, una mano, hachazo, molino)")
	test_dunks()
	print("== v0.9: paso europeo y bombita")
	test_euro()
	test_floater()
	print("== v0.9: fade")
	test_fade()
	print("== v0.9: pase picado y sin mirar")
	test_passes()
	print("== v0.9: habilidades activas y pasivas")
	test_actives()
	test_passives()
	print("== v0.9: estética, ranuras e IA")
	test_cosmetic_and_ai()

# ------------------------------------------------------------------ ayudas

func _m(hcid := "kai", skills := {}, fmt := 1, seed := 11) -> Match:
	VInput.clear()
	var m: Match = h._hm({"format": fmt, "human": hcid, "seed": seed, "drive_input": true, "force_skills": skills, "no_ai_skills": true})
	m.phase = "live"
	m.rules.need_clear = false
	for d in m.teams[1]:
		d.frozen = true
	for q in m.teams[0]:
		if q != m.controlled:
			q.frozen = true
	return m

func _place(p, pos: Vector3, look := Court.rim()) -> void:
	p.position = pos
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	p.energy = 1.0
	var d := look - pos
	p.yaw = atan2(d.x, d.z)
	p.hist.clear()

func _ticks(m: Match, n: int) -> void:
	for i in n:
		h._tick(m)

func _events(m: Match, n0: int, kind: String) -> Array:
	var out := []
	for e in m.log_events.slice(n0):
		if e[1] == kind:
			out.append(e[2])
	return out

# ------------------------------------------------------------------ catálogo

func test_catalog() -> void:
	var counts := {}
	for id in Db.skills.keys():
		var a := str(Db.skills[id]["activation"])
		counts[a] = int(counts.get(a, 0)) + 1
	h.ok(Db.skills.size() >= 30, "catálogo: %d habilidades (mínimo 30)" % Db.skills.size())
	for a in ["contextual", "pasiva", "activa", "estetica"]:
		h.ok(int(counts.get(a, 0)) >= 2, "catálogo: tipo «%s» con %d habilidades" % [a, int(counts.get(a, 0))])
	var bad := []
	for cid in Db.char_ids(true):
		var an: Dictionary = Db.anims.get(cid, {}).get("anims", {})
		for n in NEW_ANIMS:
			if not an.has(n):
				bad.append("%s:%s" % [cid, n])
		for id in Db.skills.keys():
			if not an.has(str(Db.skills[id]["anim"])):
				bad.append("%s:%s(%s)" % [cid, Db.skills[id]["anim"], id])
	h.ok(bad.is_empty(), "las 10 animaciones nuevas y la de cada habilidad existen en los 5 personajes %s" % str(bad.slice(0, 4)))
	# los eventos que usa el juego están en cada animación
	var need := {"dunk_one": ["takeoff", "slam", "release_rim", "land"], "dunk_tomahawk": ["takeoff", "slam", "release_rim", "land"],
		"dunk_windmill": ["takeoff", "slam", "release_rim", "land"], "euro": ["step1", "takeoff", "release", "land"],
		"floater": ["takeoff", "release", "land"], "fadeaway": ["takeoff", "release", "land"], "pass_bounce": ["release"], "pass_nolook": ["release"]}
	var miss := []
	for n in need.keys():
		for e in need[n]:
			if Db.ev(n, e) <= 0.0:
				miss.append(n + "." + e)
	h.ok(miss.is_empty(), "eventos de las animaciones nuevas presentes %s" % str(miss))
	# fade = mismos tiempos que el tiro (la lógica del tiro no cambia)
	h.ok(is_equal_approx(Db.ev("fadeaway", "release"), Db.ev("shoot", "release")), "fade suelta en el mismo fotograma que el tiro normal")

# ------------------------------------------------------------------ mates

## Prepara a un jugador que machaca corriendo hacia el aro.
func _dunk_case(cid: String, skills: Dictionary, rival_d: float, speed: float, from_d := 2.2) -> Array:
	var m := _m(cid, skills)
	var p = m.controlled
	var rv = m.teams[1][0]
	var dir := Vector3(0, 0, 1)
	_place(p, Court.rim() * Vector3(1, 0, 1) + dir * from_d)
	_place(rv, p.position + Vector3(rival_d, 0, 0.3))
	m.ball.give(p)
	p.vel = -dir * speed
	return [m, p]

func test_dunks() -> void:
	var cases := [
		["brick", {}, 6.0, 2.0, "dunk", "a paso lento y sin habilidad → mate a dos manos"],
		["brick", {}, 6.0, 5.0, "dunk_one", "lanzado en carrera y solo → mate a una mano"],
		["brick", {"dk_tomahawk": 1}, 1.2, 2.0, "dunk_tomahawk", "con HACHAZO y un rival cerca → hachazo"],
		["ghost", {"dk_molino": 1}, 6.0, 2.0, "dunk_windmill", "con MOLINO y nadie a 2,5 m → molino"],
		["ghost", {"dk_molino": 1}, 1.5, 2.0, "dunk", "con MOLINO pero con un rival encima → no hay molino"],
	]
	for c in cases:
		var r := _dunk_case(c[0], c[1], c[2], c[3])
		var m: Match = r[0]
		var p = r[1]
		var n0 := m.log_events.size()
		p.begin_shot()
		h.ok(p.state == Player.DUNK and str(p.st.get("an", "")) == c[4], "%s (%s): sale «%s»" % [c[5], c[0].to_upper(), str(p.st.get("an", p.state))])
		_ticks(m, 120)
		var dk := _events(m, n0, "dunk")
		var sc := _events(m, n0, "score")
		h.ok(dk.size() == 1 and str(dk[0].get("move", "")) == c[4] and sc.size() >= 1, "%s: el mate termina en canasta" % c[4])
		m.queue_free()
	# hachazo: llega desde más lejos
	var far := _dunk_case("brick", {}, 6.0, 1.0, 3.3 + Db.pos_value("brick", "dunk_range", 0.0) + 0.15)
	var far_p = far[1]
	var no_reach: bool = not far_p.can_dunk(far_p.dist_rim())
	far[0].queue_free()
	var far2 := _dunk_case("brick", {"dk_tomahawk": 1}, 6.0, 1.0, 3.3 + Db.pos_value("brick", "dunk_range", 0.0) + 0.15)
	var far2_p = far2[1]
	h.ok(no_reach and far2_p.can_dunk(far2_p.dist_rim()), "hachazo: machaca desde %.2f m, donde sin la habilidad no llega" % far2_p.dist_rim())
	far2[0].queue_free()
	# molino: energía para el equipo
	var w := _dunk_case("ghost", {"dk_molino": 1}, 6.0, 2.0)
	var wm: Match = w[0]
	var wp = w[1]
	wp.energy = 0.5
	wp.begin_shot()
	_ticks(wm, 40)
	h.ok(wp.energy > 0.5 + 0.1, "molino: el equipo recupera energía (%.2f → %.2f)" % [0.5, wp.energy])
	wm.queue_free()

# ------------------------------------------------------------------ bandejas

func test_euro() -> void:
	var res := {}
	for with_sk in [false, true]:
		var m := _m("kai", {"lay_euro": 1} if with_sk else {})
		var p = m.controlled
		var d = m.teams[1][0]
		var dir := Vector3(0, 0, 1)
		var start: Vector3 = Court.rim() * Vector3(1, 0, 1) + dir * 3.0
		_place(p, start)
		_place(d, start - dir * 1.4, p.position)
		m.ball.give(p)
		p.vel = -dir * 3.5
		p.begin_shot()
		var lat := 0.0
		var c_at_rel := -1.0
		var n0 := m.log_events.size()
		for i in 70:
			h._tick(m)
			lat = maxf(lat, absf(p.position.x - start.x))
			if c_at_rel < 0.0 and p.state == Player.LAYUP and not p.st.get("released", true) and p.t >= Db.ev(str(p.st.get("an", "layup")), "takeoff"):
				c_at_rel = m.contest(p)
		var sh := _events(m, n0, "shot")
		res[with_sk] = {"an": str(p.st.get("an", "")) if false else (str(sh[0].get("move", "")) if not sh.is_empty() else ""), "lat": lat, "c": c_at_rel}
		m.queue_free()
	h.ok(res[true]["an"] == "euro" and res[false]["an"] == "layup", "paso europeo: con la habilidad y un defensor delante sale «euro» (sin ella, «layup»)")
	h.ok(float(res[true]["lat"]) > 0.35 and float(res[true]["lat"]) > float(res[false]["lat"]) + 0.2,
		"paso europeo: zigzag de %.2f m hacia un lado (bandeja normal %.2f m)" % [res[true]["lat"], res[false]["lat"]])
	h.ok(float(res[true]["c"]) < float(res[false]["c"]), "paso europeo: menos presión al despegar (%.2f frente a %.2f)" % [res[true]["c"], res[false]["c"]])

func test_floater() -> void:
	var res := {}
	for with_sk in [false, true]:
		var m := _m("kai", {"lay_bombita": 1} if with_sk else {})
		var p = m.controlled
		var d = m.teams[1][0]
		var dir := Vector3(0, 0, 1)
		var start: Vector3 = Court.rim() * Vector3(1, 0, 1) + dir * 3.9
		_place(p, start)
		_place(d, start - dir * 1.3, p.position)
		m.ball.give(p)
		p.vel = -dir * 3.5
		var n0 := m.log_events.size()
		var jump_p: float = m.shot_chance(p, 0.0, 3.5)["p"]   # tiro en suspensión en carrera desde ahí
		p.begin_shot()
		var st0: String = str(p.state) + ":" + str(p.st.get("an", ""))
		var peak := 0.0
		for i in 120:
			h._tick(m)
			if m.ball.state == Ball.S.SHOT:
				peak = maxf(peak, m.ball.position.y)
		var sh := _events(m, n0, "shot")
		res[with_sk] = {"st": st0, "kind": str(sh[0].get("kind", "")) if not sh.is_empty() else "", "peak": peak,
			"p": float(sh[0].get("prob", 0.0)) if not sh.is_empty() else 0.0, "jump": jump_p}
		m.queue_free()
	h.ok(res[true]["kind"] == "floater" and str(res[true]["st"]).begins_with("layup:floater"), "bombita: a 3,9 m penetrando con un defensor encima sale la bombita (%s)" % res[true]["st"])
	h.ok(res[false]["st"] != res[true]["st"] and res[false]["kind"] != "floater", "sin la habilidad no hay bombita (%s)" % res[false]["st"])
	h.ok(float(res[true]["peak"]) > Court.rim().y + 1.0, "bombita: parábola alta (pico %.2f m, aro %.2f m)" % [res[true]["peak"], Court.rim().y])
	h.ok(float(res[true]["p"]) > float(res[true]["jump"]), "bombita: más probable que un tiro en suspensión en carrera desde ahí (%.2f frente a %.2f)" % [res[true]["p"], res[true]["jump"]])

# ------------------------------------------------------------------ tiro en fade

func test_fade() -> void:
	var res := {}
	for with_sk in [false, true]:
		var m := _m("nova", {"sh_fade": 1} if with_sk else {})
		var p = m.controlled
		var d = m.teams[1][0]
		var start: Vector3 = Court.rim() * Vector3(1, 0, 1) + Vector3(0, 0, 5.0)
		_place(p, start)
		_place(d, start - Vector3(0, 0, 1.0), p.position)
		m.ball.give(p)
		VInput.press("shoot")       # tiro mantenido (un toque corto sería finta)
		h._tick(m)
		var an := str(p.st.get("an", ""))
		var c0: float = m.contest(p)
		var d0: float = p.dist_rim()
		var dmax := d0
		for i in 60:
			h._tick(m)
			dmax = maxf(dmax, p.dist_rim())
		res[with_sk] = {"an": an, "c": c0, "back": dmax - d0}
		m.queue_free()
	h.ok(res[true]["an"] == "fadeaway" and res[false]["an"] != "fadeaway", "fade: con un defensor a 1 m sale el tiro hacia atrás (sin la habilidad, no)")
	h.ok(float(res[true]["back"]) > 0.35, "fade: se aleja %.2f m del aro en el salto" % res[true]["back"])
	h.ok(float(res[true]["c"]) < float(res[false]["c"]) * 0.8, "fade: presión %.2f frente a %.2f sin la habilidad" % [res[true]["c"], res[false]["c"]])

# ------------------------------------------------------------------ pases

## Pase de KAI a su compañero con un rival en la línea; devuelve {intercepts, bounce_floor, an}.
func _pass_trials(skills: Dictionary, n: int, rival_off: float, passer_def := false) -> Dictionary:
	var inter := 0
	var floor_hit := false
	var an := ""
	for k in n:
		var m := _m("kai", skills, 2, 100 + k)
		var p = m.controlled
		var mate = null
		for q in m.teams[0]:
			if q != p:
				mate = q
		_place(p, Vector3(0, 0, 8.5))
		_place(mate, Vector3(4.5, 0, 6.0))
		var d = m.teams[1][0]
		var mid: Vector3 = (p.position + mate.position) * 0.5
		_place(d, mid + Vector3(0, 0, rival_off), p.position)
		d.frozen = true
		var d2 = m.teams[1][1]
		_place(d2, (p.position + Vector3(-0.6, 0, -1.1)) if passer_def else Vector3(-8, 0, 12), p.position)
		d2.frozen = true
		m.ball.give(p)
		var n0 := m.log_events.size()
		p.begin_pass(mate)
		an = str(p.st.get("an", ""))
		var miny := 9.0
		for i in 60:
			h._tick(m)
			if m.ball.state == Ball.S.PASS:
				miny = minf(miny, m.ball.position.y)
		if miny < 0.25:
			floor_hit = true
		for e in _events(m, n0, "pass"):
			if e.get("intercept", false):
				inter += 1
		m.queue_free()
	return {"inter": inter, "floor": floor_hit, "an": an}

func test_passes() -> void:
	var n := 30
	var plain := _pass_trials({}, n, 0.75)
	var bounce := _pass_trials({"pa_picado": 1}, n, 0.75)
	h.ok(bounce["an"] == "pass_bounce" and plain["an"] == "pass", "pase picado: con un rival a 0,75 m de la línea sale picado")
	h.ok(bounce["floor"] and not plain["floor"], "pase picado: el balón bota en el suelo a medio camino (el de pecho no)")
	h.ok(int(bounce["inter"]) < int(plain["inter"]), "pase picado: menos intercepciones (%d de %d frente a %d)" % [bounce["inter"], n, plain["inter"]])
	var plain2 := _pass_trials({}, n, 0.45, true)
	var blind := _pass_trials({"pa_ciego": 1}, n, 0.45, true)
	h.ok(blind["an"] == "pass_nolook", "pase sin mirar: con tu defensor encima sale sin mirar")
	h.ok(int(blind["inter"]) < int(plain2["inter"]), "pase sin mirar: intercepciones %d de %d frente a %d (rival en la línea a 0,45 m)" % [blind["inter"], n, plain2["inter"]])

# ------------------------------------------------------------------ activas y pasivas

func test_actives() -> void:
	var m := _m("nova", {"act_racha": 1})
	var p = m.controlled
	_place(p, Court.rim() * Vector3(1, 0, 1) + Vector3(0, 0, 6.0))
	_place(m.teams[1][0], Vector3(-8, 0, 12))
	m.ball.give(p)
	var p0: float = m.shot_chance(p, 0.0, 0.0)["p"]
	var v0: float = p._max_speed()
	h.ok(p.activate_skill() and p.active_on("act_racha"), "EN RACHA: se lanza con el botón y queda activa")
	var p1: float = m.shot_chance(p, 0.0, 0.0)["p"]
	h.ok(p1 > p0 + 0.03 and p._max_speed() > v0, "EN RACHA: acierto %.2f → %.2f y más velocidad" % [p0, p1])
	h.ok(not p.activate_skill(), "EN RACHA: en recarga no se puede repetir")
	_ticks(m, int(60 * 7.5))
	h.ok(not p.active_on("act_racha"), "EN RACHA: se acaba a los %.0f s" % p.skv("act_racha", "duration"))
	m.queue_free()
	# Segundo aire
	m = _m("kai", {"act_aire": 1})
	p = m.controlled
	p.energy = 0.2
	p.activate_skill()
	h.ok(p.energy >= 0.59, "SEGUNDO AIRE: +40 %% de energía al momento (%.2f)" % p.energy)
	m.queue_free()
	# Muro: más presión sobre el tiro
	m = _m("kai", {"act_muro": 1})
	var d = m.controlled
	var sh = m.teams[1][0]
	_place(sh, Court.rim() * Vector3(1, 0, 1) + Vector3(0, 0, 6.0))
	_place(d, sh.position - Vector3(0, 0, 1.2), sh.position)
	var c0: float = m._raw_contest(sh)
	d.activate_skill()
	var c1: float = m._raw_contest(sh)
	h.ok(c1 > c0, "MURO: presión sobre el tiro %.2f → %.2f" % [c0, c1])
	m.queue_free()
	# la IA usa su activa
	m = _m("kai", {})
	var ai = m.teams[1][0]
	ai.frozen = false
	ai.skills = {"act_aire": 1}
	ai.energy = 0.1
	_ticks(m, 3)
	h.ok(ai.energy > 0.4, "la IA lanza SEGUNDO AIRE cuando va sin energía (%.2f)" % ai.energy)
	m.queue_free()

func test_passives() -> void:
	# Pulmones
	var m := _m("kai", {"ps_pulmones": 1})
	var p = m.controlled
	var q = m.teams[1][0]
	p.energy = 0.3
	q.energy = 0.3
	q.frozen = true
	_ticks(m, 60)
	h.ok(p.energy - 0.3 > (q.energy - 0.3) * 1.15, "PULMONES: recupera %.2f frente a %.2f" % [p.energy - 0.3, q.energy - 0.3])
	m.queue_free()
	# Francotirador y media distancia
	for c in [["ps_franco", Vector3(0, 0, 7.4), "triple solo"], ["ps_media", Vector3(0, 0, 4.6), "tiro de dos"]]:
		m = _m("nova", {})
		p = m.controlled
		_place(p, Court.rim() * Vector3(1, 0, 1) + c[1])
		_place(m.teams[1][0], Vector3(-8, 0, 12))
		var a0: float = m.shot_chance(p, 0.0, 0.0)["p"]
		p.skills = {c[0]: 1}
		var a1: float = m.shot_chance(p, 0.0, 0.0)["p"]
		h.ok(a1 > a0 + 0.02, "%s: %s %.2f → %.2f" % [str(Db.skills[c[0]]["name"]).to_upper(), c[2], a0, a1])
		m.queue_free()
	# Defensa pegajosa: algo lejos del ideal sigue verde
	m = _m("kai", {})
	var d = m.controlled
	var att = m.teams[1][0]
	_place(att, Vector3(0, 0, 6.5))
	var gmax := float(Db.rules["guard_arc"]["ideal_max"])
	_place(d, Vector3(0, 0, 6.5 - gmax - 0.22), att.position)
	var q0: float = m.guard_q(d, att)
	d.skills = {"df_pegajoso": 1}
	var q1: float = m.guard_q(d, att)
	h.ok(q1 > q0 and m.guard_green(q1), "DEFENSA PEGAJOSA: a %.2f m el arco pasa de %.2f a %.2f (verde)" % [gmax + 0.22, q0, q1])
	m.queue_free()
	# Muelles
	m = _m("brick", {})
	p = m.controlled
	var f0: float = m.rebound_factor(p)
	p.skills = {"rb_muelles": 1}
	h.ok(m.rebound_factor(p) > f0, "MUELLES: alcance de rebote ×%.2f → ×%.2f" % [f0, m.rebound_factor(p)])
	m.queue_free()
	# Fuerza en la zona
	m = _m("brick", {})
	p = m.controlled
	var dd = m.teams[1][0]
	_place(p, Court.rim() * Vector3(1, 0, 1) + Vector3(0, 0, 1.6))
	_place(dd, p.position - Vector3(0, 0, 0.9), p.position)
	m.ball.give(p)
	p._start_layup()
	var cl0: float = m.contest(p)
	p.skills = {"lay_contacto": 1}
	h.ok(m.contest(p) < cl0, "FUERZA EN LA ZONA: presión en la bandeja %.2f → %.2f" % [cl0, m.contest(p)])
	m.queue_free()
	# Lanzador: alley-oop desde más lejos
	m = _m("kai", {}, 2)
	var me = m.controlled
	var recv = null
	for x in m.teams[0]:
		if x != me:
			recv = x
	_place(me, Vector3(0, 0, 9.0))
	m.ball.give(me)
	var maxr := float(Db.rules["alley"]["max_rim"])
	var dirr := Vector3(0.6, 0, 0.8).normalized()
	_place(recv, Court.rim() * Vector3(1, 0, 1) + dirr * (maxr + 0.4))
	recv.frozen = false
	recv.vel = -dirr * 4.5
	recv.cut_t = 1.0
	recv.cutting_t = 1.8
	var a_no: bool = m.alley_ok(me, recv)
	me.skills = {"pa_globo": 1}
	h.ok(not a_no and m.alley_ok(me, recv), "LANZADOR: alley-oop a %.1f m del aro (sin la habilidad, no)" % (maxr + 0.4))
	m.queue_free()
	# Anticipación (probabilidad media de robo en 200 intentos con la misma situación)
	var rates := []
	for sk in [{}, {"df_anticipa": 3}]:
		var got := 0
		for k in 150:
			m = _m("kai", sk, 1, 300 + k)
			d = m.controlled
			var hh = m.teams[1][0]
			_place(hh, Vector3(0, 0, 6.5))
			m.ball.give(hh)
			_place(d, Vector3(0, 0, 5.6), hh.position)
			if m.try_steal(d) == 1:
				got += 1
			m.queue_free()
		rates.append(got)
	h.ok(rates[1] > rates[0], "ANTICIPACIÓN: robos %d → %d de 150" % [rates[0], rates[1]])

func test_cosmetic_and_ai() -> void:
	var bk: Dictionary = Save.data.duplicate(true)
	Save.data["skills"]["cel_cielo"] = {"level": 1}
	Save.set_loadout("kai", ["pg_relampago", "cel_cielo"])
	h.ok(not "cel_cielo" in Save.loadout("kai"), "estética: no entra en las ranuras de habilidades")
	Save.set_cosmetic("kai", "cel_cielo")
	h.ok(Save.cosmetic("kai") == "cel_cielo", "estética: se guarda la celebración elegida")
	var m: Match = h._hm({"format": 1, "human": "kai", "seed": 3})
	var p = m.controlled
	h.ok(p.cosmetic == "cel_cielo", "estética: el partido la carga para tu personaje")
	p.celebrate()
	h.ok(str(p.st.get("an", "")) == "cel_sky", "estética: al celebrar usa «Al cielo»")
	m.queue_free()
	Save.data["cosmetic"]["kai"] = "pg_relampago"
	h.ok(Save.cosmetic("kai") == "", "estética: un valor que no es estético se ignora")
	Save.data = bk
	# ranuras: 3
	h.ok(int(Db.skills_doc["slots"]) == 3, "ranuras de habilidades: 3")
	# IA: habilidad de firma por posición
	m = h._hm({"format": 3, "human": "kai", "seed": 3, "lineup_seed": 1})
	var sig := 0
	for q in m.players:
		if q.team == 1:
			var x := str(Db.skills_doc["ai_extra"].get(q.position_id, ""))
			if x != "" and q.sk(x) > 0:
				sig += 1
	h.ok(sig >= 3, "IA: cada rival lleva su habilidad de firma (%d de 3)" % sig)
	m.queue_free()
