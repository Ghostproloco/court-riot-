## Pruebas de la v0.4: vestuario, talentos, recompensas sin duplicados, migración del guardado,
## desafíos de la carrera y ejercicios guiados (cada uno con un acierto y un fallo jugados con la
## misma entrada táctil que usa la persona: VInput).
extends Node

var h          # nodo de pruebas principal (ok, _hm, _tick, _rel)

func run(host) -> void:
	h = host
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	print("== guardado v3: vestuario, talentos y recompensas únicas")
	test_save_v3()
	print("== carrera: contadores, victoria, derrota y recompensa única")
	test_career()
	print("== ejercicios guiados (acierto y fallo con entrada táctil)")
	test_drills()
	print("== símbolos: todos los caracteres de datos e interfaz tienen glifo")
	test_glyphs()
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
	Save.load_game()

func _fresh() -> void:
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	# (v0.13) estas pruebas son de antes de las monedas de inicio y del tope de nivel por la cuenta
	Save.data["coins"] = 0
	Save.data["profile"]["level"] = 10

# ------------------------------------------------------------------ guardado

func test_save_v3() -> void:
	var v2 := Save._migrate({"schema": 2, "coins": 500, "unlocked": ["kai", "rocco", "nova", "ghost", "brick"],
		"skills": {"pg_relampago": 2}})
	v2 = Save._sanitize(Save._merge(Save.defaults(), v2))
	h.ok(v2["schema"] == Save.SCHEMA and v2["coins"] == 500 and v2["outfits"] is Dictionary and v2["owned"] is Array and v2["granted"] is Array,
		"migración v2 -> actual conserva monedas y añade vestuario, talentos y recompensas")
	h.ok(int(v2["skills"].get("pg_relampago", 0)) == 2, "migración conserva las habilidades")
	_fresh()
	# vestuario
	var it := Db.item_id("kai", "top", "alt")
	h.ok(Db.items.has(it), "existe la camiseta alternativa de KAI")
	for cid in ["kai", "rocco", "nova", "ghost", "brick"]:
		var n := 0
		for slot in ["top", "bottom", "shoes", "acc"]:
			if Db.items.has(Db.item_id(cid, slot, "alt")):
				n += 1
		h.ok(n == 4, "%s tiene conjunto alternativo completo (4 prendas)" % cid)
	h.ok(Save.outfit("kai").get("top", "") == "base", "por defecto se lleva la ropa base")
	h.ok(not Save.equip_item(it), "no se equipa una prenda que no tienes")
	h.ok(not Save.buy_item(it), "sin monedas no se compra")
	Save.add_coins(400)
	h.ok(Save.buy_item(it) and Save.owns(it), "comprar prenda")
	var coins_after := int(Save.data["coins"])
	h.ok(not Save.buy_item(it) and int(Save.data["coins"]) == coins_after, "comprar otra vez no cobra dos veces")
	h.ok(Save.equip_item(it) and Save.outfit("kai")["top"] == "alt", "equipar prenda")
	Save.save_game()
	Save.load_game()
	h.ok(Save.outfit("kai")["top"] == "alt" and Save.owns(it), "el vestuario persiste tras guardar y cargar")
	h.ok(Save.equip_item(Db.item_id("kai", "top", "base")) and Save.outfit("kai")["top"] == "base", "volver a la base siempre es posible")
	# talentos
	_fresh()
	h.ok(Save.talent_points("kai") == 0, "nivel 1: sin puntos de talento")
	var tl: Array = Db.talents_for("kai")
	h.ok(tl.size() == 3, "3 talentos por posición")
	h.ok(not Save.add_talent("kai", tl[0]["id"]), "sin puntos no se asigna")
	Save.add_char_xp("kai", 100000)
	h.ok(Save.char_level("kai") == 10 and Save.talent_points("kai") == 4, "nivel 10: 4 puntos (niveles 2, 4, 6 y 8)")
	h.ok(Save.add_talent("kai", tl[0]["id"]) and Save.add_talent("kai", tl[0]["id"]), "dos rangos en el mismo talento")
	h.ok(not Save.add_talent("kai", tl[0]["id"]), "rango máximo 2")
	Save.add_talent("kai", tl[1]["id"])
	Save.add_talent("kai", tl[1]["id"])
	h.ok(not Save.add_talent("kai", tl[2]["id"]), "no se gastan más puntos de los que hay")
	var b := Save.talent_bonus("kai")
	var cap := int(Db.talents_doc.get("cap_per_attr", 4))
	var okcap := true
	for k in b.keys():
		var basev := int(Db.chars["kai"]["attr"].get(k, 50))
		if int(b[k]) > cap or basev + int(b[k]) > 99:
			okcap = false
	h.ok(okcap and not b.is_empty(), "bonificación con límite por atributo (+%d) y 99 (%s)" % [cap, str(b)])
	var m: Match = h._hm({"human": "kai", "format": 1})
	var me = m.controlled
	var k0: String = b.keys()[0]
	h.ok(absf(me.a(k0) - (int(Db.chars["kai"]["attr"][k0]) + int(b[k0])) / 100.0) < 0.001, "el talento cambia el atributo real en el partido (%s)" % k0)
	var rival = m.teams[1][0]
	h.ok(rival.attr_bonus.is_empty(), "la IA no tiene talentos")
	m.queue_free()
	Save.reset_talents("kai")
	h.ok(Save.talent_spent("kai") == 0 and Save.talent_points("kai") == 4, "reiniciar devuelve los puntos")
	# recompensas únicas
	_fresh()
	var g1 := Save.grant("career:prueba", {"coins": 100, "xp": 50, "items": [it]})
	var g2 := Save.grant("career:prueba", {"coins": 100, "xp": 50, "items": [it]})
	h.ok(g1["granted"] and not g2["granted"] and int(Save.data["coins"]) == 100 and Save.owns(it), "una recompensa se entrega una sola vez")
	Save.save_game()
	Save.load_game()
	h.ok(not Save.grant("career:prueba", {"coins": 100})["granted"], "tampoco tras reiniciar el juego")
	var c := int(Save.data["coins"])
	var g3 := Save.grant("match:1:2", {"coins": 20})
	var g4 := Save.grant("match:1:2", {"coins": 20})
	h.ok(g3["granted"] and not g4["granted"] and int(Save.data["coins"]) == c + 20, "un partido paga una vez aunque se muestre dos veces el resultado")

# ------------------------------------------------------------------ carrera

func _career(id: String, extra := {}) -> Match:
	var cfg := Career.match_cfg(id)
	cfg["headless"] = true
	cfg["seed"] = 3
	cfg.merge(extra, true)
	var m: Match = h._hm(cfg)
	return m

func test_career() -> void:
	_fresh()
	var cs: Array = Career.challenges()
	h.ok(Career.in_chapter("c1").size() == 5, "capítulo 1 con 5 desafíos")
	h.ok(Career.unlocked(0) and not Career.unlocked(1), "solo el primero está abierto al empezar")
	# c1_1: pase y desmarque
	var m := _career("c1_1")
	h.ok(m.scenario != null and m.teams[0].size() == 2 and m.teams[1].size() == 2, "desafío 1: 2 contra 2")
	var me = m.controlled
	var sc = m.scenario
	for i in 3:
		m._log("call", {"p": me.name, "ok": true, "cut": false})
		m.sim_time += 0.5
		m._log("gain", {"p": me.name, "how": "pass", "def": false})
	h.ok(int(sc.counters["recv_call"]) == 3, "recibir tras pedir cuenta (3)")
	m.sim_time += 10.0
	m._log("gain", {"p": me.name, "how": "pass", "def": false})
	h.ok(int(sc.counters["recv_call"]) == 3, "un pase sin haber pedido no cuenta")
	h.ok(not sc.done, "sin asistencias aún no se gana")
	me.stats["ast"] = 2
	sc.tick(0.1)
	sc._check()
	h.ok(sc.done and sc.won and m.phase == "over", "objetivos cumplidos: victoria y fin")
	h.ok(Career.is_done("c1_1") and Career.unlocked(1), "superado y se abre el desafío 2")
	var acc := Db.item_id(me.cid, "acc", "alt")
	h.ok(Save.owns(acc) and sc.reward_out.get("granted", false), "recompensa: accesorios alternativos")
	var coins := int(Save.data["coins"])
	m.queue_free()
	var m2 := _career("c1_1")
	m2.controlled.stats["ast"] = 2
	for i in 3:
		m2._log("call", {"p": m2.controlled.name, "ok": true})
		m2._log("gain", {"p": m2.controlled.name, "how": "pass"})
	h.ok(m2.scenario.won and not m2.scenario.reward_out.get("granted", true) and int(Save.data["coins"]) == coins, "repetir el desafío no vuelve a pagar")
	h.ok(int(Career.state("c1_1")["tries"]) == 2, "se cuentan los intentos")
	m2.queue_free()
	# derrota por pérdidas
	var m3 := _career("c1_1")
	for i in 3:
		m3._log("steal", {"d": m3.teams[1][0].name, "h": m3.controlled.name})
	h.ok(m3.scenario.done and not m3.scenario.won and "3 balones" in m3.scenario.why, "3 pérdidas: derrota con motivo (%s)" % m3.scenario.why)
	m3.queue_free()
	# c1_2: tiros forzados
	var m4 := _career("c1_2")
	h.ok(m4.teams[0].size() == 1 and m4.teams[1].size() == 1, "desafío 2: 1 contra 1")
	for i in 4:
		m4._log("shot", {"p": m4.controlled.name, "contest": 0.8, "make": false})
	h.ok(m4.scenario.done and not m4.scenario.won, "4 tiros forzados: derrota")
	m4.queue_free()
	# c1_3: defensa (aguantar) — el tiempo se acaba con empate y sin prórroga
	var m5 := _career("c1_3")
	h.ok(m5.rules.possession == 1 and m5.rules.no_overtime, "desafío 3: empieza el rival, sin prórroga")
	for i in 3:
		m5._log("block", {"b": m5.controlled.name, "s": m5.teams[1][0].name})
	m5.rules.running = true
	m5.rules.time_left = 0.01
	m5.rules.tick(0.05)
	h.ok(m5.phase == "over" and m5.scenario.won, "aguantar el tiempo con 3 recuperaciones: victoria (%s)" % m5.scenario.why)
	m5.queue_free()
	var m6 := _career("c1_3")
	m6.scenario.on_score({"shooter": m6.teams[1][0], "points": 3, "info": {}}, true)
	m6.scenario.on_score({"shooter": m6.teams[1][0], "points": 3, "info": {}}, true)
	m6.scenario.on_score({"shooter": m6.teams[1][1], "points": 3, "info": {}}, true)
	h.ok(m6.scenario.done and not m6.scenario.won, "el rival llega a 9: derrota")
	m6.queue_free()
	# c1_4: interior con ROCCO
	var m7 := _career("c1_4")
	h.ok(m7.controlled.cid == "rocco", "desafío 4: juegas con ROCCO")
	m7.queue_free()
	# sin personajes repetidos en un equipo aunque el elegido sea el de la posición pedida
	var sel0: String = Save.data["selected"]
	var dup_ok := true
	for cid in ["kai", "nova", "ghost", "brick", "rocco"]:
		Save.data["selected"] = cid
		for c in cs:
			var cfg := Career.match_cfg(c["id"])
			for key in ["roster0", "roster1"]:
				var r: Array = cfg.get(key, [])
				for x in r:
					if r.count(x) > 1:
						dup_ok = false
	Save.data["selected"] = sel0
	h.ok(dup_ok, "ningún desafío repite personaje dentro de un equipo")
	# c1_5: partido final jugado de verdad (solo IA) hasta el final
	var m8 := _career("c1_5", {"ai_only": false})
	var t := 0.0
	while m8.phase != "over" and t < 400.0:
		m8.step(1.0 / 60.0)
		t += 1.0 / 60.0
	h.ok(m8.phase == "over" and m8.scenario.done, "desafío 5 (partido a 11): termina con resultado (%s)" % m8.scenario.why)
	if not m8.scenario.done:
		print("    c1_5: fase %s marcador %s tiempo %.1f prórroga %s" % [m8.phase, str(m8.rules.score), m8.rules.time_left, str(m8.rules.overtime)])
	h.ok(m8.teams[0].size() == 3 and m8.teams[1].size() == 3, "desafío 5: 3 contra 3")
	m8.queue_free()

# ------------------------------------------------------------------ ejercicios

func _drill(id: String, cid := "kai") -> Match:
	VInput.clear()
	var m: Match = h._hm({"mode": "drill", "drill": id, "human": cid, "drive_input": true, "no_skills": true, "seed": 7})
	return m

func _wait(m: Match, cond: Callable, max_secs := 6.0) -> bool:
	for i in int(max_secs * 60.0):
		if cond.call():
			return true
		h._tick(m)
	return cond.call()

## Toca un botón como un dedo: pulsar, mantener `secs` (tiempo real simulado) y soltar.
func _tap(m: Match, btn: String, secs := 0.06) -> void:
	VInput.press(btn)
	h._tick(m, maxi(1, int(secs * 60.0)))
	h._rel(btn, secs)
	h._tick(m, 1)

func _stick_to(m: Match, p, target: Vector3) -> void:
	var d: Vector3 = target - p.position
	VInput.stick = Vector2(d.x, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector2.ZERO

func _rep_done(m: Match, n0: int) -> bool:
	return m.scenario.tries > n0

func _result(m: Match, what: String, want_ok: bool) -> void:
	var sc = m.scenario
	var good: bool = sc.tries > 0 and sc.feedback_ok == want_ok
	h.ok(good, "%s: %s" % [what, sc.feedback if sc.feedback != "" else "(sin respuesta)"])
	print("    · %s → %s" % [what, sc.feedback])

func _next_rep(m: Match) -> void:
	VInput.stick = Vector2.ZERO
	VInput.clear()
	h._tick(m, int((Drill.PAUSE + 0.1) * 60.0))

func test_drills() -> void:
	_fresh()
	# FINTA ------------------------------------------------------------
	var m := _drill("finta")
	var sc = m.scenario
	var me = m.controlled
	h.ok(sc is Drill and me.has_ball and sc.active, "finta: preparado con balón")
	h._tick(m, 20)
	_tap(m, "shoot", 0.07)                       # finta
	h._tick(m, 10)
	VInput.press("shoot")                        # y tiro
	h._tick(m, 25)
	h._rel("shoot", 0.45)
	_wait(m, func(): return sc.tries > 0, 3.0)
	_result(m, "finta + tiro", true)
	_next_rep(m)
	VInput.press("shoot")                        # tiro mantenido sin finta
	h._tick(m, 28)
	h._rel("shoot", 0.48)
	_wait(m, func(): return sc.tries > 1, 3.0)
	_result(m, "tiro sin fintar", false)
	h.ok("TIRAR" in sc.feedback and "0,17" in sc.feedback, "el fallo explica la duración del toque")
	m.queue_free()
	# PASE ------------------------------------------------------------
	m = _drill("pase")
	sc = m.scenario
	me = m.controlled
	h._tick(m, 10)
	_stick_to(m, me, sc.s["open"].position)
	_tap(m, "pass")
	VInput.stick = Vector2.ZERO
	_wait(m, func(): return sc.tries > 0, 2.0)
	_result(m, "pase al libre", true)
	_next_rep(m)
	_stick_to(m, me, sc.s["covered"].position)
	_tap(m, "pass")
	VInput.stick = Vector2.ZERO
	_wait(m, func(): return sc.tries > 1, 2.0)
	_result(m, "pase al marcado", false)
	m.queue_free()
	# PANTALLA ---------------------------------------------------------
	m = _drill("pantalla")
	sc = m.scenario
	me = m.controlled
	var rival = sc.rival
	var mate = sc.mate
	# colocarse pegado al defensor, en el lado por el que saldrá el compañero (hacia el aro y hacia mí)
	var spot: Vector3 = rival.position + Vector3(signf(me.position.x) * 0.72, 0, -0.25)
	_wait(m, func():
		_stick_to(m, me, spot)
		return me.position.distance_to(spot) < 0.25, 4.0)
	VInput.stick = Vector2.ZERO
	h._tick(m, 12)
	_tap(m, "pass")                               # PANTALLA
	_wait(m, func(): return sc.tries > 0, 4.0)
	_result(m, "pantalla junto al defensor", true)
	print("      (dist pantalla %.2f m)" % float(sc.s.get("dist", -1.0)))
	_next_rep(m)
	h._tick(m, 6)
	_tap(m, "pass")                               # pantalla lejos (en su sitio)
	_wait(m, func(): return sc.tries > 1, 5.0)
	_result(m, "pantalla lejos del defensor", false)
	m.queue_free()
	# CORTE ------------------------------------------------------------
	m = _drill("corte")
	sc = m.scenario
	me = m.controlled
	h._tick(m, 20)
	VInput.stick = Vector2(-signf(me.position.x) * 0.6, -0.8).normalized()
	_tap(m, "action")                             # CORTE
	_wait(m, func():
		_stick_to(m, me, Vector3(0, 0, 1.2))
		return sc.tries > 0, 4.0)
	VInput.stick = Vector2.ZERO
	_result(m, "corte hacia el aro", true)
	_next_rep(m)
	h._tick(m, 20)
	_tap(m, "shoot")                              # PEDIR sin cortar
	_wait(m, func(): return sc.tries > 1, 4.0)
	_result(m, "pedir sin cortar", false)
	m.queue_free()
	# REBOTE -----------------------------------------------------------
	m = _drill("rebote")
	sc = m.scenario
	me = m.controlled
	var st := {"rim": false, "jumped": false, "box": false}
	m.ball.rim_hit.connect(func(_s): st["rim"] = true)
	_wait(m, func():
		var b: Ball = m.ball
		# (v0.16) el rival bloquea el rebote: mientras el balón vuela, mantener BLOQUEAR para ganar la posición
		if not st["rim"] and b.state == Ball.S.SHOT and not st["box"]:
			VInput.press("pass")
			st["box"] = true
		if st["rim"] and st["box"] and VInput.is_held("pass"):
			VInput.release("pass")
		if st["rim"] and b.state == Ball.S.SHOT:
			# dónde estará el balón cuando baje a 2,5 m (altura de alcance al saltar; tiro parabólico)
			var dy: float = b.position.y - 2.5
			var tt: float = (b.vel.y + sqrt(maxf(0.0, b.vel.y * b.vel.y + 2.0 * 9.8 * dy))) / 9.8
			var land := Vector3(b.position.x + b.vel.x * tt, 0, b.position.z + b.vel.z * tt)
			_stick_to(m, me, land)
			if not st["jumped"] and b.vel.y < 0.0 and tt < 0.42 and me.dist_to_point(land) < 0.8:
				VInput.press("shoot")
				h._rel("shoot", 0.05)
				st["jumped"] = true
		return sc.tries > 0, 6.0)
	VInput.stick = Vector2.ZERO
	VInput.release("pass")
	_result(m, "rebote saltando con el balón bajando", true)
	_next_rep(m)
	_wait(m, func(): return sc.tries > 1, 7.0)       # no hago nada
	_result(m, "rebote sin saltar", false)
	m.queue_free()
	# POSICIÓN (KAI: cambio de mano) ----------------------------------
	m = _drill("posicion", "kai")
	sc = m.scenario
	me = m.controlled
	rival = sc.rival
	_wait(m, func():
		_stick_to(m, me, rival.position)
		return me.dist_to(rival) < 1.4, 3.0)
	var side := 1.0 if me.position.x >= rival.position.x else -1.0
	_tap(m, "action")                             # REGATE
	_wait(m, func():
		# ataca el hueco: en diagonal por el lado del cambio, luego al aro
		var tgt := Vector3(rival.position.x + side * 1.6, 0, rival.position.z - 1.2) if me.position.z > rival.position.z - 0.3 else Vector3(0, 0, 0.8)
		_stick_to(m, me, tgt)
		VInput.press("sprint") if not VInput.is_held("sprint") else null
		if OS.get_environment("DBG") != "" and Engine.get_physics_frames() % 1 == 0 and int(m.sim_time * 60) % 6 == 0:
			print("      t=%.2f me=%s (%.2f) rival=%s (%.2f) st=%s rst=%s" % [m.sim_time, me.position, me.dist_rim(), rival.position, rival.dist_rim(), me.state, rival.state])
		return sc.tries > 0, 3.0)
	VInput.release("sprint")
	VInput.stick = Vector2.ZERO
	_result(m, "base: regate cerca del defensor y salida", true)
	_next_rep(m)
	h._tick(m, 5)
	_tap(m, "action")                             # regate y me quedo quieto
	_wait(m, func(): return sc.tries > 1, 3.0)
	_result(m, "base: regate sin atacar el hueco", false)
	m.queue_free()
	# POSICIÓN (resto de posiciones) -------------------------------
	_pos_sg()
	_pos_sf()
	_pos_pf()
	_pos_c()
	# completar un ejercicio entrega la recompensa una vez
	m = _drill("pase")
	sc = m.scenario
	var c0 := int(Save.data["coins"])
	sc.ok_count = sc.goal - 1
	sc._ok("prueba")
	h.ok(sc.done and sc.won and int(Save.data["coins"]) == c0 + int(Db.drills_doc["reward"]["coins"]), "ejercicio completado: recompensa")
	m.queue_free()
	m = _drill("pase")
	m.scenario.ok_count = m.scenario.goal - 1
	m.scenario._ok("prueba")
	h.ok(int(Save.data["coins"]) == c0 + int(Db.drills_doc["reward"]["coins"]), "repetirlo no vuelve a pagar")
	m.queue_free()
	VInput.stick = Vector2.ZERO
	VInput.clear()

func _pos_sg() -> void:
	var m := _drill("posicion", "nova")
	var sc = m.scenario
	var me = m.controlled
	h.ok(sc.title.contains("RECIBIR"), "escolta: recibir y tirar")
	h._tick(m, 10)
	_tap(m, "shoot")                                  # PEDIR
	_wait(m, func(): return me.has_ball, 2.5)
	h._tick(m, 8)
	VInput.press("shoot")
	h._tick(m, 28)
	h._rel("shoot", 0.47)
	_wait(m, func(): return sc.tries > 0, 2.0)
	_result(m, "escolta: recibir y tirar rápido", true)
	_next_rep(m)
	_tap(m, "shoot")
	_wait(m, func(): return sc.tries > 1, 4.0)            # recibe y no tira
	_result(m, "escolta: recibir y esperar", false)
	m.queue_free()

func _pos_sf() -> void:
	var m := _drill("posicion", "ghost")
	var sc = m.scenario
	var me = m.controlled
	var rival = sc.rival
	# (v0.5) el giro es un regate: acercarse al defensor y REGATE con el joystick hacia el lado del balón
	_wait(m, func():
		_stick_to(m, me, rival.position)
		return me.dist_to(rival) < 1.6, 3.0)
	var bs: Vector3 = me.ball_side()
	var gb: Vector3 = (bs - me.drib_basis()[0]).normalized()    # (v0.6) diagonal atrás del lado del balón
	VInput.stick = Vector2(gb.x, gb.z)
	_tap(m, "action")
	_wait(m, func(): return sc.tries > 0, 2.0)
	VInput.stick = Vector2.ZERO
	_result(m, "alero: giro junto al defensor (joystick en diagonal atrás, lado del balón)", true)
	_next_rep(m)
	h._tick(m, 10)
	_tap(m, "action")                                 # parado y lejos (2,4 m): no lo deja atrás
	_wait(m, func(): return sc.tries > 1, 1.0)
	_result(m, "alero: regate lejos del defensor", false)
	_next_rep(m)
	_wait(m, func():
		_stick_to(m, me, rival.position)
		return me.dist_to(rival) < 1.6, 3.0)
	var f: Vector3 = me.drib_basis()[0]
	VInput.stick = Vector2(-bs.x, -bs.z)              # hacia la mano libre: sale un crossover
	_tap(m, "action")
	_wait(m, func(): return sc.tries > 2, 1.0)
	VInput.stick = Vector2.ZERO
	_result(m, "alero: joystick hacia la mano libre (explica el ángulo)", false)
	h.ok(sc.feedback.contains("°") and sc.feedback.contains("Giro"), "el fallo dice el ángulo usado y el que hace falta")
	m.queue_free()

func _pos_pf() -> void:
	var m := _drill("posicion", "brick")
	var sc = m.scenario
	var me = m.controlled
	VInput.press("sprint")
	var st := {"pressed": false}
	_wait(m, func():
		_stick_to(m, me, Vector3(0, 0, 0))
		if not st["pressed"] and me.can_dunk(me.dist_rim()) and me.approaching_rim():
			VInput.press("shoot")
			h._rel("shoot", 0.1)
			st["pressed"] = true
		return sc.tries > 0, 4.0)
	VInput.release("sprint")
	VInput.stick = Vector2.ZERO
	_result(m, "ala-pívot: mate en carrera", true)
	_next_rep(m)
	h._tick(m, 6)
	VInput.press("shoot")                             # tiro desde lejos
	h._tick(m, 28)
	h._rel("shoot", 0.47)
	_wait(m, func(): return sc.tries > 1, 2.0)
	_result(m, "ala-pívot: tiro lejano en vez de mate", false)
	m.queue_free()

func _pos_c() -> void:
	var m := _drill("posicion", "rocco")
	var sc = m.scenario
	var me = m.controlled
	h._tick(m, 6)
	_tap(m, "action")                                 # ESPALDAS
	h._tick(m, 40)
	VInput.press("shoot")                             # GANCHO
	h._tick(m, 4)
	h._rel("shoot", 0.07)
	_wait(m, func(): return sc.tries > 0, 3.0)
	_result(m, "pívot: espaldas y gancho", true)
	_next_rep(m)
	h._tick(m, 6)
	VInput.press("shoot")                             # tira de cara
	h._tick(m, 28)
	h._rel("shoot", 0.47)
	_wait(m, func(): return sc.tries > 1, 2.5)
	_result(m, "pívot: tirar sin ponerse de espaldas", false)
	m.queue_free()


## Anton y Barlow no traen flechas ni símbolos; en la web no hay fuentes del
## sistema y salían cuadrados. Cada carácter de los datos y de la interfaz debe
## estar en la fuente principal o en uno de sus respaldos (Db._font_fallbacks).
func test_glyphs() -> void:
	var files: Array[String] = []
	for dir in ["res://data", "res://scripts/ui", "res://scripts/match", "res://scripts/core"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".json") or f.ends_with(".gd"):
				files.append(dir + "/" + f)
	var chars := {}
	for path in files:
		var txt := FileAccess.get_file_as_string(path)
		for i in txt.length():
			var c := txt.unicode_at(i)
			if c > 126:
				chars[c] = true
	for path in Db.UI_FONTS:
		var font: Font = load(path)
		var missing := ""
		for c in chars:
			var ok := font.has_char(c)
			for fb in font.fallbacks:
				ok = ok or fb.has_char(c)
			if not ok:
				missing += String.chr(c)
		h.ok(font.fallbacks.size() == Db.SYMBOL_FONTS.size() and missing == "",
			"%s cubre %d caracteres no ASCII (faltan: «%s»)" % [path.get_file(), chars.size(), missing])
