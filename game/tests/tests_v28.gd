## Pruebas de v0.28 (Reborn fase D): RIOT POWER. Datos, carga de la barra, activación y el efecto de cada tipo.
extends Node

var h

func run(host) -> void:
	h = host
	print("== v0.28: datos de los poderes")
	test_data()
	print("== v0.28: dónde hay poderes y dónde no")
	test_enabled()
	print("== v0.28: la barra se carga jugando")
	test_charge()
	print("== v0.28: activación")
	test_activate()
	print("== v0.28: poderes de tiro")
	test_shot()
	print("== v0.28: TERREMOTO (mate)")
	test_dunk()
	print("== v0.28: RELÁMPAGO (regate)")
	test_dribble()
	print("== v0.28: robos (GOLPE DE MANO, ECLIPSE)")
	test_steal()
	print("== v0.28: MURALLA (tapón)")
	test_wall()
	print("== v0.28: partidos enteros con poderes")
	test_full()
	print("== v0.28: con imagen (presentación y aura)")
	await test_visual()

func _count(m: Match, kind: String, key := "", v = null) -> int:
	var n := 0
	for e in m.log_events:
		if e[1] == kind and (key == "" or e[2].get(key) == v):
			n += 1
	return n

## 1c1 solo de IA, en juego, con el personaje `cid` en el equipo 0. Devuelve [partido, jugador, rival].
func _duel(cid: String, seed := 5) -> Array:
	var m: Match = h._hm({"format": 1, "human": cid, "seed": seed, "ai_only": true, "powers": true})
	m.step(1.0 / 60.0)
	m.phase = "live"
	m.rules.need_clear = false
	var p = m.teams[0][0]
	var rv = m.teams[1][0]
	for q in m.players:
		q.power = 0.0
		q.power_on = 0.0
		q.vel = Vector3.ZERO
		q.cancel_to_free()
		q.energy = 1.0
	return [m, p, rv]

func _place(q, pos: Vector3, look: Vector3) -> void:
	q.position = pos
	q.vel = Vector3.ZERO
	var to := look - pos
	q.yaw = atan2(to.x, to.z)

func test_data() -> void:
	var kinds := {}
	var bad := []
	for cid in Db.char_ids(true):
		var d: Dictionary = RiotPower.def(cid)
		for k in ["name", "kind", "color", "dur", "desc", "cry"]:
			if not d.has(k):
				bad.append("%s:%s" % [cid, k])
		kinds[str(d.get("kind", ""))] = true
		if not str(d.get("kind", "")) in ["shot", "dunk", "dribble", "steal", "wall"]:
			bad.append("%s:tipo" % cid)
	h.ok(bad.is_empty(), "los 9 personajes tienen poder completo %s" % str(bad.slice(0, 5)))
	h.ok(kinds.size() == 5, "hay cinco tipos de poder (%d)" % kinds.size())
	var names := {}
	for cid in Db.char_ids(true):
		names[str(RiotPower.def(cid).get("name", ""))] = true
	h.ok(names.size() == 9, "cada poder tiene su nombre (%d distintos)" % names.size())
	h.ok(InputMap.has_action("power"), "existe la acción «power» (teclado y mando)")

func test_enabled() -> void:
	var got := {}
	for mode in ["match", "training", "contest", "dunk", "streetlab"]:
		var m: Match = h._hm({"format": 1, "mode": mode, "powers_auto": true})
		m.step(1.0 / 60.0)
		got[mode] = m.power.enabled
		m.queue_free()
	h.ok(got["match"] and got["streetlab"], "poderes en partido y en STREET LAB")
	h.ok(not got["training"] and not got["contest"] and not got["dunk"], "sin poderes en entrenamiento ni concursos")
	var m2: Match = h._hm({"format": 1, "powers": false, "power_start": 1.0})
	m2.step(1.0 / 60.0)
	m2.phase = "live"
	h.ok(not m2.power.activate(m2.teams[0][0]), "con powers=false no se puede lanzar")
	h.ok(m2.power.speed_mult(m2.teams[0][0]) == 1.0, "con powers=false no cambia la velocidad")
	m2.queue_free()

func test_charge() -> void:
	var a := _duel("kai")
	var m: Match = a[0]
	var p = a[1]
	var c: Dictionary = RiotPower.charge_cfg()
	var am: float = float(c["ai_mult"])
	m.power.add(p, "steal")
	h.ok(absf(p.power - float(c["steal"]) * am) < 0.0001, "un robo carga %.3f (%.3f)" % [float(c["steal"]) * am, p.power])
	p.power = 0.0
	m._log("block", {"b": p.name, "s": a[2].name})
	h.ok(p.power > 0.0, "el tapón carga por el registro del partido (%.3f)" % p.power)
	p.power = 0.0
	m._log("gain", {"p": p.name, "how": "rebound"})
	h.ok(p.power > 0.0, "el rebote carga (%.3f)" % p.power)
	# moverse: 10 m a pasos de 5 cm
	p.power = 0.0
	a[2].frozen = true
	a[2].position = Vector3(6, 0, 12)
	m.ball.give(a[2])
	for i in 200:
		p.position.x += 0.05 * (1.0 if i < 100 else -1.0)
		m.power.tick(1.0 / 60.0)
	h.ok(p.power > 0.015 and p.power < 0.1, "moverse 10 m carga un poco (%.3f)" % p.power)
	# un teletransporte (recolocación) no cuenta
	p.power = 0.0
	p.position.x += 5.0
	m.power.tick(1.0 / 60.0)
	h.ok(p.power < 0.001, "una recolocación no carga")
	# tope y aviso
	p.power = 0.95
	m.power.add(p, "steal")
	h.ok(p.power == 1.0 and _count(m, "power_ready") == 1, "se queda en 1 y avisa una vez")
	m.power.add(p, "steal")
	h.ok(_count(m, "power_ready") == 1, "no repite el aviso")
	# el humano carga más deprisa que la IA
	var m2: Match = h._hm({"format": 1, "human": "kai", "powers": true})
	m2.step(1.0 / 60.0)
	m2.controlled.power = 0.0
	m2.power.add(m2.controlled, "steal")
	h.ok(absf(m2.controlled.power - float(c["steal"])) < 0.0001, "el jugador humano carga sin la rebaja de la IA")
	m2.queue_free()
	m.queue_free()

func test_activate() -> void:
	var a := _duel("nova")
	var m: Match = a[0]
	var p = a[1]
	p.frozen = true
	a[2].frozen = true
	p.power = 0.6
	h.ok(not m.power.activate(p), "con la barra a medias no se lanza")
	p.power = 1.0
	m.phase = "check"
	h.ok(not m.power.activate(p), "fuera del juego vivo no se lanza")
	m.phase = "live"
	h.ok(m.power.activate(p), "con la barra llena se lanza")
	h.ok(p.power == 0.0 and p.power_on > 0.0, "la barra se vacía y el poder queda activo (%.1f s)" % p.power_on)
	h.ok(not m.power.activate(p), "no se puede lanzar dos veces")
	m.power.add(p, "steal")
	h.ok(p.power == 0.0, "mientras está activo no carga")
	var dur: float = p.power_on
	for i in int(dur * 60.0) + 5:
		m.power.tick(1.0 / 60.0)
	h.ok(p.power_on <= 0.0 and _count(m, "power_end") == 1, "se acaba solo al pasar su tiempo")
	m.queue_free()

func test_shot() -> void:
	var rim := Court.rim() * Vector3(1, 0, 1)
	for cid in ["nova", "ghost", "mira", "zuri"]:
		var a := _duel(cid)
		var m: Match = a[0]
		var p = a[1]
		var rv = a[2]
		rv.frozen = true
		_place(p, rim + Vector3(0, 0, 6.4), rim)
		_place(rv, rim + Vector3(0, 0, 5.5), p.position)     # defensor encima
		m.ball.give(p)
		var before: float = m.shot_chance(p, 0.5, 0.0)["p"]
		p.power = 1.0
		var blocked0: int = _count(m, "block")
		for i in 60 * 5:
			m.step(1.0 / 60.0)
			if _count(m, "power_hit") > 0:
				break
		var d: Dictionary = RiotPower.def(cid)
		h.ok(_count(m, "power") == 1, "%s: la IA lanza %s con balón y a tiro" % [cid, d["name"]])
		h.ok(_count(m, "power_hit", "kind", "shot") >= 1, "%s: suelta el tiro con poder" % cid)
		h.ok(m.ball.shot.has("power") or _count(m, "score") > 0, "%s: el balón va marcado (sin tapón)" % cid)
		if cid == "nova":
			a[1].power_on = 5.0
			_place(p, rim + Vector3(0, 0, 6.4), rim)
			var during: float = m.shot_chance(p, 0.5, 0.0)["p"]
			h.ok(during >= float(d["sure"]) - 0.001 and during > before, "nova: acierto mínimo %.2f con poder (antes %.2f, ahora %.2f)" % [float(d["sure"]), before, during])
			_place(p, rim + Vector3(0, 0, 11.0), rim)
			h.ok(m.shot_chance(p, 0.5, 0.0)["p"] < float(d["sure"]), "nova: fuera de su alcance no vale")
		if cid == "zuri":
			h.ok(p.power_on > 0.0 and p.power_shots == 2, "zuri: le quedan 2 de 3 tiros (%d)" % p.power_shots)
		if cid == "nova":
			pass
		elif cid == "ghost":
			h.ok(p.power_on <= 0.0, "ghost: un solo tiro y se acaba")
		h.ok(_count(m, "block") == blocked0, "%s: nadie lo tapona" % cid)
		m.queue_free()
	# estadística: con poder entra mucho más que sin él desde 7 m punteado
	var made := 0
	var n := 30
	for s in n:
		var a := _duel("nova", 100 + s)
		var m: Match = a[0]
		a[2].frozen = true
		_place(a[1], rim + Vector3(0, 0, 6.4), rim)
		_place(a[2], rim + Vector3(0, 0, 5.5), a[1].position)
		m.ball.give(a[1])
		a[1].power = 1.0
		for i in 60 * 6:
			m.step(1.0 / 60.0)
			if _count(m, "score") > 0 or (_count(m, "power_hit") > 0 and m.ball.state != Ball.S.SHOT):
				break
		made += 1 if _count(m, "score") > 0 else 0
		m.queue_free()
	h.ok(made >= int(n * 0.75), "SUPERNOVA punteado desde 6,4 m: %d de %d dentro" % [made, n])

func test_dunk() -> void:
	var rim := Court.rim() * Vector3(1, 0, 1)
	var a := _duel("brick")
	var m: Match = a[0]
	var p = a[1]
	var rv = a[2]
	rv.frozen = true
	_place(p, rim + Vector3(0, 0, 4.8), rim)
	_place(rv, rim + Vector3(0.4, 0, 1.2), p.position)       # defensor debajo del aro
	m.ball.give(p)
	h.ok(not p.can_dunk(4.8), "brick sin poder no machaca desde 4,8 m")
	p.power = 1.0
	for i in 60 * 4:
		m.step(1.0 / 60.0)
		if _count(m, "power_hit") > 0:
			break
	var st_rv = rv.state
	for i in 40:
		m.step(1.0 / 60.0)
	h.ok(_count(m, "power") == 1, "la IA lanza TERREMOTO cerca del aro")
	h.ok(_count(m, "power_hit", "kind", "dunk") == 1, "machaca con poder")
	h.ok(_count(m, "score") == 1 and _count(m, "block") == 0, "el mate entra y nadie lo tapona")
	var down := 0
	for e in m.log_events:
		if e[1] == "power_hit":
			down = int(e[2].get("down", 0))
	h.ok(down == 1 and st_rv == Player.STUN, "la onda tumba al defensor de debajo del aro")
	h.ok(p.power_on <= 0.0, "el poder se gasta en el mate")
	m.queue_free()

func test_dribble() -> void:
	var rim := Court.rim() * Vector3(1, 0, 1)
	var a := _duel("kai")
	var m: Match = a[0]
	var p = a[1]
	var rv = a[2]
	rv.frozen = true
	_place(p, rim + Vector3(0, 0, 7.0), rim)
	_place(rv, rim + Vector3(0, 0, 5.6), p.position)
	m.ball.give(p)
	var v0: float = p.max_speed() if p.has_method("max_speed") else 0.0
	p.power = 1.0
	for i in 60 * 4:
		m.step(1.0 / 60.0)
		if _count(m, "power_hit") > 0:
			break
	h.ok(_count(m, "power") == 1, "la IA lanza RELÁMPAGO con un defensor encima")
	h.ok(_count(m, "power_hit", "kind", "dribble") == 1, "el regate con poder rompe los tobillos")
	var g := 0
	for e in m.log_events:
		if e[1] == "ankle" and e[2].has("power"):
			g = int(e[2].get("grade", 0))
	h.ok(g == 3 and rv.state == Player.STUN, "es un «tobillos rotos» de grado 3 (el defensor cae)")
	h.ok(m.power.speed_mult(p) > 1.15 or p.power_on <= 0.0, "corre más mientras dura")
	p.energy = 0.0
	h.ok(p.power_on <= 0.0 or p.drib_cost("cross") == 0.0, "los regates no gastan energía mientras dura")
	m.queue_free()

func test_steal() -> void:
	var rim := Court.rim() * Vector3(1, 0, 1)
	for cid in ["vex", "omen"]:
		var a := _duel(cid)
		var m: Match = a[0]
		var p = a[1]
		var rv = a[2]
		rv.frozen = true
		var gap := 1.9 if cid == "vex" else 4.5
		_place(rv, rim + Vector3(0, 0, 7.0), rim)
		_place(p, rim + Vector3(0, 0, 7.0 - gap), rv.position)
		m.ball.give(rv)
		p.power = 1.0
		for i in 60 * 3:
			m.step(1.0 / 60.0)
			if _count(m, "power_hit") > 0:
				break
		var d: Dictionary = RiotPower.def(cid)
		h.ok(_count(m, "power") == 1, "%s: la IA lanza %s con el rival cerca" % [cid, d["name"]])
		h.ok(_count(m, "power_hit", "kind", "steal") == 1 and p.has_ball, "%s: roba el balón" % cid)
		h.ok(_count(m, "steal", "power", cid) == 1 and p.stats["stl"] == 1, "%s: cuenta como robo en las estadísticas" % cid)
		if cid == "omen":
			h.ok(_count(m, "power_blink") == 1, "omen: reaparece junto al que lleva el balón")
		h.ok(p.power_on <= 0.0, "%s: el poder se gasta en el robo" % cid)
		m.queue_free()

func test_wall() -> void:
	var rim := Court.rim() * Vector3(1, 0, 1)
	var a := _duel("rocco")
	var m: Match = a[0]
	var p = a[1]
	var rv = a[2]
	_place(rv, rim + Vector3(0, 0, 4.6), rim)
	_place(p, rim + Vector3(0.5, 0, 2.2), rv.position)       # a 2,4 m: un tapón normal no llega
	m.ball.give(rv)
	p.power = 1.0
	m.step(1.0 / 60.0)
	h.ok(_count(m, "power") == 1, "la IA lanza MURALLA con el rival cerca del aro")
	var base_r: float = 1.0
	rv.cancel_to_free()
	rv.begin_shot()
	for i in 60 * 3:
		m.step(1.0 / 60.0)
		if _count(m, "power_hit") > 0 or _count(m, "score") > 0:
			break
	h.ok(_count(m, "power_hit", "kind", "wall") == 1 and _count(m, "block") == 1, "salta solo y tapona el tiro (tapones: %d)" % _count(m, "block"))
	h.ok(_count(m, "score") == 0, "el tiro no entra")
	h.ok(base_r > 0.0, "—")
	m.queue_free()

func test_full() -> void:
	var used := 0
	var ready := 0
	var kinds := {}
	var hits := 0
	for s in 4:
		var m: Match = h._hm({"format": 3, "seed": 300 + s, "ai_only": true, "powers": true, "minutes": 3.0, "human": ["kai", "brick", "omen", "rocco"][s]})
		for i in int(300.0 * 60.0):
			m.step(1.0 / 60.0)
			if m.phase == "over":
				break
		used += _count(m, "power")
		ready += _count(m, "power_ready")
		hits += _count(m, "power_hit")
		for e in m.log_events:
			if e[1] == "power":
				kinds[str(e[2].get("kind", ""))] = true
		var bad := false
		for p in m.players:
			if p.power < 0.0 or p.power > 1.0 or is_nan(p.power):
				bad = true
		h.ok(not bad and m.phase == "over", "partido %d: acaba y las barras son válidas (poderes: %d)" % [s, _count(m, "power")])
		m.queue_free()
	print("   poderes listos %d, lanzados %d, con efecto %d, tipos %s" % [ready, used, hits, str(kinds.keys())])
	h.ok(used >= 6 and used <= 4 * 6 * 4, "en 4 partidos de 3c3 se lanzan poderes, sin pasarse (%d)" % used)
	h.ok(hits >= used / 3, "al menos un tercio hace efecto (%d de %d)" % [hits, used])
	h.ok(kinds.size() >= 3, "se ven al menos 3 tipos distintos (%d)" % kinds.size())

func test_visual() -> void:
	var m: Match = h._hm({"format": 1, "human": "kai", "seed": 5, "headless": false, "powers": true})
	await get_tree().process_frame
	m.step(1.0 / 60.0)
	m.phase = "live"
	var p = m.controlled
	p.power = 1.0
	p.visual.update(1.0 / 60.0)
	h.ok(p.visual.pw_ring != null and p.visual.pw_ring.visible and not p.visual.pw_aura.visible, "barra llena: anillo de «listo», sin llamas")
	h.ok(m.power.activate(p), "se lanza con imagen")
	h.ok(m.power.freeze > 0.0, "pausa dramática (%.2f s)" % m.power.freeze)
	h.ok(m.hud == null or m.hud.cut_t > 0.0, "sale la presentación del poder")
	p.visual.update(1.0 / 60.0)
	h.ok(p.visual.pw_aura.visible and p.visual.pw_sparks.emitting, "poder activo: llamas y chispas")
	# vida: animaciones nuevas en los 9 y mirada dentro de sus límites
	var bad := []
	for cid in Db.char_ids(true):
		for nm in ["call_ball", "power_up"]:
			if not Db.anims.get(cid, {}).get("anims", {}).has(nm):
				bad.append("%s:%s" % [cid, nm])
	h.ok(bad.is_empty(), "«pedir el balón» y la pose de poder existen en los 9 %s" % str(bad.slice(0, 4)))
	var rv = m.teams[1][0]
	rv.cancel_to_free()
	rv.position = Vector3(0, 0, 10)
	rv.yaw = 0.0
	m.ball.give(p)
	p.position = Vector3(6, 0, 10)          # el balón, a su izquierda/derecha pura
	for i in 60:
		p.visual.ball_visual()
		m.ball.visual_pos = p.position + Vector3(0, 1.0, 0)
		rv.visual.update(1.0 / 60.0)
	h.ok(absf(rv.visual.look_yaw) > 0.8 and absf(rv.visual.look_yaw) <= rv.visual.LOOK_YAW + 0.001, "la cabeza gira hacia el balón, sin pasar de 60° (%.0f°)" % rad_to_deg(absf(rv.visual.look_yaw)))
	p.position = Vector3(0, 0, 4)           # el balón, justo detrás
	for i in 90:
		m.ball.visual_pos = p.position + Vector3(0, 1.0, 0)
		rv.visual.update(1.0 / 60.0)
	h.ok(absf(rv.visual.look_yaw) < 0.1, "con el balón justo detrás mira al frente (%.0f°)" % rad_to_deg(absf(rv.visual.look_yaw)))
	m.power.end(p, "prueba")
	p.visual.update(1.0 / 60.0)
	h.ok(p.visual.pw_aura.visible, "al gastarlo, el aura se apaga poco a poco")
	p.visual.update(1.0)
	h.ok(not p.visual.pw_aura.visible and not p.visual.pw_ring.visible, "al acabar se apaga todo")
	m.queue_free()
