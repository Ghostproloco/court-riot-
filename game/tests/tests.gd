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
	else:
		fails += 1
		print("  FALLA: ", what)

func _ready() -> void:
	var sims := 6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sims="):
			sims = int(a.split("=")[1])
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
	print("== entradas táctiles")
	await test_vinput()
	print("RESULTADO: %d bien, %d fallos" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)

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
	var total := {"shots": 0, "makes": 0, "pts": 0, "games": 0, "steals": 0, "blocks": 0, "passes": 0}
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
		for e in m.log_events:
			if e[1] == "score" and e[2]["counted"]:
				scored_events += 1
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
