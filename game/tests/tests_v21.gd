## Pruebas de la v0.21: STORY MODE de 8 capítulos × 5 desafíos distintos (tipos y reglas variadas: concursos con
## meta, finales ajustados, defensa, reglas cambiadas, 1 contra 1), estadísticas nuevas de los desafíos,
## concursos que guardan el progreso y la recompensa de la historia una sola vez, y la pantalla de capítulos.
extends Node

var h
var backup_file := ""
var backup_data := {}

const KNOWN_STATS := ["recv_call", "ast", "lost", "makes", "clean_makes", "forced", "stops", "opp_pts", "reb",
	"inside_makes", "alleys", "skill_makes", "my_stops", "actives", "win", "threes", "dunks", "oreb", "ankles",
	"boxouts", "screens", "opp_threes", "contest_pts", "best_dunk"]

func run(host) -> void:
	h = host
	backup_file = FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	backup_data = Save.data.duplicate(true)
	print("== v0.21: STORY MODE (estructura y variedad)")
	test_structure()
	print("== v0.21: reglas de cada desafío en el partido")
	test_cfgs()
	print("== v0.21: estadísticas nuevas")
	test_stats()
	print("== v0.21: concursos dentro de la historia")
	test_story_contests()
	print("== v0.21: pantalla de capítulos")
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
	Save.data["selected"] = "kai"

func _m(cfg: Dictionary) -> Match:
	var c := cfg.duplicate(true)
	c["headless"] = true
	c["seed"] = 4
	var m := Match.new()
	m.configure(c)
	add_child(m)
	m.set_physics_process(false)
	return m

## Firma de un desafío para comparar que no sean iguales: tipo, final, formato y reglas.
func _sig(c: Dictionary) -> String:
	var su: Dictionary = c.get("setup", {})
	var mods := []
	for k in Career.MODS + ["score", "rival_style", "first", "target", "diff", "goal", "mates", "rivals", "human"]:
		if su.has(k):
			mods.append(k + "=" + str(su[k]))
	var objs := []
	for o in c.get("objectives", []):
		objs.append(str(o["stat"]))
	return "%s|%s|%d|%s|%s" % [str(su.get("type", "match")), str(c.get("end", "")), int(su.get("format", 3)), ",".join(mods), ",".join(objs)]

func test_structure() -> void:
	_fresh()
	var chs: Array = Career.chapters()
	h.ok(chs.size() == 8, "8 capítulos (%d)" % chs.size())
	var ids := {}
	var sigs := {}
	var all_ok := true
	var stats_ok := true
	for ch in chs:
		var idx: Array = Career.in_chapter(str(ch["id"]))
		if idx.size() != 5:
			all_ok = false
		var kinds := {}
		for i in idx:
			var c: Dictionary = Career.challenges()[i]
			ids[c["id"]] = true
			sigs[_sig(c)] = true
			var su: Dictionary = c.get("setup", {})
			kinds[str(su.get("type", "match")) + ":" + str(c.get("end", ""))] = true
			for o in c.get("objectives", []) + c.get("fails", []):
				if not str(o["stat"]) in KNOWN_STATS:
					stats_ok = false
					print("    estadística desconocida en %s: %s" % [c["id"], o["stat"]])
		if kinds.size() < 3:
			all_ok = false
			print("    capítulo %s con pocos tipos: %s" % [ch["id"], str(kinds.keys())])
	h.ok(all_ok, "cada capítulo tiene 5 desafíos de al menos 3 tipos distintos")
	h.ok(ids.size() == 40, "40 desafíos con id único (%d)" % ids.size())
	h.ok(sigs.size() == 40, "ningún desafío repite tipo, reglas y objetivos de otro (%d distintos)" % sigs.size())
	h.ok(stats_ok, "todos los objetivos usan estadísticas que el juego cuenta")
	var types := {}
	for c in Career.challenges():
		types[str(c.get("setup", {}).get("type", "match"))] = true
		types[str(c.get("end", ""))] = true
	h.ok(types.has("contest") and types.has("dunk") and types.has("clutch") and types.has("survive") and types.has("objectives"), "hay concursos, finales ajustados, defensa y objetivos (%s)" % str(types.keys()))
	# orden: la final del capítulo 2 abre el 3
	var cs: Array = Career.challenges()
	var i31: int = Career.in_chapter("c3")[0]
	for i in i31:
		Save.data["career"][cs[i]["id"]] = {"done": true, "tries": 1}
	h.ok(Career.chapter_open("c3") and not Career.chapter_open("c4"), "superar el capítulo 2 abre el 3 (y no el 4)")

func test_cfgs() -> void:
	_fresh()
	var bad := []
	for c in Career.challenges():
		var cfg := Career.match_cfg(str(c["id"]))
		var su: Dictionary = c.get("setup", {})
		if str(su.get("type", "match")) != "match":
			continue
		var m := _m(cfg)
		var tag := str(c["id"])
		if m.scenario == null or m.teams[0].size() != int(su.get("format", 3)) or m.teams[1].size() != int(su.get("format", 3)):
			bad.append(tag + " equipos")
		if su.has("score") and (m.rules.score[0] != int(su["score"][0]) or m.rules.score[1] != int(su["score"][1])):
			bad.append(tag + " marcador")
		if su.has("energy_cap_all") and absf(m.teams[0][0].energy_cap - float(su["energy_cap_all"])) > 0.01:
			bad.append(tag + " energía")
		if su.has("shot_clock") and absf(m.rules.shot_clock_max - float(su["shot_clock"])) > 0.01:
			bad.append(tag + " posesión")
		if su.has("court") and str(m.cfg.get("court", "")) != str(su["court"]):
			bad.append(tag + " cancha")
		if str(su.get("rival_style", "")) != "" and str(m.cfg.get("rival_style", "")) != str(su["rival_style"]):
			bad.append(tag + " estilo")
		m.queue_free()
	h.ok(bad.is_empty(), "los 34 partidos de la historia se crean con sus reglas (%s)" % ", ".join(bad))
	# puntos especiales: el mate a 3 en la final de la azotea y canastas de 1 y 2 en reglas de calle
	var m2 := _m(Career.match_cfg("c4_5"))
	h.ok(int(m2.cfg.get("pts_dunk", 0)) == 3, "AZOTEA: el mate vale 3")
	m2.queue_free()
	var m3 := _m(Career.match_cfg("c5_2"))
	h.ok(int(m3.cfg.get("pts_two", 0)) == 1 and int(m3.cfg.get("pts_three", 0)) == 2, "REGLAS DE CALLE: 1 y 2")
	m3.queue_free()
	# final ajustado: empate = derrota (sin prórroga)
	var m4 := _m(Career.match_cfg("c3_3"))
	h.ok(m4.rules.no_overtime and absf(m4.rules.time_left - 24.0) < 0.5, "DOS ABAJO: 24 s y sin prórroga")
	m4.rules.score = [11, 11]
	m4.scenario.on_match_over({"winner": -1, "score": [11, 11]})
	h.ok(m4.scenario.done and not m4.scenario.won, "empatar el final ajustado es no superarlo")
	m4.queue_free()
	var m5 := _m(Career.match_cfg("c3_3"))
	m5.scenario.on_match_over({"winner": 0, "score": [12, 11]})
	h.ok(m5.scenario.done and m5.scenario.won, "ganarlo lo supera")
	m5.queue_free()
	h.ok(Career.rules_text(Db.challenge("c4_5")).find("mate vale 3") >= 0 and Career.type_text(Db.challenge("c3_3")).find("FINAL AJUSTADO") >= 0, "la pantalla explica reglas y tipo")

func test_stats() -> void:
	_fresh()
	var m := _m(Career.match_cfg("c3_2"))
	var me = m.controlled
	var rv = m.teams[1][0]
	m._log("ankle", {"p": me.name, "d": rv.name, "move": "cross"})
	m._log("ankle", {"p": rv.name, "d": me.name, "move": "cross"})
	h.ok(int(m.scenario.counters["ankles"]) == 1, "desequilibrios: solo los tuyos")
	m.queue_free()
	var m2 := _m(Career.match_cfg("c4_2"))
	var me2 = m2.controlled
	m2._log("box_win", {"p": me2.name})
	m2._log("box_win", {"p": m2.teams[1][0].name})
	h.ok(int(m2.scenario.counters["boxouts"]) == 1, "bloqueos de rebote: solo los tuyos")
	m2.queue_free()
	var m3 := _m(Career.match_cfg("c6_2"))
	var me3 = m3.controlled
	m3._log("screen", {"s": me3.name, "d": m3.teams[1][0].name})
	m3._log("screen", {"s": m3.teams[0][1].name, "d": m3.teams[1][0].name})
	h.ok(int(m3.scenario.counters["screens"]) == 1, "pantallas: solo las tuyas")
	m3.queue_free()
	var m4 := _m(Career.match_cfg("c3_4"))
	var rv4 = m4.teams[1][0]
	m4.scenario.on_score({"shooter": rv4, "points": 3, "info": {"three": true}}, true)
	m4.scenario.on_score({"shooter": rv4, "points": 2, "info": {"three": false}}, true)
	h.ok(int(m4.scenario.counters["opp_threes"]) == 1 and int(m4.scenario.counters["opp_pts"]) == 5, "triples del rival contados")
	m4.queue_free()

func test_story_contests() -> void:
	_fresh()
	var cfg := Career.match_cfg("c3_1")
	h.ok(cfg["mode"] == "contest" and int(cfg["story"]["goal"]) == 14, "c3_1 es un TRIPLE CONTEST con meta 14")
	var m := _m(cfg)
	var sc = m.scenario
	h.ok(sc is Contest and not sc.story.is_empty(), "el concurso sabe que es de la historia")
	h.ok(str(sc.hud_text()).find("META DEL DESAFÍO") >= 0, "el panel enseña la meta")
	sc.score = 13
	sc._finish()
	h.ok(sc.done and not sc.won and not Career.is_done("c3_1"), "13 puntos: no superado")
	h.ok(int(Career.state("c3_1").get("tries", 0)) == 1, "el intento se guarda")
	m.queue_free()
	var coins0 := int(Save.data["coins"])
	var m2 := _m(cfg)
	m2.scenario.score = 15
	m2.scenario._finish()
	h.ok(m2.scenario.won and Career.is_done("c3_1"), "15 puntos: superado")
	h.ok(bool(m2.scenario.reward_out.get("granted", false)) and int(Save.data["coins"]) > coins0, "recompensa del desafío entregada")
	h.ok(m2.scenario.result_head() == "SUPERADO", "pantalla de resultado de la historia")
	var tro: Array = Modes.state("contest")["trophies"]
	h.ok(not "easy" in tro, "el concurso de la historia no da el trofeo del modo")
	m2.queue_free()
	var m3 := _m(cfg)
	m3.scenario.score = 20
	m3.scenario._finish()
	h.ok(not bool(m3.scenario.reward_out.get("granted", false)), "la recompensa no se repite")
	m3.queue_free()
	h.ok(Career.unlocked(Career.challenges().find(Db.challenge("c3_2"))), "superarlo abre el siguiente")
	# DUNK BATTLE de la historia: un mate que llega a la meta termina el desafío
	var dc := Career.match_cfg("c4_1")
	h.ok(dc["mode"] == "dunk" and int(dc["story"]["goal"]) == 34, "c4_1 es un DUNK BATTLE con meta 34")
	var m4 := _m(dc)
	var ds = m4.scenario
	ds.best_dunk = 30
	ds.att_i = 1
	ds._next()
	h.ok(not ds.done, "un mate de 30 no basta: sigue")
	ds.best_dunk = 36
	ds._next()
	h.ok(ds.done and ds.won and Career.is_done("c4_1"), "un mate de 36 supera el desafío")
	m4.queue_free()
	var m5 := _m(dc)
	var d5 = m5.scenario
	d5.best_dunk = 20
	d5._finish(true, "")
	h.ok(not d5.won, "ganar el concurso sin llegar a la meta no supera el desafío")
	m5.queue_free()

func test_menu() -> void:
	_fresh()
	var menu = load("res://scripts/ui/menu.gd").new()
	add_child(menu)
	await get_tree().process_frame
	menu.go("career")
	await get_tree().process_frame
	var tabs := 0
	for k in 8:
		if menu.page.find_child("Chapter_%d" % (k + 1), true, false) != null:
			tabs += 1
	h.ok(tabs == 8, "8 pestañas de capítulo (%d)" % tabs)
	var cs: Array = Career.challenges()
	for i in Career.in_chapter("c4")[4]:
		Save.data["career"][cs[i]["id"]] = {"done": true, "tries": 1}
	menu.career_sel = Career.in_chapter("c4")[4]
	menu.go("career")
	await get_tree().process_frame
	var found := false
	for n in menu.page.find_children("*", "Label", true, false):
		if str(n.text).find("REGLAS:") >= 0 and str(n.text).find("mate vale 3") >= 0:
			found = true
	h.ok(found, "la final de la azotea enseña sus reglas")
	menu.queue_free()
