## Pruebas de la v0.22: RIOT PASS gratuito (niveles, XP, recoger una vez, celebraciones), historial del perfil,
## música propia (archivos, volumen, ajustes), repetición de los mates (grabar, recortar, reproducir, saltar),
## las tres celebraciones nuevas en los 7 personajes y las pantallas del pase y del perfil.
extends Node

var h
var backup_file := ""
var backup_data := {}

const CELS := {"cel_biceps": "cel_flex", "cel_silencio": "cel_shh", "cel_pecho": "cel_chest"}
const CHARS := ["kai", "nova", "ghost", "brick", "rocco", "vex", "mira"]

## Partido falso para la repetición: lo justo que Replay lee y escribe.
class FakeBall:
	var mesh = null
	var shadow = null
	var position := Vector3(1, 1, 1)

class FakeRules:
	var over := false

class FakeGame extends Node3D:
	var headless := false
	var paused := false
	var players: Array = []
	var ball := FakeBall.new()
	var phase := "play"
	var rules := FakeRules.new()
	var cam = null

func run(host) -> void:
	h = host
	backup_file = FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	backup_data = Save.data.duplicate(true)
	print("== v0.22: RIOT PASS")
	test_pass_data()
	test_pass_logic()
	print("== v0.22: historial y guardado")
	test_history()
	test_sanitize()
	print("== v0.22: música")
	test_music()
	print("== v0.22: repetición de mates")
	await test_replay()
	print("== v0.22: celebraciones nuevas")
	test_celebrations()
	print("== v0.22: pantallas")
	await test_menu()
	Save.data = backup_data
	Sfx.music("")
	if backup_file != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup_file)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))

func _fresh() -> void:
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.data["selected"] = "kai"

func test_pass_data() -> void:
	var pd := Save.pass_def()
	var tiers := Save.pass_tiers()
	h.ok(tiers.size() == 30, "el pase tiene 30 niveles (%d)" % tiers.size())
	h.ok(int(pd.get("xp_per_tier", 0)) == 350, "350 XP por nivel")
	h.ok(str(pd.get("name", "")).find("TEMPORADA") >= 0, "el pase tiene nombre de temporada")
	var empty := 0
	var skills := []
	for i in tiers.size():
		var t: Dictionary = tiers[i]
		if int(t.get("tier", 0)) != i + 1:
			h.ok(false, "nivel %d numerado" % (i + 1))
		if Save.pass_reward_text(t) == "":
			empty += 1
		if t.has("skill"):
			skills.append([i + 1, str(t["skill"])])
		for k in (t.get("bag", {}) as Dictionary).keys():
			h.ok(Db.economy.get("items", {}).has(k), "objeto del pase existe: " + str(k))
	h.ok(empty == 0, "ningún nivel sin premio (%d vacíos)" % empty)
	h.ok(skills.size() == 3, "3 niveles con celebración (%s)" % str(skills))
	for sk in skills:
		var sid: String = sk[1]
		h.ok(Db.skills.has(sid), "la celebración %s existe" % sid)
		if Db.skills.has(sid):
			h.ok(str(Db.skills[sid].get("activation", "")) == "estetica", "%s es solo estética" % sid)
			h.ok(str(Db.skills[sid].get("anim", "")) == CELS.get(sid, "?"), "%s usa su animación propia" % sid)
			h.ok(str(Db.skills[sid].get("show", [])).find("nivel %d" % int(sk[0])) >= 0, "%s dice en qué nivel del pase sale" % sid)
	# no hay nada de pago: ningún nivel pide gemas ni dinero
	h.ok(str(pd).find("price") < 0 and str(pd).find("premium") < 0, "el pase no tiene precio ni versión de pago")

func test_pass_logic() -> void:
	_fresh()
	h.ok(Save.pass_tier() == 0, "pase nuevo: nivel 0")
	h.ok(not Save.pass_can_claim(1), "sin XP no se recoge el nivel 1")
	Save.add_xp(350 * 3 + 10)
	h.ok(Save.pass_tier() == 3, "con 1060 XP: nivel 3 (%d)" % Save.pass_tier())
	h.ok(Save.pass_progress() == Vector2i(10, 350), "progreso dentro del nivel: 10/350 (%s)" % str(Save.pass_progress()))
	h.ok(Save.pass_can_claim(1) and Save.pass_can_claim(3) and not Save.pass_can_claim(4), "se recogen los niveles 1-3, no el 4")
	var c0 := int(Save.data["coins"])
	var r := Save.pass_claim(1)
	h.ok(bool(r.get("granted", false)), "recoger el nivel 1")
	h.ok(int(Save.data["coins"]) == c0 + 200, "el nivel 1 da 200 monedas")
	var r2 := Save.pass_claim(1)
	h.ok(not bool(r2.get("granted", false)) and int(Save.data["coins"]) == c0 + 200, "el nivel 1 no se cobra dos veces")
	h.ok(not bool(Save.pass_claim(4).get("granted", false)), "el nivel 4 no se puede recoger aún")
	h.ok(not bool(Save.pass_claim(0).get("granted", false)) and not bool(Save.pass_claim(99).get("granted", false)), "niveles fuera de rango no dan nada")
	# aunque se borre la marca de recogido, la clave de entrega impide cobrar otra vez
	Save.data["pass"]["claimed"] = []
	Save.pass_claim(1)
	h.ok(int(Save.data["coins"]) == c0 + 200, "borrar la lista de recogidos no duplica el premio")
	# nivel 5: celebración
	h.ok(not Save.skill_unlocked("cel_biceps"), "Bíceps empieza bloqueada")
	Save.add_xp(350 * 2)
	h.ok(Save.pass_tier() == 5, "nivel 5 alcanzado")
	var r5 := Save.pass_claim(5)
	h.ok(str(r5.get("skill", "")) == "cel_biceps" and Save.skill_unlocked("cel_biceps"), "el nivel 5 desbloquea «Bíceps»")
	Save.set_cosmetic("kai", "cel_biceps")
	h.ok(Save.cosmetic("kai") == "cel_biceps", "la celebración del pase se puede elegir")
	# tope
	Save.add_xp(350 * 40)
	h.ok(Save.pass_tier() == 30, "el pase se queda en 30")
	h.ok(Save.pass_progress().x == Save.pass_progress().y, "pase completo: barra llena")
	var g0 := int(Save.data["gems"])
	Save.pass_claim(30)
	h.ok(int(Save.data["gems"]) == g0 + 40, "el nivel 30 da 40 gemas")
	# la XP de cuenta y la del pase avanzan juntas; perder XP (0) no resta
	var px := int(Save.data["pass"]["xp"])
	Save.add_xp(0)
	h.ok(int(Save.data["pass"]["xp"]) == px, "sumar 0 XP no cambia el pase")

func test_history() -> void:
	_fresh()
	for i in 35:
		Save.add_history({"id": "m%d" % i, "pts": i, "won": i % 2 == 0, "mode": "PARTIDO RÁPIDO", "cid": "kai", "score": [11, 7]})
	var hist: Array = Save.data["history"]
	h.ok(hist.size() == 30, "historial con máximo 30 (%d)" % hist.size())
	h.ok(str(hist[0]["id"]) == "m34", "el más reciente va primero")
	Save.add_history({"id": "m34", "pts": 99})
	h.ok(hist.size() == 30 and int(hist[0]["pts"]) == 34, "el mismo partido no se guarda dos veces")
	h.ok(Hud.mode_label({"series": "cup"}) == "RIOT CUP", "nombre del modo: copa")
	h.ok(Hud.mode_label({"custom": true, "series": "cup"}) == "CUSTOM MATCH", "nombre del modo: a medida")
	h.ok(Hud.mode_label({"mode": "career"}) == "STORY MODE", "nombre del modo: historia")
	h.ok(Hud.mode_label({}) == "PARTIDO RÁPIDO", "nombre del modo: rápido")

func test_sanitize() -> void:
	var raw := Save.defaults()
	raw["settings"]["music"] = 7.0
	raw["settings"]["replays"] = 0
	raw["pass"] = {"season": 1, "xp": -50, "claimed": [1, 1.0, "x", 2, -3, 400]}
	var big := []
	for i in 50:
		big.append({"id": str(i)})
	big.append("basura")
	raw["history"] = big
	var d := Save._sanitize(Save._merge(Save.defaults(), raw))
	h.ok(is_equal_approx(float(d["settings"]["music"]), 1.0), "volumen de música limitado a 1")
	h.ok(d["settings"]["replays"] is bool, "repeticiones: sí o no")
	h.ok(int(d["pass"]["xp"]) == 0, "XP del pase no negativa")
	h.ok(d["pass"]["claimed"] == [1, 2], "niveles recogidos limpios (%s)" % str(d["pass"]["claimed"]))
	h.ok((d["history"] as Array).size() == 30, "historial recortado a 30")
	var d2 := Save._sanitize(Save._merge(Save.defaults(), {"pass": "roto", "history": {"a": 1}}))
	h.ok(d2["pass"] is Dictionary and d2["history"] is Array, "pase e historial con tipo incorrecto vuelven a su valor")

func test_music() -> void:
	_fresh()
	for n in ["menu", "match"]:
		var path := "res://assets/music/%s.ogg" % n
		h.ok(ResourceLoader.exists(path), "existe la música " + n)
		if ResourceLoader.exists(path):
			var st = load(path)
			h.ok(st is AudioStreamOggVorbis, n + " es Ogg Vorbis")
			if st is AudioStreamOggVorbis:
				var ln: float = st.get_length()
				h.ok(ln > 30.0 and ln < 60.0, "%s dura %.1f s" % [n, ln])
	Save.data["settings"]["music"] = 0.5
	Sfx.music("menu")
	h.ok(Sfx.music_name == "menu" and Sfx.music_player.stream != null, "suena la música del menú")
	h.ok(Sfx.music_player.stream is AudioStreamOggVorbis and Sfx.music_player.stream.loop, "la música va en bucle")
	Sfx.music("match", -7.0)
	h.ok(Sfx.music_name == "match", "en el partido cambia de pista")
	Save.data["settings"]["music"] = 0.0
	Sfx.music_refresh()
	h.ok(not Sfx.music_player.playing and Sfx.music_name == "", "volumen 0: la música se para")
	Save.data["settings"]["music"] = 0.6
	Sfx.music_refresh()
	h.ok(Sfx.music_name == "match", "al subir el volumen vuelve la misma pista")
	Sfx.music("no_existe")
	h.ok(Sfx.music_name == "match", "una pista que no existe no rompe nada")
	Sfx.music("")

func test_replay() -> void:
	_fresh()
	# sin pantalla no graba (pruebas y simulaciones)
	var m := Match.new()
	m.configure({"headless": true, "seed": 2, "format": 1})
	add_child(m)
	h.ok(m.replay == null or not m.replay.enabled(), "sin pantalla no hay repetición")
	m.queue_free()
	var g := FakeGame.new()
	add_child(g)
	var r := Replay.new()
	g.add_child(r)
	r.setup(g)
	h.ok(r.enabled(), "con pantalla y el ajuste activado, graba")
	Save.data["settings"]["replays"] = false
	h.ok(not r.enabled(), "con REPETICIONES desactivado no graba")
	Save.data["settings"]["replays"] = true
	for i in 400:
		r.record(1.0 / 60.0)
	var total := 0.0
	for f in r.frames:
		total += float(f["dt"])
	h.ok(total <= Replay.KEEP + 0.05 and total > Replay.KEEP - 0.1, "guarda solo los últimos 4 s (%.2f s)" % total)
	g.paused = true
	var nf := r.frames.size()
	r.record(1.0 / 60.0)
	h.ok(r.frames.size() == nf, "en pausa no graba")
	g.paused = false
	r.trigger(null)
	h.ok(r.pending > 0.0 and not r.playing, "tras el mate espera un momento antes de repetir")
	var k := 0
	while not r.playing and k < 200:
		g.ball.position.x = 5.0 + k
		r.record(1.0 / 60.0)
		k += 1
	h.ok(r.playing and g.paused, "la repetición empieza y para el partido (tras %d fotogramas)" % k)
	h.ok(absf(k / 60.0 - Replay.WAIT) < 0.1, "empieza a los %.2f s" % (k / 60.0))
	h.ok(g.find_child("ReplaySkip", true, false) != null, "hay botón para saltarla")
	# mientras se ve no se graba más
	var nf2 := r.frames.size()
	r.record(1.0 / 60.0)
	h.ok(r.frames.size() == nf2, "durante la repetición no se graba")
	# dura (antes + después) / velocidad
	var t := 0.0
	while r.playing and t < 20.0:
		r.tick(1.0 / 60.0)
		t += 1.0 / 60.0
	h.ok(not r.playing, "la repetición termina sola")
	var expect := (Replay.BEFORE + Replay.WAIT) / Replay.SPEED
	h.ok(absf(t - expect) < 0.6, "dura %.1f s (esperado ~%.1f s a cámara lenta)" % [t, expect])
	h.ok(not g.paused, "al terminar el partido sigue")
	h.ok(r.frames.is_empty() and r.played == 1, "se vacía lo grabado y cuenta 1 repetición")
	await get_tree().process_frame
	h.ok(g.find_child("ReplaySkip", true, false) == null, "la capa de la repetición se quita")
	# saltar a mitad
	for i in 300:
		r.record(1.0 / 60.0)
	r.trigger(null)
	for i in 60:
		r.record(1.0 / 60.0)
	h.ok(r.playing, "segunda repetición en marcha")
	r.tick(0.2)
	r.stop()
	h.ok(not r.playing and not g.paused, "tocar la pantalla la salta y el partido sigue")
	# un partido que ya terminó no repite
	for i in 300:
		r.record(1.0 / 60.0)
	g.rules.over = true
	r.trigger(null)
	for i in 70:
		r.record(1.0 / 60.0)
	h.ok(not r.playing, "si el partido ya terminó, no hay repetición")
	g.queue_free()

func test_celebrations() -> void:
	for cid in CHARS:
		var m: Dictionary = Db.anims.get(cid, {}).get("anims", {})
		for sid in CELS:
			h.ok(m.has(CELS[sid]), "%s tiene la animación %s" % [cid, CELS[sid]])
		var path := "res://assets/characters/%s.glb" % cid
		if not ResourceLoader.exists(path):
			h.ok(false, "existe " + path)
			continue
		var inst: Node = (load(path) as PackedScene).instantiate()
		var ap: AnimationPlayer = inst.find_child("*", true, false) as AnimationPlayer
		if ap == null:
			for n in inst.find_children("*", "AnimationPlayer", true, false):
				ap = n
		var have := 0
		if ap != null:
			for sid in CELS:
				if ap.has_animation(CELS[sid]):
					have += 1
		h.ok(have == 3, "%s.glb trae las 3 celebraciones nuevas (%d)" % [cid, have])
		inst.free()
	# en el partido se usan
	_fresh()
	Save.data["skills"]["cel_pecho"] = {"level": 1}
	Save.set_cosmetic("kai", "cel_pecho")
	var m2: Match = h._hm({"format": 1, "human": "kai", "seed": 3})
	m2.controlled.celebrate()
	h.ok(str(m2.controlled.st.get("an", "")) == "cel_chest", "al celebrar usa «Corazón» (cel_chest)")
	var ln := float(Db.anim_info("cel_chest")["length"])
	h.ok(ln > 1.0 and ln < 3.5, "la celebración dura %.2f s" % ln)
	m2.queue_free()

func test_menu() -> void:
	_fresh()
	Save.add_xp(350 * 6 + 20)
	for i in 4:
		Save.add_history({"id": "h%d" % i, "date": "2026-12-1%d" % i, "mode": "STREET LEAGUE", "cid": "nova", "won": i != 2,
			"score": [21, 15 + i], "rival": "PIER 9", "fmt": 3, "mvp": i == 1, "pts": 8 + i, "reb": 3, "ast": 2, "stl": 1, "blk": 0})
	var menu = load("res://scripts/ui/menu.gd").new()
	add_child(menu)
	await get_tree().process_frame
	menu.go("main")
	await get_tree().process_frame
	var nav_ok := false
	for b in menu.page.find_children("*", "InkButton", true, false):
		if str(b.get("title")) == "RIOT PASS":
			nav_ok = true
			h.ok(str(b.get("badge")) == "6", "la portada avisa de 6 niveles por recoger (%s)" % str(b.get("badge")))
	h.ok(nav_ok, "la portada tiene el botón RIOT PASS")
	menu.go("riotpass")
	await get_tree().process_frame
	var cards := 0
	for i in 30:
		if menu.page.find_child("Tier_%d" % (i + 1), true, false) != null:
			cards += 1
	h.ok(cards == 30, "la pantalla enseña los 30 niveles (%d)" % cards)
	h.ok(menu.page.find_child("Claim_1", true, false) != null and menu.page.find_child("Claim_7", true, false) == null, "se puede recoger el 1 y no el 7")
	var c0 := int(Save.data["coins"])
	(menu.page.find_child("Claim_1", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	h.ok(int(Save.data["coins"]) == c0 + 200 and Save.pass_claimed(1), "el botón RECOGER cobra el nivel 1")
	h.ok(menu.page.find_child("Claim_1", true, false) == null, "el nivel 1 ya no tiene botón")
	var all := menu.page.find_child("PassClaimAll", true, false) as Button
	h.ok(all != null, "botón RECOGER TODO")
	if all != null:
		all.pressed.emit()
		await get_tree().process_frame
	h.ok(menu._pass_pending() == 0 and Save.pass_claimed(6), "RECOGER TODO cobra hasta el nivel 6")
	h.ok(Save.skill_unlocked("cel_biceps"), "y desbloquea «Bíceps»")
	var free_txt := false
	for n in menu.page.find_children("*", "Label", true, false):
		if str(n.text).find("GRATIS") >= 0:
			free_txt = true
	h.ok(free_txt, "la pantalla dice que es gratis")
	menu.go("profile")
	await get_tree().process_frame
	h.ok(menu.page.find_child("HistoryScroll", true, false) != null, "el perfil enseña el historial")
	var txt := ""
	for n in menu.page.find_children("*", "Label", true, false):
		txt += str(n.text) + "\n"
	h.ok(txt.find("STREET LEAGUE") >= 0 and txt.find("PIER 9") >= 0, "cada partido dice modo y rival")
	h.ok(txt.find("★ MVP") >= 0, "marca los partidos con MVP")
	h.ok(txt.find("11 puntos") >= 0, "récord: mejor partido de 11 puntos")
	h.ok(txt.find("NOVA (4 partidos)") >= 0 or txt.find("(4 partidos)") >= 0, "personaje favorito")
	_fresh()
	menu.go("profile")
	await get_tree().process_frame
	h.ok(menu.page.find_child("HistoryScroll", true, false) == null, "sin partidos, el perfil lo explica sin lista vacía")
	menu.go("settings")
	await get_tree().process_frame
	var set_txt := ""
	for n in menu.page.find_children("*", "Label", true, false):
		set_txt += str(n.text) + "\n"
	for n in menu.page.find_children("*", "Button", true, false):
		set_txt += str(n.text) + "\n"
	h.ok(set_txt.find("MÚSICA") >= 0 and set_txt.find("REPETICION") >= 0, "AJUSTES tiene música y repeticiones")
	menu.queue_free()
