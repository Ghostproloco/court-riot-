## Pruebas de la v0.16 (ritmo, rebote y bloqueo): aviso de canasta por equipo, botón BLOQUEAR con el balón en
## el aire, empujón del bloqueo de rebote (humano e IA), efecto en el rebote, estadística «bo» y ritmo del
## partido desde data/rules.json -> pace.
extends Node

var h

func run(host) -> void:
	h = host
	print("== v0.16: aviso de canasta por equipo")
	test_score_text()
	print("== v0.16: botón BLOQUEAR con el balón en el aire")
	test_box_button()
	print("== v0.16: bloqueo de rebote humano (empuja hacia atrás)")
	test_box_push()
	print("== v0.16: la fuerza decide el bloqueo")
	test_box_strength()
	print("== v0.16: el bloqueado salta peor y el bloqueo cuenta")
	test_box_rebound()
	print("== v0.16: la IA bloquea el rebote")
	test_box_ai()
	print("== v0.16: ritmo del partido")
	test_pace()

func _hm(cfg: Dictionary) -> Match:
	var c := {"mode": "match", "headless": true, "seed": 5, "human": "kai", "format": 1, "control": "single",
		"difficulty": "normal", "minutes": 3.0, "target": 21, "lineup_seed": 0, "no_ai_skills": true}
	c.merge(cfg, true)
	var m := Match.new()
	m.configure(c)
	add_child(m)
	m.set_physics_process(false)
	return m

func _tick(m: Match, n := 1) -> void:
	for k in n:
		VInput._physics_process(1.0 / 60.0)
		m.step(1.0 / 60.0)

## Tiro alto del equipo `team` desde lejos: el balón queda varios segundos por encima del aro.
func _high_shot(m: Match, team: int) -> void:
	var s = m.teams[team][0]
	m.ball.give(s)
	var from := Vector3(0, 2.6, 8.5)
	m.ball.launch_shot(from, Court.rim(), 3.2, {"shooter": s, "team": team, "points": 3, "t": m.sim_time})
	m.ball.shot["t"] = m.sim_time
	m.last_shot = m.ball.shot

func test_score_text() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/match/match.gd")
	var i := src.find("func _on_scored")
	var body := src.substr(i, 2400)
	h.ok(body.contains("TEAM_NAMES[team]"), "el aviso de canasta nombra al equipo")
	h.ok(not body.contains("shooter.cname") and not body.contains("cname)"), "el aviso de canasta no nombra al personaje")

func test_box_button() -> void:
	h.ok(HumanInput.semantic("pass", "air", false) == "box", "con el balón en el aire, PASAR = BLOQUEAR")
	h.ok(HumanInput.semantic("pass", "air", true) == "box", "también en control de equipo")
	h.ok(HumanInput.semantic("shoot", "air", false) == "jump", "TIRAR sigue siendo REBOTE en el aire")
	h.ok(HumanInput.valid_now("box", "air") and not HumanInput.valid_now("box", "defense") and not HumanInput.valid_now("box", "ball"), "BLOQUEAR solo vale con el balón en el aire")
	h.ok(HumanInput.semantic("pass", "defense", false) == "guard", "en defensa PASAR sigue siendo DEFENSA")
	var m := _hm({"drive_input": true})
	m.phase = "live"
	_high_shot(m, 1)
	h.ok(HumanInput.labels(m, m.controlled).get("pass", "") == "BLOQUEAR", "el botón muestra BLOQUEAR con el balón en el aire")
	h.ok(Hud.SEM_NAMES.get("box", "") == "BLOQUEAR", "el registro de pulsaciones nombra BLOQUEAR")
	m.queue_free()

## Mide cuánto se aleja del aro el rival en `secs` con o sin BLOQUEAR mantenido.
func _push_run(hold: bool, my_str := -1.0, his_str := -1.0) -> Dictionary:
	VInput.clear()
	var m := _hm({"drive_input": true})
	m.phase = "live"
	var me = m.controlled
	var rv = m.teams[1][0]
	if my_str >= 0.0:
		me.attr_bonus = {"strength": my_str - Db.attr(me.cid, "strength") * 100.0}
	if his_str >= 0.0:
		rv.attr_bonus = {"strength": his_str - Db.attr(rv.cid, "strength") * 100.0}
	_high_shot(m, 1)
	var rim := Court.rim()
	m._place(me, Vector3(rim.x + 0.3, 0, rim.z + 1.6))
	m._place(rv, Vector3(rim.x, 0, rim.z + 2.4))
	var d0: float = rv.dist_rim()
	if hold:
		VInput.press("pass")
	var on := false
	var tgt = null
	var closer := true
	for k in 54:
		_tick(m)
		if me.box_on:
			on = true
			tgt = me.box_target
		if k > 20 and me.dist_rim() >= rv.dist_rim():
			closer = false
	var out := {"d0": d0, "d1": rv.dist_rim(), "on": on, "tgt": tgt == rv, "closer": closer, "anim": me.box_on,
		"entry": m.human_input.presses.back() if not m.human_input.presses.is_empty() else {}}
	if hold:
		VInput.release("pass")
	m.queue_free()
	return out

func test_box_push() -> void:
	var a := _push_run(false)
	var b := _push_run(true)
	print("  sin bloquear: el rival pasa de %.2f a %.2f m del aro · bloqueando: de %.2f a %.2f m" % [a["d0"], a["d1"], b["d0"], b["d1"]])
	h.ok(b["on"] and b["tgt"], "mantener BLOQUEAR activa el bloqueo sobre el rival más cercano")
	h.ok(b["closer"], "el bloqueador queda entre el rival y el aro")
	h.ok(b["d1"] > a["d1"] + 0.3, "bloqueando, el rival acaba más lejos del aro (%.2f frente a %.2f m)" % [b["d1"], a["d1"]])
	h.ok(b["entry"].get("sem", "") == "box", "la pulsación queda registrada como BLOQUEAR")
	h.ok(not a["on"], "sin pulsar no hay bloqueo")

func test_box_strength() -> void:
	var strong := _push_run(true, 95.0, 30.0)
	var weak := _push_run(true, 30.0, 95.0)
	print("  fuerte contra débil: %.2f m · débil contra fuerte: %.2f m" % [strong["d1"], weak["d1"]])
	h.ok(strong["d1"] > weak["d1"] + 0.15, "el más fuerte saca más al rival (%.2f frente a %.2f m)" % [strong["d1"], weak["d1"]])

func test_box_rebound() -> void:
	var m := _hm({})
	m.phase = "live"
	var me = m.controlled
	var rv = m.teams[1][0]
	var rim := Court.rim()
	m._place(me, Vector3(rim.x, 0, rim.z + 1.4))
	m._place(rv, Vector3(rim.x, 0, rim.z + 2.3))
	var f0: float = m.rebound_factor(rv)
	rv.boxed_t = 0.3
	var f1: float = m.rebound_factor(rv)
	h.ok(f1 < f0 - 0.05, "al que están bloqueando le cuesta más el rebote (%.2f frente a %.2f)" % [f1, f0])
	# el bloqueo cuenta si el rebote es para su equipo
	_high_shot(m, 1)
	var sh: float = float(m.ball.shot["t"])
	me.box_shot = sh
	m.ball.state = Ball.S.LOOSE
	m.ball.holder = null
	m.ball.position = me.reach_point()
	m.ball.vel = Vector3.ZERO
	m.ball.shot["touched_rim"] = true
	var got: bool = m.try_grab(me, false)
	h.ok(got and me.has_ball, "el bloqueador coge el balón")
	h.ok(int(me.stats["bo"]) == 1, "el bloqueo de rebote cuenta en la estadística (bo = %d)" % int(me.stats["bo"]))
	h.ok(Rating.value({"bo": 2}, "C") > 0.0, "el bloqueo suma en la valoración")
	m.queue_free()

func test_box_ai() -> void:
	# partidos IA contra IA: los defensores bloquean (registro «box») y el bloqueo gana rebotes
	var boxes := 0
	var wins := 0
	var bo := 0
	for sd in [11, 12]:
		var m := _hm({"ai_only": true, "seed": sd, "format": 3, "minutes": 2.0, "target": 11})
		for i in int(150 * 60):
			m.step(1.0 / 60.0)
			if m.phase == "over":
				break
		for e in m.log_events:
			if e[1] == "box":
				boxes += 1
		for p in m.players:
			bo += int(p.stats["bo"])
		m.queue_free()
	print("  2 partidos 3x3: %d contactos de bloqueo, %d rebotes ganados con bloqueo" % [boxes, bo])
	h.ok(boxes > 0, "la IA bloquea el rebote con contacto (%d)" % boxes)
	h.ok(bo > 0, "la IA gana rebotes bloqueando (%d)" % bo)

func test_pace() -> void:
	var pc: Dictionary = Db.rules.get("pace", {})
	h.ok(not pc.is_empty(), "rules.json tiene la sección pace")
	h.ok(float(pc.get("speed_max", 9.0)) < 6.3 and float(pc.get("accel_max", 99.0)) < 34.0, "el ritmo es más pausado que en la v0.15")
	h.ok(float(pc.get("dead_ball_pause", 0.0)) > 1.6, "más pausa tras canasta (%.1f s)" % float(pc.get("dead_ball_pause", 0.0)))
	var m := _hm({})
	var me = m.controlled
	m.phase = "live"
	me.intent.move = Vector2(0, -1)
	var vmax: float = me._max_speed()
	h.ok(vmax <= float(pc.get("speed_max", 6.3)) * 1.25, "velocidad máxima de KAI dentro del ritmo (%.2f m/s)" % vmax)
	m.queue_free()
