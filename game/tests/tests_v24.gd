## Pruebas de la v0.24: contenido. 3 canchas nuevas (6 en total), ZURI (ICON) y OMEN (SECRET, con retos),
## sus habilidades exclusivas, sus prendas, y 3 regates variantes que se equipan con una habilidad.
extends Node

var h

func run(host) -> void:
	h = host
	print("== v0.24: canchas")
	test_courts()
	print("== v0.24: personajes ICON y SECRET")
	test_chars()
	print("== v0.24: retos de OMEN")
	test_secret()
	print("== v0.24: habilidades exclusivas")
	test_skills()
	print("== v0.24: regates variantes")
	test_variants()
	print("== v0.24: animaciones en los modelos")
	test_anims()

func _hm(cfg: Dictionary) -> Match:
	return h._hm(cfg)

func _live(m: Match) -> void:
	for i in 600:
		m.step(1.0 / 60.0)
		if m.phase == "live":
			break
	m.ball.give(m.controlled)
	m.rules.possession = m.controlled.team

func test_courts() -> void:
	var ids: Array = Db.court_ids()
	h.ok(ids.size() == 6, "6 canchas (%d)" % ids.size())
	for cid in ["underpass", "park", "beach"]:
		var c: Dictionary = Db.court_def(cid)
		h.ok(cid in ids and not c.is_empty(), "cancha %s en la lista" % cid)
		h.ok(ResourceLoader.exists(str(c.get("glb", ""))), "%s: su modelo existe (%s)" % [cid, str(c.get("glb", ""))])
		h.ok(str(c.get("name", "")) != "" and str(c.get("sub", "")) != "", "%s: nombre y subtítulo" % cid)
		h.ok(c.has("sun") and c.has("sky") and c.has("fill"), "%s: luz y cielo propios" % cid)
	var names := {}
	for cid in ids:
		names[str(Db.court_def(cid)["name"])] = true
	h.ok(names.size() == ids.size(), "nombres de cancha sin repetir")
	# un partido sin pantalla en cada cancha nueva funciona igual (mismas medidas)
	for cid in ["underpass", "park", "beach"]:
		var m := _hm({"format": 1, "seed": 3, "court": cid, "minutes": 1.0})
		for i in 600:
			m.step(1.0 / 60.0)
		h.ok(m.phase in ["live", "dead", "check", "ended", "over"], "%s: el partido avanza (fase %s)" % [cid, m.phase])
		m.queue_free()

func test_chars() -> void:
	for cid in ["zuri", "omen"]:
		h.ok(Db.chars.has(cid) and bool(Db.chars[cid].get("ready", false)), "%s existe y está terminado" % cid)
		h.ok(ResourceLoader.exists("res://assets/characters/%s.glb" % cid), "%s: su modelo existe" % cid)
		var items: Array = Db.wardrobe["items"].filter(func(x): return x["cid"] == cid)
		h.ok(items.size() == 8, "%s: 8 prendas (4 de serie y 4 alternativas) (%d)" % [cid, items.size()])
		var sig := str(Db.chars[cid].get("signature", ""))
		h.ok(Db.skills.has(sig) and str(Db.skills[sig].get("exclusive", "")) == cid, "%s: habilidad exclusiva %s" % [cid, sig])
	h.ok(Save.category("zuri") == "icon" and Save.category("omen") == "secret", "ZURI es ICON y OMEN es SECRET")
	var pz := Save.sign_price("zuri")
	h.ok(int(pz.get("gems", 0)) == 750 and not pz.has("coins"), "ZURI: 750 gemas (sin monedas)")
	var po := Save.sign_price("omen")
	h.ok(po.get("challenge", false) and not po.has("gems") and not po.has("coins"), "OMEN: solo con retos, sin precio")
	var bak: Dictionary = Save.data.duplicate(true)
	Save.data["gems"] = 99999
	Save.data["coins"] = 999999
	h.ok(not Save.sign_char("omen", "gems") and not Save.sign_char("omen", "coins"), "OMEN no se puede fichar pagando")
	h.ok(not Save.is_unlocked("omen"), "OMEN sigue bloqueado")
	h.ok(Save.sign_char("zuri", "gems") and Save.is_unlocked("zuri") and Save.gems() == 99999 - 750, "ZURI se ficha con 750 gemas")
	h.ok(not "omen" in Save.surprise_pool().map(func(e): return e["cid"]) and not "zuri" in Save.surprise_pool().map(func(e): return e["cid"]),
		"el fichaje sorpresa nunca da ICON ni SECRET")
	Save.data = bak
	# en un partido, la IA puede llevarlos (rey de la pista: rivales)
	h.ok("zuri" in Db.modes["kotc"]["order"] and "omen" in Db.modes["kotc"]["order"], "salen como rivales en KING OF THE COURT")

func test_secret() -> void:
	var bak: Dictionary = Save.data.duplicate(true)
	Save.data["stats"] = {}
	Save.data["career"] = {}
	var cs := Save.secret_challenges("omen")
	h.ok(cs.size() == 4, "OMEN tiene 4 retos (%d)" % cs.size())
	h.ok(not Save.secret_ready("omen") and not Save.claim_secret("omen"), "sin cumplir los retos no se consigue")
	Save.data["stats"]["stl"] = 30
	Save.data["stats"]["ankles3"] = 5
	Save.data["stats"]["clutch_wins"] = 2
	for i in 16:
		Save.data["career"]["c%d" % i] = {"done": true, "tries": 1}
	cs = Save.secret_challenges("omen")
	var done := cs.filter(func(c): return c["done"]).size()
	h.ok(done == 3 and not Save.secret_ready("omen"), "3 de 4 retos: aún no (%d hechos)" % done)
	Save.data["stats"]["clutch_wins"] = 3
	h.ok(Save.secret_ready("omen"), "con los 4 retos, listo")
	var g0 := Save.gems()
	var c0 := int(Save.data["coins"])
	h.ok(Save.claim_secret("omen") and Save.is_unlocked("omen"), "CONSEGUIR: OMEN fichado")
	h.ok(Save.gems() == g0 and int(Save.data["coins"]) == c0, "no cuesta nada")
	h.ok(not Save.claim_secret("omen"), "no se consigue dos veces")
	h.ok(not Save.claim_secret("zuri") and Save.secret_challenges("kai").is_empty(), "solo los SECRET tienen retos")
	Save.data = bak
	# el reto de los tobillos rotos cuenta solo el grado 3
	var m := _hm({"format": 3, "seed": 21, "quests": true})
	var me = m.controlled
	h.ok(m.quests != null, "el partido lleva contadores")
	if m.quests != null:
		m._log("ankle", {"p": me.name, "d": "x", "move": "cross", "grade": 2})
		m._log("ankle", {"p": me.name, "d": "x", "move": "cross", "grade": 3})
		h.ok(int(m.quests.counters.get("ankles", 0)) == 2 and int(m.quests.counters.get("ankles3", 0)) == 1, "tobillos rotos: cuenta el grado 3 aparte")
	m.queue_free()

func test_skills() -> void:
	var m := _hm({"format": 1, "seed": 31, "human": "zuri", "no_ai_skills": true})
	_live(m)
	var p = m.controlled
	p.position = Vector3(0, 0, 5.0)
	m.rules.time_left = 100.0
	m.rules.shot_clock = 10.0
	p.skills["ex_zuri"] = 1
	var calm: float = float(m.shot_chance(p, 0.0, 0.0)["p"])
	m.rules.time_left = 10.0
	h.ok(m.clutch_time(), "últimos 20 s: reloj quemando")
	var hot: float = float(m.shot_chance(p, 0.0, 0.0)["p"])
	h.ok(hot > calm, "ZURI tira mejor con el reloj quemando (%.2f → %.2f)" % [calm, hot])
	p.skills.erase("ex_zuri")
	var plain: float = float(m.shot_chance(p, 0.0, 0.0)["p"])
	h.ok(absf(plain - calm) < 0.0001, "sin su habilidad no cambia nada (%.2f)" % plain)
	m.rules.time_left = 100.0
	m.rules.shot_clock = 3.0
	h.ok(m.clutch_time(), "posesión por debajo de 4 s: también")
	m.rules.shot_clock = 10.0
	m.rules.time_limit = 0.0
	m.rules.time_left = 0.0
	h.ok(not m.clutch_time(), "sin límite de tiempo no cuenta como final")
	m.queue_free()
	# OMEN: robos con su bonus y esprint tras robar (se compara la misma situación con y sin la habilidad)
	var got := [0, 0]
	var dash := false
	for k in 2:
		for i in 60:
			var m2 := _hm({"format": 1, "seed": 500 + i, "human": "kai", "no_ai_skills": true})
			_live(m2)
			var hh = m2.controlled
			var d = m2.teams[1 - hh.team][0]
			if k == 1:
				d.skills["ex_omen"] = 1
			hh.position = Vector3(0, 0, 7.0)
			d.position = hh.position + Vector3(0, 0, -0.8)
			d.yaw = 0.0
			var to: Vector3 = hh.position - d.position
			d.yaw = atan2(to.x, to.z)
			d.boost_t = 0.0
			if m2.try_steal(d) == 1:
				got[k] += 1
				if k == 1 and d.boost_t > 1.0:
					dash = true
			m2.queue_free()
	h.ok(got[1] > got[0], "OMEN roba más con su habilidad (%d → %d de 60)" % [got[0], got[1]])
	h.ok(dash, "y sale esprintando tras robar")

func test_variants() -> void:
	var m := _hm({"format": 1, "seed": 41, "human": "kai", "no_ai_skills": true})
	_live(m)
	var p = m.controlled
	p.skills.clear()
	h.ok(p.drib_variant("cross") == "cross", "sin habilidad, el crossover es el de siempre")
	p.skills["x_doble"] = 1
	p.skills["x_amago"] = 1
	p.skills["x_tijera"] = 1
	h.ok(p.drib_variant("cross") == "dcross" and p.drib_variant("hesi") == "hesicross" and p.drib_variant("legs") == "legscross",
		"con las habilidades: doble cruce, amago y cruce, tijera")
	h.ok(p.drib_variant("spin") == "spin", "los demás no cambian")
	for mv in ["dcross", "hesicross", "legscross"]:
		var d: Dictionary = Db.drib(mv)
		h.ok(not d.is_empty() and float(d.get("cd", 0)) >= 1.0 and str(d.get("anim", "")) != "", "%s: datos, enfriamiento y animación" % mv)
		h.ok(Db.skills.has(str(d.get("skill", ""))), "%s: se activa con %s" % [mv, str(d.get("skill", ""))])
	# la rueda y la vista previa muestran el variante
	var wheel: Array = HumanInput.drib_wheel(p)
	h.ok(wheel.any(func(w): return w["move"] == "dcross") and not wheel.any(func(w): return w["move"] == "cross"), "la rueda muestra ⇄⇄ en lugar de ⇄")
	# hacerlo de verdad: begin_dribble("cross") sale como doble cruce
	p.energy = 1.0
	h.ok(p.begin_dribble("cross") and str(p.st.get("move", "")) == "dcross", "pulsar el crossover hace el doble cruce")
	var hand0: String = p.hand
	var mixed := false
	for i in 120:
		m.step(1.0 / 60.0)
		if p.state != Player.DRIB:
			break
	h.ok(p.hand == hand0, "el doble cruce acaba con el balón en la misma mano (%s)" % p.hand)
	h.ok(p.has_ball, "y sigue con el balón")
	m.queue_free()

func test_anims() -> void:
	for cid in Db.char_ids(true):
		var ps: PackedScene = load("res://assets/characters/%s.glb" % cid)
		if ps == null:
			h.ok(false, "%s: modelo cargado" % cid)
			continue
		var n := ps.instantiate()
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0] if not n.find_children("*", "AnimationPlayer", true, false).is_empty() else null
		var okk := ap != null
		var missing := []
		if ap != null:
			for a in ["dcross", "dcross_L", "hesicross", "hesicross_L", "legscross", "legscross_L"]:
				if not ap.has_animation(a):
					missing.append(a)
		h.ok(okk and missing.is_empty(), "%s: animaciones de los regates nuevos %s" % [cid, ("faltan " + str(missing)) if not missing.is_empty() else "presentes"])
		n.free()
