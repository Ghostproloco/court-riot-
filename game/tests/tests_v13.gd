## Pruebas de la v0.13: economía local inspirada en Dunk Nation (gemas, fichar, nivel de personaje limitado por
## el de cuenta, grado C→B→A→S con balones, bebidas de XP, tienda, cambio de gemas y premio diario), migración
## del guardado 3 → 4 y que el grado llega al partido. Guarda y restaura la partida guardada.
extends Node

var h
var backup_file := ""
var backup_data := {}

func run(host) -> void:
	h = host
	backup_file = FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	backup_data = Save.data.duplicate(true)
	print("== v0.13: guardado nuevo y migración")
	test_defaults_and_migration()
	print("== v0.13: fichar")
	test_sign()
	print("== v0.13: nivel de cuenta como tope, bebidas")
	test_level_cap_and_drinks()
	print("== v0.13: estrellas (antes grado)")
	test_grades()
	print("== v0.13: tienda, cambio y premio diario")
	test_shop_and_login()
	print("== v0.13: gemas de misiones, logros, carrera y nivel")
	test_gem_sources()
	print("== v0.13: las estrellas llegan al partido")
	test_grade_in_match()
	print("== v0.13: páginas del menú")
	await test_menu_pages()
	Save.data = backup_data
	if backup_file != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup_file)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))

func _fresh() -> void:
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))

func test_defaults_and_migration() -> void:
	_fresh()
	h.ok(Save.data["unlocked"] == ["kai"], "partida nueva: solo KAI fichado")
	h.ok(Save.gems() == 100 and int(Save.data["coins"]) == 2000, "partida nueva: 2.000 monedas y 100 gemas de inicio (v0.17)")
	h.ok(Save.bag_count("drink_s") == 2 and Save.bag_count("ball") == 1, "partida nueva: 2 bebidas pequeñas y 1 balón")
	var old := {"schema": 3, "coins": 1234, "unlocked": ["kai", "nova", "ghost", "brick", "rocco"], "selected": "rocco"}
	var d := Save._sanitize(Save._merge(Save.defaults(), Save._migrate(old)))
	h.ok(d["unlocked"].size() == 5 and d["selected"] == "rocco" and int(d["coins"]) == 1234, "guardado v3: conserva a los 5, el elegido y las monedas")
	h.ok(int(d["schema"]) == Save.SCHEMA and int(d["gems"]) == 100, "guardado v3 → actual: esquema al día y gemas de inicio")
	var bad := Save._sanitize(Save._merge(Save.defaults(), {"schema": 4, "gems": -50, "bag": {"drink_s": -3, "trampa": 9}, "stars": {"kai": 9}}))
	h.ok(int(bad["gems"]) == 0 and int(bad["bag"].get("drink_s", 0)) == 0 and not bad["bag"].has("trampa") and int(bad["stars"]["kai"]) == 5,
		"guardado manipulado: gemas ≥ 0, objetos válidos y estrellas 1..5")
	var sel := Save._sanitize(Save._merge(Save.defaults(), {"schema": 4, "selected": "rocco", "unlocked": ["kai"]}))
	h.ok(sel["selected"] == "kai", "no se puede tener elegido a un personaje sin fichar")

func test_sign() -> void:
	_fresh()
	var pr := Save.sign_price("nova")
	h.ok(not Save.sign_char("ghost", "coins"), "sin monedas suficientes no se ficha (PRO: 8.000)")
	h.ok(int(Save.data["coins"]) == 2000 and not Save.is_unlocked("ghost"), "un fichaje fallido no cobra nada")
	h.ok(not Save.sign_char("nova", "gems") and Save.gems() == 100, "con 100 gemas no llega a una STREET (150)")
	Save.data["gems"] = 160
	h.ok(Save.sign_char("nova", "gems"), "NOVA se ficha con %d gemas" % int(pr["gems"]))
	h.ok(Save.gems() == 160 - int(pr["gems"]) and Save.is_unlocked("nova"), "cobra las gemas y queda fichada")
	h.ok(Save.bag_count("drink_s") == 3 and Save.bag_count("ball") == 2, "regalo de bienvenida: +1 bebida y +1 balón")
	var g := Save.gems()
	h.ok(not Save.sign_char("nova", "gems") and Save.gems() == g, "fichar dos veces no cobra (idempotente)")
	h.ok(not Save.sign_char("nadie", "coins") and not Save.sign_char("ghost", "dinero"), "personaje o moneda inválidos: no")
	Save.data["coins"] = 9000
	h.ok(Save.sign_char("rocco", "coins") and int(Save.data["coins"]) == 1000, "ROCCO (PRO) con 8.000 monedas")
	h.ok(not Save.sign_char("vex", "coins") and not Save.is_unlocked("vex"), "VEX (ELITE) no se ficha con monedas")

func test_level_cap_and_drinks() -> void:
	_fresh()
	Save.data["profile"]["level"] = 2
	var r := Save.add_char_xp("kai", 5000)
	h.ok(int(r["level"]) == 2, "con cuenta nivel 2 el personaje no pasa del 2 (sube %d)" % int(r["level"]))
	h.ok(int(Save.data["char_xp"]["kai"]["xp"]) > 0, "la XP de más se guarda")
	Save.add_xp(Save.xp_for_next(2) + Save.xp_for_next(3))
	h.ok(int(Save.data["profile"]["level"]) == 4 and Save.char_level("kai") == 4, "al subir la cuenta a 4, KAI sube solo al 4")
	_fresh()
	Save.data["profile"]["level"] = 10
	var lv0 := Save.char_level("kai")
	var d := Save.use_drink("drink_s", "kai")
	h.ok(not d.is_empty() and Save.bag_count("drink_s") == 1, "la bebida se gasta")
	h.ok(int(Save.data["char_xp"]["kai"]["xp"]) == 250 and Save.char_level("kai") == lv0, "bebida pequeña: +250 XP (falta para subir)")
	Save.use_drink("drink_s", "kai")
	h.ok(Save.char_level("kai") == 2 and int(Save.data["char_xp"]["kai"]["xp"]) == 200, "dos bebidas pequeñas (500 XP): nivel 2 y sobran 200")
	h.ok(Save.use_drink("drink_s", "kai").is_empty(), "sin bebidas no se usa")
	h.ok(Save.use_drink("drink_s", "rocco").is_empty(), "en un personaje sin fichar no se usa")
	Save.data["profile"]["level"] = 2
	Save.data["bag"]["drink_l"] = 1
	h.ok(Save.use_drink("drink_l", "kai").is_empty() and Save.bag_count("drink_l") == 1, "en el tope de nivel no se gasta la bebida")

func test_grades() -> void:
	# (v0.17) los grados C/B/A/S pasaron a estrellas 1-5: las pruebas detalladas están en tests_v17.gd
	_fresh()
	h.ok(Save.star("kai") == 1 and Save.star_bonus("kai").is_empty(), "de serie 1 estrella, sin bonus")
	Save.data["stars"]["kai"] = 5
	Save.data["talents"]["kai"] = {}
	var ab := Save.attr_bonus("kai")
	for k in ab.keys():
		if int(Db.chars["kai"]["attr"][k]) + int(ab[k]) > 99:
			h.ok(false, "atributo %s pasa de 99" % k)
	h.ok(true, "con 5 estrellas ningún atributo pasa de 99")

func test_shop_and_login() -> void:
	_fresh()
	Save.data["coins"] = 300
	h.ok(not Save.shop_buy("ball", "coins") and Save.bag_count("ball") == 1, "con 300 monedas no llega a un balón (400)")
	h.ok(Save.shop_buy("ball", "gems") and Save.gems() == 92 and Save.bag_count("ball") == 2, "balón con 8 gemas")
	h.ok(not Save.shop_buy("nada", "gems") and not Save.shop_buy("ball", "dinero"), "objeto o moneda inválidos: no")
	h.ok(Save.exchange_gems() and Save.gems() == 82 and int(Save.data["coins"]) == 800, "10 gemas → 500 monedas")
	Save.data["gems"] = 9
	h.ok(not Save.exchange_gems() and int(Save.data["coins"]) == 800, "con 9 gemas no se cambia")
	_fresh()
	var st := Save.login_state("2026-12-17")
	h.ok(st["can"] and int(st["index"]) == 0, "premio diario: día 1 disponible")
	var c0 := int(Save.data["coins"])
	h.ok(Save.claim_login("2026-12-17")["granted"] and int(Save.data["coins"]) == c0 + 300, "día 1: +300 monedas")
	h.ok(not Save.claim_login("2026-12-17")["granted"], "el mismo día no se repite")
	h.ok(Save.claim_login("2026-12-18")["granted"] and Save.bag_count("drink_s") == 3, "día 2 (otro día): +1 bebida")
	Save.claim_login("2026-12-25")
	h.ok(Save.gems() == 110, "día 3 aunque pasen días sin entrar (no se pierde el paso): +10 gemas")
	for dd in ["2026-12-26", "2026-12-27", "2026-12-28", "2026-12-29"]:
		Save.claim_login(dd)
	h.ok(Save.gems() == 140 and int(Save.login_state("2026-12-30")["index"]) == 0, "día 7: +30 gemas y el ciclo vuelve a empezar")

func test_gem_sources() -> void:
	_fresh()
	var g0 := Save.gems()
	Save.add_xp(Save.xp_for_next(1))
	h.ok(Save.gems() == g0 + 10, "subir de nivel de cuenta: +10 gemas")
	Quests.refresh()
	var ms: Dictionary = Save.data["missions"]
	var mid: String = ms["list"][0]
	ms["progress"][mid] = int(Quests.mission_def(mid)["goal"])
	g0 = Save.gems()
	var r := Quests.claim_mission(mid)
	h.ok(r["granted"] and Save.gems() == g0 + 3, "misión del día: +3 gemas")
	var ach: Dictionary = Db.missions_doc["achievements"][0]
	Save.data["stats"][ach["stat"]] = int(ach["tiers"][1])
	Save.data["profile"]["level"] = 20     # que la XP del logro no suba de nivel (eso da otras gemas)
	g0 = Save.gems()
	Quests.claim_achievement(ach["id"])
	Quests.claim_achievement(ach["id"])
	h.ok(Save.gems() == g0 + 15, "logro niveles 1 y 2: +5 y +10 gemas")
	g0 = Save.gems()
	var out := Save.grant("career:prueba_v13", {"coins": 10, "gems": 15, "bag": {"ball": 1}})
	h.ok(out["granted"] and Save.gems() == g0 + 15 and Save.bag_count("ball") == 2, "recompensa con gemas y objetos")
	h.ok(not Save.grant("career:prueba_v13", {"gems": 15})["granted"] and Save.gems() == g0 + 15, "no se cobra dos veces")
	var sc = load("res://scripts/match/scenario.gd").new()
	h.ok(sc.has_method("reward_for"), "el desafío sabe su recompensa")
	sc = null

func test_grade_in_match() -> void:
	_fresh()
	Save.data["stars"]["kai"] = 5
	Save.data["talents"]["kai"] = {}
	var exp_sp := mini(8, Save.progress_cap(int(Db.chars["kai"]["attr"]["speed"])))
	var m: Match = h._hm({"format": 1, "human": "kai", "seed": 3})
	var me = m.controlled
	h.ok(int(me.attr_bonus.get("speed", 0)) == exp_sp, "en el partido KAI (5 estrellas) lleva +%d de velocidad (límite 12 %%)" % exp_sp)
	var ai_ok := true
	for p in m.players:
		if p != me and not p.attr_bonus.is_empty():
			ai_ok = false
	h.ok(ai_ok, "la IA no tiene estrellas")
	m.queue_free()

func test_menu_pages() -> void:
	_fresh()
	Save.data["login"] = {"day": Time.get_date_string_from_system(), "index": 0}
	var menu = load("res://scripts/ui/menu.gd").new()
	add_child(menu)
	await get_tree().process_frame
	for pg in ["sign", "shop", "chars", "progress", "main"]:
		menu.go(pg)
		await get_tree().process_frame
	h.ok(is_instance_valid(menu.page), "FICHAR, TIENDA, PERSONAJES y PROGRESIÓN se abren sin errores")
	menu.chars_view = "rocco"
	menu.go("chars")
	await get_tree().process_frame
	var txt := _all_text(menu.page)
	h.ok("SIN FICHAR" in txt and "FICHAJES" in txt, "PERSONAJES: ROCCO sin fichar con botón a FICHAJES")
	menu.go("sign")
	await get_tree().process_frame
	txt = _all_text(menu.page)
	h.ok("150 GEMAS" in txt and "4.000 MON" in txt and "PROBAR GRATIS" in txt, "FICHAR: NOVA con precio en gemas y monedas y botón de prueba")
	menu.queue_free()
	await get_tree().process_frame

func _all_text(n: Node) -> String:
	var out := ""
	if n is Label or n is Button:
		out += str(n.text) + "\n"
	for c in n.get_children():
		out += _all_text(c)
	return out
