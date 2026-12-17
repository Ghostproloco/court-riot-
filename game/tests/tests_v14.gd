## Pruebas de la v0.14 (fase 1, gameplay): momento de soltar con TARDE si no sueltas, veredicto del tiro,
## tapón con UNA tirada por salto, interferencia (no se coge un tiro que va al aro), tiros buenos que entran de
## verdad, bloqueo de rebote, estadísticas nuevas (pases, pérdidas, rebotes de ataque/defensa), valoración por
## posición y MVP, y migración del guardado 4 → 5. Guarda y restaura la partida guardada.
extends Node

var h
var backup_file := ""
var backup_data := {}

func run(host) -> void:
	h = host
	backup_file = FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	backup_data = Save.data.duplicate(true)
	print("== v0.14: momento de soltar y veredicto")
	test_timing_and_verdict()
	print("== v0.14: tapón, interferencia y arco")
	test_block_once_and_interference()
	print("== v0.14: rebote")
	test_boxout()
	print("== v0.14: valoración y MVP")
	test_rating()
	print("== v0.14: estadísticas en partidos reales de IA")
	await test_stats_in_matches()
	print("== v0.14: guardado 4 → 5")
	test_migration()
	print("== v0.14: controles (zurdo, sensibilidad, restaurar)")
	await test_controls()
	Save.data = backup_data
	if backup_file != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup_file)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))

func _hm(cfg: Dictionary) -> Match:
	var c := {"mode": "match", "headless": true, "seed": 5, "human": "kai", "format": 1, "control": "single",
		"difficulty": "normal", "minutes": 3.0, "target": 21, "lineup_seed": 0}
	c.merge(cfg, true)
	var m := Match.new()
	m.configure(c)
	add_child(m)
	m.set_physics_process(false)
	return m

func _far_from_all(m: Match, p) -> void:
	# deja al jugador solo, lejos de los rivales, a 6 m del aro
	m._place(p, Vector3(0, 0, 6.0))
	for q in m.teams[1 - p.team]:
		m._place(q, Vector3(10, 0, -2))

func test_timing_and_verdict() -> void:
	var m := _hm({})
	var kai = m.controlled
	m.ball.give(kai)
	_far_from_all(m, kai)
	var st: Dictionary = Db.rules["shot_timing"]
	var p0: Dictionary = m.shot_chance(kai, 0.0, 0.0)
	var pg: Dictionary = m.shot_chance(kai, 0.06, 0.0)
	var pl: Dictionary = m.shot_chance(kai, 0.12, 0.0)
	var pvl: Dictionary = m.shot_chance(kai, 0.3, 0.0)
	var pve: Dictionary = m.shot_chance(kai, -0.3, 0.0)
	h.ok(p0["timing"] == "perfect" and pg["timing"] == "good" and pl["timing"] == "late" and pvl["timing"] == "very_late" and pve["timing"] == "very_early",
		"momento: perfecto, bien, tarde, muy tarde, muy pronto (%s %s %s %s %s)" % [p0["timing"], pg["timing"], pl["timing"], pvl["timing"], pve["timing"]])
	h.ok(float(p0["p"]) > float(pg["p"]) and float(pg["p"]) > float(pl["p"]) and float(pl["p"]) > float(pvl["p"]),
		"soltar mejor da más probabilidad (%.2f > %.2f > %.2f > %.2f)" % [p0["p"], pg["p"], pl["p"], pvl["p"]])
	h.ok(float(st["auto_release"]) > float(st["good"]), "si no sueltas, el tiro sale solo fuera de la franja buena (TARDE)")
	# veredicto
	var v0: Dictionary = Match.shot_verdict(p0)
	h.ok(v0["label"] == "PERFECTO" and v0["why"] == "", "solo y perfecto: «PERFECTO» sin excusas (%s / %s)" % [v0["label"], v0["why"]])
	h.ok(Match.shot_verdict({"timing": "good", "contest": 0.9, "p": 0.3})["why"] == "TIRO FORZADO", "presión ≥0,85: «TIRO FORZADO»")
	h.ok(Match.shot_verdict({"timing": "late", "contest": 0.6, "p": 0.3})["why"] == "BIEN DEFENDIDO", "presión ≥0,5: «BIEN DEFENDIDO»")
	h.ok(Match.shot_verdict({"timing": "good", "contest": 0.1, "three": true, "dist": 9.5, "p": 0.1})["why"] == "FUERA DE RANGO", "triple desde 9,5 m: «FUERA DE RANGO»")
	h.ok(Match.shot_verdict({"timing": "very_early", "contest": 0.1, "balance": 0.85, "p": 0.2})["label"] == "MUY TEMPRANO"
		and Match.shot_verdict({"timing": "early", "contest": 0.1, "balance": 0.85, "p": 0.2})["why"] == "DESEQUILIBRADO", "«MUY TEMPRANO» y «DESEQUILIBRADO»")
	# un defensor encima baja mucho la probabilidad aunque sea perfecto
	var d = m.teams[1][0]
	m._place(d, kai.position + Vector3(0, 0, -0.9))
	d.yaw = 0.0
	var pc: Dictionary = m.shot_chance(kai, 0.0, 0.0)
	h.ok(float(pc["p"]) < float(p0["p"]) * 0.75, "perfecto pero con el defensor encima entra bastante menos (%.2f frente a %.2f)" % [pc["p"], p0["p"]])
	# fuera de rango: un triple desde 10 m cae mucho más que desde 7,5 m
	m._place(d, Vector3(10, 0, -2))
	m._place(kai, Vector3(0, 0, 7.5))
	var p75: float = m.shot_chance(kai, 0.0, 0.0)["p"]
	m._place(kai, Vector3(0, 0, 10.0))
	var p10: float = m.shot_chance(kai, 0.0, 0.0)["p"]
	h.ok(p10 < p75 * 0.6, "triple desde 10 m mucho peor que desde 7,5 m (%.2f frente a %.2f)" % [p10, p75])
	m.queue_free()

func test_block_once_and_interference() -> void:
	var m := _hm({})
	var kai = m.controlled
	var b = m.teams[1][0]
	m.ball.give(kai)
	_far_from_all(m, kai)
	# tiro en vuelo justo en la mano del defensor, que está en el aire taponando
	b._set_state(Player.BLOCK, {"done": false})
	b.air = 0.6
	var blocks := [0]
	m.log_listener = func(kind: String, _i: Dictionary) -> void:
		if kind == "block":
			blocks[0] += 1
	var rolls := 0
	for trial in 40:
		m.ball.give(kai)
		m.ball.launch_shot(kai.position + Vector3.UP * 2.4, Court.rim(), 1.5, {"shooter": kai, "team": 0, "points": 2})
		m.ball.air_time = 0.1
		m.ball.position = b.reach_point()
		b.st = {"done": false}
		for f in 30:     # 30 fotogramas con la mano encima del balón: antes, 30 tiradas
			if m.ball.state != Ball.S.SHOT:
				break
			m.try_block(b)
		if b.st.get("blk_rolled", false):
			rolls += 1
	h.ok(rolls == 40 - blocks[0] or rolls == 40, "una sola tirada por salto (%d tiradas en 40 saltos)" % rolls)
	h.ok(blocks[0] < 34, "con la mano encima del balón el tapón NO es seguro: %d de 40 (antes casi 40)" % blocks[0])
	# interferencia: tiro que no ha tocado el aro y sigue por encima → no se puede coger como rebote
	m.ball.give(kai)
	m.ball.launch_shot(kai.position + Vector3.UP * 2.4, Court.rim(), 1.5, {"shooter": kai, "team": 0, "points": 2})
	m.ball.position = Court.rim() + Vector3(0, 0.3, 0.6)
	m.ball.vel = Vector3(0, -3.0, -2.0)
	var r = m.teams[1][0]
	r._set_state(Player.FREE)
	m._place(r, Vector3(0, 0, Court.rim().z + 0.6))
	r.air = 0.7
	h.ok(not m.try_grab(r, true), "un tiro que va al aro sin tocarlo no se coge como rebote (interferencia)")
	# arco mínimo: los tiros buenos caen con ≥ 50°
	var from := Vector3(0, 2.6, 7.0)
	var arc: float = m._min_arc(from, Court.rim())
	var v := Ball.ballistic(from, Court.rim(), arc)
	var peak := maxf(from.y, Court.rim().y) + arc
	var ang := rad_to_deg(atan2(sqrt(2.0 * Ball.G * (peak - Court.rim().y)), Vector2(v.x, v.z).length()))
	h.ok(ang >= 49.5, "un tiro bueno cae con %.0f° (≥ 50°) y no roza el aro delantero" % ang)
	m.queue_free()

func test_boxout() -> void:
	var m := _hm({"format": 1})
	var att = m.teams[0][0]
	var def = m.teams[1][0]
	m._place(att, Vector3(0, 0, 3.0))
	m._place(def, Vector3(10, 0, 0))
	var free_f: float = m.rebound_factor(att)
	m._place(def, Vector3(0, 0, 2.2))      # pegado y más cerca del aro
	var boxed_f: float = m.rebound_factor(att)
	h.ok(boxed_f < free_f - 0.1, "con un rival delante (más cerca del aro) se salta peor al rebote (%.2f frente a %.2f)" % [boxed_f, free_f])
	m.queue_free()

func test_rating() -> void:
	var s0 := {"pts": 0, "ast": 0, "reb": 0, "oreb": 0, "dreb": 0, "stl": 0, "blk": 0, "fga": 0, "fgm": 0, "tov": 0, "pc": 0, "scr": 0}
	var big := s0.duplicate()
	big.merge({"pts": 4, "fga": 3, "fgm": 2, "reb": 9, "dreb": 8, "oreb": 1, "blk": 3, "scr": 2}, true)
	var gunner := s0.duplicate()
	gunner.merge({"pts": 10, "fga": 14, "fgm": 4, "tov": 2}, true)
	var rb: float = Rating.value(big, "C")
	var rg: float = Rating.value(gunner, "SG")
	h.ok(rb > rg, "un pívot con rebotes y tapones vale más que un tirador que falla mucho (%.1f frente a %.1f)" % [rb, rg])
	var pg := s0.duplicate()
	pg.merge({"pts": 4, "fga": 4, "fgm": 2, "ast": 6, "pc": 12}, true)
	h.ok(Rating.value(pg, "PG") > Rating.value(pg, "C"), "las asistencias pesan más en un base")
	var res := {"winner": 1, "players": [
		{"cid": "nova", "team": 0, "pos": "SG", "stats": gunner, "human": true},
		{"cid": "rocco", "team": 1, "pos": "C", "stats": big, "human": false},
		{"cid": "kai", "team": 1, "pos": "PG", "stats": pg, "human": false}]}
	var aw: Dictionary = Rating.awards(res)
	res["awards"] = aw
	h.ok(int(aw["mvp"]) == 1, "MVP: el mejor valorado del equipo ganador, aunque no sea el máximo anotador (%d)" % int(aw["mvp"]))
	h.ok(int(aw["scorer"]) == 0 and int(aw["assister"]) == 2 and int(aw["rebounder"]) == 1 and int(aw["defender"]) == 1, "premios: anotador, asistente, reboteador, defensor")
	h.ok(Db.economy.get("mvp_bonus", {}).get("coins", 0) > 0, "el MVP tiene un pequeño extra en economy.json")
	var txt: String = Hud.awards_text(res)
	h.ok("MVP: ROCCO" in txt and "ANOTADOR: NOVA" in txt, "texto de premios: %s" % txt)

func test_stats_in_matches() -> void:
	var tot := {"reb": 0, "oreb": 0, "dreb": 0, "pa": 0, "pc": 0, "tov": 0, "stl": 0}
	var planned := [0, 0]
	for k in 6:
		var m := _hm({"ai_only": true, "seed": 3100 + k, "format": [3, 2, 1][k % 3], "difficulty": ["easy", "normal", "hard"][k % 3]})
		var pend := [null]
		m.log_listener = func(kind: String, info: Dictionary) -> void:
			if kind == "shot":
				pend[0] = m.ball.shot if info["make"] and str(info.get("kind", "jump")) == "jump" else null
				if pend[0] != null:
					planned[1] += 1
			elif kind == "score" and pend[0] != null:
				planned[0] += 1
				pend[0] = null
			elif kind in ["block", "gain", "out"] and pend[0] != null:
				pend[0] = null
		for i in int(420.0 * 60.0):
			m.step(1.0 / 60.0)
			if m.phase == "over":
				break
		for p in m.players:
			for f in tot.keys():
				tot[f] += int(p.stats.get(f, 0))
		m.queue_free()
		await get_tree().process_frame
	print("    6 partidos de IA: %s · tiros en suspensión buenos que cuentan %d/%d" % [str(tot), planned[0], planned[1]])
	h.ok(tot["oreb"] + tot["dreb"] == tot["reb"], "rebotes de ataque + defensa = rebotes")
	h.ok(tot["pa"] >= tot["pc"] and tot["pc"] > 0, "pases completados ≤ intentados (%d de %d)" % [tot["pc"], tot["pa"]])
	h.ok(tot["tov"] >= tot["stl"] - 1 and tot["tov"] > 0, "cada robo es una pérdida de alguien (pérdidas %d, robos %d)" % [tot["tov"], tot["stl"]])
	h.ok(tot["dreb"] > tot["oreb"], "la defensa coge más rebotes que el ataque (%d frente a %d)" % [tot["dreb"], tot["oreb"]])
	h.ok(planned[1] > 0 and float(planned[0]) / planned[1] >= 0.85, "los tiros que iban a entrar entran de verdad (%d de %d)" % planned)

func test_migration() -> void:
	var old := {"schema": 4, "settings": {"meter": false}, "unlocked": ["kai"], "profile": {"name": "X", "xp": 0, "level": 3}}
	var d: Dictionary = Save._sanitize(Save._merge(Save.defaults(), Save._migrate(old)))
	h.ok(int(d["schema"]) >= 5 and d["settings"]["meter"] == true, "guardado 4 → 5: medidor de tiro encendido una vez")
	h.ok(int(d["profile"].get("mvp", -1)) == 0 and int(d["profile"].get("turnovers", -1)) == 0, "estadísticas nuevas del perfil a 0")
	var old3 := {"schema": 3, "coins": 50}
	var d3: Dictionary = Save._migrate(old3)
	h.ok(int(d3["schema"]) == Save.SCHEMA, "un guardado sin «settings» también migra sin error")

func test_controls() -> void:
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	var m := _hm({"headless": false})
	var tc = m.touch
	h.ok(tc != null, "hay controles táctiles en el partido")
	if tc == null:
		m.queue_free()
		return
	await get_tree().process_frame
	var L0: Dictionary = tc.layout()
	Save.set_setting("lefty", true)
	var L1: Dictionary = tc.layout()
	h.ok(L0["stick"][0].x < L0["shoot"][0].x and L1["stick"][0].x > L1["shoot"][0].x, "zurdo: el joystick pasa a la derecha y TIRAR a la izquierda")
	h.ok(is_equal_approx(L0["shoot"][0].y, L1["shoot"][0].y), "zurdo: misma altura (solo espejo horizontal)")
	Save.set_setting("stick_sens", 9.0)
	h.ok(is_equal_approx(float(Save.setting("stick_sens")), 1.6), "sensibilidad limitada a 0,6–1,6")
	Save.set_setting("opacity", 0.3)
	Save.reset_controls()
	h.ok(Save.setting("lefty") == false and is_equal_approx(float(Save.setting("opacity")), 0.85) and is_equal_approx(float(Save.setting("stick_sens")), 1.0),
		"RESTAURAR CONTROLES vuelve a los valores de fábrica")
	m.queue_free()
	await get_tree().process_frame
