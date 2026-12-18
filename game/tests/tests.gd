## Pruebas automáticas. Uso:
##   godot --headless --path game res://tests/tests.tscn            (todas)
##   godot --headless --path game res://tests/tests.tscn -- --sims=20 (más partidos simulados)
## Sale con código 0 si todo pasa y 1 si algo falla.
extends Node

var fails := 0
var passes := 0

func ok(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		if "--verbose" in OS.get_cmdline_user_args():
			print("  bien: ", what)
	else:
		fails += 1
		print("  FALLA: ", what)

func _ready() -> void:
	var sims := 6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sims="):
			sims = int(a.split("=")[1])
	if "--solo-v20" in OS.get_cmdline_user_args():
		await _v20()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v28" in OS.get_cmdline_user_args():
		await _v28()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-reborn" in OS.get_cmdline_user_args():
		await _reborn()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v24" in OS.get_cmdline_user_args():
		await _v24()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v23" in OS.get_cmdline_user_args():
		await _v23()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v22" in OS.get_cmdline_user_args():
		await _v22()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v21" in OS.get_cmdline_user_args():
		await _v21()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v19" in OS.get_cmdline_user_args():
		await _v19()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v18" in OS.get_cmdline_user_args():
		await _v18()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v17" in OS.get_cmdline_user_args():
		await _v17()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v16" in OS.get_cmdline_user_args():
		await _v16()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v15" in OS.get_cmdline_user_args():
		await _v15()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v14" in OS.get_cmdline_user_args():
		await _v14()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v13" in OS.get_cmdline_user_args():
		await _v13()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v12" in OS.get_cmdline_user_args():
		await _v12()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v11" in OS.get_cmdline_user_args():
		await _v11()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v10" in OS.get_cmdline_user_args():
		await _v10()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v09" in OS.get_cmdline_user_args():
		await _v09()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v07" in OS.get_cmdline_user_args():
		await _v07()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v05" in OS.get_cmdline_user_args():
		await _v05()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	if "--solo-v04" in OS.get_cmdline_user_args():
		await _v04()
		print("RESULTADO: %d bien, %d fallos" % [passes, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	print("== reglas")
	test_rules()
	print("== guardado")
	test_save()
	print("== tiro (modelo de probabilidad)")
	test_ballistic()
	print("== simulación de partidos (solo IA, sin gráficos): %d" % sims)
	test_sims(sims)
	print("== determinismo")
	test_determinism()
	print("== alineaciones y formatos 1v1 / 2v2 / 3v3")
	test_formats()
	print("== control de un solo personaje")
	test_single_control()
	print("== pedir el balón")
	test_call_for_ball()
	print("== finta y tiro mantenido")
	test_fake()
	print("== posiciones")
	test_positions()
	print("== habilidades")
	test_skills()
	print("== espaciado")
	test_spacing()
	print("== progreso (monedas, habilidades, migración)")
	test_progress()
	print("== efecto real de pantalla, corte y defensa intensa")
	await test_off_ball_effects()
	print("== entradas táctiles")
	await test_vinput()
	print("== entrada de extremo a extremo (laboratorio de controles)")
	test_input_e2e()
	await _v04()
	await _v05()
	await _v07()
	await _v09()
	await _v10()
	await _v11()
	await _v12()
	await _v13()
	await _v14()
	await _v15()
	await _v16()
	await _v17()
	await _v18()
	await _v19()
	await _v20()
	await _v21()
	await _v22()
	await _v23()
	await _v24()
	await _reborn()
	await _v28()
	print("RESULTADO: %d bien, %d fallos" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)

func _reborn() -> void:
	var tr = load("res://tests/tests_reborn.gd").new()
	add_child(tr)
	await tr.run(self)
	tr.queue_free()

func _v28() -> void:
	var t28 = load("res://tests/tests_v28.gd").new()
	add_child(t28)
	await t28.run(self)
	t28.queue_free()

func _v24() -> void:
	var t24 = load("res://tests/tests_v24.gd").new()
	add_child(t24)
	await t24.run(self)
	t24.queue_free()

func _v23() -> void:
	var t23 = load("res://tests/tests_v23.gd").new()
	add_child(t23)
	await t23.run(self)
	t23.queue_free()

func _v22() -> void:
	var t22 = load("res://tests/tests_v22.gd").new()
	add_child(t22)
	await t22.run(self)
	t22.queue_free()

func _v21() -> void:
	var t21 = load("res://tests/tests_v21.gd").new()
	add_child(t21)
	await t21.run(self)
	t21.queue_free()

func _v20() -> void:
	var t20 = load("res://tests/tests_v20.gd").new()
	add_child(t20)
	await t20.run(self)
	t20.queue_free()

func _v19() -> void:
	var t19 = load("res://tests/tests_v19.gd").new()
	add_child(t19)
	await t19.run(self)
	t19.queue_free()

func _v18() -> void:
	var t18 = load("res://tests/tests_v18.gd").new()
	add_child(t18)
	await t18.run(self)
	t18.queue_free()

func _v17() -> void:
	var t17 = load("res://tests/tests_v17.gd").new()
	add_child(t17)
	await t17.run(self)
	t17.queue_free()

func _v16() -> void:
	var t16 = load("res://tests/tests_v16.gd").new()
	add_child(t16)
	await t16.run(self)
	t16.queue_free()

func _v15() -> void:
	var t15 = load("res://tests/tests_v15.gd").new()
	add_child(t15)
	await t15.run(self)
	t15.queue_free()

func _v14() -> void:
	var t14 = load("res://tests/tests_v14.gd").new()
	add_child(t14)
	await t14.run(self)
	t14.queue_free()

func _v13() -> void:
	var t13 = load("res://tests/tests_v13.gd").new()
	add_child(t13)
	await t13.run(self)
	t13.queue_free()

func _v12() -> void:
	var t12 = load("res://tests/tests_v12.gd").new()
	add_child(t12)
	await t12.run(self)
	t12.queue_free()

func _v11() -> void:
	var t11 = load("res://tests/tests_v11.gd").new()
	add_child(t11)
	await t11.run(self)
	t11.queue_free()

func _v10() -> void:
	var t10 = load("res://tests/tests_v10.gd").new()
	add_child(t10)
	await t10.run(self)
	t10.queue_free()

func _v09() -> void:
	var t9 = load("res://tests/tests_v09.gd").new()
	add_child(t9)
	await t9.run(self)
	t9.queue_free()

func _v07() -> void:
	var t7 = load("res://tests/tests_v07.gd").new()
	add_child(t7)
	await t7.run(self)
	t7.queue_free()

func _v05() -> void:
	var t5 = load("res://tests/tests_v05.gd").new()
	add_child(t5)
	await t5.run(self)
	t5.queue_free()

func _v04() -> void:
	var t4 = load("res://tests/tests_v04.gd").new()
	add_child(t4)
	await t4.run(self)
	t4.queue_free()

# ------------------------------------------------------------------ reglas

func _rules(target := 21, t := 180.0) -> MatchRules:
	var r := MatchRules.new()
	r.setup({"target": target, "time_limit": t, "shot_clock": 12.0, "first": 0})
	r.running = true
	return r

func test_rules() -> void:
	var r := _rules()
	var res := r.basket(0, 2, true)
	ok(res["counted"] and r.score == [2, 0], "canasta de 2 suma 2")
	ok(r.possession == 1, "tras canasta la posesión pasa al rival")
	r.basket(1, 3, true)
	ok(r.score == [2, 3], "triple suma 3")
	# regla de sacar el balón
	r.change_possession(1, false)
	r.change_possession(0, true)
	ok(r.need_clear, "tras robo/rebote defensivo hay que sacar")
	res = r.basket(0, 2, false)
	ok(not res["counted"] and r.score == [2, 3], "sin sacar el balón no vale")
	ok(r.possession == 1, "canasta sin sacar: posesión al rival")
	r.change_possession(1, true)
	ok(not r.need_clear, "mismo equipo (rebote ofensivo): no hace falta sacar")
	r.change_possession(0, true)
	r.cleared()
	ok(not r.need_clear, "sacar el balón limpia la obligación")
	# llegar al objetivo
	r = _rules(7)
	r.basket(0, 3, true)
	r.basket(0, 3, true)
	ok(not r.over, "6 de 7: sigue")
	r.basket(0, 2, true)
	ok(r.over and r.winner == 0, "llegar a 7 (o pasarse) gana")
	res = r.basket(1, 2, true)
	ok(not res["counted"], "con el partido acabado no cuenta nada")
	# tiempo
	r = _rules(21, 10.0)
	r.basket(1, 2, true)
	r.running = true
	for i in 700:
		r.tick(1.0 / 60.0)
	ok(r.over and r.winner == 1, "al acabar el tiempo gana quien va por delante")
	# prórroga
	r = _rules(21, 5.0)
	r.basket(0, 2, true)
	r.basket(1, 2, true)
	r.running = true
	for i in 400:
		r.tick(1.0 / 60.0)
	ok(r.overtime and not r.over, "empate al final: prórroga")
	r.basket(1, 2, true)
	ok(r.over and r.winner == 1, "prórroga: gana la siguiente canasta")
	# reloj de posesión
	r = _rules()
	var got := []
	r.event.connect(func(k, _i): got.append(k))
	for i in 12 * 60 + 5:
		r.tick(1.0 / 60.0)
	ok("shot_clock" in got, "el reloj de posesión de 12 s salta")
	r.running = true
	r.reset_shot_clock()
	r.shot_released()
	var before := r.shot_clock
	r.tick(1.0)
	ok(r.shot_clock == before, "con el tiro en el aire el reloj de posesión se para")
	r.rim_touched()
	ok(r.shot_clock == 12.0, "tocar aro reinicia el reloj de posesión")
	# geometría de la cancha
	ok(Court.is_three(Vector3(0, 0, 7.5)), "a 7,5 m del aro es triple")
	ok(not Court.is_three(Vector3(0, 0, 5.0)), "a 5 m es de 2")
	ok(Court.is_three(Vector3(6.7, 0, 0.5)), "esquina pegada a la banda es triple")

# ------------------------------------------------------------------ guardado

func test_save() -> void:
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
	f.store_string("{esto no es json")
	f.close()
	Save.load_game()
	ok(Save.data["schema"] == Save.SCHEMA and Save.data["profile"]["level"] == 1, "archivo roto: valores por defecto")
	ok(FileAccess.file_exists("user://save.corrupt.json"), "archivo roto: se aparta como save.corrupt.json")
	f = FileAccess.open(Save.PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 1, "profile": {"level": -4, "xp": "mucho", "wins": 3},
		"selected": "nadie", "settings": {"deadzone": 9.0, "quality": "ultra", "minutes": 99, "sfx": 0.5}}))
	f.close()
	Save.load_game()
	var s: Dictionary = Save.data["settings"]
	ok(s["deadzone"] <= 0.5 and s["quality"] == "medium" and s["minutes"] == 10 and s["sfx"] == 0.5, "ajustes fuera de rango se acotan")
	ok(Save.data["profile"]["level"] == 1 and Save.data["profile"]["wins"] == 3 and Save.data["profile"]["xp"] == 0, "perfil: tipos malos -> por defecto, buenos se conservan")
	ok(Save.data["selected"] == "kai", "personaje desconocido -> kai")
	var lv := Save.add_xp(400 + 550 + 10)
	ok(lv["level"] == 3 and lv["xp"] == 10, "XP sube niveles (400, 550...)")
	ok(Save.save_game(), "guardar funciona")
	Save.load_game()
	ok(Save.data["profile"]["level"] == 3, "lo guardado se vuelve a leer")
	# dejar como estaba
	if backup != "":
		f = FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.corrupt.json"))
	Save.load_game()

# ------------------------------------------------------------------ física del tiro

func test_ballistic() -> void:
	# una trayectoria calculada debe pasar por el objetivo
	var a := Vector3(0, 2.3, 6.0)
	var b := Court.rim()
	var v := Ball.ballistic(a, b, 1.2)
	var best := 99.0
	var p := a
	var vel := v
	for i in 600:
		vel.y -= Ball.G / 240.0
		p += vel / 240.0
		best = minf(best, p.distance_to(b))
	ok(best < 0.05, "la parábola del tiro pasa por el aro (error %.3f m)" % best)

# ------------------------------------------------------------------ simulación

func _sim(seed: int, minutes: float, target := 21) -> Match:
	var m := Match.new()
	m.configure({"mode": "match", "headless": true, "ai_only": true, "seed": seed, "minutes": minutes, "target": target,
		"difficulty": ["easy", "normal", "hard"][seed % 3], "human": "kai"})
	add_child(m)
	m.set_physics_process(false)
	var limit := int((minutes * 60.0 + 120.0) * 60.0)
	var counts := {}
	var stuck := 0.0
	var last_pos := Vector3.ZERO
	for i in limit:
		m.step(1.0 / 60.0)
		if m.phase == "over":
			break
		if m.phase == "live" and m.ball.state != Ball.S.HELD and m.ball.position.distance_to(last_pos) < 0.001:
			stuck += 1.0 / 60.0
		else:
			stuck = 0.0
		last_pos = m.ball.position
		ok(stuck < 6.0, "semilla %d: balón quieto y suelto más de 6 s" % seed) if stuck >= 6.0 and stuck < 6.0 + 1.0 / 60.0 else null
	return m

func test_sims(n: int) -> void:
	var total := {"shots": 0, "makes": 0, "pts": 0, "games": 0, "steals": 0, "blocks": 0, "passes": 0,
		"posts": 0, "hooks": 0, "hook_makes": 0, "screens": 0, "screen_hits": 0, "spins": 0, "dribs": 0, "ankles": 0,
		"kinds": {}}      # (v0.5) por tipo de tiro: [intentos, canastas, suma de presión], y tras regate aparte
	for k in n:
		var seed := 1000 + k
		var t0 := Time.get_ticks_msec()
		var m := _sim(seed, 3.0)
		var dt := Time.get_ticks_msec() - t0
		ok(m.phase == "over", "semilla %d: el partido termina (fase %s, %.0f s simulados)" % [seed, m.phase, m.sim_time])
		ok(m.invariant_errors.is_empty(), "semilla %d: invariantes %s" % [seed, str(m.invariant_errors.slice(0, 5))])
		var pts := [0, 0]
		var fga := 0
		var fgm := 0
		for p in m.players:
			pts[p.team] += p.stats["pts"]
			fga += p.stats["fga"]
			fgm += p.stats["fgm"]
			total["steals"] += p.stats["stl"]
			total["blocks"] += p.stats["blk"]
		ok(pts[0] == m.rules.score[0] and pts[1] == m.rules.score[1], "semilla %d: puntos de jugadores = marcador %s vs %s" % [seed, pts, m.rules.score])
		var scored_events := 0
		var after := {}
		for e in m.log_events:
			if e[1] == "shot_start":
				after[e[2]["p"]] = str(e[2].get("after", ""))
			elif e[1] == "shot":
				var kk: String = str(e[2].get("kind", "jump")) + (" tras regate" if after.get(e[2]["p"], "") != "" else "")
				var row: Array = total["kinds"].get(kk, [0, 0, 0.0])
				row[0] += 1
				row[1] += int(e[2]["make"])
				row[2] += float(e[2]["contest"])
				total["kinds"][kk] = row
				after[e[2]["p"]] = ""
			if e[1] == "score" and e[2]["counted"]:
				scored_events += 1
			match e[1]:
				"post": total["posts"] += 1
				"screen_set": total["screens"] += 1
				"screen": total["screen_hits"] += 1
				"spin": total["spins"] += 1
				"drib":
					total["dribs"] += 1
					if e[2]["move"] == "spin":
						total["spins"] += 1
				"ankle": total["ankles"] += 1
				"dunk":
					total["dunks"] = int(total.get("dunks", 0)) + 1
					if e[2].get("alley", false):
						total["alley_dunks"] = int(total.get("alley_dunks", 0)) + 1
				"alley_pass": total["alleys"] = int(total.get("alleys", 0)) + 1
				"shot":
					if e[2].get("kind", "") == "hook":
						total["hooks"] += 1
						total["hook_makes"] += int(e[2]["make"])
		ok(scored_events == fgm, "semilla %d: cada canasta se cuenta una sola vez (%d eventos, %d canastas)" % [seed, scored_events, fgm])
		ok(fga >= 6, "semilla %d: hay juego (%d tiros)" % [seed, fga])
		total["shots"] += fga
		total["makes"] += fgm
		total["pts"] += pts[0] + pts[1]
		total["games"] += 1
		print("  semilla %d: %d-%d en %.0f s de juego, %d/%d tiros, %d ms" % [seed, m.rules.score[0], m.rules.score[1], m.sim_time, fgm, fga, dt])
		m.queue_free()
	if total["games"] > 0:
		print("  media: %.1f puntos/partido, %.0f%% de acierto, %d robos, %d tapones" % [
			float(total["pts"]) / total["games"], 100.0 * total["makes"] / maxf(1, total["shots"]), total["steals"], total["blocks"]])
		print("  movimientos: %d juegos de espaldas, %d ganchos (%d dentro), %d pantallas (%d frenan a un defensor), %d regates (%d giros), %d desequilibrios" % [
			total["posts"], total["hooks"], total["hook_makes"], total["screens"], total["screen_hits"], total["dribs"], total["spins"], total["ankles"]])
		print("  mates: %d (%d de alley-oop; %d alley-oops intentados)" % [int(total.get("dunks", 0)), int(total.get("alley_dunks", 0)), int(total.get("alleys", 0))])
		ok(int(total.get("alleys", 0)) > 0, "la IA busca alley-oops (%d en %d partidos)" % [int(total.get("alleys", 0)), total["games"]])
		var kt := []
		for kk in total["kinds"]:
			var row: Array = total["kinds"][kk]
			kt.append("%s %d/%d (%.0f%%, presión %.2f)" % [kk, row[1], row[0], 100.0 * row[1] / maxf(1, row[0]), row[2] / maxf(1, row[0])])
		print("  tiros: " + "; ".join(kt))
		ok(total["posts"] >= total["games"], "la IA del pívot juega de espaldas (%d en %d partidos)" % [total["posts"], total["games"]])
		ok(total["hooks"] >= total["games"] / 2, "la IA del pívot lanza ganchos (%d en %d partidos)" % [total["hooks"], total["games"]])
		ok(total["screen_hits"] > 0, "las pantallas de la IA llegan a frenar a defensores (%d)" % total["screen_hits"])

func test_vinput() -> void:
	VInput.clear()
	await get_tree().physics_frame
	VInput.press("shoot")           # llega entre dos pasos de física
	await get_tree().physics_frame
	ok(VInput.just_pressed("shoot") and VInput.is_held("shoot"), "un toque se ve como 'recién pulsado' en el siguiente paso")
	await get_tree().physics_frame
	ok(not VInput.just_pressed("shoot") and VInput.is_held("shoot"), "solo durante un paso")
	VInput.release("shoot")
	VInput.press("pass")            # toque muy rápido: pulsar y soltar sin paso intermedio
	VInput.release("pass")
	await get_tree().physics_frame
	ok(VInput.just_released("shoot"), "soltar también se entrega")
	ok(VInput.just_pressed("pass") and VInput.just_released("pass"), "un toque rapidísimo no se pierde")
	VInput.clear()

func test_determinism() -> void:
	var a := _sim(77, 1.0)
	var b := _sim(77, 1.0)
	ok(str(a.log_events) == str(b.log_events) and a.rules.score == b.rules.score, "misma semilla, mismo partido")
	a.queue_free()
	b.queue_free()

# ------------------------------------------------------------------ cambio de dirección (mi personaje, posiciones, habilidades)

func _hm(cfg: Dictionary) -> Match:
	var c := {"mode": "match", "headless": true, "seed": 5, "human": "kai", "format": 3, "control": "single",
		"difficulty": "normal", "minutes": 3.0, "target": 21, "lineup_seed": 0}
	c.merge(cfg, true)
	if not c.has("powers") and not c.has("powers_auto"):
		c["powers"] = false      # (v0.28) las pruebas de mecánicas sueltas no llevan RIOT POWER salvo que lo pidan
	var m := Match.new()
	m.configure(c)
	add_child(m)
	m.set_physics_process(false)
	return m

func _run(m: Match, secs: float) -> void:
	for i in int(secs * 60.0):
		m.step(1.0 / 60.0)

## (v0.16) Avanza hasta que se cumpla `cond` o pasen `secs` (con el ritmo nuevo el pase tarda algo más y el
## receptor puede tirar antes de que acabe un tiempo fijo).
func _run_until(m: Match, secs: float, cond: Callable) -> void:
	for i in int(secs * 60.0):
		m.step(1.0 / 60.0)
		if cond.call():
			return

func _by_cid(m: Match, team: int, cid: String):
	for p in m.teams[team]:
		if p.cid == cid:
			return p
	return null

func _pos_list(arr: Array) -> Array:
	var out := []
	for c in arr:
		out.append(Db.position_of(c))
	return out

func test_formats() -> void:
	ok(_pos_list(Match.build_lineups("kai", 3, 0)[0]) == ["PG", "C", "SF"], "base: compañeros pívot y alero")
	ok(_pos_list(Match.build_lineups("rocco", 3, 0)[0]) == ["C", "PG", "SF"], "pívot: compañeros base y alero")
	ok(_pos_list(Match.build_lineups("ghost", 3, 0)[0]) == ["SF", "PG", "C"], "alero: compañeros base y pívot")
	ok(_pos_list(Match.build_lineups("kai", 2, 0)[0]) == ["PG", "C"], "2v2 base: con pívot")
	ok(Match.build_lineups("brick", 1, 0)[0].size() == 1 and Match.build_lineups("brick", 1, 0)[1].size() == 1, "1v1: uno contra uno")
	var rivals := {}
	for sd in 6:
		rivals[str(_pos_list(Match.build_lineups("kai", 3, sd)[1]))] = true
	ok(rivals.size() >= 3, "el rival rota entre alineaciones (%d)" % rivals.size())
	for fmt in [1, 2]:
		var m := Match.new()
		m.configure({"mode": "match", "headless": true, "ai_only": true, "seed": 300 + fmt, "minutes": 2.0, "target": 11,
			"difficulty": "normal", "human": "nova", "format": fmt})
		add_child(m)
		m.set_physics_process(false)
		for i in int(4.0 * 60.0 * 60.0):
			m.step(1.0 / 60.0)
			if m.phase == "over":
				break
		ok(m.teams[0].size() == fmt and m.teams[1].size() == fmt, "%dv%d: tamaños de equipo" % [fmt, fmt])
		ok(m.phase == "over", "%dv%d: el partido termina" % [fmt, fmt])
		ok(m.invariant_errors.is_empty(), "%dv%d: sin posesión duplicada ni balón perdido %s" % [fmt, fmt, str(m.invariant_errors.slice(0, 3))])
		print("  %dv%d: %d-%d" % [fmt, fmt, m.rules.score[0], m.rules.score[1]])
		m.queue_free()

func test_single_control() -> void:
	var m := _hm({})
	var kai = _by_cid(m, 0, "kai")
	var ghost = _by_cid(m, 0, "ghost")
	_run(m, 1.6)
	ok(m.controlled == kai, "controlo a KAI desde el saque")
	ok(kai.has_ball, "el base sube el balón")
	m.request_pass(kai, ghost)
	_run_until(m, 1.2, func(): return ghost.has_ball)
	ok(ghost.has_ball, "el pase llega al compañero")
	ok(m.controlled == kai, "tras pasar sigo controlando a KAI")
	var r = m.teams[1][0]
	m.ball.give(r)
	m._gain(r, "steal")
	ok(m.controlled == kai, "tras perder el balón sigo controlando a KAI")
	_run(m, 2.0)
	ok(m.controlled == kai and m.invariant_errors.is_empty(), "sin cambios de control ni errores")
	m.queue_free()
	# modo equipo (aparte): el control sigue al balón
	var t := _hm({"control": "team"})
	var kai2 = _by_cid(t, 0, "kai")
	var ghost2 = _by_cid(t, 0, "ghost")
	_run(t, 1.6)
	t.request_pass(kai2, ghost2)
	_run_until(t, 1.2, func(): return ghost2.has_ball)
	ok(t.controlled == ghost2, "modo equipo: el control pasa al que recibe")
	t.queue_free()

func _clear_rivals(m: Match, away: Vector3) -> void:
	for d in m.teams[1]:
		d.position = away + Vector3(d.slot * 0.9, 0, 0)
		d.vel = Vector3.ZERO

func test_call_for_ball() -> void:
	var m := _hm({})
	var kai = _by_cid(m, 0, "kai")
	var ghost = _by_cid(m, 0, "ghost")
	_run(m, 1.6)
	m.request_pass(kai, ghost)
	_run_until(m, 1.2, func(): return ghost.has_ball)
	ok(ghost.has_ball, "GHOST tiene el balón")
	# solo y con la línea limpia: el compañero pasa
	kai.position = Vector3(-6.6, 0, 1.0)
	ghost.position = Vector3(-4.5, 0, 5.5)
	_clear_rivals(m, Vector3(5.0, 0, 7.0))
	m.call_for_ball(kai)
	var got := false
	for i in 90:
		m.step(1.0 / 60.0)
		_clear_rivals(m, Vector3(5.0, 0, 7.0))
		if kai.has_ball:
			got = true
			break
	ok(got, "pedir el balón estando solo: me lo pasan")
	# marcado de cerca: lo evalúa y NO pasa
	m.request_pass(kai, ghost)
	_run(m, 1.0)
	var n0 := m.log_events.size()
	kai.position = Vector3(-6.6, 0, 1.0)
	var d = m.teams[1][0]
	d.position = kai.position + Vector3(0.6, 0, 0.3)
	m.call_for_ball(kai)
	var refused := false
	for e in m.log_events.slice(n0):
		if e[1] == "call" and not e[2]["ok"]:
			refused = true
	ok(refused, "pedir el balón estando cubierto: el compañero no lo fuerza")
	m.queue_free()

func test_fake() -> void:
	var m := _hm({"no_skills": true})
	var kai = _by_cid(m, 0, "kai")
	_run(m, 1.6)
	kai.position = Vector3(0, 0, 6.0)
	kai.cancel_to_free()
	kai.intent.clear()
	kai.intent.shoot_down = true
	kai.intent.shoot_held = true
	kai.step(1.0 / 60.0)
	ok(kai.state == Player.SHOOT, "pulsar TIRAR empieza el tiro sin espera")
	kai.intent.clear()
	kai.intent.shoot_up = true
	kai.step(1.0 / 60.0)
	ok(kai.state == Player.FAKE and kai.has_ball, "toque breve = finta (conserva el balón)")
	for i in 30:
		kai.intent.clear()
		kai.step(1.0 / 60.0)
	ok(kai.state == Player.FREE, "la finta termina y vuelve a poder actuar")
	kai.intent.clear()
	kai.intent.shoot_down = true
	kai.intent.shoot_held = true
	kai.step(1.0 / 60.0)
	var released := false
	for i in 80:
		kai.intent.clear()
		kai.intent.shoot_held = true
		kai.step(1.0 / 60.0)
		if m.ball.state == Ball.S.SHOT:
			released = true
			break
	ok(released, "mantener TIRAR lanza el tiro en el punto alto")
	print("  tiro mantenido: calidad %s, prob %.2f" % [m.last_shot.get("info", {}).get("timing", "?"), float(m.last_shot.get("info", {}).get("p", 0.0))])
	# (v0.14) antes mantener contaba como «bien»: el momento de soltar no importaba. Ahora sale solo pero TARDE.
	ok(released and m.last_shot.get("info", {}).get("timing", "") == "late", "mantener sin soltar sale solo, pero TARDE (%s)" % m.last_shot.get("info", {}).get("timing", "?"))
	m.queue_free()

func test_positions() -> void:
	var m := _hm({"format": 3, "human": "kai"})
	var pg = _by_cid(m, 0, "kai")
	var c = _by_cid(m, 0, "rocco")
	var sf = _by_cid(m, 0, "ghost")
	ok(pg.position_id == "PG" and c.position_id == "C" and sf.position_id == "SF", "posiciones asignadas")
	var diff := 0
	for k in ["speed", "accel", "turn", "pass_speed", "shot_tempo", "reach", "dunk_range", "screen_power", "box_out"]:
		if absf(pg.pv(k, 0.0) - c.pv(k, 0.0)) > 0.01:
			diff += 1
	ok(diff >= 8, "base y pívot difieren en movimiento, alcance y ritmo (%d valores)" % diff)
	ok(pg.pv("speed") * pg.pv("accel") > c.pv("speed") * c.pv("accel") * 1.2, "el base acelera bastante más que el pívot")
	# movimientos base
	m.ball.give(c)
	c.position = Vector3(-2.6, 0, 2.6)
	c.cancel_to_free()
	ok(c.can_post(), "el pívot puede jugar de espaldas cerca de la zona")
	m.ball.give(pg)
	pg.position = Vector3(-2.6, 0, 2.6)
	ok(not pg.can_post(), "el base no juega de espaldas")
	pg.energy = 1.0
	pg.cancel_to_free()
	pg.drib_log.clear()
	var e_pg: float = pg.drib_cost("cross")
	pg.begin_crossover()
	ok(absf(pg.energy - (1.0 - e_pg)) < 0.001 and e_pg < 0.6 * c.drib_cost("cross"), "el regate del base gasta mucha menos energía que el del pívot (%.3f frente a %.3f)" % [e_pg, c.drib_cost("cross")])
	# giro del alero: va hacia el aro con un defensor delante
	m.ball.give(sf)
	sf.position = Vector3(0, 0, 5.0)
	sf.cancel_to_free()
	sf.vel = Vector3(0, 0, -4.0)
	var d = m.teams[1][0]
	d.position = Vector3(0, 0, 3.6)
	ok(sf.can_spin(), "el alero puede girar ante un defensor yendo al aro")
	m.ball.give(pg)
	pg.position = Vector3(0, 0, 5.0)
	pg.vel = Vector3(0, 0, -4.0)
	pg.cancel_to_free()
	ok(not pg.can_spin(), "el base no tiene el giro como movimiento base")
	m.queue_free()

func test_skills() -> void:
	ok(Db.skills.size() >= 10, "catálogo con %d habilidades" % Db.skills.size())
	var per := {}
	for id in Db.skills:
		for pos in Db.skills[id]["positions"]:
			per[pos] = per.get(pos, 0) + 1
	var each := true
	for pos in ["PG", "SG", "SF", "PF", "C"]:
		each = each and per.get(pos, 0) >= 2
	ok(each, "al menos 2 habilidades por posición %s" % str(per))
	var m := _hm({"human": "brick", "no_ai_skills": true})
	var br = _by_cid(m, 0, "brick")
	br.skills = {}
	var dist: float = 3.3 + br.pv("dunk_range", 0.0) + 0.3
	ok(not br.can_dunk(dist), "sin habilidad: no hay mate desde %.2f m" % dist)
	br.skills = {"pf_potente": 1}
	ok(br.can_dunk(dist), "con Mate potente: mate desde %.2f m" % dist)
	# bloqueo de rebote: el rival cerca pierde alcance
	var rival = m.teams[1][0]
	rival.position = Vector3(0, 0, 2.4)
	br.position = Vector3(0, 0, 1.6)
	br.skills = {}
	var f0: float = m.rebound_factor(rival)
	br.skills = {"c_bloqueo": 2}
	var f1: float = m.rebound_factor(rival)
	print("  rebote del rival: %.2f sin bloqueo, %.2f con bloqueo" % [f0, f1])
	ok(f1 < f0 - 0.2, "Bloqueo de rebote quita alcance al rival (%.2f -> %.2f)" % [f0, f1])
	# tiro tras parada: no penaliza el desequilibrio
	br.skills = {}
	br.cancel_to_free()
	br.state = Player.SHOOT
	br.st = {"mods": {}}
	var a0: Dictionary = m.shot_chance(br, 0.0, 4.0)
	br.st = {"mods": {"no_balance": true, "bonus": 0.05}}
	var a1: Dictionary = m.shot_chance(br, 0.0, 4.0)
	print("  tiro en carrera: %.2f sin habilidad, %.2f con Tiro tras parada" % [a0["p"], a1["p"]])
	ok(float(a1["p"]) > float(a0["p"]) + 0.03, "Tiro tras parada sube el acierto en carrera (%.2f -> %.2f)" % [a0["p"], a1["p"]])
	br.cancel_to_free()
	m.queue_free()
	# efecto en partido: mismo partido con y sin las habilidades del humano (en este caso la IA juega por él)
	var used := 0
	var mm := Match.new()
	mm.configure({"mode": "match", "headless": true, "ai_only": true, "seed": 21, "minutes": 2.0, "target": 21, "difficulty": "normal", "human": "kai"})
	add_child(mm)
	mm.set_physics_process(false)
	for i in int(150 * 60):
		mm.step(1.0 / 60.0)
		if mm.phase == "over":
			break
	for e in mm.log_events:
		if e[1] == "skill":
			used += 1
	print("  habilidades activadas en un partido de 2 min: %d" % used)
	ok(used > 0, "las habilidades se activan en partido (%d veces)" % used)
	mm.queue_free()
	# niveles: más nivel, más efecto
	ok(Db.skill_value("pf_potente", "range_bonus", 3) > Db.skill_value("pf_potente", "range_bonus", 1), "la mejora aumenta el efecto")
	ok(Db.skill_effects_text("sg_recibe", 2).size() > 0, "los efectos se explican con números")

func test_spacing() -> void:
	var m := Match.new()
	m.configure({"mode": "match", "headless": true, "ai_only": true, "seed": 44, "minutes": 2.0, "target": 21, "difficulty": "normal", "human": "kai"})
	add_child(m)
	m.set_physics_process(false)
	var sum := 0.0
	var n := 0
	for i in int(100 * 60):
		m.step(1.0 / 60.0)
		if m.phase == "over":
			break
		if m.phase == "live" and i % 30 == 0 and m.ball.state == Ball.S.HELD:
			var off: Array = m.teams[m.ball.holder.team]
			var mind := 99.0
			for a in off.size():
				for b in range(a + 1, off.size()):
					mind = minf(mind, off[a].dist_to(off[b]))
			sum += mind
			n += 1
	var avg := sum / maxf(1, n)
	print("  distancia mínima media entre atacantes: %.2f m (%d muestras)" % [avg, n])
	ok(avg > 2.6, "los atacantes mantienen espacios (distancia mínima media %.1f m)" % avg)
	m.queue_free()

func test_progress() -> void:
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	var v1 := Save._migrate({"schema": 1, "unlocked": ["kai", "rocco", "nova"]})
	ok("ghost" in v1["unlocked"] and "brick" in v1["unlocked"] and v1["schema"] == Save.SCHEMA, "migración v1 -> actual añade GHOST y BRICK")
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	# (v0.13) una partida nueva empieza con 500 monedas y el nivel de personaje lo limita el de cuenta:
	# aquí se prueba la compra sin monedas y la subida de nivel, así que se parte de 0 y de cuenta nivel 10
	Save.data["coins"] = 0
	Save.data["profile"]["level"] = 10
	ok(Save.skill_level("pg_relampago") == 1 and Save.skill_level("pg_lectura") == 0, "gratis desbloqueada, de pago bloqueada")
	ok(not Save.buy_skill("pg_lectura"), "sin monedas no se compra")
	Save.add_coins(1000)
	ok(Save.buy_skill("pg_lectura") and Save.skill_level("pg_lectura") == 1, "comprar habilidad")
	ok(Save.upgrade_skill("pg_relampago") and Save.skill_level("pg_relampago") == 2, "mejorar habilidad")
	Save.set_loadout("kai", ["pg_lectura", "sg_atras", "c_tapon"])
	ok(Save.loadout("kai").size() <= int(Db.skills_doc["slots"]) and not "c_tapon" in Save.loadout("kai"), "equipación limitada y solo compatibles")
	Save.add_char_xp("kai", 350)
	ok(Save.char_level("kai") == 2, "nivel de personaje sube")
	Save.save_game()
	Save.load_game()
	ok(Save.skill_level("pg_relampago") == 2 and Save.skill_level("pg_lectura") == 1 and Save.char_level("kai") == 2, "el progreso persiste tras guardar y cargar")
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
	Save.load_game()

func _tick(m: Match, n := 1) -> void:
	for k in n:
		VInput._physics_process(1.0 / 60.0)
		m.step(1.0 / 60.0)

## Suelta un botón como si se hubiera mantenido `secs` segundos reales (sin gráficos la simulación va mucho
## más rápida que el reloj real y la finta se decide con la duración real del toque).
func _rel(btn: String, secs: float) -> void:
	if VInput._cur.has(btn):
		VInput._cur[btn]["t0"] = Time.get_ticks_usec() - int(secs * 1e6)
	VInput.release(btn)

func _results(m: Match) -> Dictionary:
	var out := {"lost": 0, "dup": 0, "ign": 0, "n": 0}
	for e in m.human_input.presses:
		out["n"] += 1
		var r: String = e["result"]
		if r.begins_with("ignorada"):
			out["ign"] += 1
		elif r == "" or r.begins_with("perdida"):
			out["lost"] += 1
		elif r.contains(" + "):
			out["dup"] += 1
	return out

func test_input_e2e() -> void:
	VInput.clear()
	var m := _hm({"mode": "lab", "drive_input": true, "human": "nova", "no_skills": true})
	var me = m.controlled
	var mate = m.teams[0][1]
	_tick(m, 95)
	ok(mate.has_ball and m.phase == "live", "laboratorio: el compañero tiene el balón")
	_tick(m, 120)
	ok(mate.has_ball, "laboratorio: el compañero lo guarda hasta que lo pidas")
	# A) PEDIR y mantener el botón mientras llega el balón: esa pulsación NO se convierte en tiro
	var id_call := VInput.press("shoot")
	var got := false
	for k in 90:
		_tick(m)
		if me.has_ball:
			got = true
	_tick(m, 15)
	_rel("shoot", 1.8)
	_tick(m, 20)
	var e_call: Dictionary = m.human_input.find(id_call)
	ok(got, "PEDIR: el compañero me pasa")
	ok(e_call.get("sem", "") == "call" and e_call.get("result", "") == "pedir", "la pulsación de PEDIR queda como PEDIR (%s)" % str(e_call))
	ok(me.has_ball and not me.state in [Player.SHOOT, Player.FAKE] and m.ball.state == Ball.S.HELD, "mantener PEDIR al recibir no dispara ni finta")
	# B) una pulsación nueva y deliberada tras recibir sí tira (sin bloqueo general)
	var id_shot := VInput.press("shoot")
	_tick(m, 30)
	_rel("shoot", 0.5)
	_tick(m, 30)
	ok(m.human_input.find(id_shot).get("result", "") == "tiro", "nueva pulsación tras recibir = tiro (%s)" % m.human_input.find(id_shot).get("result", "?"))
	# esperar a que vuelva el balón al compañero (o recogerlo) y pedirlo otra vez
	_tick(m, 150)
	if not mate.has_ball:              # si el rebote lo cogí yo, se lo devuelvo al compañero
		m.ball.give(mate)
		m._gain(mate, "pass")
	_tick(m, 30)
	VInput.press("shoot")
	_tick(m, 2)
	_rel("shoot", 0.05)
	for k in 120:
		_tick(m)
		if me.has_ball:
			break
	_tick(m, 12)
	ok(me.has_ball, "segunda petición: recibo")
	# C) FPS bajos: la suelta llega a la simulación 0,4 s después, pero el toque real fue corto -> finta
	var id_f := VInput.press("shoot")
	_tick(m, 1)
	_rel("shoot", 0.09)              # toque real de 90 ms...
	_tick(m, 0)
	var e_f: Dictionary = m.human_input.find(id_f)
	# ...pero simulamos un fotograma lento: la suelta se entrega tras 24 pasos sin procesarla antes
	var saved: Array = VInput._pending.duplicate()
	VInput._pending = []
	for k in 24:
		VInput._physics_process(1.0 / 60.0)
		m.step(1.0 / 60.0)
	VInput._pending = saved
	_tick(m, 30)
	ok(e_f.get("result", "") == "finta", "toque corto con la suelta retrasada 0,4 s = finta (%s)" % e_f.get("result", "?"))
	ok(me.has_ball, "tras la finta conservo el balón")
	# D) fintas repetidas moviéndome
	VInput.stick = Vector2(0.7, -0.3)
	var pos0: Vector3 = me.position
	var ids: Array = []
	for r in 5:
		ids.append(VInput.press("shoot"))
		_tick(m, 4)
		_rel("shoot", 0.07 + 0.02 * r)
		_tick(m, 30)
	VInput.stick = Vector2.ZERO
	var fakes := 0
	for id in ids:
		if m.human_input.find(id).get("result", "") == "finta":
			fakes += 1
	ok(fakes == 5, "5 fintas seguidas = 5 fintas (%d)" % fakes)
	ok(me.position.distance_to(pos0) > 0.5, "me muevo mientras pulso (%.2f m)" % me.position.distance_to(pos0))
	# E) pulsar TIRAR durante un regate: se guarda y se aplica al acabar (no se pierde)
	var id_cross := VInput.press("action")
	_tick(m, 2)
	_rel("action", 0.04)
	var id_after := VInput.press("shoot")
	_tick(m, 45)
	_rel("shoot", 0.75)
	_tick(m, 40)
	var ra: String = m.human_input.find(id_after).get("result", "")
	ok(str(m.human_input.find(id_cross).get("result", "")).begins_with("regate") and ra in ["tiro", "bandeja", "mate"], "TIRAR durante un regate se aplica después (%s)" % ra)
	var res := _results(m)
	print("  registro: %d pulsaciones, %d perdidas, %d duplicadas, %d ignoradas" % [res["n"], res["lost"], res["dup"], res["ign"]])
	ok(res["lost"] == 0 and res["dup"] == 0, "ninguna pulsación perdida ni duplicada")
	VInput.clear()
	m.queue_free()

# ------------------------------------------------------------------ efecto de pantalla, corte y defensa intensa
## Escenas mínimas sin IA: solo se mueven los jugadores implicados, con la misma física del partido.

func _drive(m: Match, ps: Array, secs: float, set_intent: Callable) -> void:
	for i in int(secs * 60.0):
		for p in ps:
			p.intent.clear()
		set_intent.call()
		for p in ps:
			p.step(1.0 / 60.0)
		m._separate()

func test_off_ball_effects() -> void:
	# PANTALLA (v0.4): jugada 2v2 de tests/screen_scenario.gd. El defensor de la IA sigue al base con su lógica
	# normal; la pantalla solo actúa por cuerpo (colisión), rodeo y un desequilibrio breve tras el choque.
	var res := {}
	for ws in [false, true]:
		var m := _hm({"format": 2, "human": "kai", "lineup_seed": 0})
		res[ws] = await ScreenScenario.run(m, ws, 1.6)
		m.queue_free()
	var gain := 0.0
	var win := 0
	var fs: Array = res[false]["frames"]
	var fc: Array = res[true]["frames"]
	for i in mini(fs.size(), fc.size()):
		var sep_c := Vector2(fc[i]["kai"][0] - fc[i]["d1"][0], fc[i]["kai"][1] - fc[i]["d1"][1]).length()
		var sep_s := Vector2(fs[i]["kai"][0] - fs[i]["d1"][0], fs[i]["kai"][1] - fs[i]["d1"][1]).length()
		gain = maxf(gain, sep_c - sep_s)
		if float(fs[i]["contest"]) - float(fc[i]["contest"]) >= 0.2:
			win += 1
	var hit: Dictionary = res[true]["hit"]
	print("  pantalla: choque a %.2f m/s, desequilibrio %.2f s; ventaja máxima +%.2f m; %.2f s con menos presión de tiro" % [
		float(hit.get("closing", 0.0)), float(hit.get("dur", 0.0)), gain, win / 60.0])
	ok(not hit.is_empty(), "la pantalla registra el choque con el defensor")
	ok(gain > 0.35 and gain < 1.3, "la pantalla da ventaja sin exagerar (+%.2f m; esperado 0,35..1,3)" % gain)
	ok(win >= 12, "la pantalla abre una ventana de tiro con menos presión (%.2f s)" % (win / 60.0))
	ok(float(res[true]["max_jump"]) <= float(res[true]["max_speed"]) + 0.6, "el defensor no se desplaza a saltos (%.2f m/s)" % res[true]["max_jump"])
	ok(float(res[true]["max_speed"]) <= 7.5, "el defensor no supera su velocidad (%.2f m/s)" % res[true]["max_speed"])
	# (v0.5) el defensor ya lee con retraso también sin pantalla, así que su recorrido no sirve para ver el rodeo:
	# se comprueba que no atraviesa al que pone la pantalla y que esta le hace perder terreno respecto a su sitio.
	var min_sr := 9.0
	for f in fc:
		min_sr = minf(min_sr, Vector2(f["d1"][0] - f["rocco"][0], f["d1"][1] - f["rocco"][1]).length())
	print("  pantalla: distancia mínima defensor-bloqueador %.2f m" % min_sr)
	ok(min_sr >= 0.5, "el defensor no atraviesa la pantalla (mínimo %.2f m)" % min_sr)
	# (la pérdida de terreno ya la miden «ventaja» y «ventana de tiro» de arriba)
	# CORTE: arrancada hacia el aro más rápida que correr sin más y pide el balón con prioridad
	var dist := []
	for cut in [false, true]:
		var m := _hm({"format": 3, "human": "kai"})
		var a = _by_cid(m, 0, "ghost")
		m.ball.give(_by_cid(m, 0, "rocco"))   # lo lleva un compañero de la IA (que decide si pasa)
		a.position = Vector3(5.5, 0, 6.0)
		a.cancel_to_free()
		a.energy = 1.0
		if cut:
			a.begin_cut()
		var start: float = a.dist_rim()
		_drive(m, [a], 0.8, func(): a.intent.move = Vector2(-a.position.x, -a.position.z).normalized())
		dist.append(start - a.dist_rim())
		if cut:
			var called := false
			for e in m.log_events:
				if e[1] == "call" and e[2].get("cut", false):
					called = true
			ok(called, "el corte pide el balón")
		m.queue_free()
	print("  corte: %.2f m hacia el aro en 0,8 s corriendo y %.2f m cortando" % [dist[0], dist[1]])
	ok(dist[1] > dist[0] * 1.15, "el corte gana terreno respecto a correr (%.2f vs %.2f m)" % [dist[1], dist[0]])
	# DEFENSA INTENSA: mantener DEFENSA te coloca entre tu marca y el aro y aumenta la presión de tiro
	var cont := []
	for guard in [false, true]:
		var m := _hm({"format": 3, "human": "kai"})
		var h = m.teams[1][0]
		var d = _by_cid(m, 0, "kai")
		for p in m.players:
			if p != h and p != d:
				p.position = Vector3(20, 0, 20) + Vector3(0, 0, m.players.find(p))
		m.ball.give(h)
		h.position = Vector3(4.0, 0, 6.5)
		h.cancel_to_free()
		d.position = Vector3(6.2, 0, 5.2)
		d.cancel_to_free()
		d.defending = true
		d.mark = h
		_drive(m, [h, d], 1.0, func():
			h.intent.move = Vector2(-0.35, -1).normalized() * 0.45
			d.intent.guard_held = guard)
		var to_rim: Vector3 = (Court.rim() - h.position)
		to_rim.y = 0
		var to_d: Vector3 = d.position - h.position
		to_d.y = 0
		cont.append([m._raw_contest(h), to_d.normalized().dot(to_rim.normalized())])
		m.queue_free()
	print("  defensa intensa: presión sobre el tiro %.2f sin mantener DEFENSA y %.2f manteniéndolo (delante del aro: %.2f / %.2f)" % [
		cont[0][0], cont[1][0], cont[0][1], cont[1][1]])
	ok(cont[1][1] > 0.8, "la defensa intensa te coloca entre tu marca y el aro")
	ok(cont[1][0] > cont[0][0] + 0.2, "la defensa intensa sube la presión sobre el tiro")
