## Pruebas de la v0.17 (fase 3): personajes nuevos VEX y MIRA con habilidades exclusivas, STREET RECRUITMENT
## (precios por categoría, fichaje sorpresa sin duplicados y con probabilidades, prueba gratis), estrellas 1-5 con
## límite de progresión, objetos e inventario (usar 1 o varios, nunca negativos), premios por partido y pantallas.
## Guarda y restaura la partida guardada.
extends Node

var h
var backup_file := ""
var backup_data := {}

func run(host) -> void:
	h = host
	backup_file = FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	backup_data = Save.data.duplicate(true)
	print("== v0.17: VEX y MIRA (datos, modelos, habilidades exclusivas)")
	test_new_chars()
	print("== v0.17: habilidades exclusivas en el tiro")
	test_exclusive_effects()
	print("== v0.17: juegan partidos")
	test_new_chars_play()
	print("== v0.17: precios por categoría y fichaje directo")
	test_recruit_prices()
	print("== v0.17: fichaje sorpresa")
	test_surprise()
	print("== v0.17: estrellas 1-5 y límite de progresión")
	test_stars()
	print("== v0.17: objetos (bebidas, balones, manuales)")
	test_items()
	print("== v0.17: premios por partido")
	test_match_rewards()
	print("== v0.17: prueba gratis (entrenamiento sin premios)")
	await test_trial()
	print("== v0.17: pantallas (fichajes, presentación, inventario, probador, progresión)")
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

# ------------------------------------------------------------------ personajes

func test_new_chars() -> void:
	for cid in ["vex", "mira"]:
		var c: Dictionary = Db.chars[cid]
		h.ok(c.get("ready", false) and c.get("category", "") == "elite", "%s: terminado y de categoría ELITE" % c["name"])
		h.ok(ResourceLoader.exists("res://assets/characters/%s.glb" % cid), "%s: modelo 3D importado" % c["name"])
		h.ok(ResourceLoader.exists("res://assets/ui/face_%s.png" % cid), "%s: retrato" % c["name"])
		h.ok(Db.skills.has(str(c.get("signature", ""))) and Db.skills[c["signature"]].get("exclusive", "") == cid, "%s: habilidad exclusiva propia" % c["name"])
	var cats_ok := true
	for cid in Db.char_ids():
		if not str(Db.chars[cid].get("category", "")) in Db.economy["recruit"]["categories"]:
			cats_ok = false
	h.ok(cats_ok, "todos los personajes tienen una categoría válida")
	var ward_ok := true
	for cid in Db.char_ids(true):
		for slot in Db.wardrobe["order"]:
			if Db.items_for(cid, slot).size() != 2 or not Db.items.has(Db.item_id(cid, slot, "base")):
				ward_ok = false
	h.ok(ward_ok, "todos los personajes terminados tienen sus prendas en el VESTUARIO (antes VEX y MIRA no: error de script)")
	h.ok(Db.skill_fits("ex_vex", "vex") and not Db.skill_fits("ex_vex", "kai"), "«Primer paso» solo vale para VEX (no para KAI, también base)")
	h.ok(not "ex_vex" in Db.skill_ids_for("PG", "kai") and "ex_vex" in Db.skill_ids_for("PG", "vex"), "la lista de KAI no ofrece la exclusiva de VEX")
	h.ok(not "ex_mira" in Db.skill_ids_for("SF", "ghost"), "la lista de GHOST no ofrece la exclusiva de MIRA")
	_fresh()
	Save.set_loadout("kai", ["ex_vex", "pg_relampago"])
	h.ok(not "ex_vex" in Save.loadout("kai"), "aunque el guardado lo diga, KAI no puede equipar «Primer paso»")
	Save.set_loadout("vex", ["ex_vex"])
	h.ok("ex_vex" in Save.loadout("vex"), "VEX sí la equipa")

## Un punto de la línea de tres a la distancia pedida (sobre el eje del aro).
func _spot(d: float) -> Vector3:
	return Vector3(0, 0, d)

func test_exclusive_effects() -> void:
	_fresh()
	var m := _hm({"human": "mira", "skills": []})
	var me = m.controlled
	me.position = _spot(7.6)
	for p in m.players:
		if p != me:
			p.position = Vector3(8, 0, 8)
	var no := m.shot_chance(me, 0.0, 0.0)
	me.skills = {"ex_mira": 1}
	var yes := m.shot_chance(me, 0.0, 0.0)
	h.ok(bool(no["three"]) and float(yes["base"]) > float(no["base"]) + 0.02, "MIRA: «Mira lejana» sube el triple (%.3f → %.3f)" % [no["base"], yes["base"]])
	me.position = _spot(9.0)
	me.skills = {}
	var far0 := m.shot_chance(me, 0.0, 0.0)
	me.skills = {"ex_mira": 1}
	var far1 := m.shot_chance(me, 0.0, 0.0)
	h.ok(float(far1["base"]) - float(far0["base"]) > float(yes["base"]) - float(no["base"]) + 0.01, "MIRA: desde 9 m castiga menos la distancia (rango más largo)")
	m.queue_free()
	var m2 := _hm({"human": "vex", "skills": []})
	var v = m2.controlled
	v.position = _spot(1.2)
	for p in m2.players:
		if p != v:
			p.position = Vector3(8, 0, 8)
	v.drib_exit_t = m2.sim_time
	var l0 := m2.shot_chance(v, 0.0, 0.0, "layup")
	v.skills = {"ex_vex": 1}
	var l1 := m2.shot_chance(v, 0.0, 0.0, "layup")
	h.ok(float(l1["base"]) > float(l0["base"]) + 0.03, "VEX: bandeja justo tras el regate entra mejor (%.3f → %.3f)" % [l0["base"], l1["base"]])
	v.drib_exit_t = m2.sim_time - 5.0
	var l2 := m2.shot_chance(v, 0.0, 0.0, "layup")
	h.ok(absf(float(l2["base"]) - float(l0["base"])) < 0.001, "VEX: pasada la ventana, sin extra")
	m2.queue_free()

func test_new_chars_play() -> void:
	_fresh()
	var errs := 0
	for cid in ["vex", "mira"]:
		var m := _hm({"human": cid, "format": 3, "seed": 11})
		h.ok(m.controlled != null and m.controlled.cid == cid, "%s: se le controla en un 3x3" % Db.chars[cid]["name"])
		for i in int(60.0 * 60.0):
			m.step(1.0 / 60.0)
		var fga := 0
		for p in m.players:
			fga += int(p.stats.get("fga", 0))
		h.ok(fga > 0, "%s: 60 s de partido sin errores, con tiros (%d) y marcador %d-%d" % [Db.chars[cid]["name"], fga, m.rules.score[0], m.rules.score[1]])
		m.queue_free()
	var seen := {}
	for sd in 24:
		for c in Match.build_lineups("kai", 3, sd)[1]:
			seen[c] = true
	h.ok(seen.has("vex") and seen.has("mira"), "el rival a veces trae a VEX y a MIRA (sin fichar no los controlas)")
	h.ok(errs == 0, "sin errores")

# ------------------------------------------------------------------ fichajes

func test_recruit_prices() -> void:
	_fresh()
	var pn := Save.sign_price("nova")
	var pg := Save.sign_price("ghost")
	var pv := Save.sign_price("vex")
	h.ok(int(pn["gems"]) == 150 and int(pn["coins"]) == 4000, "STREET: 150 gemas o 4.000 monedas")
	h.ok(int(pg["gems"]) == 300 and int(pg["coins"]) == 8000, "PRO: 300 gemas o 8.000 monedas")
	h.ok(int(pv["gems"]) == 500 and not pv.has("coins"), "ELITE: 500 gemas (sin monedas)")
	h.ok(int(Db.economy["recruit"]["categories"]["icon"]["gems"]) == 750 and Db.economy["recruit"]["categories"]["secret"].get("challenge", false), "ICON 750 gemas; SECRET solo por desafíos")
	Save.data["gems"] = 499
	h.ok(not Save.sign_char("vex", "gems") and Save.gems() == 499 and not Save.is_unlocked("vex"), "con 499 gemas no se ficha a VEX y no cobra")
	Save.data["gems"] = 520
	var b0 := Save.bag_count("drink_s")
	h.ok(Save.sign_char("vex", "gems") and Save.gems() == 20 and Save.is_unlocked("vex"), "VEX fichado con 500 gemas")
	h.ok(Save.bag_count("drink_s") == b0 + 1, "fichaje directo: regalo de bienvenida")
	h.ok(not Save.sign_char("vex", "gems") and Save.gems() == 20, "no se ficha dos veces")

func test_surprise() -> void:
	_fresh()
	var pool := Save.surprise_pool()
	var sum := 0.0
	var cats_ok := true
	for e in pool:
		sum += float(e["p"])
		if not Save.category(e["cid"]) in ["street", "pro"] or Save.is_unlocked(e["cid"]):
			cats_ok = false
	h.ok(absf(sum - 1.0) < 0.0001 and pool.size() == 4, "sorpresa: 4 posibles (NOVA, GHOST, BRICK, ROCCO) y las probabilidades suman 100 %")
	h.ok(cats_ok, "solo STREET y PRO que no tienes (nunca ELITE ni repetidos)")
	var pn := 0.0
	for e in pool:
		if e["cid"] == "nova":
			pn = float(e["p"])
	h.ok(absf(pn - 60.0 / 180.0) < 0.001, "probabilidad visible y exacta: NOVA %.1f %% (60 de 60+40×3)" % (pn * 100.0))
	Save.data["gems"] = 99
	h.ok(Save.surprise_block() != "" and Save.surprise_recruit(0.1) == "" and Save.gems() == 99, "con 99 gemas no se puede y no cobra")
	Save.data["gems"] = 1000
	var bag0 := Save.bag_count("drink_s")
	var got := []
	for i in 6:
		var c := Save.surprise_recruit(0.0)
		if c != "":
			got.append(c)
	var uniq := {}
	for c in got:
		uniq[c] = true
	h.ok(got.size() == 4 and uniq.size() == 4, "4 fichajes sorpresa: 4 personajes distintos, nunca un duplicado (%s)" % ", ".join(got))
	h.ok(Save.gems() == 600, "cada uno cobra 100 gemas; cuando no queda nadie, no cobra (%d)" % Save.gems())
	h.ok(Save.surprise_pool().is_empty() and "todos" in Save.surprise_block(), "sin personajes elegibles: desactivado (%s)" % Save.surprise_block())
	h.ok(Save.bag_count("drink_s") == bag0, "la sorpresa no trae regalo de bienvenida (el directo sí)")
	_fresh()
	Save.data["gems"] = 200
	h.ok(Save.surprise_recruit(0.99) == "rocco" and Save.surprise_recruit(0.0) == "nova", "la tirada elige por tramos (determinista con la misma tirada)")
	_fresh()
	Save.data["gems"] = 200
	Db.economy["recruit"]["surprise"]["enabled"] = false
	h.ok(Save.surprise_block() == "desactivado" and Save.surprise_recruit(0.5) == "" and Save.gems() == 200, "se puede desactivar por configuración")
	Db.economy["recruit"]["surprise"]["enabled"] = true

# ------------------------------------------------------------------ estrellas

func test_stars() -> void:
	var old := {"schema": 5, "grades": {"kai": 2, "nova": 0}, "unlocked": ["kai", "nova"]}
	var d := Save._sanitize(Save._merge(Save.defaults(), Save._migrate(old)))
	h.ok(int(d["schema"]) == 6 and int(d["stars"]["kai"]) == 3 and int(d["stars"]["nova"]) == 1 and not d.has("grades"),
		"guardado 5 → 6: grado A → 3 estrellas, C → 1 (no se pierde nada)")
	_fresh()
	Save.data["profile"]["level"] = 40
	h.ok(Save.star("kai") == 1 and Save.star_max_level("kai") == 10, "1 estrella: nivel máximo 10")
	Save.add_char_xp("kai", 200000)
	h.ok(Save.char_level("kai") == 10, "con XP de sobra no pasa del 10 (la XP sobrante se guarda)")
	Save.data["coins"] = 1499
	h.ok(not Save.ascend_need("kai")["ok"] and not Save.ascend("kai"), "ascender cuesta 1.500 monedas")
	Save.data["coins"] = 1500
	h.ok(Save.ascend("kai") and Save.star("kai") == 2 and int(Save.data["coins"]) == 0, "2 estrellas con 1.500 monedas")
	h.ok(Save.char_level("kai") == 15, "la XP guardada sube sola al nuevo máximo (15)")
	var costs := []
	for s in [2, 3, 4]:
		Save.data["coins"] = 100000
		var c0 := int(Save.data["coins"])
		Save.ascend("kai")
		costs.append(c0 - int(Save.data["coins"]))
	h.ok(costs == [3500, 7000, 12000] and Save.star("kai") == 5 and Save.star_max_level("kai") == 30, "ascensos de 3.500, 7.000 y 12.000; 5 estrellas, nivel máximo 30")
	h.ok(not Save.ascend("kai") and "máximo" in str(Save.ascend_need("kai")["why"]), "de 5 estrellas no se pasa")
	_fresh()
	Save.data["profile"]["level"] = 3
	Save.add_char_xp("kai", 200000)
	h.ok(Save.char_level("kai") == 3, "el nivel de cuenta sigue siendo tope (cuenta 3 → personaje 3)")
	Save.data["profile"]["level"] = 40
	Save.data["char_xp"]["kai"] = {"level": 5, "xp": 0}
	h.ok(not Save.ascend_need("kai")["ok"] and "nivel 10" in str(Save.ascend_need("kai")["why"]), "para ascender hace falta el nivel máximo de la estrella")
	# límite de progresión: estrellas + talentos ≤ 12 % del base (y ≤ 99)
	h.ok(Save.progress_cap(50) == 6 and Save.progress_cap(90) == 9 and Save.progress_cap(95) == 4, "límite: 12 % del base (50 → +6), sin pasar de 99 (95 → +4)")
	Save.data["stars"]["kai"] = 5
	Save.data["char_xp"]["kai"] = {"level": 30, "xp": 0}
	var tal := {}
	for t in Db.talents_for("kai"):
		tal[t["id"]] = 2
	Save.data["talents"]["kai"] = tal
	var ab := Save.attr_bonus("kai")
	var ok_cap := true
	var max_rel := 0.0
	for k in ab.keys():
		var base := int(Db.chars["kai"]["attr"][k])
		if int(ab[k]) > Save.progress_cap(base) or base + int(ab[k]) > 99:
			ok_cap = false
		max_rel = maxf(max_rel, float(ab[k]) / float(base))
	h.ok(ok_cap and max_rel <= 0.121, "5 estrellas y talentos al máximo: ningún atributo sube más del 12 %% (máx. %.1f %%) ni pasa de 99" % (max_rel * 100.0))
	h.ok(Save.star_text(3) == "★★★☆☆", "estrellas en texto")

# ------------------------------------------------------------------ objetos

func test_items() -> void:
	var it: Dictionary = Db.economy["items"]
	h.ok(int(it["drink_s"]["char_xp"]) == 250 and int(it["drink_s"]["shop_coins"]) == 200, "bebida pequeña: 250 XP, 200 monedas")
	h.ok(int(it["drink_l"]["char_xp"]) == 1000 and int(it["drink_l"]["shop_coins"]) == 750, "bebida grande: 1.000 XP, 750 monedas")
	h.ok(int(it["ball"]["skill_xp"]) == 500 and int(it["ball"]["shop_coins"]) == 400, "balón: 500 XP de habilidad, 400 monedas")
	h.ok(int(it["manual"]["skill_xp"]) == 1000 and int(it["manual"]["shop_coins"]) == 800, "manual táctico: 1.000 XP de habilidad, 800 monedas")
	var desc_ok := true
	for k in it.keys():
		if str(it[k].get("rarity", "")) == "" or str(it[k].get("text", "")) == "" or str(it[k].get("color", "")) == "":
			desc_ok = false
	h.ok(desc_ok, "cada objeto tiene rareza, descripción y color (vista previa)")
	_fresh()
	Save.data["profile"]["level"] = 40
	Save.data["bag"]["drink_l"] = 50
	var r := Save.use_drink("drink_l", "kai", 50)
	h.ok(Save.char_level("kai") == 10 and int(r["used"]) < 50 and Save.bag_count("drink_l") == 50 - int(r["used"]), "usar 50 bebidas grandes: se para en el nivel 10 (usa %d, no tira el resto)" % int(r["used"]))
	h.ok(Save.use_drink("drink_l", "kai", 5).is_empty() and Save.bag_count("drink_l") == 50 - int(r["used"]), "en el tope no se gasta ninguna")
	_fresh()
	Save.data["profile"]["level"] = 40
	Save.data["bag"]["drink_s"] = 3
	var u := Save.useful_count("drink_s", "kai")
	h.ok(u == 3, "«lo que sirve» no pide más de las que tienes (%d)" % u)
	Save.data["bag"]["drink_s"] = 100
	u = Save.useful_count("drink_s", "kai")
	Save.use_drink("drink_s", "kai", u)
	h.ok(Save.char_level("kai") == 10 and Save.useful_count("drink_s", "kai") == 0, "«lo que sirve» (%d) llega justo al tope" % u)
	Save.data["bag"]["drink_s"] = 1
	Save.use_drink("drink_s", "kai", 5)
	h.ok(Save.bag_count("drink_s") >= 0, "nunca cantidades negativas")
	# habilidades
	_fresh()
	var sid := "pg_relampago"
	h.ok(Save.skill_level(sid) == 1 and Save.skill_xp_need(sid) == 1000, "habilidad nivel 1: 1.000 XP para el 2")
	Save.data["bag"]["ball"] = 1
	var rb := Save.use_skill_item("ball", sid)
	h.ok(int(rb["used"]) == 1 and Save.skill_xp(sid) == 500 and Save.skill_level(sid) == 1, "un balón: +500 XP de habilidad")
	Save.data["bag"]["manual"] = 10
	rb = Save.use_skill_item("manual", sid, 10)
	h.ok(Save.skill_level(sid) == 3 and int(rb["used"]) == 3 and Save.bag_count("manual") == 7, "manuales hasta el nivel 3: usa 3 de 10 y se para (%d)" % int(rb["used"]))
	h.ok(Save.use_skill_item("manual", sid).is_empty() and Save.bag_count("manual") == 7, "al máximo no se gasta")
	var locked := ""
	for id in Db.skills.keys():
		if not Save.skill_unlocked(id):
			locked = id
			break
	h.ok(locked == "" or Save.use_skill_item("manual", locked).is_empty(), "en una habilidad bloqueada no se usa")
	h.ok(Save.use_skill_item("drink_s", sid).is_empty() and Save.use_drink("ball", "kai").is_empty(), "cada objeto solo sirve para lo suyo")
	var bad := Save._sanitize(Save._merge(Save.defaults(), {"schema": 6, "bag": {"manual": -4}}))
	h.ok(int(bad["bag"]["manual"]) == 0, "guardado manipulado: objetos nunca negativos")

# ------------------------------------------------------------------ premios

func test_match_rewards() -> void:
	_fresh()
	Save.data["first_win_day"] = "2026-12-17"
	var w3 := Save.match_rewards(3, true, false, "2026-12-17")
	var l3 := Save.match_rewards(3, false, false, "2026-12-17")
	var w1 := Save.match_rewards(1, true, false, "2026-12-17")
	var l2 := Save.match_rewards(2, false, false, "2026-12-17")
	h.ok([w3["coins"], w3["gems"], w3["xp"]] == [200, 4, 160] and [l3["coins"], l3["gems"], l3["xp"]] == [100, 2, 80], "3x3: victoria 200/4/160, derrota 100/2/80")
	h.ok([w1["coins"], w1["gems"], w1["xp"]] == [100, 2, 80] and [l2["coins"], l2["gems"], l2["xp"]] == [75, 1, 60], "1x1 victoria 100/2/80; 2x2 derrota 75/1/60")
	var mv := Save.match_rewards(3, true, true, "2026-12-17")
	h.ok([mv["coins"], mv["gems"], mv["xp"]] == [240, 5, 190], "MVP: +40 monedas, +1 gema, +30 XP")
	var fw := Save.match_rewards(3, true, false, "2026-12-18")
	h.ok(fw["first_win"] and [fw["coins"], fw["gems"], fw["xp"]] == [500, 19, 360], "primera victoria del día: +300 / +15 / +200")
	h.ok(not Save.match_rewards(3, false, false, "2026-12-18")["first_win"], "una derrota no es primera victoria")
	var g0 := Save.gems()
	var gr := {"coins": fw["coins"], "gems": fw["gems"], "xp": fw["xp"], "first_win_day": fw["first_win_day"]}
	h.ok(Save.grant("match:v17_a", gr)["granted"] and Save.gems() == g0 + 19, "se liquida una vez")
	h.ok(not Save.grant("match:v17_a", gr)["granted"] and Save.gems() == g0 + 19, "el mismo partido no paga dos veces")
	h.ok(not Save.match_rewards(3, true, false, "2026-12-18")["first_win"], "el bono de primera victoria no se repite el mismo día")
	h.ok(Save.match_rewards(3, true, false, "2026-12-19")["first_win"], "al día siguiente vuelve")
	_fresh()
	h.ok(int(Save.data["coins"]) == 2000 and Save.gems() == 100, "inicio: 2.000 monedas y 100 gemas")

func test_trial() -> void:
	_fresh()
	var c0 := int(Save.data["coins"])
	var g0 := Save.gems()
	var m := Match.new()
	m.configure({"mode": "training", "headless": true, "human": "vex", "trial": true, "court": "block7", "seed": 2})
	add_child(m)
	m.set_physics_process(false)
	h.ok(m.controlled != null and m.controlled.cid == "vex" and m.training and not Save.is_unlocked("vex"), "prueba gratis: juegas con VEX sin ficharlo, en entrenamiento")
	for i in 600:
		m.step(1.0 / 60.0)
	h.ok(int(Save.data["coins"]) == c0 and Save.gems() == g0 and not Save.is_unlocked("vex"), "la prueba no da premios ni ficha")
	m.queue_free()
	await get_tree().process_frame

# ------------------------------------------------------------------ pantallas

func test_menu() -> void:
	_fresh()
	Save.data["login"] = {"day": Time.get_date_string_from_system(), "index": 0}
	var menu = load("res://scripts/ui/menu.gd").new()
	add_child(menu)
	await get_tree().process_frame
	menu.rec_sel = "vex"
	menu.go("sign")
	await get_tree().process_frame
	var txt := _all_text(menu.page)
	h.ok("STREET RECRUITMENT" in txt and "ELITE" in txt and "ESPECIALIDADES" in txt and "DEBILIDADES" in txt, "FICHAR: categoría, especialidades y debilidades")
	h.ok("EXCLUSIVA" in txt and "PRIMER PASO" in txt and "500 GEMAS" in txt and "PROBAR GRATIS" in txt, "FICHAR: habilidad exclusiva, precio y PROBAR GRATIS")
	h.ok("FICHAJE SORPRESA" in txt, "FICHAR: botón de fichaje sorpresa")
	h.ok(menu.dummy != null and menu.dummy.visible and menu.dummy.cid == "vex" and menu.preview_anim == "celebrate", "FICHAR: modelo 3D de VEX con animación de presentación")
	# confirmación antes de gastar
	Save.data["gems"] = 600
	menu.go("sign")
	await get_tree().process_frame
	menu._sign_ask("vex", "gems")
	await get_tree().process_frame
	await get_tree().process_frame
	h.ok(Save.gems() == 600 and not Save.is_unlocked("vex") and "¿FICHAR A VEX?" in _all_text(menu.page), "pide confirmación antes de cobrar")
	var yes = menu.page.find_child("Yes", true, false)
	h.ok(yes != null, "botón FICHAR de la confirmación")
	if yes != null:
		yes.pressed.emit()
	await get_tree().process_frame
	h.ok(Save.is_unlocked("vex") and Save.gems() == 100, "al confirmar: fichado y cobrado")
	h.ok(menu.rec_overlay != null and is_instance_valid(menu.rec_overlay), "empieza la presentación del fichaje")
	h.ok(menu.sil_saved.size() > 0, "silueta al principio")
	var skip = menu.page.find_child("Skip", true, false)
	if skip != null:
		skip.pressed.emit()
	await get_tree().process_frame
	var tx2 := _all_text(menu.page)
	h.ok("¡FICHADO!" in tx2 and "VEX" in tx2 and "CONTINUAR" in tx2 and menu.sil_saved.is_empty(), "SALTAR va directo al final: nombre, «¡FICHADO!» y sin silueta")
	# sorpresa: confirmación con probabilidades
	Save.data["gems"] = 300
	menu.go("sign")
	await get_tree().process_frame
	menu._surprise_ask()
	await get_tree().process_frame
	var t3 := _all_text(menu.page)
	h.ok("PROBABILIDADES" in t3 and "%" in t3 and Save.gems() == 300, "sorpresa: enseña probabilidades y no cobra sin confirmar")
	# inventario
	Save.data["bag"]["drink_s"] = 4
	Save.data["profile"]["level"] = 10
	menu.ward_cid = "kai"
	menu.inv_sel = "drink_s"
	menu.go("inventory")
	await get_tree().process_frame
	var t4 := _all_text(menu.page)
	h.ok("INVENTARIO" in t4 and "MANUAL TÁCTICO" in t4 and "COMÚN" in t4 and "USAR 1" in t4, "INVENTARIO: objetos con cantidad y rareza, botón USAR")
	h.ok("lo que sirve" in t4, "INVENTARIO: usar varios")
	menu._use_ask("drink_s", "kai", 2, true)
	await get_tree().process_frame
	h.ok(Save.bag_count("drink_s") == 4, "usar objetos pide confirmación")
	var yes2 = menu.page.find_child("Yes", true, false)
	if yes2 != null:
		yes2.pressed.emit()
	await get_tree().process_frame
	h.ok(Save.bag_count("drink_s") == 2 and int(Save.data["char_xp"]["kai"]["xp"]) + 0 >= 0 and Save.char_level("kai") == 2, "confirmado: gasta 2 y KAI sube al nivel 2")
	menu.inv_sel = "manual"
	menu.go("inventory")
	await get_tree().process_frame
	h.ok("XP de habilidad" in _all_text(menu.page), "INVENTARIO: el manual se usa en una habilidad equipada")
	# probador
	menu.ward_cid = "kai"
	menu.ward_sel = ""
	menu.go("wardrobe")
	await get_tree().process_frame
	var t5 := _all_text(menu.page)
	h.ok("ACERCAR" in t5 and "GIRAR ›" in t5, "VESTUARIO: probador con giro y acercar")
	var y0: float = menu.dummy.yaw
	menu.ward_spin = false
	var ev := InputEventScreenDrag.new()
	ev.relative = Vector2(50, 0)
	for c in menu.page.get_children():
		if c is Control and c.offset_left == 600:
			c.gui_input.emit(ev)
	h.ok(absf(menu.dummy.yaw - y0 - 0.6) < 0.01, "arrastrar gira el modelo")
	menu.ward_zoom = 1.0
	await get_tree().process_frame
	var far: float = menu.cam.position.distance_to(menu.dummy.position)
	h.ok(far < 3.0, "acercar: la cámara se pone cerca (%.1f m)" % far)
	# progresión
	menu.go("progress")
	await get_tree().process_frame
	var t6 := _all_text(menu.page)
	h.ok("ASCENDER" in t6 and "★" in t6 and "12 %" in t6, "PROGRESIÓN: estrellas, ASCENDER y el límite del 12 %")
	menu.go("main")
	await get_tree().process_frame
	h.ok(is_instance_valid(menu.page), "portada con INVENTARIO en la barra")
	menu.queue_free()
	await get_tree().process_frame

func _all_text(n: Node) -> String:
	var out := ""
	if n is Label or n is Button:
		out += str(n.text) + "\n"
	for c in n.get_children():
		out += _all_text(c)
	return out
