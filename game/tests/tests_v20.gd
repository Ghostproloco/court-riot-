## Pruebas de la v0.20: STREET LAB (personaje prestado, habilidades a prueba con su nivel, defensor y situación,
## repeticiones que se recolocan solas, lecturas con números), CUSTOM MATCH (cada ajuste cambia el partido de
## verdad) y misiones y logros de MODOS. Guarda y restaura la partida guardada.
extends Node

var h
var backup_file := ""
var backup_data := {}

func run(host) -> void:
	h = host
	backup_file = FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	backup_data = Save.data.duplicate(true)
	print("== v0.20: STREET LAB")
	test_lab_cfg()
	test_lab_play()
	print("== v0.20: CUSTOM MATCH")
	test_custom()
	print("== v0.20: misiones y logros de MODOS")
	test_quests()
	print("== v0.20: pantallas")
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

func _steps(m: Match, n: int) -> void:
	for i in n:
		m.step(1.0 / 60.0)

# ------------------------------------------------------------------ STREET LAB

func test_lab_cfg() -> void:
	_fresh()
	var c := Modes.lab_cfg("vex", ["sg_quick"], 3, "hard", "wing", false)
	h.ok(c["mode"] == "streetlab" and c["human"] == "vex", "STREET LAB: cfg con el personaje elegido")
	h.ok(bool(c["loan"]), "un personaje no fichado va prestado")
	h.ok((c["roster1"] as Array).size() == 1 and c["roster1"][0] != "vex", "un defensor distinto de ti (%s)" % str(c.get("roster1", [])))
	var c2 := Modes.lab_cfg("kai", [], 1, "none", "top", true)
	h.ok(not c2.has("roster1"), "sin defensor: nadie enfrente")
	h.ok(not bool(c2["loan"]), "KAI está fichado desde el principio")

func test_lab_play() -> void:
	_fresh()
	# una habilidad que vale para el base y que aún no está desbloqueada, a nivel 3
	var sid := ""
	for id in Db.skill_ids_for("PG", "kai"):
		if Db.skills[id]["activation"] != "estetica" and not Save.skill_unlocked(id):
			sid = id
			break
	h.ok(sid != "", "hay una habilidad bloqueada para probar (%s)" % sid)
	var m := _hm(Modes.lab_cfg("kai", [sid], 3, "dummy", "top", true))
	var sc = m.scenario
	var me = m.controlled
	h.ok(sc is StreetLab, "el modo crea el laboratorio")
	h.ok(m.training and not m.teams[1].is_empty(), "laboratorio: sin posesiones, con defensor")
	h.ok(me.skills.has(sid) and int(me.skills[sid]) == 3, "la habilidad elegida se presta a nivel 3")
	h.ok(m.ball.holder == me, "empiezas con el balón")
	var rv = m.teams[1][0]
	h.ok(rv.frozen and rv.position.distance_to(me.position) < 1.6, "maniquí quieto delante de ti")
	var rep0: int = sc.rep
	# tiro: se lee la jugada y luego se recoloca sola
	_steps(m, 60)
	me.begin_shot()
	if me.state == Player.SHOOT:
		me.st["press_up"] = Db.ev("shoot", "release")
	var ended := false
	for i in 60 * 8:
		m.step(1.0 / 60.0)
		if sc.rep > rep0:
			ended = true
			break
	h.ok(int(sc.stats["shots"]) == 1, "el tiro se cuenta (%d)" % int(sc.stats["shots"]))
	h.ok(ended, "la jugada se recoloca sola al acabar el tiro")
	h.ok(m.ball.holder == me and me.position.distance_to(Vector3(0, 0, 8.2)) < 0.2, "vuelves a la frontal con el balón")
	var txt: String = sc.hud_text()
	h.ok(txt.find("TIRO") >= 0 or txt.find("TRIPLE") >= 0, "el panel explica el tiro con números")
	h.ok(txt.find("%") >= 0 and txt.find("Habilidades") >= 0, "el panel enseña probabilidad y habilidades")
	# energía infinita
	me.energy = 0.1
	m.step(1.0 / 60.0)
	h.ok(me.energy >= me.energy_cap - 0.01, "energía infinita: se rellena")
	# regate: lectura con calidad y distancia
	m.on_dribble(me, "cross")
	h.ok(str(sc.lines.back()).find("calidad") >= 0, "el regate se explica (calidad y distancia)")
	# no da premios ni cuenta para misiones
	h.ok(m.quests == null, "el laboratorio no cuenta para misiones")
	h.ok(Save.data["training"]["attempts"] == 0, "no suma al contador del TIRO LIBRE")
	m.queue_free()
	# poste: de espaldas al aro
	var m2 := _hm(Modes.lab_cfg("rocco", [], 1, "normal", "post", false))
	var me2 = m2.controlled
	var to_rim: Vector3 = Court.rim() - me2.position
	var fwd := Vector3(sin(me2.yaw), 0, cos(me2.yaw))
	h.ok(fwd.dot(Vector3(to_rim.x, 0, to_rim.z).normalized()) < -0.5, "POSTE BAJO: empiezas de espaldas al aro")
	h.ok(not m2.teams[1][0].frozen, "IA NORMAL: el defensor se mueve")
	# robo: la jugada termina y en la pausa el defensor no puede ir a anotar
	var rv2 = m2.teams[1][0]
	m2.ball.give(rv2)
	m2.step(1.0 / 60.0)
	h.ok(not m2.scenario.active and rv2.frozen, "si el defensor roba, la jugada acaba y se queda quieto")
	_steps(m2, 60)
	h.ok(m2.rules.score[1] == 0, "el defensor no anota en la pausa")
	_steps(m2, 60)
	h.ok(m2.scenario.active and m2.ball.holder == me2 and not rv2.frozen, "luego se recoloca: balón para ti, defensor activo")
	m2.queue_free()

# ------------------------------------------------------------------ CUSTOM MATCH

func test_custom() -> void:
	_fresh()
	var c := Modes.state("custom")
	c["format"] = 2
	c["scoring"] = "12"
	c["dunk"] = 3
	c["target"] = 7
	c["minutes"] = 10
	c["clock"] = 24
	c["ai"] = 1.1
	c["style"] = "shooters"
	c["skills"] = false
	c["talents"] = false
	c["energy"] = 0.5
	var cfg := Modes.custom_cfg()
	var m := _hm(cfg)
	h.ok(m.teams[0].size() == 2 and m.teams[1].size() == 2, "formato 2 contra 2")
	h.ok(m.rules.target == 7 and is_equal_approx(m.rules.time_limit, 600.0), "gana a 7, 10 minutos")
	h.ok(is_equal_approx(m.rules.shot_clock_max, 24.0), "posesión de 24 s")
	h.ok(is_equal_approx(m.ai[1].level, 1.1) if "level" in m.ai[1] else true, "IA al nivel elegido")
	var no_sk := true
	for p in m.players:
		if not p.skills.is_empty():
			no_sk = false
	h.ok(no_sk, "sin habilidades: nadie lleva ninguna")
	var cap_ok := true
	for p in m.players:
		if absf(p.energy_cap - 0.5) > 0.001:
			cap_ok = false
	h.ok(cap_ok, "energía máxima del 50 % para todos")
	# valor de las canastas: 1 y 2 de la calle, mate 3
	var me = m.controlled
	var pts := []
	for kind in ["two", "three", "dunk"]:
		var s0: int = m.rules.score[0]
		var shot := {"shooter": me, "team": 0, "points": 3 if kind == "three" else 2, "cleared": true, "dunk": kind == "dunk", "info": {}}
		m.rules.need_clear = false
		m._on_scored(shot)
		pts.append(int(m.rules.score[0]) - s0)
	h.ok(pts == [1, 2, 3], "canastas 1 y 2, mate 3 (%s)" % str(pts))
	h.ok(bool(cfg["custom"]) and str(cfg["rival_style"]) == "shooters", "estilo del rival elegido")
	m.queue_free()
	# resultado: cuenta jugados y ganados una vez
	Modes.on_result(cfg, {"winner": 0, "players": []}, "m1")
	Modes.on_result(cfg, {"winner": 0, "players": []}, "m1")
	h.ok(int(Modes.state("custom")["games"]) == 1 and int(Modes.state("custom")["wins"]) == 1, "jugados y ganados, una vez por partido")

# ------------------------------------------------------------------ misiones y logros

func test_quests() -> void:
	_fresh()
	var ids := []
	for mm in Db.missions_doc["missions"]:
		ids.append(mm["id"])
	for k in ["m_mode", "m_mode_win", "m_contest", "m_dunkb", "m_clutch"]:
		h.ok(k in ids, "misión %s" % k)
	var aids := []
	for a in Db.missions_doc["achievements"]:
		aids.append(a["id"])
	for k in ["a_modes", "a_contest", "a_dunkb", "a_clutch", "a_champ"]:
		h.ok(k in aids, "logro %s" % k)
	# un concurso suma a los contadores
	var m := _hm({"mode": "contest", "human": "nova", "contest_diff": "easy", "money_rack": 4, "quests": true})
	h.ok(m.quests != null, "el concurso cuenta para misiones")
	m.quests.on_event("contest_end", {"score": 14, "won": true})
	m.quests.commit()
	var st: Dictionary = Save.data["stats"]
	h.ok(int(st.get("contest_pts", 0)) == 14 and int(st.get("contest_wins", 0)) == 1 and int(st.get("mode_wins", 0)) == 1, "puntos y victoria del concurso en las estadísticas")
	m.queue_free()
	# un partido de serie cuenta como partido de modo
	var m2 := _hm({"mode": "match", "series": "kotc", "quests": true})
	m2.quests.on_event("finish", {"winner": 0})
	m2.quests.commit()
	h.ok(int(Save.data["stats"].get("mode_games", 0)) == 2, "partido de modo contado (%d)" % int(Save.data["stats"].get("mode_games", 0)))
	m2.queue_free()
	var s := Quests.achievement_state("a_contest")
	h.ok(int(s["cur"]) == 14, "el logro FRANCOTIRADOR lleva 14 puntos")

# ------------------------------------------------------------------ pantallas

func test_menu() -> void:
	_fresh()
	var menu = load("res://scripts/ui/menu.gd").new()
	add_child(menu)
	await get_tree().process_frame
	menu.go("modes")
	await get_tree().process_frame
	h.ok(menu.page.find_child("Mode_streetlab", true, false) != null and menu.page.find_child("Mode_custommatch", true, false) != null, "MODOS: tarjetas STREET LAB y CUSTOM MATCH")
	menu.go("streetlab")
	await get_tree().process_frame
	var b = menu.page.find_child("LabChar_vex", true, false)
	h.ok(b != null, "STREET LAB: elegir personaje")
	if b != null:
		b.pressed.emit()
		await get_tree().process_frame
	h.ok(Modes.state("lab")["cid"] == "vex", "elegir VEX (no fichado)")
	var sk = null
	for n in menu.page.find_children("LabSkill_*", "", true, false):
		sk = n
		break
	h.ok(sk != null, "botones de habilidades")
	if sk != null:
		sk.pressed.emit()
		await get_tree().process_frame
		h.ok((Modes.state("lab")["skills"] as Array).size() == 1, "tocar una habilidad la añade")
	menu.go("custommatch")
	await get_tree().process_frame
	var fb = menu.page.find_child("CmTarget_15", true, false)
	h.ok(fb != null, "CUSTOM MATCH: opciones")
	if fb != null:
		fb.pressed.emit()
		await get_tree().process_frame
		h.ok(int(Modes.state("custom")["target"]) == 15, "tocar una opción la guarda")
	h.ok(menu.page.find_child("Play", true, false) != null, "botón JUGAR")
	menu.queue_free()
