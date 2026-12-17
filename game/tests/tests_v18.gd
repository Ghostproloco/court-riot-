## Pruebas de la v0.18 (fase 4): modos offline. Datos de modos, IA de nivel continuo y estilos, canasta sobre la
## bocina, reglas especiales (valor del triple y del mate), KING OF THE COURT (racha, hitos una vez, abandonar =
## derrota), RIOT CUP (cuadro coherente, guardado entre partidos, premios por ronda y trofeos), STREET LEAGUE
## (13 divisiones, PL, ascensos, retos), LAST SHOT (20 situaciones que se juegan y terminan), eventos semanales
## (día, tema, modificadores, premio una vez por fecha, cambiar la fecha no bloquea) y pantallas.
## Guarda y restaura la partida guardada.
extends Node

var h
var backup_file := ""
var backup_data := {}

func run(host) -> void:
	h = host
	backup_file = FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	backup_data = Save.data.duplicate(true)
	print("== v0.18: datos de modos")
	test_data()
	print("== v0.18: IA de nivel continuo y estilos")
	test_ai_level()
	print("== v0.18: canasta sobre la bocina")
	test_buzzer()
	print("== v0.18: reglas especiales (valor del triple y del mate)")
	test_point_mods()
	print("== v0.18: partidos de modo (IA y estilo del rival)")
	test_mode_matches()
	print("== v0.18: KING OF THE COURT")
	test_kotc()
	print("== v0.18: RIOT CUP")
	test_cup()
	print("== v0.18: STREET LEAGUE")
	test_league()
	print("== v0.18: RIVAL NIGHT")
	test_rival()
	print("== v0.18: LAST SHOT")
	test_lastshot()
	print("== v0.18: eventos semanales")
	test_events()
	print("== v0.18: pantallas de modos")
	await test_menu()
	Events.date_override = ""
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

## Resultado inventado para probar los modos sin jugar el partido entero.
func _res(won: bool, a: int, b: int, st := {}) -> Dictionary:
	var s := {"pts": 0, "ast": 0, "reb": 0, "stl": 0, "blk": 0, "fgm": 0, "fga": 0, "tov": 0, "tpm": 0, "dnk": 0}
	s.merge(st, true)
	return {"winner": 0 if won else 1, "score": [a, b], "players": [{"cid": "kai", "team": 0, "human": true, "stats": s, "pos": "PG"}]}

# ------------------------------------------------------------------ datos

func test_data() -> void:
	var M: Dictionary = Db.modes
	h.ok(not M.is_empty(), "data/modes.json se carga")
	var names := []
	for d in M["league"]["divisions"]:
		names.append(d["name"])
	h.ok(names == ["BRONCE III", "BRONCE II", "BRONCE I", "PLATA III", "PLATA II", "PLATA I", "ORO III", "ORO II", "ORO I", "PLATINO", "DIAMANTE", "ELITE", "LEYENDA"],
		"STREET LEAGUE: las 13 divisiones en orden")
	var lv_ok := true
	for i in range(1, names.size()):
		if float(M["league"]["divisions"][i]["level"]) <= float(M["league"]["divisions"][i - 1]["level"]):
			lv_ok = false
	h.ok(lv_ok, "cada división tiene una IA más lista que la anterior")
	h.ok("OFFLINE" in str(M["league"]["text"]) and "No hay jugadores humanos" in str(M["league"]["text"]), "la liga dice claramente que es offline")
	var styles: Dictionary = M["styles"]
	h.ok(styles.size() >= 8, "estilos: equilibrado + 7 (triples, gigantes, regate, defensa, velocidad, mates, pase)")
	var ros_ok := true
	for sid in styles.keys():
		for f in [1, 2, 3]:
			var r: Array = Modes.roster_for(sid, f)
			if r.size() != f:
				ros_ok = false
			for c in r:
				if not Db.chars.has(c) or not Db.chars[c]["ready"]:
					ros_ok = false
	h.ok(ros_ok, "cada estilo da una plantilla válida en 1x1, 2x2 y 3x3")
	var team_ok: bool = M["teams"].size() >= 8
	for t in M["teams"]:
		if not styles.has(str(t["style"])):
			team_ok = false
	h.ok(team_ok, "al menos 8 equipos de la IA para la copa, cada uno con estilo")
	var ls: Array = M["lastshot"]["list"]
	h.ok(ls.size() >= 20, "LAST SHOT: al menos 20 situaciones (%d)" % ls.size())
	var ids := {}
	var known := ["win", "stops", "oreb", "ast", "dunks", "my_stops", "inside_makes", "threes", "lost", "reb", "skill_makes", "opp_pts", "makes"]
	var ls_ok := true
	var kinds := {}
	for d in ls:
		ids[d["id"]] = true
		var su: Dictionary = d["setup"]
		if not int(su["format"]) in [1, 2, 3] or (su["score"] as Array).size() != 2 or float(su["time"]) <= 0.0 or not int(su["first"]) in [0, 1]:
			ls_ok = false
		for o in d.get("objectives", []) + d.get("fails", []):
			if not str(o["stat"]) in known:
				ls_ok = false
			kinds[str(o["stat"])] = true
		kinds["first%d" % int(su["first"])] = true
	h.ok(ids.size() == ls.size() and ls_ok, "LAST SHOT: ids únicos, preparación y objetivos válidos")
	h.ok(kinds.has("threes") and kinds.has("stops") and kinds.has("oreb") and kinds.has("ast") and kinds.has("first1"),
		"LAST SHOT: hay triple obligado, defensa final, robo, rebote ofensivo y asistencia ganadora")
	var days: Dictionary = M["events"]["days"]
	h.ok(days.size() == 7 and M["events"]["themes"].size() == 12, "eventos: 7 días y 12 temas")

# ------------------------------------------------------------------ IA

func test_ai_level() -> void:
	var m := _hm({"format": 1})
	var a := TeamAI.new(m, 1, "normal")
	var e := TeamAI.new(m, 1, "easy")
	var hd := TeamAI.new(m, 1, "hard")
	var ok := true
	for lvp in [[0.0, e], [0.5, a], [1.0, hd]]:
		var t := TeamAI.new(m, 1, "normal")
		t.set_level(float(lvp[0]))
		for k in TeamAI.LEVEL_KEYS:
			if absf(float(t.get(k)) - float(lvp[1].get(k))) > 0.001:
				ok = false
	h.ok(ok, "nivel 0 = fácil, 0,5 = normal, 1 = difícil (mismos parámetros)")
	var t1 := TeamAI.new(m, 1, "normal")
	t1.set_level(0.3)
	var t2 := TeamAI.new(m, 1, "normal")
	t2.set_level(0.8)
	h.ok(t2.react < t1.react and t2.steal_rate > t1.steal_rate and t2.read_delay < t1.read_delay, "más nivel: reacciona antes, roba más, lee antes")
	var t3 := TeamAI.new(m, 1, "normal")
	t3.set_level(5.0)
	h.ok(t3.level <= 1.15 and t3.react >= 0.13 and t3.timing_sd >= 0.035, "el nivel tiene tope (sin IA imposible)")
	var t4 := TeamAI.new(m, 1, "normal")
	t4.set_style("defenders")
	h.ok(t4.steal_rate > a.steal_rate and t4.style == "defenders", "estilo DEFENSORES: roba más")
	var t5 := TeamAI.new(m, 1, "normal")
	t5.set_style("shooters")
	h.ok(t5._sty("three") > 1.0 and t5._sty("drive") < 1.0, "estilo TIRADORES: prefiere el triple")
	m.queue_free()

# ------------------------------------------------------------------ reglas

func test_buzzer() -> void:
	var r := MatchRules.new()
	r.setup({"target": 99, "time_limit": 1.0, "no_overtime": true, "score": [10, 11]})
	h.ok(r.score == [10, 11], "marcador inicial configurable")
	r.running = true
	r.shot_released()
	r.tick(1.2)
	h.ok(r.await_buzzer and not r.over, "tiempo a cero con el tiro en el aire: espera al tiro")
	var res := r.basket(0, 2, true)
	h.ok(res["counted"] and r.over and r.winner == 0 and r.score == [12, 11], "la canasta sobre la bocina vale y gana")
	var r2 := MatchRules.new()
	r2.setup({"target": 99, "time_limit": 1.0, "no_overtime": true, "score": [10, 11]})
	r2.running = true
	r2.shot_released()
	r2.tick(1.2)
	r2.shot_over()
	h.ok(r2.over and r2.winner == 1, "si el tiro falla, se acaba el partido")
	var r3 := MatchRules.new()
	r3.setup({"target": 99, "time_limit": 1.0, "no_overtime": true, "score": [11, 11]})
	r3.running = true
	r3.tick(1.2)
	h.ok(r3.over and r3.winner == -1, "sin tiro en el aire y sin prórroga: empate = sin ganador")
	var r4 := MatchRules.new()
	r4.setup({"target": 21, "time_limit": 1.0, "score": [5, 5]})
	r4.running = true
	r4.shot_released()
	r4.tick(1.2)
	r4.shot_over()
	h.ok(r4.overtime and not r4.over, "partido normal empatado: tras el tiro fallado, prórroga")

func test_point_mods() -> void:
	var m := _hm({"format": 1, "pts_three": 4, "pts_dunk": 3, "target": 99})
	var p = m.teams[0][0]
	m._on_scored({"shooter": p, "team": 0, "points": 3, "cleared": true, "info": {"three": true}})
	h.ok(m.rules.score[0] == 4 and int(p.stats["tpm"]) == 1 and int(p.stats["pts"]) == 4, "con «el triple vale 4»: suma 4 y cuenta como triple")
	m._on_scored({"shooter": p, "team": 0, "points": 2, "cleared": true, "dunk": true, "info": {"three": false}})
	h.ok(m.rules.score[0] == 7, "con «el mate vale 3»: suma 3")
	m.queue_free()
	var m2 := _hm({"format": 1, "target": 99})
	var p2 = m2.teams[0][0]
	m2._on_scored({"shooter": p2, "team": 0, "points": 3, "cleared": true, "info": {"three": true}})
	h.ok(m2.rules.score[0] == 3, "sin regla especial: el triple vale 3")
	m2.queue_free()

func test_mode_matches() -> void:
	_fresh()
	var errs := 0
	for c in [Modes.kotc_cfg(), Modes.league_cfg()]:
		c["headless"] = true
		c["seed"] = 21
		var m := Match.new()
		m.configure(c)
		add_child(m)
		m.set_physics_process(false)
		h.ok(m.teams[1].size() == int(c["format"]) and absf(m.ai[1].level - float(c["ai_level"])) < 0.001 and m.ai[1].style == str(c["rival_style"]),
			"%s: rival con su plantilla, nivel %.2f y estilo «%s»" % [c["series"], float(c["ai_level"]), c["rival_style"]])
		for i in int(45.0 * 60.0):
			m.step(1.0 / 60.0)
		errs += m.invariant_errors.size()
		var fga := 0
		for p in m.players:
			fga += int(p.stats["fga"])
		h.ok(fga > 0, "%s: 45 s jugados con tiros (%d)" % [c["series"], fga])
		m.queue_free()
	h.ok(errs == 0, "sin errores de invariantes")

# ------------------------------------------------------------------ KING OF THE COURT

func test_kotc() -> void:
	_fresh()
	var c := Modes.kotc_cfg()
	h.ok(int(c["format"]) == 1 and (c["roster1"] as Array).size() == 1 and c["roster1"][0] != Save.data["selected"], "1 contra 1 contra otro personaje")
	h.ok(absf(float(c["ai_level"]) - 0.2) < 0.001, "la primera IA es suave (20 %)")
	var opps := {}
	var c0 := int(Save.data["coins"])
	for i in 3:
		opps[Modes.kotc_cfg()["roster1"][0]] = true
		Modes.on_start(Modes.kotc_cfg())
		Modes.on_result({"series": "kotc"}, _res(true, 11, 6), "k%d" % i)
	var s := Modes.state("kotc")
	h.ok(int(s["streak"]) == 3 and int(s["best"]) == 3 and opps.size() == 3, "3 victorias: racha 3 contra 3 rivales distintos")
	h.ok(Save.was_granted("kotc:m3") and int(Save.data["coins"]) == c0 + 300, "hito de 3 victorias entregado (+300)")
	h.ok(float(Modes.kotc_cfg()["ai_level"]) > 0.3, "la IA sube con la racha")
	var before := s.duplicate(true)
	Modes.on_result({"series": "kotc"}, _res(true, 11, 6), "k2")
	h.ok(int(Modes.state("kotc")["streak"]) == int(before["streak"]), "el mismo partido no cuenta dos veces")
	Modes.on_start(Modes.kotc_cfg())
	Modes.on_result({"series": "kotc"}, _res(false, 7, 11), "k9")
	s = Modes.state("kotc")
	h.ok(int(s["streak"]) == 0 and int(s["best"]) == 3, "al perder: racha a 0, el récord se queda")
	# abandonar = derrota
	for i in 2:
		Modes.on_start(Modes.kotc_cfg())
		Modes.on_result({"series": "kotc"}, _res(true, 11, 4), "a%d" % i)
	Modes.on_start(Modes.kotc_cfg())
	Modes.on_start(Modes.kotc_cfg())      # reinicia sin terminar
	h.ok(int(Modes.state("kotc")["streak"]) == 0 and "abandonado" in str(Modes.state("kotc")["note"]), "reiniciar o salir a mitad cuenta como derrota")
	# los hitos no se repiten en otra racha
	var c1 := int(Save.data["coins"])
	for i in 3:
		Modes.on_start(Modes.kotc_cfg())
		Modes.on_result({"series": "kotc"}, _res(true, 11, 4), "b%d" % i)
	h.ok(int(Save.data["coins"]) == c1, "el hito de 3 no se cobra dos veces")
	var lv_ok := true
	for k in 40:
		if Modes.kotc_level(k + 1) < Modes.kotc_level(k) or Modes.kotc_level(k) > 1.15:
			lv_ok = false
	h.ok(lv_ok, "la dificultad sube poco a poco y tiene tope")
	h.ok(Modes.KOTC_MILESTONES == [3, 5, 10, 15, 20], "hitos a 3, 5, 10, 15 y 20")

# ------------------------------------------------------------------ RIOT CUP

func test_cup() -> void:
	_fresh()
	Modes.cup_start("normal", 123)
	var s := Modes.state("cup")
	var teams: Array = s["teams"]
	var uniq := {}
	for t in teams:
		uniq[t] = true
	h.ok(teams.size() == 8 and uniq.size() == 8 and Modes.ME in teams, "8 equipos distintos, tú incluido")
	h.ok(Modes.cup_pairs(0).size() == 4, "cuartos: 4 cruces")
	var c := Modes.cup_cfg()
	h.ok(absf(float(c["ai_level"]) - 0.4) < 0.001 and int(c["format"]) == 3 and str(c["rival_name"]) == Modes.team_name(Modes.cup_opponent()), "partido de cuartos: 3x3, IA de cuartos y nombre del rival")
	Modes.on_result(c, _res(true, 15, 9), "c1")
	s = Modes.state("cup")
	var g0: Array = s["games"][0]
	var coh := g0.size() == 4
	for g in g0:
		if not (g[4] == g[0] or g[4] == g[1]):
			coh = false
		if g[4] == g[0] and int(g[2]) <= int(g[3]) or g[4] == g[1] and int(g[3]) <= int(g[2]):
			coh = false
	h.ok(coh and int(s["round"]) == 1, "cuartos jugados: 4 resultados coherentes (gana quien más anota) y pasas a semifinal")
	var p1: Array = Modes.cup_pairs(1)
	h.ok(p1.size() == 2 and p1[0][0] == g0[0][4] and p1[1][1] == g0[3][4], "semifinales con los ganadores de cuartos")
	# guardado entre partidos: se guarda y se vuelve a cargar
	Save.save_game()
	var saved := Save.data.duplicate(true)
	Save.load_game()
	h.ok(Modes.state("cup")["teams"] == saved["modes"]["cup"]["teams"] and int(Modes.state("cup")["round"]) == 1, "el cuadro se guarda entre partidos")
	Modes.on_result(Modes.cup_cfg(), _res(true, 15, 12), "c2")
	h.ok(absf(float(Modes.cup_cfg()["ai_level"]) - 0.62) < 0.001, "la final tiene la IA más lista")
	var gems0 := Save.gems()
	var out := Modes.on_result(Modes.cup_cfg(), _res(false, 13, 15), "c3")
	s = Modes.state("cup")
	h.ok(bool(s["done"]) and bool(s["out"]) and str(s["champion"]) != Modes.ME and Save.gems() == gems0 + 5, "final perdida: subcampeón con su premio")
	h.ok(out.get("next", {}).is_empty() and "Eliminados" in "\n".join(out["lines"]), "sin siguiente partido y con el motivo")
	# copa ganada
	Modes.cup_start("hard", 77)
	var g1 := Save.gems()
	for i in 3:
		Modes.on_result(Modes.cup_cfg(), _res(true, 15, 10), "d%d" % i)
	s = Modes.state("cup")
	h.ok(str(s["champion"]) == Modes.ME and (s["trophies"] as Array).size() == 1 and s["trophies"][0]["diff"] == "hard" and Save.gems() == g1 + 40, "copa ganada: trofeo de oro y premio de campeón")
	# eliminado en cuartos: el resto se completa
	Modes.cup_start("easy", 5)
	Modes.on_result(Modes.cup_cfg(), _res(false, 9, 15), "e1")
	s = Modes.state("cup")
	h.ok((s["games"][2] as Array).size() == 1 and str(s["champion"]) != "" and str(s["champion"]) != Modes.ME, "eliminado en cuartos: el cuadro se completa hasta el campeón")

# ------------------------------------------------------------------ STREET LEAGUE

func test_league() -> void:
	_fresh()
	var s := Modes.state("league")
	h.ok(int(s["div"]) == 0 and str(Modes.league_div()["name"]) == "BRONCE III", "empiezas en BRONCE III")
	var c := Modes.league_cfg()
	h.ok(int(c["format"]) == 3 and absf(float(c["ai_level"]) - float(Modes.league_div()["level"])) < 0.001, "partido de liga con la IA de la división")
	Modes.on_result(c, _res(true, 15, 7), "l1")
	h.ok(int(Modes.state("league")["lp"]) == 40, "victoria amplia: +40 PL")
	h.ok(Save.was_granted("league:ch:0"), "reto de BRONCE III (ganar por 4) cumplido y pagado")
	Modes.on_result(Modes.league_cfg(), _res(false, 10, 15), "l2")
	h.ok(int(Modes.state("league")["lp"]) == 30, "derrota: -10 PL")
	var g0 := Save.gems()
	Modes.on_result(Modes.league_cfg(), _res(true, 15, 12), "l3")
	Modes.on_result(Modes.league_cfg(), _res(true, 15, 12), "l4")
	Modes.on_result(Modes.league_cfg(), _res(true, 15, 13), "l5")
	s = Modes.state("league")
	h.ok(int(s["div"]) == 1 and int(s["lp"]) == 0 and Save.was_granted("league:promo:0") and Save.gems() > g0, "100 PL: ascenso a BRONCE II con premio")
	for i in 5:
		Modes.on_result(Modes.league_cfg(), _res(false, 5, 15), "l6%d" % i)
	s = Modes.state("league")
	h.ok(int(s["div"]) == 1 and int(s["lp"]) == 0, "los PL no bajan de 0 y no se baja de división")
	var stys := {}
	for i in 6:
		stys[Modes.league_cfg()["rival_style"]] = true
		Modes.state("league")["seq"] = int(Modes.state("league")["seq"]) + 1
	Modes.state("league")["div"] = 9
	for i in 8:
		stys[Modes.league_cfg()["rival_style"]] = true
		Modes.state("league")["seq"] = int(Modes.state("league")["seq"]) + 1
	h.ok(stys.size() >= 4, "los rivales cambian de estrategia (%d estilos vistos)" % stys.size())
	Modes.state("league")["div"] = 12
	Modes.state("league")["lp"] = 90
	Modes.on_result(Modes.league_cfg(), _res(true, 15, 3), "l9")
	h.ok(int(Modes.state("league")["div"]) == 12 and int(Modes.state("league")["lp"]) == 130, "en LEYENDA no hay más ascensos: se acumulan PL")
	h.ok(Modes.challenge_ok({"stat": "opp_max", "goal": 8}, _res(true, 15, 8)) and not Modes.challenge_ok({"stat": "opp_max", "goal": 8}, _res(true, 15, 9))
		and not Modes.challenge_ok({"stat": "margin", "goal": 2}, _res(false, 10, 15)), "retos: solo cuentan ganando y con el valor pedido")

# ------------------------------------------------------------------ RIVAL NIGHT

func test_rival() -> void:
	_fresh()
	var stys := {}
	for tid in Db.modes["rival"]["teams"]:
		var c := Modes.rival_cfg(str(tid), "hard")
		stys[c["rival_style"]] = true
		if absf(float(c["ai_level"]) - 0.85) > 0.001:
			stys["mal"] = true
	h.ok(stys.size() == 7 and not stys.has("mal"), "RIVAL NIGHT: 7 equipos con 7 estrategias distintas")
	var c0 := int(Save.data["coins"])
	var c := Modes.rival_cfg("docks", "normal")
	Modes.on_result(c, _res(true, 15, 10), "r1")
	h.ok(int(Save.data["coins"]) == c0 + 300, "primera victoria contra los gigantes en normal: +300")
	Modes.on_result(c, _res(true, 15, 10), "r2")
	h.ok(int(Save.data["coins"]) == c0 + 300, "la segunda no repite el premio")
	var out := Modes.on_result(c, _res(false, 10, 15), "r3")
	h.ok(out["next_text"] == "REVANCHA" and not out["next"].is_empty(), "al perder ofrece la revancha")

# ------------------------------------------------------------------ LAST SHOT

func test_lastshot() -> void:
	_fresh()
	var ok := true
	for d in Events.lastshot_list():
		var c := Events.lastshot_cfg(str(d["id"]))
		if (c["roster0"] as Array).size() != int(d["setup"]["format"]) or (c["roster1"] as Array).size() != int(d["setup"]["format"]) or not bool(c["no_overtime"]):
			ok = false
	h.ok(ok, "las 20 situaciones dan una configuración de partido válida")
	h.ok(Events.lastshot_open(0) and Events.lastshot_open(4) and not Events.lastshot_open(5), "al principio hay 5 abiertas")
	# jugar algunas de verdad (sin tocar los mandos): empiezan con su marcador y acaban al sonar la bocina
	var errs := 0
	for id in ["ls01", "ls03", "ls12", "ls17"]:
		var d := Events.lastshot_def(id)
		var c := Events.lastshot_cfg(id)
		c["headless"] = true
		c["seed"] = 31
		var m := Match.new()
		m.configure(c)
		add_child(m)
		m.set_physics_process(false)
		h.ok(m.rules.score == [int(d["setup"]["score"][0]), int(d["setup"]["score"][1])] and absf(m.rules.time_left - float(d["setup"]["time"])) < 0.01 and m.rules.possession == int(d["setup"]["first"]),
			"%s: marcador %s, %d s y balón %s (%s %.1f %d)" % [id, str(d["setup"]["score"]), int(d["setup"]["time"]), "de tu equipo" if int(d["setup"]["first"]) == 0 else "del rival", str(m.rules.score), m.rules.time_left, m.rules.possession])
		var n := 0
		while not m.scenario.done and n < int((float(d["setup"]["time"]) + 40.0) * 60.0):
			m.step(1.0 / 60.0)
			n += 1
		errs += m.invariant_errors.size()
		h.ok(m.scenario.done and m.scenario.why != "", "%s: termina (%s)" % [id, m.scenario.why])
		h.ok(int(Modes.state("lastshot")[id]["tries"]) == 1, "%s: el intento queda guardado" % id)
		h.ok(Save.was_granted("lastshot:" + id) == m.scenario.won, "%s: premio solo si se supera" % id)
		m.queue_free()
	h.ok(errs == 0, "sin errores de invariantes")
	# final «clutch»: empate = derrota, ganar sin el objetivo = derrota
	var m2 := Match.new()
	var c2 := Events.lastshot_cfg("ls16")
	c2["headless"] = true
	m2.configure(c2)
	add_child(m2)
	m2.set_physics_process(false)
	m2.scenario.on_match_over({"winner": 0, "score": [14, 13]})
	h.ok(m2.scenario.done and not m2.scenario.won and "faltó" in m2.scenario.why, "ganar sin el triple pedido no supera LA TIRADORA")
	m2.queue_free()
	var m3 := Match.new()
	var c3 := Events.lastshot_cfg("ls01")
	c3["headless"] = true
	m3.configure(c3)
	add_child(m3)
	m3.set_physics_process(false)
	m3.scenario.on_match_over({"winner": -1, "score": [14, 14]})
	h.ok(not m3.scenario.won and "empate" in m3.scenario.why.to_lower(), "empate = derrota, explicado")
	m3.queue_free()

# ------------------------------------------------------------------ eventos

func test_events() -> void:
	_fresh()
	var wd_ok := true
	var seen := {}
	for d in range(14, 21):
		var t := Events.today("2026-12-%02d" % d)
		seen[str(t["event"]["id"])] = true
		var dict := Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": d, "hour": 12}))
		if int(t["weekday"]) != int(dict["weekday"]):
			wd_ok = false
	h.ok(wd_ok and seen.size() == 7, "una semana: 7 eventos distintos y el día de la semana correcto")
	h.ok(Events.today("2026-12-14")["event"]["id"] == "mon" and Events.today("2026-12-19")["event"]["id"] == "sat" and Events.today("2026-12-20")["event"]["id"] == "sun",
		"lunes entrenamiento, sábado torneo, domingo rey de la pista")
	h.ok(Events.today("2026-12-14")["theme"]["id"] == Events.today("2026-12-20")["theme"]["id"] and Events.today("2026-12-20")["theme"]["id"] != Events.today("2026-12-21")["theme"]["id"],
		"el tema dura de lunes a domingo y cambia el lunes")
	var th_seen := {}
	for w in 12:
		th_seen[str(Events.today(Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 1, "day": 5, "hour": 12}) + w * 7 * 86400))["theme"]["id"])] = true
	h.ok(th_seen.size() == 12, "en 12 semanas salen los 12 temas")
	# modificadores aplicados al desafío del día
	var mods_ok := 0
	for w in 12:
		var base := Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 1, "day": 6, "hour": 12}) + w * 7 * 86400   # martes
		var t := Events.today(Time.get_date_string_from_unix_time(base))
		var d := Events.event_def(t)
		var mods: Dictionary = t["theme"]["mods"]
		var su: Dictionary = d["setup"]
		var good := true
		if mods.has("pts_dunk") and int(su.get("pts_dunk", 0)) != int(mods["pts_dunk"]):
			good = false
		if mods.has("no_skills") and not bool(su.get("no_skills", false)):
			good = false
		if mods.has("court") and str(su.get("court", "")) != str(mods["court"]):
			good = false
		if mods.has("human_pos") and Db.position_of(str(su["human"])) != str(mods["human_pos"]):
			good = false
		if mods.has("extra_objective") and str(d["objectives"][0]["stat"]) != str(mods["extra_objective"]["stat"]):
			good = false
		if mods.has("reward_mult") and int(d["reward"]["coins"]) <= int(Db.modes["events"]["reward"]["coins"]):
			good = false
		if mods.has("ai_bonus") and float(su["ai_level"]) <= 0.45:
			good = false
		if good:
			mods_ok += 1
		var c := Events.scenario_cfg(d, "event")
		if c.is_empty() or (c["roster0"] as Array).size() != int(su["format"]):
			mods_ok -= 100
	h.ok(mods_ok == 12, "los 12 temas cambian de verdad el desafío del martes")
	# premio una vez por fecha; cambiar la fecha no bloquea
	Events.date_override = "2026-12-19"     # sábado: ganar un partido de la copa
	var t2 := Events.today()
	Modes.cup_start("easy", 9)
	var g0 := Save.gems()
	var o1 := Modes.on_result(Modes.cup_cfg(), _res(true, 15, 8), "ev1")
	h.ok("EVENTO" in "\n".join(o1["lines"]) and Events.claimed(t2) and Save.gems() == g0 + 5, "sábado: ganar en la copa cumple el evento")
	var o2 := Modes.on_result(Modes.cup_cfg(), _res(true, 15, 8), "ev2")
	h.ok(not "EVENTO" in "\n".join(o2["lines"]), "el premio del evento es uno por día")
	Events.date_override = "2026-12-12"      # la fecha va hacia atrás: otro sábado, se puede jugar
	h.ok(not Events.claimed(Events.today()) and Events.today()["event"]["id"] == "sat", "cambiar la fecha no bloquea el juego")
	Events.date_override = "2026-12-20"      # domingo: 3 seguidas en KING OF THE COURT
	_fresh()
	var lines := []
	for i in 3:
		Modes.on_start(Modes.kotc_cfg())
		lines += Modes.on_result({"series": "kotc"}, _res(true, 11, 5), "kd%d" % i)["lines"]
	h.ok("EVENTO" in "\n".join(lines) and Events.claimed(Events.today()), "domingo: 3 seguidas en KING OF THE COURT cumplen el evento")
	# desafío del lunes jugado de verdad
	Events.date_override = "2026-12-14"
	var c := Events.event_cfg()
	c["headless"] = true
	c["seed"] = 3
	var m := Match.new()
	m.configure(c)
	add_child(m)
	m.set_physics_process(false)
	h.ok(m.scenario != null and m.scenario.kind == "event", "el evento del lunes se juega como desafío")
	for i in 600:
		m.step(1.0 / 60.0)
	h.ok(m.invariant_errors.is_empty(), "10 s de evento sin errores")
	m.queue_free()
	Events.date_override = ""

# ------------------------------------------------------------------ pantallas

func test_menu() -> void:
	_fresh()
	Save.data["login"] = {"day": Time.get_date_string_from_system(), "index": 0}
	var menu = load("res://scripts/ui/menu.gd").new()
	add_child(menu)
	await get_tree().process_frame
	h.ok(menu.page.find_child("Main_mode_modes", true, false) != null, "portada: botón MODOS")
	menu.go("modes")
	await get_tree().process_frame
	var t := _all_text(menu.page)
	h.ok("OFFLINE" in t and "no hay jugadores conectados" in t, "MODOS: aviso de que todo es offline")
	for n in ["Mode_league", "Mode_cup", "Mode_kotc", "Mode_lastshot", "Mode_events", "Mode_rival"]:
		h.ok(menu.page.find_child(n, true, false) != null, "MODOS: acceso %s" % n)
	menu.go("kotc")
	await get_tree().process_frame
	t = _all_text(menu.page)
	h.ok("RACHA ACTUAL" in t and "HITOS" in t and "SIGUIENTE RIVAL" in t, "KING OF THE COURT: racha, hitos y rival")
	var back: Button = null
	for c in menu.page.get_children():
		if c is Button and c.text == "‹ VOLVER":
			back = c
	if back != null:
		back.pressed.emit()
	await get_tree().process_frame
	h.ok(menu.page.find_child("Mode_cup", true, false) != null, "VOLVER desde un modo lleva a MODOS")
	menu.go("cup")
	await get_tree().process_frame
	t = _all_text(menu.page)
	h.ok("NUEVA COPA" in t and "COPA DE PLATA" in t and "VITRINA" in t, "RIOT CUP: elegir dificultad y vitrina")
	var play = menu.page.find_child("Play", true, false)
	if play != null:
		play.pressed.emit()
	await get_tree().process_frame
	t = _all_text(menu.page)
	h.ok(bool(Modes.state("cup")["active"]) and "CUARTOS" in t and "SEMIFINAL" in t and "FINAL" in t and "» RIOT" in t, "EMPEZAR COPA: cuadro con tu equipo")
	menu.go("league")
	await get_tree().process_frame
	t = _all_text(menu.page)
	h.ok("LIGA OFFLINE" in t and "BRONCE III" in t and "LEYENDA" in t and "PRÓXIMO PARTIDO" in t and "RETO DE DIVISIÓN" in t, "STREET LEAGUE: divisiones, aviso offline, reto y próximo rival")
	menu.go("lastshot")
	await get_tree().process_frame
	t = _all_text(menu.page)
	h.ok("UNO ABAJO" in t and "LA REMONTADA" in t and "QUEDAN" in t and "🔒" in t, "LAST SHOT: lista con bloqueadas y detalle")
	menu.rival_sel = "crates"
	menu.go("rival")
	await get_tree().process_frame
	t = _all_text(menu.page)
	h.ok("CRATE KINGS" in t and "MATADORES" in t and "Plantilla" in t and "DIFÍCIL" in t, "RIVAL NIGHT: equipo, estilo, plantilla y dificultad")
	Events.date_override = "2026-12-15"
	menu.go("events")
	await get_tree().process_frame
	t = _all_text(menu.page)
	h.ok("NOCHE DE TRIPLES" in t and "TEMA DE LA SEMANA" in t and "DOMINGO" in t and "JUGAR EVENTO" in t, "EVENTOS: el de hoy, el tema y la semana")
	Events.date_override = ""
	menu.queue_free()
	await get_tree().process_frame

func _all_text(n: Node) -> String:
	var out := ""
	if n is Label or n is Button:
		out += str(n.text) + "\n"
	for c in n.get_children():
		out += _all_text(c)
	return out
