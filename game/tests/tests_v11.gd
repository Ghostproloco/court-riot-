## Pruebas de la v0.11: misiones diarias, logros y capítulo 2 de la carrera.
extends Node

var h

func run(host) -> void:
	h = host
	var bk: Dictionary = Save.data.duplicate(true)
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	print("== v0.11: misiones del día")
	test_daily()
	print("== v0.11: contadores del partido")
	await test_tracker()
	await test_full_match()
	print("== v0.11: recoger recompensas y logros")
	test_claims()
	test_save()
	print("== v0.11: carrera, capítulo 2")
	await test_chapter2()
	Quests.day_override = ""
	Save.data = bk
	Save.save_game()

func _hm(cfg: Dictionary) -> Match:
	VInput.clear()
	var c := {"quests": true, "format": 2, "human": "kai", "seed": 21, "no_ai_skills": true}
	c.merge(cfg, true)
	return h._hm(c)

func test_daily() -> void:
	Quests.day_override = "2026-12-17"
	Save.data["missions"] = {"day": "", "list": [], "progress": {}, "claimed": []}
	var a: Array = Quests.daily()
	var ids := []
	for m in a:
		ids.append(m["def"]["id"])
	var uniq := {}
	for i in ids:
		uniq[i] = true
	h.ok(a.size() == 3 and uniq.size() == 3, "3 misiones distintas hoy: %s" % str(ids))
	var again := []
	for m in Quests.daily():
		again.append(m["def"]["id"])
	h.ok(again == ids, "el mismo día salen las mismas")
	# otro día, otras (en algún día de la semana cambia el conjunto)
	var changed := false
	for d in ["2026-12-18", "2026-12-19", "2026-12-20"]:
		Quests.day_override = d
		var o := []
		for m in Quests.daily():
			o.append(m["def"]["id"])
		if o != ids:
			changed = true
	h.ok(changed, "al cambiar la fecha cambian las misiones")
	Quests.day_override = "2026-12-17"
	Quests.daily()
	h.ok(Save.data["missions"]["day"] == "2026-12-17" and (Save.data["missions"]["progress"] as Dictionary).is_empty(),
		"al cambiar de día el progreso empieza de cero")

func test_tracker() -> void:
	Save.data["stats"] = {}
	var m := _hm({})
	var me = m.controlled
	var mate = m.teams[0][1]
	var rv = m.teams[1][0]
	h.ok(m.quests != null, "el partido lleva el contador de misiones")
	m._log("dunk", {"p": me.name, "alley": false, "move": "dunk_windmill"})
	m._log("alley_pass", {"p": me.name, "to": mate.name})
	m._log("dunk", {"p": mate.name, "alley": true, "move": "alley"})
	m._log("dunk", {"p": rv.name, "alley": false, "move": "dunk"})
	m._log("pass", {"p": me.name, "move": "pass_behind", "intercept": false})
	m._log("pass", {"p": me.name, "move": "pass_bounce", "intercept": true})
	m._log("shot", {"p": me.name, "move": "euro", "timing": "auto"})
	m._log("shot", {"p": me.name, "move": "", "timing": "perfect"})
	m._log("ankle", {"p": me.name, "d": rv.name})
	m._log("skill", {"p": me.name, "id": "act_racha"})
	m._log("skill", {"p": me.name, "id": "lay_euro"})
	var c: Dictionary = m.quests.counters
	h.ok(int(c.get("dunks", 0)) == 1, "mates: cuenta el tuyo, no el de tu compañero ni el del rival (%d)" % int(c.get("dunks", 0)))
	h.ok(int(c.get("alleys", 0)) == 1, "alley-oop: cuenta tu pase que acaba en alley-oop (%d)" % int(c.get("alleys", 0)))
	h.ok(int(c.get("moves", 0)) == 3, "movimientos de habilidad: molino, pase por la espalda y europeo; el pase cortado no (%d)" % int(c.get("moves", 0)))
	h.ok(int(c.get("perfects", 0)) == 1 and int(c.get("ankles", 0)) == 1 and int(c.get("actives", 0)) == 1,
		"tiro perfecto, desequilibrio y habilidad ACTIVA (la contextual no cuenta)")
	me.stats["pts"] = 7
	me.stats["tpm"] = 1
	mate.stats["pts"] = 9
	m.queue_free()
	await get_tree().process_frame
	var st: Dictionary = Save.data["stats"]
	h.ok(int(st.get("pts", 0)) == 7 and int(st.get("threes", 0)) == 1 and int(st.get("dunks", 0)) == 1,
		"al salir del partido se suma a tu historia: %d puntos (los tuyos, no los de tu compañero), 1 triple" % int(st.get("pts", 0)))
	# en los ejercicios solo cuentan las repeticiones acertadas
	Save.data["stats"] = {}
	var d := _hm({"mode": "drill", "drill": "finta", "format": 1})
	d._log("drill_rep", {"ok": true, "text": ""})
	d._log("drill_rep", {"ok": false, "text": ""})
	d._log("dunk", {"p": d.controlled.name, "alley": false, "move": "dunk"})
	d.controlled.stats["pts"] = 20
	d.queue_free()
	await get_tree().process_frame
	h.ok(int(Save.data["stats"].get("drill_ok", 0)) == 1 and int(Save.data["stats"].get("pts", 0)) == 0 and int(Save.data["stats"].get("dunks", 0)) == 0,
		"ejercicio: solo cuenta la repetición acertada (no puntos ni mates)")
	# el tiro libre (modo entrenamiento) no cuenta
	var t := _hm({"mode": "training", "format": 1})
	h.ok(t.quests == null, "tiro libre: no cuenta para misiones")
	t.queue_free()

func test_full_match() -> void:
	Save.data["stats"] = {}
	Quests.day_override = "2026-12-17"
	Save.data["missions"] = {"day": "2026-12-17", "list": ["m_games", "m_pts", "m_win"], "progress": {}, "claimed": []}
	var m := _hm({"minutes": 1.0, "target": 99, "format": 3, "ai_only": true})
	var guard := 0
	while m.phase != "over" and guard < 60 * 200:
		h._tick(m)
		guard += 1
	var mine = null
	for q in m.teams[0]:
		if q.cid == "kai":
			mine = q
	var my_pts: int = mine.stats["pts"]
	var won: bool = m.rules.winner == 0
	h.ok(m.rules.over and m.quests.committed, "partido simulado de 1 min terminado y sumado (%d-%d, quedan %.0f s)" % [m.rules.score[0], m.rules.score[1], m.rules.time_left])
	var st: Dictionary = Save.data["stats"]
	h.ok(int(st.get("games", 0)) == 1 and int(st.get("wins", 0)) == (1 if won else 0) and int(st.get("pts", 0)) == my_pts,
		"historia: 1 partido, %d victoria, %d puntos tuyos" % [int(st.get("wins", 0)), my_pts])
	var prog: Dictionary = Save.data["missions"]["progress"]
	h.ok(int(prog.get("m_games", 0)) == 1 and int(prog.get("m_pts", 0)) == my_pts, "misiones del día: 1 de 2 partidos, %d de 15 puntos" % my_pts)
	m.queue_free()
	await get_tree().process_frame
	h.ok(int(Save.data["stats"].get("games", 0)) == 1, "salir después no lo suma dos veces")

func test_claims() -> void:
	Quests.day_override = "2026-12-17"
	Save.data["missions"] = {"day": "2026-12-17", "list": ["m_pts", "m_dunk", "m_ast"], "progress": {"m_pts": 4}, "claimed": []}
	Save.data["coins"] = 0
	h.ok(not Quests.claim_mission("m_pts")["granted"], "misión sin cumplir: no se puede recoger")
	var newly: Array = Quests.add({"pts": 12})
	h.ok(newly.size() == 1 and newly[0]["id"] == "m_pts", "al cumplirse avisa de la misión cumplida")
	var r: Dictionary = Quests.claim_mission("m_pts")
	h.ok(r["granted"] and int(Save.data["coins"]) == 80, "recoger: +80 monedas (%d)" % int(Save.data["coins"]))
	h.ok(not Quests.claim_mission("m_pts")["granted"] and int(Save.data["coins"]) == 80, "no se recoge dos veces")
	h.ok(not Quests.claim_mission("m_three")["granted"], "una misión que no es de hoy no se recoge")
	h.ok(int(Save.data["stats"].get("missions_done", 0)) == 1, "cuenta para el logro CONSTANTE")
	# logros por niveles
	Save.data["stats"]["pts"] = 320
	Save.data["achievements"] = {}
	var s: Dictionary = Quests.achievement_state("a_pts")
	h.ok(int(s["reached"]) == 2 and int(s["claimed"]) == 0, "ANOTADOR con 320 puntos: niveles 1 y 2 alcanzados")
	var c0 := int(Save.data["coins"])
	Quests.claim_achievement("a_pts")
	Quests.claim_achievement("a_pts")
	var r3: Dictionary = Quests.claim_achievement("a_pts")
	h.ok(int(Save.data["coins"]) - c0 == 350 and not r3["granted"], "recoge nivel 1 (+100) y nivel 2 (+250); el 3 aún no")
	var pend := Quests.pending()
	Save.data["stats"]["dunks"] = 5
	h.ok(Quests.pending() == pend + 1, "aviso en la portada: una recompensa más por recoger al alcanzar VOLADOR I")

func test_save() -> void:
	var bad := Save.defaults()
	bad["missions"] = "roto"
	bad["stats"] = {"pts": -5, "dunks": "x"}
	bad["achievements"] = {"a_pts": 9}
	var fixed := Save._sanitize(Save._merge(Save.defaults(), bad))
	h.ok(fixed["missions"] is Dictionary and int(fixed["stats"]["pts"]) == 0 and int(fixed["stats"]["dunks"]) == 0 and int(fixed["achievements"]["a_pts"]) == 3,
		"guardado roto: misiones, contadores y logros se corrigen")
	var old := Save.defaults()
	old.erase("stats")
	old.erase("missions")
	old.erase("achievements")
	var up := Save._sanitize(Save._merge(Save.defaults(), old))
	h.ok(up["stats"] is Dictionary and up["missions"] is Dictionary and up["achievements"] is Dictionary, "guardado de la v0.10 (sin misiones) se abre con valores por defecto")

# ------------------------------------------------------------------ carrera, capítulo 2

func _career(id: String, extra := {}) -> Match:
	VInput.clear()
	var cfg := Career.match_cfg(id)
	cfg["headless"] = true
	cfg["seed"] = 5
	cfg.merge(extra, true)
	return h._hm(cfg)

func _done_through(n: int) -> void:
	var cs: Array = Career.challenges()
	Save.data["career"] = {}
	for i in n:
		Save.data["career"][cs[i]["id"]] = {"done": true, "tries": 1}

func test_chapter2() -> void:
	Save.data["selected"] = "kai"
	var chs: Array = Career.chapters()
	h.ok(chs.size() >= 2 and Career.in_chapter("c1").size() == 5 and Career.in_chapter("c2").size() == 5, "capítulos 1 y 2 con 5 desafíos cada uno (v0.21: 8 capítulos)")
	var i21: int = Career.in_chapter("c2")[0]
	_done_through(4)
	h.ok(not Career.chapter_open("c2") and not Career.unlocked(i21), "el capítulo 2 está cerrado sin la final del capítulo 1")
	_done_through(5)
	h.ok(Career.chapter_open("c2") and Career.unlocked(i21) and not Career.unlocked(i21 + 1), "superar la final del capítulo 1 abre el primer desafío del 2")
	h.ok(Career.chapter_of(0) == "c1" and Career.chapter_of(i21) == "c2", "cada desafío sabe su capítulo")
	# c2_1: alley-oops (pasando o rematando)
	var m := _career("c2_1")
	var me = m.controlled
	var mate = m.teams[0][1]
	h.ok(m.teams[0].size() == 2 and mate.cid in ["brick", "rocco"], "desafío 2-1: 2 contra 2 con un compañero que machaca (%s)" % mate.cid)
	m._log("alley_pass", {"p": me.name, "to": mate.name})
	m._log("dunk", {"p": mate.name, "alley": true, "move": "alley"})
	h.ok(int(m.scenario.counters["alleys"]) == 1, "tu pase de alley-oop cuenta")
	m._log("alley_pass", {"p": mate.name, "to": m.teams[1][0].name})
	m._log("dunk", {"p": m.teams[1][0].name, "alley": true, "move": "alley"})
	h.ok(int(m.scenario.counters["alleys"]) == 1, "un alley-oop del rival no cuenta")
	m._log("dunk", {"p": me.name, "alley": false, "move": "dunk"})
	h.ok(int(m.scenario.counters["alleys"]) == 1, "un mate normal no cuenta")
	m._log("alley_pass", {"p": mate.name, "to": me.name})
	m._log("dunk", {"p": me.name, "alley": true, "move": "alley_one"})
	h.ok(m.scenario.done and m.scenario.won, "rematar tú el segundo: desafío superado")
	m.queue_free()
	await get_tree().process_frame
	# c2_2: habilidades prestadas y canastas con movimiento de habilidad
	Save.data["loadout"]["kai"] = ["pg_relampago"]
	var m2 := _career("c2_2")
	h.ok(m2.controlled.skills.has("lay_euro") and m2.controlled.skills.has("sh_fade") and not m2.controlled.skills.has("pg_relampago"),
		"desafío 2-2: lleva las habilidades prestadas, no las suyas (%s)" % str(m2.controlled.skills.keys()))
	h.ok(Save.loadout("kai") == ["pg_relampago"], "la equipación guardada no cambia")
	var me2 = m2.controlled
	m2._log("shot", {"p": me2.name, "move": "euro", "contest": 0.3, "make": true})
	m2.scenario.on_score({"shooter": me2, "points": 2, "info": {"dist": 1.5, "kind": "layup"}}, true)
	m2._log("shot", {"p": me2.name, "move": "", "contest": 0.3, "make": true})
	m2.scenario.on_score({"shooter": me2, "points": 2, "info": {"dist": 4.0}}, true)
	h.ok(int(m2.scenario.counters["skill_makes"]) == 1, "solo cuenta la canasta con movimiento de habilidad")
	m2._log("shot", {"p": me2.name, "move": "fadeaway", "contest": 0.3, "make": false})
	m2._log("shot", {"p": me2.name, "move": "", "contest": 0.3, "make": true})
	m2.scenario.on_score({"shooter": me2, "points": 2, "info": {"dist": 4.0}}, true)
	h.ok(int(m2.scenario.counters["skill_makes"]) == 1, "un fade fallado no se arrastra a la canasta siguiente")
	m2.queue_free()
	await get_tree().process_frame
	# c2_3: robos y tapones propios
	var m3 := _career("c2_3")
	var me3 = m3.controlled
	m3._log("steal", {"d": m3.teams[0][1].name, "h": m3.teams[1][0].name})
	h.ok(int(m3.scenario.counters["my_stops"]) == 0, "el robo del compañero no cuenta como tuyo")
	m3._log("steal", {"d": me3.name, "h": m3.teams[1][0].name})
	m3._log("gain", {"p": me3.name, "how": "steal"})
	h.ok(int(m3.scenario.counters["my_stops"]) == 2, "robo y pase interceptado tuyos cuentan (2)")
	m3.rules.running = true
	m3.rules.time_left = 0.01
	m3.rules.tick(0.05)
	h.ok(m3.phase == "over" and m3.scenario.won, "aguantar el tiempo con 2 recuperaciones tuyas: victoria")
	m3.queue_free()
	await get_tree().process_frame
	# c2_4: activa
	var m4 := _career("c2_4")
	h.ok(m4.controlled.skills.has("act_racha"), "desafío 2-4: lleva EN RACHA prestada")
	m4._log("skill", {"p": m4.controlled.name, "id": "act_racha"})
	h.ok(int(m4.scenario.counters["actives"]) == 1 and not m4.scenario.done, "activarla cuenta, pero faltan las canastas")
	m4.queue_free()
	await get_tree().process_frame
	# c2_5: final 3x3 en difícil, jugada de verdad
	var m5 := _career("c2_5", {"ai_only": false})
	m5.controlled.human = false
	h.ok(m5.teams[0].size() == 3 and m5.cfg["difficulty"] == "hard" and m5.rules.target == 15, "final: 3 contra 3, difícil, a 15")
	var t := 0.0
	while m5.phase != "over" and t < 500.0:
		m5.step(1.0 / 60.0)
		t += 1.0 / 60.0
	h.ok(m5.phase == "over" and m5.scenario.done, "la final termina con resultado (%s)" % m5.scenario.why)
	m5.queue_free()
	await get_tree().process_frame
	# los desafíos 1-4 jugados por la IA: los contadores se mueven de verdad (alcanzables)
	var seen := {}
	for id in ["c2_1", "c2_2", "c2_3", "c2_4"]:
		var mm := _career(id, {"ai_only": false})
		mm.controlled.human = false    # la IA juega con «tu» jugador (el desafío lo sigue contando como tuyo)
		var tt := 0.0
		var peak := {}
		while mm.phase != "over" and tt < 200.0:
			mm.step(1.0 / 60.0)
			tt += 1.0 / 60.0
			if id == "c2_4" and mm.controlled.has_ball and mm.controlled.skill_ready("act_racha"):
				mm.controlled.activate_skill()
			for k in mm.scenario.counters.keys():
				peak[k] = maxi(int(peak.get(k, 0)), int(mm.scenario.counters[k]))
		seen[id] = peak
		print("    %s (IA): %s · %s" % [id, str(peak), mm.scenario.why])
		mm.queue_free()
		await get_tree().process_frame
	# (v0.14) también «forced» y «actives»: desde que el tapón es una tirada por salto (antes casi automático), que
	# la IA consiga paradas en c2_3 depende del azar; lo que se comprueba es que los contadores se mueven jugando
	h.ok(int(seen["c2_1"].get("alleys", 0)) + int(seen["c2_2"].get("skill_makes", 0)) + int(seen["c2_3"].get("my_stops", 0))
		+ int(seen["c2_2"].get("forced", 0)) + int(seen["c2_4"].get("actives", 0)) > 0,
		"con la IA jugando, los contadores nuevos suben en partido real")
