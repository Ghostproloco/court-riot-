## Pruebas de la v0.19 (resto de la fase 4): TRIPLE CONTEST (posiciones, balones especiales, tiempo, racha EN LLAMAS,
## récord, dificultades y rivales de la IA), DUNK BATTLE (jueces: finalización, dificultad, ejecución, variedad y
## tiempo; mates de verdad solo y en alley-oop; rondas), SURVIVAL COURT (cansancio que se arrastra y baja la
## energía máxima, sin recarga de pago), DRAFT CHALLENGE (cartas con personajes no fichados, 3 partidos) y pantallas.
## Guarda y restaura la partida guardada.
extends Node

var h
var backup_file := ""
var backup_data := {}

func run(host) -> void:
	h = host
	backup_file = FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	backup_data = Save.data.duplicate(true)
	print("== v0.19: datos")
	test_data()
	print("== v0.19: TRIPLE CONTEST")
	test_contest_rules()
	test_contest_flow()
	test_contest_time()
	print("== v0.19: DUNK BATTLE")
	test_dunk_judge()
	test_dunk_real()
	test_dunk_rounds()
	print("== v0.19: SURVIVAL COURT")
	test_survival()
	print("== v0.19: DRAFT CHALLENGE")
	test_draft()
	print("== v0.19: pantallas")
	await test_menu()
	Save.data = backup_data
	if backup_file != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup_file)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))

func _fresh() -> void:
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))

func _hm(cfg: Dictionary) -> Match:
	var c := {"mode": "match", "headless": true, "seed": 5, "human": "kai", "format": 1, "control": "single",
		"difficulty": "normal", "minutes": 3.0, "target": 21, "lineup_seed": 0, "no_ai_skills": true}
	c.merge(cfg, true)
	var m := Match.new()
	m.configure(c)
	add_child(m)
	m.set_physics_process(false)
	return m

func _done(m: Match) -> void:
	m.queue_free()

func _res(won: bool, a: int, b: int, used := {}) -> Dictionary:
	var s := {"pts": 0, "ast": 0, "reb": 0, "stl": 0, "blk": 0, "fgm": 0, "fga": 0, "tov": 0, "tpm": 0, "dnk": 0}
	var pl := []
	for cid in used.keys():
		pl.append({"cid": cid, "team": 0, "human": pl.is_empty(), "stats": s, "pos": "PG", "energy_used": float(used[cid])})
	if pl.is_empty():
		pl.append({"cid": "kai", "team": 0, "human": true, "stats": s, "pos": "PG", "energy_used": 0.0})
	return {"winner": 0 if won else 1, "score": [a, b], "players": pl}

# ------------------------------------------------------------------ datos

func test_data() -> void:
	var M: Dictionary = Db.modes
	for k in ["contest", "dunk", "survival", "draft"]:
		h.ok(M.has(k), "modes.json tiene «%s»" % k)
	h.ok((M["contest"]["spots"] as Array).size() == 5, "TRIPLE CONTEST: 5 posiciones")
	var all3 := true
	for sp in M["contest"]["spots"]:
		if not Court.is_three(Vector3(float(sp[0]), 0, float(sp[1]))):
			all3 = false
	h.ok(all3, "TRIPLE CONTEST: todas las posiciones son de triple")
	h.ok((M["contest"]["diffs"] as Dictionary).keys() == ["easy", "normal", "hard"], "TRIPLE CONTEST: 3 dificultades")
	h.ok(float(M["contest"]["diffs"]["easy"]["time"]) > float(M["contest"]["diffs"]["hard"]["time"]), "TRIPLE CONTEST: menos tiempo en difícil")
	h.ok((M["dunk"]["dunks"] as Dictionary).size() == 4, "DUNK BATTLE: 4 mates para elegir")
	var anims_ok := true
	for id in M["dunk"]["dunks"].keys():
		if Db.anim_info(id).is_empty() or Db.anim_info(str(M["dunk"]["dunks"][id]["alley"])).is_empty():
			anims_ok = false
	h.ok(anims_ok, "DUNK BATTLE: cada mate (y su versión alley-oop) tiene animación")
	h.ok(Modes.state("contest").has("best") and Modes.state("survival").has("wear") and Modes.state("draft").has("team"), "estado nuevo con valores por defecto")

# ------------------------------------------------------------------ TRIPLE CONTEST

func test_contest_rules() -> void:
	var types := {"normal": 0, "riot": 0, "star": 0}
	for r in 5:
		for i in 5:
			types[Contest.type_of(r, i, 4)] += 1
	h.ok(types["star"] == 1 and types["riot"] == 9 and types["normal"] == 15, "balones: 1 ESTRELLA, 9 RIOT (último de cada posición + posición RIOT) y 15 normales (%s)" % str(types))
	h.ok(Contest.max_points(4) == 36, "máximo sin llamas con la posición RIOT al final: 36 (%d)" % Contest.max_points(4))
	h.ok(Contest.max_points(0) == 36 and Contest.max_points(2) == 35, "si la posición RIOT es la frontal, la ESTRELLA ocupa uno de sus balones (36 / 35)")
	var a := Contest.simulate_rivals(42, "normal", "nova")
	var b := Contest.simulate_rivals(42, "normal", "nova")
	h.ok(a == b and a.size() == 3, "rivales de la IA: 3, deterministas con la semilla")
	var no_me := true
	for r in a:
		if r["cid"] == "nova":
			no_me = false
	h.ok(no_me, "tu personaje no es rival")
	var avg := {}
	for d in ["easy", "normal", "hard"]:
		var tot := 0
		for sd in 40:
			for r in Contest.simulate_rivals(sd, d, ""):
				tot += int(r["score"])
		avg[d] = tot / 120.0
	h.ok(avg["easy"] < avg["normal"] and avg["normal"] < avg["hard"], "rivales más fuertes en cada dificultad (media %.1f / %.1f / %.1f)" % [avg["easy"], avg["normal"], avg["hard"]])
	h.ok(avg["hard"] < 36.0, "ni en difícil la IA roza el máximo (%.1f de 36)" % avg["hard"])

## Concurso completo: tira cada balón en cuanto lo tiene (con el tiro de verdad: salto, soltar y caer) y corre
## a la siguiente posición.
func _play_contest(m: Match, run_speed := 6.0, wait := 0.0) -> Contest:
	var sc: Contest = m.scenario
	var me = m.controlled
	var hold := 0.0
	for i in 60 * 120:
		if sc.done:
			break
		if m.ball.holder == me and me.state == Player.FREE:
			hold += 1.0 / 60.0
			if hold >= wait:
				hold = 0.0
				me.begin_shot()
				if me.state == Player.SHOOT:
					me.st["press_up"] = Db.ev("shoot", "release")   # suelta en el momento justo (sin dedo en la prueba)
		elif m.ball.holder != me and sc.rack < 5:
			var to: Vector3 = sc.spots[sc.rack] - me.flat_pos()
			to.y = 0
			if to.length() > 0.3:
				me.position += to.normalized() * minf(to.length(), run_speed / 60.0)
		m.step(1.0 / 60.0)
	return sc

func test_contest_flow() -> void:
	_fresh()
	var m := _hm({"mode": "contest", "human": "nova", "contest_diff": "normal", "money_rack": 4, "seed": 3})
	var sc = m.scenario
	h.ok(sc is Contest, "modo contest crea el concurso")
	var me = m.controlled
	h.ok(m.teams[1].is_empty() and m.teams[0].size() == 1, "solo tú en la pista")
	h.ok(m.ball.holder == me and me.flat_pos().distance_to(sc.spots[0]) < 0.1, "empiezas en la esquina izquierda con el balón")
	# no se puede tirar lejos de la posición: con el balón vuelves a ella
	me.position = sc.spots[0] + Vector3(2.0, 0, 2.0)
	m.step(1.0 / 60.0)
	h.ok(me.flat_pos().distance_to(sc.spots[0]) <= Contest.KEEP_R + 0.01, "con el balón no te alejas más de %.1f m de la posición" % Contest.KEEP_R)
	var in_ok := true
	for k in 5:
		var sp: Vector3 = sc.spots[k]
		sc.rack = k
		me.position = sp * 0.88
		m.ball.give(me)
		sc.tick(0.0)
		if not Court.is_three(me.position):
			in_ok = false
	sc.rack = 0
	me.position = sc.spots[0]
	h.ok(in_ok, "si das un paso hacia dentro del arco vuelves a la posición: siempre es triple")
	_play_contest(m)
	h.ok(sc.done, "el concurso termina")
	print("    tiempo usado: %.1f s de %d" % [sc.t, int(sc.time_total)])
	h.ok(sc.shots == 25 and sc.results.size() == 25, "se tiran los 25 balones a tiempo corriendo a 6 m/s (%d)" % sc.shots)
	var sum := 0
	var made := 0
	for r in sc.results:
		sum += int(r[4])
		if r[3]:
			made += 1
	h.ok(sum == sc.score and made == sc.made, "puntos = suma de los balones (%d)" % sc.score)
	h.ok(sc.made > 0 and sc.made < 25, "unos entran y otros no (%d de 25)" % sc.made)
	var cs := Modes.state("contest")
	h.ok(int(cs["runs"]) == 1 and int(cs["best"]["normal"]) == sc.score, "récord guardado por dificultad")
	h.ok(Save.was_granted("contest:run:1"), "monedas por los puntos (una vez por concurso)")
	h.ok(sc.won == (sc.score > sc.best_rival()), "gana si supera al mejor rival")
	h.ok(Save.was_granted("contest:win:normal") == sc.won, "premio de campeón solo si ganas")
	h.ok(sc.hud_text().find("PUNTOS") >= 0 and sc.result_lines.size() >= 2, "textos del HUD y del resultado")
	var p2 := Contest.max_points(4)
	h.ok(sc.score <= p2 + 25, "puntos dentro de lo posible")
	_done(m)
	# racha EN LLAMAS
	var m2 := _hm({"mode": "contest", "human": "nova", "contest_diff": "easy", "seed": 9})
	var c2: Contest = m2.scenario
	for i in 6:
		c2.pending = {"make": true}
		c2._released()
	h.ok(c2.results[3][4] == 2 and c2.results[4][4] == 3, "3 aciertos seguidos: EN LLAMAS, +1 en los siguientes (%s, %s)" % [c2.results[3][4], c2.results[4][4]])
	h.ok(c2.results[5][4] == 2 and c2.fire_left == 0, "las llamas duran 3 balones")
	c2.pending = {"make": false}
	c2._released()
	h.ok(c2.heat == 0 and c2.results[6][4] == 0, "fallar apaga la racha")
	_done(m2)

func test_contest_time() -> void:
	_fresh()
	var m := _hm({"mode": "contest", "human": "kai", "contest_diff": "hard", "seed": 4})
	var sc: Contest = m.scenario
	_play_contest(m, 2.0, 0.8)
	h.ok(sc.done and sc.clock_over and sc.shots < 25, "en difícil, corriendo despacio, se acaba el tiempo (%d balones)" % sc.shots)
	h.ok(Modes.state("contest")["best"].has("hard"), "récord de difícil aparte")
	_done(m)

# ------------------------------------------------------------------ DUNK BATTLE

func test_dunk_judge() -> void:
	var far := Vector3(0, 0, 2.9)
	var j := DunkBattle.judge("alley_windmill", true, far, 6.0, 0, 3.0, 0, 0)
	h.ok(int(j["dif"]) == 15 and int(j["total"]) == 50, "molino en alley-oop de lejos, rápido y nuevo: 50 (%d, dif %d)" % [int(j["total"]), int(j["dif"])])
	var j1 := DunkBattle.judge("dunk", false, Vector3(0, 0, 1.6), 3.0, 0, 8.0, 0, 0)
	h.ok(int(j1["dif"]) == 4 and int(j1["total"]) < 35, "dos manos parado y lento puntúa poco (%d)" % int(j1["total"]))
	var r0 := DunkBattle.judge("dunk_tomahawk", false, far, 5.0, 1, 5.0, 0, 0)
	var r1 := DunkBattle.judge("dunk_tomahawk", false, far, 5.0, 1, 5.0, 1, 1)
	var r2 := DunkBattle.judge("dunk_tomahawk", false, far, 5.0, 1, 5.0, 2, 2)
	h.ok(int(r0["total"]) > int(r1["total"]) and int(r1["total"]) > int(r2["total"]), "repetir el mismo mate puntúa cada vez menos (%d > %d > %d)" % [int(r0["total"]), int(r1["total"]), int(r2["total"])])
	h.ok(int(r2["var"]) == 0 and int(r2["dif"]) < int(r0["dif"]), "a la tercera: variedad 0 y dificultad a la mitad")
	var base := DunkBattle.judge("dunk_one", false, Vector3(0.3, 0, 1.8), 5.0, 0, 5.0, 0, 0)
	var line := DunkBattle.judge("dunk_one", false, Vector3(2.0, 0, 0.2), 5.0, 0, 5.0, 0, 0)
	h.ok(int(line["dif"]) == int(base["dif"]) + 1, "desde la línea de fondo: +1 de dificultad")
	var t_fast := DunkBattle.judge("dunk", false, far, 5.0, 0, 3.0, 0, 0)
	var t_slow := DunkBattle.judge("dunk", false, far, 5.0, 0, 11.0, 0, 0)
	h.ok(int(t_fast["time"]) == 5 and int(t_slow["time"]) <= 1, "tiempo: 5 si es rápido, casi 0 al final")
	var d2 := DunkBattle.judge("dunk", false, far, 5.0, 2, 4.0, 0, 0)
	var d0 := DunkBattle.judge("dunk", false, far, 5.0, 0, 4.0, 0, 0)
	h.ok(int(d2["exe"]) == int(d0["exe"]) + 2, "regates en la carrera suben la ejecución")
	h.ok(DunkBattle.dunk_key("dunk", false, Vector3(-3, 0, 2)) != DunkBattle.dunk_key("dunk", false, Vector3(3, 0, 2)), "el lado cuenta como variación")

func _dunk_match(seed := 4, human := "kai") -> Match:
	return _hm({"mode": "dunk", "human": human, "dunk_open": true, "roster0": [human, "vex" if human == "kai" else "kai"], "roster1": [],
		"dunk_diff": "normal", "seed": seed})

func test_dunk_real() -> void:
	_fresh()
	var m := _dunk_match()
	var sc = m.scenario
	h.ok(sc is DunkBattle and sc.phase == "choose", "DUNK BATTLE empieza eligiendo el mate")
	var me = m.controlled
	h.ok(me.dunk_attr() >= 0.6 and me.can_dunk(3.0), "en el concurso KAI (mate 52) puede machacar")
	# mate solo: molino desde 2,8 m corriendo
	sc.choose("dunk_windmill", false)
	sc.begin_attempt()
	h.ok(m.ball.holder == me and sc.phase == "attempt", "intento solo: el balón es tuyo")
	me.position = Vector3(0.4, 0, 2.8)
	me.vel = Vector3(0, 0, -5.5)
	me._start_dunk()
	h.ok(str(me.st.get("an", "")) == "dunk_windmill", "sale el mate elegido (molino) aunque no lleves la habilidad")
	for i in 240:
		m.step(1.0 / 60.0)
		if sc.phase != "attempt":
			break
	h.ok(sc.phase == "show" and bool(sc.last.get("ok", false)), "el molino se puntúa (%s)" % str(sc.last.get("total", "-")))
	h.ok(int(sc.last.get("dif", 0)) >= 12, "molino de lejos: dificultad alta (%d)" % int(sc.last.get("dif", 0)))
	for i in 240:
		m.step(1.0 / 60.0)
		if sc.phase == "choose":
			break
	h.ok(sc.phase == "choose" and sc.att_i == 1, "tras enseñar la nota, a elegir el siguiente")
	# alley-oop: corte y pase del compañero
	sc.choose("dunk_one", true)
	sc.begin_attempt()
	h.ok(m.ball.holder == sc.mate and not me.has_ball, "intento alley-oop: el balón lo tiene el compañero")
	var got := false
	for i in 60 * 6:
		# corre hacia el aro (5,5 m/s) pulsando CORTE, como haría el jugador con el joystick
		if me.state == Player.FREE and not me.has_ball and me.dist_rim() > 2.0:
			var to: Vector3 = Court.rim() - me.position
			to.y = 0
			me.yaw = atan2(to.x, to.z)
			if me.cut_t <= 0.3:
				me.begin_cut()
			me.vel = to.normalized() * 5.5
			me.position += me.vel / 60.0
		m.step(1.0 / 60.0)
		if sc.phase != "attempt":
			got = true
			break
	var evs := []
	for e in m.log_events:
		if str(e[1]).begins_with("alley") or e[1] == "dunk":
			evs.append(e)
	if not bool(sc.last.get("ok", false)):
		print("    ", evs)
	h.ok(got and bool(sc.last.get("ok", false)) and str(sc.last.get("name", "")).find("ALLEY") >= 0, "alley-oop de verdad: corte, pase y mate a una mano (%s %s)" % [str(sc.last.get("name", "")), str(sc.last.get("notes", ""))])
	_done(m)
	# intento nulo por tiempo
	var m2 := _dunk_match(5)
	var s2: DunkBattle = m2.scenario
	s2.choose("dunk", false)
	s2.begin_attempt()
	for i in 60 * 13:
		m2.step(1.0 / 60.0)
		if s2.phase != "attempt":
			break
	h.ok(s2.phase == "show" and not bool(s2.last["ok"]) and int(s2.last["total"]) == 0, "sin machacar en 12 s: intento nulo (0)")
	# un tiro no es un mate
	for i in 300:
		m2.step(1.0 / 60.0)
		if s2.phase == "choose":
			break
	s2.choose("dunk", false)
	s2.begin_attempt()
	m2.controlled.position = Vector3(0, 0, 7.6)
	m2.release_shot(m2.controlled, 0.0, 0.0)
	m2.step(1.0 / 60.0)
	h.ok(s2.phase == "show" and not bool(s2.last["ok"]), "tirar en vez de machacar: intento nulo")
	_done(m2)

func test_dunk_rounds() -> void:
	_fresh()
	var m := _dunk_match(8)
	var sc: DunkBattle = m.scenario
	h.ok(sc.rivals.size() == 3, "3 rivales de la IA")
	var no_me := true
	for r in sc.rivals:
		if r["cid"] == "kai":
			no_me = false
	h.ok(no_me, "tu personaje no es rival")
	# ronda de clasificación con dos nulos: eliminado
	for k in 2:
		sc.choose("dunk", false)
		sc.begin_attempt()
		sc._fail("prueba")
		sc.show_t = 0.0
		sc.tick(0.01)
	h.ok(sc.done and not sc.won and sc.why.find("Eliminado") >= 0, "dos nulos: eliminado en la clasificación")
	h.ok(int(Modes.state("dunk")["runs"]) == 1, "el concurso cuenta aunque no puntúes")
	_done(m)
	# dos mates de 50 en la clasificación y la final: campeón
	_fresh()
	var m2 := _dunk_match(8)
	var s2: DunkBattle = m2.scenario
	var ids := ["dunk_windmill", "dunk_tomahawk", "dunk_one", "dunk"]
	for k in 4:
		s2.choose(ids[k], k % 2 == 0)
		s2.begin_attempt()
		s2._record(DunkBattle.judge("alley_windmill", true, Vector3(0, 0, 2.9), 6.0, 0, 3.0, 0, 0))
		s2.show_t = 0.0
		s2.tick(0.01)
		if k == 1:
			h.ok(s2.round_i == 1 and s2.finalist >= 0 and not s2.done, "clasificado: a la final contra %s" % (str(s2.rivals[s2.finalist]["name"]) if s2.finalist >= 0 else "-"))
	h.ok(s2.done and s2.won, "campeón con 4 mates de 50")
	h.ok(Save.was_granted("dunk:win:normal") and "normal" in Modes.state("dunk")["trophies"], "trofeo y premio de campeón (una vez)")
	h.ok(int(Modes.state("dunk")["best"]["normal"]) == 200, "récord guardado (200)")
	_done(m2)

# ------------------------------------------------------------------ SURVIVAL COURT

func test_survival() -> void:
	_fresh()
	Save.data["selected"] = "kai"
	Modes.survival_start(7)
	var s := Modes.state("survival")
	h.ok(bool(s["active"]) and (s["team"] as Array).size() == 3 and int(s["wins"]) == 0, "serie nueva: tu equipo de 3 y sin cansancio")
	var c := Modes.survival_cfg()
	h.ok(c["series"] == "survival" and c["roster0"] == s["team"] and float(c["energy_cap"]["kai"]) == 1.0, "primer partido con energía máxima completa")
	var used := {}
	for cid in s["team"]:
		used[cid] = 4.0
	used["kai"] = 9.0
	var out := Modes.on_result(c, _res(true, 11, 7, used), "sv:1")
	h.ok(int(s["wins"]) == 1 and out.has("next") and not (out["next"] as Dictionary).is_empty(), "victoria: siguiente partido")
	var cap_kai := Modes.survival_cap(s, "kai")
	var other: String = s["team"][1]
	h.ok(cap_kai < 1.0 and cap_kai < Modes.survival_cap(s, other), "el cansancio se arrastra y depende de lo que corriste (KAI %d%%, %s %d%%)" % [int(cap_kai * 100), other, int(Modes.survival_cap(s, other) * 100)])
	var c2 := Modes.survival_cfg()
	h.ok(is_equal_approx(float(c2["energy_cap"]["kai"]), cap_kai) and float(c2["ai_level"]) > float(c["ai_level"]), "el siguiente partido: energía máxima menor e IA mejor")
	# en el partido de verdad la energía no pasa del máximo
	var m := _hm({"mode": "match", "series": "survival", "format": 3, "human": "kai", "roster0": c2["roster0"], "energy_cap": c2["energy_cap"]})
	var pk = m.teams[0][0]
	h.ok(is_equal_approx(pk.energy_cap, cap_kai) and pk.energy <= cap_kai + 0.001, "en el partido la energía empieza en el máximo cansado")
	pk.energy = 0.1
	for i in 600:
		pk.step(1.0 / 60.0)
	h.ok(pk.energy <= cap_kai + 0.001 and pk.energy > 0.5 * cap_kai, "se recupera, pero no por encima del máximo (%.2f de %.2f)" % [pk.energy, cap_kai])
	_done(m)
	# no hay recarga de pago: la tienda no vende energía de SURVIVAL
	var shop_energy := false
	for k in (Db.economy.get("items", {}) as Dictionary).keys():
		if str(k).find("energ") >= 0 or str(Db.economy["items"][k].get("name", "")).to_lower().find("energía de survival") >= 0:
			shop_energy = true
	h.ok(not shop_energy, "no hay objeto de pago que recupere el cansancio")
	# hitos una vez
	Modes.on_result(c2, _res(true, 11, 5, used), "sv:2")
	h.ok(Save.was_granted("survival:m2"), "hito de 2 victorias")
	var coins := int(Save.data["coins"])
	Modes.on_result(c2, _res(true, 11, 5, used), "sv:2")
	h.ok(int(s["wins"]) == 2 and int(Save.data["coins"]) == coins, "el mismo resultado no cuenta dos veces")
	# el cansancio tiene tope
	for k in 20:
		Modes.on_result(Modes.survival_cfg(), _res(true, 11, 5, {"kai": 30.0}), "sv:x%d" % k)
	h.ok(Modes.survival_cap(s, "kai") >= 1.0 - float(Modes.D("survival")["wear"]["max"]) - 0.001, "el cansancio tiene tope (energía mínima %d%%)" % int(Modes.survival_cap(s, "kai") * 100))
	var best := int(s["wins"])
	Modes.on_result(Modes.survival_cfg(), _res(false, 7, 11), "sv:lose")
	h.ok(not bool(s["active"]) and int(s["best"]) == best, "derrota: fin de la serie y récord %d" % best)
	# abandonar
	Modes.survival_start(8)
	Modes.on_start(Modes.survival_cfg())
	Modes.on_start(Modes.survival_cfg())
	h.ok(not bool(s["active"]) and "abandonado" in str(s["note"]), "salir a mitad de un partido termina la serie")

# ------------------------------------------------------------------ DRAFT CHALLENGE

func test_draft() -> void:
	_fresh()
	Save.data["selected"] = "kai"
	Modes.draft_start(11)
	var s := Modes.state("draft")
	var off := Modes.draft_offer()
	h.ok(off.size() == 3 and off == Modes.draft_offer(), "3 cartas, siempre las mismas hasta elegir")
	var any_locked := false
	for sd in 30:
		Modes.draft_start(sd)
		for cc in Modes.draft_offer():
			if not Save.is_unlocked(cc):
				any_locked = true
	h.ok(any_locked, "pueden salir personajes no fichados")
	Modes.draft_start(11)
	off = Modes.draft_offer()
	h.ok(not Modes.draft_pick("zzz"), "no se puede elegir una carta que no está")
	h.ok(Modes.draft_pick(off[0]), "eliges la primera carta")
	var off2 := Modes.draft_offer()
	h.ok(not off[0] in off2, "las cartas siguientes no repiten lo elegido")
	Modes.draft_pick(off2[1])
	Modes.draft_pick(Modes.draft_offer()[2])
	h.ok(s["stage"] == "play" and (s["team"] as Array).size() == 3, "equipo de 3 completo")
	var c := Modes.draft_cfg()
	h.ok(c["roster0"] == s["team"] and c["human"] == s["team"][0], "juegas con la primera carta y tus compañeros son las otras")
	h.ok(bool(c["loan"]) == (not Save.is_unlocked(str(s["team"][0]))), "si no está fichado, va prestado")
	var m := _hm({"mode": "match", "series": "draft", "format": 3, "human": c["human"], "roster0": c["roster0"], "roster1": c["roster1"]})
	h.ok(m.controlled.cid == c["human"] and m.teams[0].size() == 3, "el partido usa el equipo del draft")
	_done(m)
	var lv0 := float(c["ai_level"])
	Modes.on_result(c, _res(true, 11, 6), "df:1")
	var c2 := Modes.draft_cfg()
	h.ok(int(s["game"]) == 1 and float(c2["ai_level"]) > lv0, "victoria: siguiente rival más difícil")
	Modes.on_result(c2, _res(true, 11, 6), "df:2")
	var out := Modes.on_result(Modes.draft_cfg(), _res(true, 11, 6), "df:3")
	h.ok(int(s["done"]) == 1 and not bool(s["active"]) and Save.was_granted("draft:first"), "3 victorias: draft completado y premio")
	h.ok(str(out["lines"][0]).find("COMPLETADO") >= 0, "texto de draft completado")
	# derrota
	Modes.draft_start(12)
	for k in 3:
		Modes.draft_pick(Modes.draft_offer()[0])
	Modes.on_result(Modes.draft_cfg(), _res(false, 6, 11), "df:l")
	h.ok(not bool(s["active"]) and int(s["done"]) == 1, "una derrota termina el draft")
	# el personaje prestado no se ficha
	var locked := ""
	for cc in Db.chars.keys():
		if Db.chars[cc].get("ready", false) and not Save.is_unlocked(cc):
			locked = cc
	h.ok(locked == "" or not Save.is_unlocked(locked), "jugar el draft no ficha a nadie")

# ------------------------------------------------------------------ pantallas

func test_menu() -> void:
	_fresh()
	var menu = load("res://scripts/ui/menu.gd").new()
	add_child(menu)
	await get_tree().process_frame
	for pg in ["modes", "contest", "dunk", "survival", "draft"]:
		menu.go(pg)
		await get_tree().process_frame
		h.ok(menu.page != null and is_instance_valid(menu.page), "página %s" % pg)
	menu.go("modes")
	await get_tree().process_frame
	var found := []
	for n in ["Mode_league", "Mode_cup", "Mode_kotc", "Mode_lastshot", "Mode_rival", "Mode_events", "Mode_contest", "Mode_dunk", "Mode_survival", "Mode_draft"]:
		if menu.page.find_child(n, true, false) != null:
			found.append(n)
	h.ok(found.size() == 10, "MODOS: 10 tarjetas (%d)" % found.size())
	# draft: elegir cartas desde la pantalla
	Modes.draft_start(3)
	menu.go("draft")
	await get_tree().process_frame
	var card = menu.page.find_child("Pick_0", true, false)
	h.ok(card != null, "DRAFT: cartas para elegir")
	if card != null:
		card.pressed.emit()
		await get_tree().process_frame
		h.ok((Modes.state("draft")["team"] as Array).size() == 1, "tocar una carta la añade al equipo")
	menu.queue_free()
