## Menú (v0.24): páginas de los modos offline (v0.18-v0.20). Ver menu_core.gd.
extends "res://scripts/ui/menu_core.gd"

# ------------------------------------------------------------------ (v0.18) MODOS OFFLINE

var ls_sel := -1            # LAST SHOT: escenario seleccionado
var cup_diff := "normal"    # RIOT CUP: dificultad elegida para la próxima copa
var rival_sel := "vipers"   # RIVAL NIGHT: equipo elegido
var rival_diff := "normal"
var contest_diff := "normal"   # (v0.19) TRIPLE CONTEST
var contest_money := 4
var dunk_diff := "normal"      # (v0.19) DUNK BATTLE

const STYLE_COL := {"": Color("#16c6d8"), "shooters": Color("#39f28a"), "giants": Color("#9aa6b8"), "dribblers": Color("#ffd23a"),
	"defenders": Color("#b07cff"), "speed": Color("#5ab0ff"), "dunkers": Color("#ff5a3c"), "passers": Color("#7ee0e8")}

func _page_w(p: Control) -> float:
	var vs := get_viewport().get_visible_rect().size
	return vs.x - p.offset_left + p.offset_right

func _offline_note(p: Control, y: float) -> void:
	var l := _outlined(_label("OFFLINE · todos los rivales son equipos de la IA en tu dispositivo: no hay jugadores conectados ni clasificación mundial.", 17, Color(WHITE, 0.85), f_semi))
	l.position = Vector2(48, y + 8)
	p.add_child(l)

## Texto con contorno de tinta (se lee sobre el fondo 3D).
func _outlined(l: Label, w := 6) -> Label:
	l.add_theme_constant_override("outline_size", w)
	l.add_theme_color_override("font_outline_color", InkButton.INK)
	return l

## Página MODOS: un acceso por modo, con su estado actual.
func _page_modes() -> void:
	var p := _new_page()
	_header(p, "MODOS")
	var W := _page_w(p)
	_offline_note(p, 92)
	var lg := Modes.state("league")
	var dv := Modes.league_div()
	var cup := Modes.state("cup")
	var ko := Modes.state("kotc")
	var t := Events.today()
	var ev: Dictionary = t["event"]
	var cup_sub := "COPA EN CURSO · %s" % str(Modes.D("cup").get("rounds", [])[int(cup["round"])]) if bool(cup["active"]) else "%d TROFEOS · ELIGE DIFICULTAD" % (cup["trophies"] as Array).size()
	var cards := [
		["STREET LEAGUE", "%s · %d / %d PL" % [str(dv["name"]), int(lg["lp"]), int(Modes.D("league").get("promote", 100))], "Liga offline de 13 divisiones contra equipos de la IA con estilos distintos. Ascensos, retos y premios.", ORANGE, "league"],
		["RIOT CUP", cup_sub, "Torneo de 8 equipos: cuartos, semifinal y final. El cuadro se guarda entre partidos.", Color("#ffb21a"), "cup"],
		["KING OF THE COURT", "RACHA %d · RÉCORD %d" % [int(ko["streak"]), int(ko["best"])], "1 contra 1 encadenando victorias. Hitos a las 3, 5, 10, 15 y 20.", Color("#e0409a"), "kotc"],
		["LAST SHOT", "%d / %d SUPERADOS" % [Events.lastshot_done_count(), Events.lastshot_list().size()], "20 finales de partido decisivos: un triple, una defensa, un robo...", CYAN, "lastshot"],
		["RIVAL NIGHT", "%d / 7 ESTILOS VENCIDOS" % _rival_beaten(), "Elige un equipo temático (triples, gigantes, regate, defensa, velocidad, mates, pase) y gánale.", Color("#7a4cff"), "rival"],
		["EVENTO DE HOY", "%s · %s%s" % [str(t["day_name"]), str(ev.get("name", "")), "  ✓" if Events.claimed(t) else ""], "Tema de la semana: %s. %s" % [str(t["theme"].get("name", "")), str(t["theme"].get("text", ""))], Color("#2fbf5a"), "events"],
	]
	# (v0.19) concursos y series
	var ct := Modes.state("contest")
	var dk := Modes.state("dunk")
	var sv := Modes.state("survival")
	var dr := Modes.state("draft")
	cards += [
		["TRIPLE CONTEST", "RÉCORD %d · %d TROFEOS" % [_max_val(ct["best"]), (ct["trophies"] as Array).size()], "Concurso de triples: 5 posiciones, balones RIOT y ESTRELLA, contra el reloj.", Color("#39c0ff"), "contest"],
		["DUNK BATTLE", "MEJOR MATE %d · %d TROFEOS" % [int(dk["best_dunk"]), (dk["trophies"] as Array).size()], "Concurso de mates: los jueces puntúan dificultad, ejecución, variedad y tiempo.", Color("#ff4a6a"), "dunk"],
		["SURVIVAL COURT", ("SERIE EN CURSO · %d VICTORIAS" % int(sv["wins"])) if bool(sv["active"]) else "RÉCORD %d VICTORIAS" % int(sv["best"]), "Partidos seguidos con cansancio que se arrastra. Una derrota y se acaba.", Color("#c0a040"), "survival"],
		["DRAFT CHALLENGE", ("DRAFT EN CURSO · %d/3" % int(dr["game"])) if bool(dr["active"]) else "%d COMPLETADOS" % int(dr["done"]), "Elige equipo entre cartas al azar (también no fichados) y gana 3 seguidos.", Color("#7ee08a"), "draft"],
	# (v0.20)
		["STREET LAB", "%d SESIONES" % int(Modes.state("lab")["sessions"]), "Laboratorio libre: cualquier personaje y habilidad, defensor y situación a elegir, con datos de cada jugada.", Color("#b06cff"), "streetlab"],
		["CUSTOM MATCH", "%d JUGADOS · %d GANADOS" % [int(Modes.state("custom")["games"]), int(Modes.state("custom")["wins"])], "Partido a tu medida: valor de las canastas, tiempo, posesión, IA, estilo, energía, habilidades.", Color("#e8e8e8"), "custommatch"],
	]
	var ncol := 4
	var cw := minf(380.0, (W - 96.0 - 18.0 * (ncol - 1)) / ncol)
	for i in cards.size():
		var c: Array = cards[i]
		var col := i % ncol
		var row := i / ncol
		var x := 48.0 + col * (cw + 18.0)
		var y := 134.0 + row * 192.0
		var dest: String = c[4]
		var fs := 32 if c[0].length() < 12 else (28 if c[0].length() < 16 else 24)
		var b := _ink(p, Rect2(x, y, cw, 112), c[0], func(): go(dest), c[3], fs)
		b.subtitle = c[1]
		b.sub_size = 17
		b.text_left = 0.05
		b.name = "Mode_" + dest
		var d := _outlined(_wrap(c[2], 15, Color(WHITE, 0.9)))
		d.position = Vector2(x + 8, y + 116)
		d.custom_minimum_size = Vector2(cw - 16, 0)
		d.size = Vector2(cw - 16, 56)
		p.add_child(d)

func _face(parent: Control, cid: String, rect: Rect2) -> void:
	var path := "res://assets/ui/face_%s.png" % cid
	if not ResourceLoader.exists(path):
		return
	var tr := TextureRect.new()
	tr.texture = load(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = rect.position
	tr.size = rect.size
	tr.custom_minimum_size = rect.size
	parent.add_child(tr)

func _back_to_modes(p: Control) -> void:
	# VOLVER de las páginas de modo lleva a MODOS (no a la portada)
	for c in p.get_children():
		if c is Button and c.text == "‹ VOLVER":
			for cn in c.pressed.get_connections():
				c.pressed.disconnect(cn["callable"])
			c.pressed.connect(func(): Sfx.play("ui_click", -6.0); go("modes"))

func _rival_line(cfg: Dictionary) -> String:
	var sd := Modes.style_def(str(cfg.get("rival_style", "")))
	return "%s · %s · IA %d%%" % [str(cfg.get("rival_name", "")), str(sd.get("name", "")), int(round(float(cfg.get("ai_level", 0.5)) * 100))]

## KING OF THE COURT
func _page_kotc() -> void:
	var s := Modes.state("kotc")
	# un partido que quedó a medias (salir o cerrar la app) cuenta como derrota
	Modes.abandon("kotc")
	var p := _new_page()
	_header(p, "KING OF THE COURT")
	_back_to_modes(p)
	_offline_note(p, 92)
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 134)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "TU RACHA", 560)
	c1.add_child(_wrap(str(Modes.D("kotc").get("text", "")), 17, Color(WHITE, 0.8)))
	c1.add_child(_label("RACHA ACTUAL: %d   ·   RÉCORD: %d   ·   %d / %d GANADOS" % [int(s["streak"]), int(s["best"]), int(s["wins"]), int(s["games"])], 22, WHITE, f_big))
	if str(s.get("note", "")) != "":
		c1.add_child(_wrap(str(s["note"]), 17, Color("#ff8a4a")))
	c1.add_child(_label("HITOS (una vez)", 20, ORANGE, f_txt))
	var ms: Dictionary = Modes.D("kotc").get("milestones", {})
	for m in Modes.KOTC_MILESTONES:
		var got := Save.was_granted("kotc:m%d" % m)
		var l := _label("%s %d VICTORIAS SEGUIDAS · %s" % ["✓" if got else "○", m, Modes._reward_text(ms.get(str(m), {}))], 18, Color("#7ee08a") if got else WHITE, f_semi)
		c1.add_child(l)
	var nxt := Modes.kotc_cfg()
	var opp: String = nxt["roster1"][0]
	var c2 := _col(cols, "SIGUIENTE RIVAL", 520)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	c2.add_child(hb)
	var fr := Control.new()
	fr.custom_minimum_size = Vector2(150, 150)
	hb.add_child(fr)
	_face(fr, opp, Rect2(0, 0, 150, 150))
	var vb := VBoxContainer.new()
	hb.add_child(vb)
	vb.add_child(_label(str(Db.chars[opp]["name"]), 40, WHITE, f_big))
	vb.add_child(_label(str(Db.pos_profile(opp).get("name", "")).to_upper(), 18, CYAN, f_semi))
	var sd := Modes.style_def(str(nxt["rival_style"]))
	var sl := _wrap("%s: %s" % [str(sd.get("name", "")), str(sd.get("text", ""))], 16, STYLE_COL.get(str(nxt["rival_style"]), CYAN))
	sl.custom_minimum_size = Vector2(320, 0)
	vb.add_child(sl)
	vb.add_child(_label("IA %d%% · 1 CONTRA 1 · A %d PUNTOS · %d MIN" % [int(round(float(nxt["ai_level"]) * 100)), int(nxt["target"]), int(nxt["minutes"])], 17, Color(WHITE, 0.75), f_semi))
	c2.add_child(_wrap("Juegas con %s. La dificultad sube con cada victoria (más rápida, lee mejor tus regates y defiende más cerca)." % Db.chars[Save.data["selected"]]["name"], 16, Color(WHITE, 0.7)))
	var play := _button("JUGAR" if int(s["streak"]) == 0 else "SEGUIR LA RACHA", func(): _app().start_match(Modes.kotc_cfg()), ORANGE, 28, 480)
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.name = "Play"
	c2.add_child(play)

## RIOT CUP: elegir dificultad y empezar, o el cuadro de la copa en curso.
func _page_cup() -> void:
	var p := _new_page()
	_header(p, "RIOT CUP")
	_back_to_modes(p)
	_offline_note(p, 92)
	var s := Modes.state("cup")
	var C := Modes.D("cup")
	var W := _page_w(p)
	if not bool(s["active"]) and not bool(s["done"]):
		_cup_choose(p, W)
		return
	# cuadro
	var rn: Array = C.get("rounds", ["CUARTOS", "SEMIFINAL", "FINAL"])
	var dd: Dictionary = C["diffs"][s["diff"]]
	var head := _label("%s · %s%s" % [str(dd["name"]), str(dd["trophy"]), "" if bool(s["active"]) else ("  ·  CAMPEÓN: " + Modes.team_name(str(s["champion"])))], 24, Color(str(dd.get("color", "#ffffff"))), f_big)
	head.position = Vector2(48, 128)
	p.add_child(_outlined(head))
	var colw := minf(400.0, (W - 96.0 - 380.0) / 3.0)
	for r in 3:
		var games: Array = s["games"][r]
		var pairs: Array = Modes.cup_pairs(r) if games.is_empty() else []
		var n := 4 >> r
		var x := 48.0 + r * (colw + 16.0)
		var l := _outlined(_label(str(rn[r]), 22, ORANGE, f_big))
		l.position = Vector2(x, 164)
		p.add_child(l)
		var gap := 380.0 / n
		for i in n:
			var y := 200.0 + gap * i + (gap - 78.0) * 0.5
			var a := ""
			var b := ""
			var sa := ""
			var sb := ""
			var w := ""
			if i < games.size():
				a = games[i][0]; b = games[i][1]; sa = str(games[i][2]); sb = str(games[i][3]); w = games[i][4]
			elif i < pairs.size():
				a = pairs[i][0]; b = pairs[i][1]
			var box := PanelContainer.new()
			var sty := _panel_style(0.9)
			sty.content_margin_top = 6
			sty.content_margin_bottom = 6
			sty.content_margin_left = 12
			if a == Modes.ME or b == Modes.ME:
				sty.border_color = ORANGE
				sty.set_border_width_all(3)
			box.add_theme_stylebox_override("panel", sty)
			box.position = Vector2(x, y)
			box.custom_minimum_size = Vector2(colw, 78)
			p.add_child(box)
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 0)
			box.add_child(vb)
			for k in 2:
				var tid := a if k == 0 else b
				var txt := "—" if tid == "" else Modes.team_name(tid)
				var scs := sa if k == 0 else sb
				var col := WHITE
				if w != "":
					col = Color("#7ee08a") if w == tid else Color(WHITE, 0.45)
				if tid == Modes.ME:
					txt = "» " + txt
				var row := HBoxContainer.new()
				vb.add_child(row)
				var nl := _label(txt, 20, col, f_txt)
				nl.custom_minimum_size = Vector2(colw - 70, 0)
				nl.clip_text = true
				row.add_child(nl)
				row.add_child(_label(scs, 20, col, f_big))
	# panel derecho: siguiente partido o fin
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", _panel_style(0.9))
	rp.position = Vector2(W - 380, 162)
	rp.custom_minimum_size = Vector2(340, 0)
	p.add_child(rp)
	var vb2 := VBoxContainer.new()
	vb2.add_theme_constant_override("separation", 8)
	rp.add_child(vb2)
	if bool(s["active"]):
		var nxt := Modes.cup_cfg()
		vb2.add_child(_label(str(rn[int(s["round"])]), 30, ORANGE, f_big))
		var rl := _wrap("Contra " + _rival_line(nxt), 18, WHITE)
		rl.custom_minimum_size = Vector2(300, 0)
		vb2.add_child(rl)
		var sd := _wrap(str(Modes.style_def(str(nxt["rival_style"])).get("text", "")), 16, STYLE_COL.get(str(nxt["rival_style"]), CYAN))
		sd.custom_minimum_size = Vector2(300, 0)
		vb2.add_child(sd)
		vb2.add_child(_label("3 CONTRA 3 · A %d · %d MIN" % [int(nxt["target"]), int(nxt["minutes"])], 17, Color(WHITE, 0.7), f_semi))
		var pb := _button("JUGAR " + str(rn[int(s["round"])]), func(): _app().start_match(Modes.cup_cfg()), ORANGE, 24, 300)
		pb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		pb.name = "Play"
		vb2.add_child(pb)
		var ab := _button("ABANDONAR COPA", func(): _confirm("¿ABANDONAR LA COPA?", ["Pierdes el cuadro actual y no hay premio. Puedes empezar otra cuando quieras."], "ABANDONAR", func():
			s["active"] = false
			s["done"] = false
			Save.save_game()
			go("cup"), Color("#c83a3a")), PANEL, 18, 300)
		ab.alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb2.add_child(ab)
	else:
		var champ := str(s["champion"]) == Modes.ME
		vb2.add_child(_label("¡CAMPEONES!" if champ else "COPA TERMINADA", 30, Color("#ffd23a") if champ else ORANGE, f_big))
		var tw := _wrap("Trofeos ganados: %d" % (s["trophies"] as Array).size(), 18)
		tw.custom_minimum_size = Vector2(300, 0)
		vb2.add_child(tw)
		var nb := _button("NUEVA COPA", func():
			s["done"] = false
			Save.save_game()
			go("cup"), ORANGE, 24, 300)
		nb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		nb.name = "Play"
		vb2.add_child(nb)

func _cup_choose(p: Control, W: float) -> void:
	var s := Modes.state("cup")
	var C := Modes.D("cup")
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 134)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "NUEVA COPA", 640)
	c1.add_child(_wrap(str(C.get("text", "")), 17, Color(WHITE, 0.8)))
	c1.add_child(_label("DIFICULTAD", 20, WHITE, f_txt))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	c1.add_child(row)
	for dk in ["easy", "normal", "hard"]:
		var dd: Dictionary = C["diffs"][dk]
		var k: String = dk
		var b := _button(str(dd["name"]), func(): cup_diff = k; go("cup"), ORANGE if cup_diff == dk else PANEL, 24, 180)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(b)
	var d: Dictionary = C["diffs"][cup_diff]
	var lv: Array = d["levels"]
	c1.add_child(_label("%s · IA %d%% → %d%% → %d%%" % [str(d["trophy"]), int(lv[0] * 100), int(lv[1] * 100), int(lv[2] * 100)], 20, Color(str(d.get("color", "#ffffff"))), f_big))
	c1.add_child(_wrap("Campeón: %s  ·  Finalista: %s  ·  Semifinal: %s" % [Modes._reward_text(d.get("champion", {})), Modes._reward_text(d.get("finalist", {})), Modes._reward_text(d.get("semi", {}))], 17, ORANGE))
	var go_b := _button("EMPEZAR COPA", func():
		Modes.cup_start(cup_diff)
		go("cup"), ORANGE, 28, 400)
	go_b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_b.name = "Play"
	c1.add_child(go_b)
	var c2 := _col(cols, "VITRINA", 420)
	var tr: Array = s["trophies"]
	if tr.is_empty():
		c2.add_child(_wrap("Todavía no hay trofeos. Gana una final para el primero.", 17, Color(WHITE, 0.7)))
	var counts := {"easy": 0, "normal": 0, "hard": 0}
	for t in tr:
		counts[str(t.get("diff", "normal"))] = int(counts.get(str(t.get("diff", "normal")), 0)) + 1
	for dk in ["hard", "normal", "easy"]:
		if int(counts[dk]) > 0:
			var dd: Dictionary = C["diffs"][dk]
			c2.add_child(_label("★ %s × %d" % [str(dd["trophy"]), int(counts[dk])], 22, Color(str(dd.get("color", "#ffffff"))), f_big))

## STREET LEAGUE (offline)
func _page_league() -> void:
	var p := _new_page()
	_header(p, "STREET LEAGUE")
	_back_to_modes(p)
	var s := Modes.state("league")
	var L := Modes.D("league")
	var divs: Array = L.get("divisions", [])
	var d := int(s["div"])
	var dv := Modes.league_div(d)
	var warn := _outlined(_label("LIGA OFFLINE · todos los equipos son de la IA. No hay jugadores humanos, perfiles conectados ni clasificación mundial.", 18, Color("#ffd23a"), f_semi))
	warn.position = Vector2(48, 100)
	p.add_child(warn)
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 134)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c0 := _col(cols, "DIVISIONES", 250)
	for i in range(divs.size() - 1, -1, -1):
		var cur := i == d
		var tag := "→ " if cur else ("✓ " if i < d else "")
		c0.add_child(_label(tag + str(divs[i]["name"]), 17 if not cur else 20, ORANGE if cur else (Color("#7ee08a") if i < d else Color(WHITE, 0.55)), f_txt if not cur else f_big))
	var c1 := _col(cols, str(dv["name"]), 520)
	var prom := int(L.get("promote", 100))
	if d < divs.size() - 1:
		c1.add_child(_label("%d / %d PL para subir a %s" % [int(s["lp"]), prom, str(divs[d + 1]["name"])], 22, WHITE, f_big))
		c1.add_child(_bar(float(s["lp"]), float(prom), 470, ORANGE))
	else:
		c1.add_child(_label("DIVISIÓN MÁXIMA · %d PL" % int(s["lp"]), 22, Color("#ffd23a"), f_big))
	c1.add_child(_wrap("Victoria +%d PL (+%d si ganas por %d o más) · Derrota %d PL · No se baja de división." % [int(L.get("win_lp", 30)), int(L.get("big_win_lp", 10)), int(L.get("big_margin", 6)), int(L.get("loss_lp", -10))], 16, Color(WHITE, 0.7)))
	c1.add_child(_label("Partidos %d · Victorias %d · Mejor división: %s" % [int(s["games"]), int(s["wins"]), str(divs[int(s["best"])]["name"])], 17, CYAN, f_semi))
	var ch: Dictionary = dv.get("challenge", {})
	if not ch.is_empty():
		var got := Save.was_granted("league:ch:%d" % d)
		c1.add_child(_wrap("%s RETO DE DIVISIÓN: %s · %s" % ["✓" if got else "○", str(ch["text"]), "conseguido" if got else Modes._reward_text(dv.get("challenge_reward", {}))], 17, Color("#7ee08a") if got else ORANGE))
	if not (dv.get("promo", {}) as Dictionary).is_empty():
		c1.add_child(_wrap("Premio de ascenso: " + Modes._reward_text(dv["promo"]), 17, ORANGE))
	var sty: Array = []
	for st in dv.get("styles", []):
		sty.append(str(Modes.style_def(str(st)).get("name", "")).to_lower())
	c1.add_child(_wrap("Estilos de esta división: " + ", ".join(sty) + ". La IA juega al %d%%." % int(round(float(dv.get("level", 0.5)) * 100)), 16, Color(WHITE, 0.7)))
	var nxt := Modes.league_cfg()
	var c2 := _col(cols, "PRÓXIMO PARTIDO", 400)
	var td := Modes.team_def(str(nxt.get("rival_team", "")))
	c2.add_child(_label(str(td["name"]), 34, Color(str(td.get("color", "#16c6d8"))), f_big))
	var sd := Modes.style_def(str(nxt["rival_style"]))
	var sw := _wrap("%s: %s" % [str(sd.get("name", "")), str(sd.get("text", ""))], 16, STYLE_COL.get(str(nxt["rival_style"]), CYAN))
	sw.custom_minimum_size = Vector2(360, 0)
	c2.add_child(sw)
	var names := []
	for cid in nxt["roster1"]:
		names.append(str(Db.chars[cid]["name"]))
	c2.add_child(_label(" · ".join(names), 18, WHITE, f_semi))
	c2.add_child(_label("3 CONTRA 3 · A %d · %d MIN" % [int(nxt["target"]), int(nxt["minutes"])], 17, Color(WHITE, 0.7), f_semi))
	var play := _button("JUGAR", func(): _app().start_match(Modes.league_cfg()), ORANGE, 28, 360)
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.name = "Play"
	c2.add_child(play)

## LAST SHOT: 20 finales de partido.
func _page_lastshot() -> void:
	var p := _new_page()
	_header(p, "LAST SHOT")
	_back_to_modes(p)
	var list: Array = Events.lastshot_list()
	if ls_sel < 0 or ls_sel >= list.size():
		ls_sel = 0
		for i in list.size():
			if Events.lastshot_open(i) and not Events.lastshot_done(str(list[i]["id"])):
				ls_sel = i
				break
	var info := _outlined(_label("%d / %d superados · sin prórroga: el empate es derrota · la canasta sobre la bocina vale" % [Events.lastshot_done_count(), list.size()], 18, CYAN, f_semi))
	info.position = Vector2(48, 100)
	p.add_child(info)
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 134)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "SITUACIONES", 470)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(440, 500)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	c1.add_child(sc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	sc.add_child(vb)
	for i in list.size():
		var d: Dictionary = list[i]
		var ok := Events.lastshot_done(str(d["id"]))
		var open := Events.lastshot_open(i)
		var idx := i
		var b := _button("%s%d · %s" % ["✓ " if ok else ("" if open else "🔒 "), i + 1, d["title"]], func(): ls_sel = idx; go("lastshot"),
			ORANGE if i == ls_sel else (Color("#3a2a20") if ok else PANEL), 20, 420)
		b.custom_minimum_size = Vector2(420, 46)
		vb.add_child(b)
	var d: Dictionary = list[ls_sel]
	var su: Dictionary = d.get("setup", {})
	var c2 := _col(cols, "%d · %s" % [ls_sel + 1, d["title"]], 640)
	var s0: Array = su.get("score", [0, 0])
	c2.add_child(_label("%s · %d - %d · QUEDAN %d s · BALÓN %s" % [["", "1 CONTRA 1", "2 CONTRA 2", "3 CONTRA 3"][int(su.get("format", 3))], int(s0[0]), int(s0[1]),
		int(su.get("time", 10)), "TUYO" if int(su.get("first", 0)) == 0 else "DEL RIVAL"], 22, CYAN, f_big))
	var intro := _wrap(str(d.get("intro", "")), 19)
	intro.custom_minimum_size = Vector2(590, 0)
	c2.add_child(intro)
	var tip := _wrap("Consejo: " + str(d.get("tip", "")), 17, Color(WHITE, 0.7))
	tip.custom_minimum_size = Vector2(590, 0)
	c2.add_child(tip)
	if str(su.get("rival_style", "")) != "":
		c2.add_child(_wrap("Rival: %s (%s)" % [Events._team_of_style(str(su["rival_style"])), str(Modes.style_def(str(su["rival_style"])).get("name", "")).to_lower()], 17, STYLE_COL.get(str(su["rival_style"]), CYAN)))
	if str(su.get("human", "selected")) != "selected":
		c2.add_child(_wrap("Juegas con %s (prestado solo en esta situación)." % Db.chars[str(su["human"])]["name"], 17, CYAN))
	c2.add_child(_label("OBJETIVOS", 20, WHITE, f_txt))
	for o in d.get("objectives", []):
		c2.add_child(_label("○ " + str(o["text"]), 17, WHITE, f_semi))
	for f in d.get("fails", []):
		c2.add_child(_label("✗ Pierdes si: " + str(f["text"]).to_lower(), 17, Color("#ff8a4a"), f_semi))
	var r: Dictionary = d.get("reward", {})
	var rt := "RECOMPENSA (una vez): " + Modes._reward_text(r) + (" · +%d XP" % int(r.get("xp", 0)) if int(r.get("xp", 0)) > 0 else "")
	if Save.was_granted("lastshot:" + str(d["id"])):
		rt = "Recompensa ya recibida. Puedes repetirlo."
	c2.add_child(_wrap(rt, 18, ORANGE))
	var open_now := Events.lastshot_open(ls_sel)
	var id: String = d["id"]
	var play := _button("JUGAR" if open_now else "BLOQUEADO: supera otro antes", func(): _app().start_match(Events.lastshot_cfg(id)), ORANGE, 26, 420)
	play.disabled = not open_now
	play.name = "Play"
	c2.add_child(play)

## EVENTOS: el de hoy, el tema de la semana y el calendario.
func _page_events() -> void:
	var p := _new_page()
	_header(p, "EVENTOS")
	_back_to_modes(p)
	var t := Events.today()
	var ev: Dictionary = t["event"]
	var th: Dictionary = t["theme"]
	var E: Dictionary = Db.modes.get("events", {})
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 112)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "HOY · %s" % str(t["day_name"]), 620)
	c1.add_child(_label(str(ev.get("name", "")), 40, WHITE, f_big))
	var txt := str(ev.get("text", "")) if str(ev.get("kind", "")) == "link" else str(ev.get("def", {}).get("intro", ""))
	var w1 := _wrap(txt, 19)
	w1.custom_minimum_size = Vector2(580, 0)
	c1.add_child(w1)
	if str(ev.get("kind", "")) == "scenario":
		var d := Events.event_def(t)
		for o in d.get("objectives", []):
			c1.add_child(_label("○ " + str(o["text"]), 17, WHITE, f_semi))
		for f in d.get("fails", []):
			c1.add_child(_label("✗ Pierdes si: " + str(f["text"]).to_lower(), 17, Color("#ff8a4a"), f_semi))
		var hum := str(d["setup"]["human"])
		if hum != Save.data["selected"]:
			c1.add_child(_wrap("Juegas con %s (prestado por el tema de la semana)." % Db.chars[hum]["name"], 17, CYAN))
	var tw := _wrap("TEMA DE LA SEMANA: %s · %s" % [str(th.get("name", "")), str(th.get("text", ""))], 18, Color("#ffd23a"))
	tw.custom_minimum_size = Vector2(580, 0)
	c1.add_child(tw)
	if str(ev.get("kind", "")) == "link":
		c1.add_child(_wrap("(El tema se aplica a los desafíos de lunes a viernes.)", 15, Color(WHITE, 0.55)))
	var done := Events.claimed(t)
	c1.add_child(_wrap("PREMIO DE HOY: " + (("ya conseguido ✓") if done else Modes._reward_text(Events.reward(t)) + " · +%d XP" % int(Events.reward(t).get("xp", 0))), 18, Color("#7ee08a") if done else ORANGE))
	var play: Button
	if str(ev.get("kind", "")) == "link":
		var dest := str(ev.get("mode", "cup"))
		play = _button("IR A " + ("RIOT CUP" if dest == "cup" else "KING OF THE COURT"), func(): go(dest), ORANGE, 26, 420)
	else:
		play = _button("JUGAR EVENTO", func(): _app().start_match(Events.event_cfg(Events.today())), ORANGE, 26, 420)
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.name = "Play"
	c1.add_child(play)
	var c2 := _col(cols, "LA SEMANA", 470)
	c2.add_child(_wrap(str(E.get("text", "")), 15, Color(WHITE, 0.65)))
	for k in [1, 2, 3, 4, 5, 6, 0]:
		var e: Dictionary = E.get("days", {}).get(str(k), {})
		var cur: bool = k == int(t["weekday"])
		c2.add_child(_label("%s%s · %s" % ["→ " if cur else "", Events.DAY_NAMES[k], str(e.get("name", ""))], 19 if cur else 17, ORANGE if cur else WHITE, f_big if cur else f_semi))

func _rival_beaten() -> int:
	var n := 0
	for tid in Modes.D("rival").get("teams", []):
		for dk in ["easy", "normal", "hard"]:
			if Save.was_granted(Modes.rival_key(str(tid), dk)):
				n += 1
				break
	return n

## RIVAL NIGHT: equipos temáticos con estrategias distintas.
func _page_rival() -> void:
	var p := _new_page()
	_header(p, "RIVAL NIGHT")
	_back_to_modes(p)
	_offline_note(p, 92)
	var R := Modes.D("rival")
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 134)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "EQUIPOS", 470)
	for tid in R.get("teams", []):
		var td := Modes.team_def(str(tid))
		var k := str(tid)
		var beaten := false
		for dk in ["easy", "normal", "hard"]:
			beaten = beaten or Save.was_granted(Modes.rival_key(k, dk))
		var b := _button("%s%s · %s" % ["✓ " if beaten else "", str(td["name"]), str(Modes.style_def(str(td["style"])).get("name", ""))], func(): rival_sel = k; go("rival"),
			ORANGE if k == rival_sel else PANEL, 20, 440)
		b.custom_minimum_size = Vector2(440, 50)
		c1.add_child(b)
	var td2 := Modes.team_def(rival_sel)
	var sd := Modes.style_def(str(td2.get("style", "")))
	var c2 := _col(cols, str(td2["name"]), 640)
	c2.add_child(_label(str(sd.get("name", "")), 30, STYLE_COL.get(str(td2.get("style", "")), CYAN), f_big))
	var tx := _wrap(str(sd.get("text", "")), 19)
	tx.custom_minimum_size = Vector2(590, 0)
	c2.add_child(tx)
	var names := []
	for cid in Modes.roster_for(str(td2.get("style", "")), 3):
		names.append(str(Db.chars[cid]["name"]))
	c2.add_child(_label("Plantilla: " + " · ".join(names), 18, WHITE, f_semi))
	var gen := _wrap(str(R.get("text", "")), 16, Color(WHITE, 0.7))
	gen.custom_minimum_size = Vector2(590, 0)
	c2.add_child(gen)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	c2.add_child(row)
	for dk in ["easy", "normal", "hard"]:
		var k2: String = dk
		var b2 := _button({"easy": "FÁCIL", "normal": "NORMAL", "hard": "DIFÍCIL"}[dk] + ("  ✓" if Save.was_granted(Modes.rival_key(rival_sel, dk)) else ""), func(): rival_diff = k2; go("rival"),
			ORANGE if rival_diff == dk else PANEL, 22, 180)
		b2.alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(b2)
	var fw: Dictionary = R.get("first_win", {}).get(rival_diff, {})
	c2.add_child(_wrap(("Primera victoria: " + Modes._reward_text(fw)) if not Save.was_granted(Modes.rival_key(rival_sel, rival_diff)) else "Ya le ganaste en esta dificultad: juega por los premios normales del partido.", 18, ORANGE))
	var play := _button("JUGAR", func(): _app().start_match(Modes.rival_cfg(rival_sel, rival_diff)), ORANGE, 28, 360)
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.name = "Play"
	c2.add_child(play)

# ------------------------------------------------------------------ (v0.19) concursos y series

func _max_val(d: Dictionary) -> int:
	var m := 0
	for k in d.keys():
		m = maxi(m, int(d[k]))
	return m

func _diff_row(parent: Control, D: Dictionary, cur: String, on_pick: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	for dk in ["easy", "normal", "hard"]:
		var dd: Dictionary = D["diffs"][dk]
		var k: String = dk
		var b := _button(str(dd["name"]), func(): on_pick.call(k), ORANGE if cur == dk else PANEL, 24, 170)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.name = "Diff_" + dk
		row.add_child(b)

## TRIPLE CONTEST
func _page_contest() -> void:
	var p := _new_page()
	_header(p, "TRIPLE CONTEST")
	_back_to_modes(p)
	_offline_note(p, 92)
	var C := Modes.D("contest")
	var st := Modes.state("contest")
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 134)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "CONCURSO", 640)
	c1.add_child(_wrap(str(C.get("text", "")), 17, Color(WHITE, 0.8)))
	c1.add_child(_label("DIFICULTAD", 20, WHITE, f_txt))
	_diff_row(c1, C, contest_diff, func(k): contest_diff = k; go("contest"))
	var dd: Dictionary = C["diffs"][contest_diff]
	c1.add_child(_label("%d SEGUNDOS · rivales de la IA al %d%% · récord %d" % [int(dd["time"]), int(round(float(dd["rival_p"]) * 100)), int(st["best"].get(contest_diff, 0))], 20, Color(str(dd.get("color", "#ffffff"))), f_big))
	c1.add_child(_label("POSICIÓN RIOT (todos sus balones valen 2)", 20, WHITE, f_txt))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	c1.add_child(row)
	var short := ["ESQ. IZQ.", "ALA IZQ.", "FRONTAL", "ALA DCHA.", "ESQ. DCHA."]
	for i in 5:
		var k: int = i
		var b := _button(short[i], func(): contest_money = k; go("contest"), CYAN if contest_money == i else PANEL, 17, 118)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.name = "Money_%d" % i
		row.add_child(b)
	c1.add_child(_wrap("Premio: +%d monedas por punto en cada concurso · ganar por primera vez en %s: %s" % [int(C.get("per_point", 4)), str(dd["name"]), Modes._reward_text(dd.get("win", {}))], 17, ORANGE))
	var play := _button("JUGAR", func(): _app().start_match(Modes.contest_cfg(contest_diff, contest_money)), ORANGE, 28, 400)
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.name = "Play"
	c1.add_child(play)
	var c2 := _col(cols, "BALONES", 420)
	c2.add_child(_label("○ NORMAL · 1 punto", 20, WHITE, f_semi))
	c2.add_child(_label("◎ RIOT · 2 puntos (el último de cada carro)", 20, Color("#ff9a4a"), f_semi))
	c2.add_child(_label("★ ESTRELLA · 3 puntos (el del centro del frontal)", 20, Color("#ffe04a"), f_semi))
	c2.add_child(_wrap("RACHA: 3 aciertos seguidos y te pones EN LLAMAS: los 3 balones siguientes valen +1. Máximo sin llamas: %d puntos." % Contest.max_points(contest_money), 17, Color(WHITE, 0.8)))
	c2.add_child(_wrap("Juegas con %s. Tira desde la posición marcada (si entras en el arco vuelves a ella), coge el siguiente balón y corre al siguiente carro." % Db.chars[Save.data["selected"]]["name"], 16, Color(WHITE, 0.7)))
	var tr: Array = st["trophies"]
	if not tr.is_empty():
		var names := []
		for dk in ["hard", "normal", "easy"]:
			if dk in tr:
				names.append(str(C["diffs"][dk]["name"]))
		c2.add_child(_label("★ CAMPEÓN EN: " + ", ".join(names), 20, ORANGE, f_big))

## DUNK BATTLE
func _page_dunk() -> void:
	var p := _new_page()
	_header(p, "DUNK BATTLE")
	_back_to_modes(p)
	_offline_note(p, 92)
	var C := Modes.D("dunk")
	var st := Modes.state("dunk")
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 134)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "CONCURSO DE MATES", 640)
	c1.add_child(_wrap(str(C.get("text", "")), 17, Color(WHITE, 0.8)))
	c1.add_child(_label("DIFICULTAD", 20, WHITE, f_txt))
	_diff_row(c1, C, dunk_diff, func(k): dunk_diff = k; go("dunk"))
	var dd: Dictionary = C["diffs"][dunk_diff]
	c1.add_child(_label("RIVALES: media de %d por mate · tu récord %d · mejor mate %d" % [int(dd["mean"]), int(st["best"].get(dunk_diff, 0)), int(st["best_dunk"])], 20, Color(str(dd.get("color", "#ffffff"))), f_big))
	c1.add_child(_wrap("Premio: +%d moneda por punto en cada concurso · ganar por primera vez en %s: %s" % [int(C.get("per_point", 1)), str(dd["name"]), Modes._reward_text(dd.get("win", {}))], 17, ORANGE))
	var play := _button("JUGAR", func(): _app().start_match(Modes.dunk_cfg(dunk_diff)), ORANGE, 28, 400)
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.name = "Play"
	c1.add_child(play)
	var c2 := _col(cols, "JUECES (máx. 50)", 440)
	for l in ["FINALIZACIÓN 10 · machacar (un tiro o el tiempo agotado = nulo)",
			"DIFICULTAD 0-15 · el mate, +%d alley-oop, +%d de lejos, +%d desde el fondo" % [int(C.get("alley_bonus", 3)), int(C.get("far_bonus", 2)), int(C.get("baseline_bonus", 1))],
			"EJECUCIÓN 0-10 · velocidad de la carrera y regates (o pase cogido en el aire)",
			"VARIEDAD 0-10 · mate nuevo 10, repetido 5, a la tercera 0 y dificultad a la mitad",
			"TIEMPO 0-5 · machaca rápido: %d s por intento" % int(C.get("attempt_time", 12.0))]:
		c2.add_child(_wrap(l, 17, WHITE))
	var dn := []
	for id in (C.get("dunks", {}) as Dictionary).keys():
		dn.append("%s %d" % [str(C["dunks"][id]["name"]), int(C["dunks"][id]["diff"])])
	c2.add_child(_wrap("Mates: " + " · ".join(dn) + ". Todos los personajes pueden machacar en el concurso.", 16, Color(WHITE, 0.7)))

## SURVIVAL COURT
func _page_survival() -> void:
	Modes.abandon("survival")
	var p := _new_page()
	_header(p, "SURVIVAL COURT")
	_back_to_modes(p)
	_offline_note(p, 92)
	var V := Modes.D("survival")
	var s := Modes.state("survival")
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 134)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "LA SERIE", 600)
	c1.add_child(_wrap(str(V.get("text", "")), 17, Color(WHITE, 0.8)))
	c1.add_child(_label("VICTORIAS: %d   ·   RÉCORD: %d" % [int(s["wins"]), maxi(int(s["best"]), int(s["wins"]))], 22, WHITE, f_big))
	if str(s.get("note", "")) != "":
		c1.add_child(_wrap(str(s["note"]), 17, Color("#ff8a4a")))
	c1.add_child(_label("HITOS (una vez)", 20, ORANGE, f_txt))
	var ms: Dictionary = V.get("milestones", {})
	for m in ms.keys():
		var got := Save.was_granted("survival:m%s" % m)
		c1.add_child(_label("%s %s VICTORIAS SEGUIDAS · %s" % ["✓" if got else "○", m, Modes._reward_text(ms[m])], 18, Color("#7ee08a") if got else WHITE, f_semi))
	var c2 := _col(cols, "TU EQUIPO" if bool(s["active"]) else "EMPEZAR", 560)
	if bool(s["active"]):
		for cid in s["team"]:
			var cap := Modes.survival_cap(s, cid)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			c2.add_child(hb)
			var fr := Control.new()
			fr.custom_minimum_size = Vector2(64, 64)
			hb.add_child(fr)
			_face(fr, cid, Rect2(0, 0, 64, 64))
			var vb := VBoxContainer.new()
			hb.add_child(vb)
			vb.add_child(_label("%s · ENERGÍA MÁXIMA %d%%" % [str(Db.chars[cid]["name"]), int(round(cap * 100))], 20, WHITE, f_big))
			var bar := ProgressBar.new()
			bar.min_value = 0
			bar.max_value = 100
			bar.value = cap * 100
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(360, 14)
			vb.add_child(bar)
		var nxt := Modes.survival_cfg()
		c2.add_child(_label("SIGUIENTE: %s" % _rival_line(nxt), 18, CYAN, f_semi))
		c2.add_child(_wrap("El cansancio no se recupera pagando: cada victoria da un pequeño descanso. Si pierdes o sales del partido, la serie termina.", 16, Color(WHITE, 0.7)))
		var play := _button("SIGUIENTE PARTIDO", func(): _app().start_match(Modes.survival_cfg()), ORANGE, 28, 440)
		play.alignment = HORIZONTAL_ALIGNMENT_CENTER
		play.name = "Play"
		c2.add_child(play)
	else:
		var lu: Array = Match.build_lineups(Save.data["selected"], 3, 0)[0]
		c2.add_child(_wrap("Juegas con %s y tus compañeros %s. Empiezas con la energía al 100 %%; cada partido deja cansancio según lo que corráis." % [
			Db.chars[lu[0]]["name"], " y ".join(lu.slice(1).map(func(c): return str(Db.chars[c]["name"])))], 17, Color(WHITE, 0.8)))
		var go_b := _button("EMPEZAR SERIE", func():
			Modes.survival_start()
			_app().start_match(Modes.survival_cfg()), ORANGE, 28, 440)
		go_b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		go_b.name = "Play"
		c2.add_child(go_b)

## DRAFT CHALLENGE
func _page_draft() -> void:
	Modes.abandon("draft")
	var p := _new_page()
	_header(p, "DRAFT CHALLENGE")
	_back_to_modes(p)
	_offline_note(p, 92)
	var Dd := Modes.D("draft")
	var s := Modes.state("draft")
	var W := _page_w(p)
	if not bool(s["active"]):
		var cols := HBoxContainer.new()
		cols.position = Vector2(48, 134)
		cols.add_theme_constant_override("separation", 14)
		p.add_child(cols)
		var c1 := _col(cols, "NUEVO DRAFT", 640)
		c1.add_child(_wrap(str(Dd.get("text", "")), 17, Color(WHITE, 0.8)))
		var lv: Array = Dd.get("levels", [])
		c1.add_child(_label("3 PARTIDOS · IA %s" % " → ".join(lv.map(func(x): return "%d%%" % int(round(float(x) * 100)))), 20, CYAN, f_big))
		c1.add_child(_wrap("Premio: la primera vez %s; después %s por draft completado." % [Modes._reward_text(Dd.get("first", {})), Modes._reward_text(Dd.get("repeat", {}))], 17, ORANGE))
		if str(s.get("note", "")) != "":
			c1.add_child(_wrap(str(s["note"]), 17, Color("#ff8a4a")))
		var go_b := _button("EMPEZAR DRAFT", func():
			Modes.draft_start()
			go("draft"), ORANGE, 28, 400)
		go_b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		go_b.name = "Play"
		c1.add_child(go_b)
		var c2 := _col(cols, "TU HISTORIAL", 400)
		c2.add_child(_label("%d DRAFTS COMPLETADOS" % int(s["done"]), 22, WHITE, f_big))
		c2.add_child(_label("MEJOR: %d VICTORIAS" % int(s["best"]), 20, Color(WHITE, 0.8), f_semi))
		return
	# equipo elegido hasta ahora
	var team: Array = s["team"]
	var tl := _outlined(_label("TU EQUIPO: " + ("—" if team.is_empty() else ", ".join(team.map(func(c): return str(Db.chars[c]["name"])))) + ("   (manejas a %s)" % Db.chars[team[0]]["name"] if not team.is_empty() else ""), 22, WHITE, f_big))
	tl.position = Vector2(48, 128)
	p.add_child(tl)
	if s["stage"] == "pick":
		var off := Modes.draft_offer()
		var head := _outlined(_label("ELECCIÓN %d DE %d · %s" % [team.size() + 1, int(Dd.get("rounds", 3)), "la primera carta es el jugador que manejas" if team.is_empty() else "compañero"], 22, ORANGE, f_big))
		head.position = Vector2(48, 164)
		p.add_child(head)
		var cw := minf(330.0, (W - 96.0 - 40.0) / 3.0)
		for i in off.size():
			var cid: String = off[i]
			var x := 48.0 + i * (cw + 20.0)
			var box := PanelContainer.new()
			box.add_theme_stylebox_override("panel", _panel_style(0.9))
			box.position = Vector2(x, 204)
			box.custom_minimum_size = Vector2(cw, 0)
			p.add_child(box)
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 4)
			box.add_child(vb)
			var fr := Control.new()
			fr.custom_minimum_size = Vector2(cw - 24, 150)
			vb.add_child(fr)
			_face(fr, cid, Rect2((cw - 24 - 150) * 0.5, 0, 150, 150))
			vb.add_child(_label(str(Db.chars[cid]["name"]), 34, WHITE, f_big))
			vb.add_child(_label("%s · %s" % [str(Db.pos_profile(cid).get("name", "")).to_upper(), str(Save.category_def(Save.category(cid)).get("name", Save.category(cid))).to_upper()], 17, CYAN, f_semi))
			var a: Dictionary = Db.chars[cid]["attr"]
			vb.add_child(_label("TRIPLE %d · MATE %d · REGATE %d · DEFENSA %d" % [int(a["three"]), int(a["dunk"]), int(a["handling"]), int((int(a["steal"]) + int(a["block"])) / 2)], 16, Color(WHITE, 0.8), f_semi))
			vb.add_child(_label("FICHADO" if Save.is_unlocked(cid) else "NO FICHADO · prestado para este draft", 16, Color("#7ee08a") if Save.is_unlocked(cid) else ORANGE, f_semi))
			var b := _button("ELEGIR", func():
				Modes.draft_pick(cid)
				go("draft"), ORANGE, 24, cw - 24)
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.name = "Pick_%d" % i
			vb.add_child(b)
		return
	# partidos
	var nxt := Modes.draft_cfg()
	var cols2 := HBoxContainer.new()
	cols2.position = Vector2(48, 170)
	cols2.add_theme_constant_override("separation", 14)
	p.add_child(cols2)
	var c3 := _col(cols2, "PARTIDO %d DE %d" % [int(s["game"]) + 1, int(Dd.get("games", 3))], 620)
	for cid in team:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		c3.add_child(hb)
		var fr2 := Control.new()
		fr2.custom_minimum_size = Vector2(60, 60)
		hb.add_child(fr2)
		_face(fr2, cid, Rect2(0, 0, 60, 60))
		hb.add_child(_label("%s%s" % [str(Db.chars[cid]["name"]), "" if Save.is_unlocked(cid) else "  (prestado)"], 22, WHITE, f_big))
	c3.add_child(_label("RIVAL: " + _rival_line(nxt), 18, CYAN, f_semi))
	c3.add_child(_wrap("Si pierdes o sales del partido, el draft termina.", 16, Color(WHITE, 0.7)))
	var play := _button("JUGAR", func(): _app().start_match(Modes.draft_cfg()), ORANGE, 28, 420)
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.name = "Play"
	c3.add_child(play)

# ------------------------------------------------------------------ (v0.20) STREET LAB y CUSTOM MATCH

## Fila «TÍTULO  [op1] [op2]…» que guarda la elección en un estado de modo y repinta la página.
func _opt_row(parent: Control, title: String, opts: Array, cur, on_pick: Callable, prefix: String, bw := 120.0, fs := 18) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var l := _label(title, 19, Color(WHITE, 0.85), f_txt)
	l.custom_minimum_size = Vector2(150, 0)
	row.add_child(l)
	for o in opts:
		var v = o[0]
		var b := _button(str(o[1]), func(): on_pick.call(v), ORANGE if str(cur) == str(v) else PANEL, fs, bw)
		b.custom_minimum_size = Vector2(bw, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.name = "%s_%s" % [prefix, str(v)]
		row.add_child(b)

## STREET LAB
func _page_lab() -> void:
	var p := _new_page()
	_header(p, "STREET LAB")
	_back_to_modes(p)
	var st := Modes.state("lab")
	var cid := str(st["cid"])
	if cid == "" or not Db.chars.has(cid) or not Db.chars[cid].get("ready", false):
		cid = Save.data["selected"]
		st["cid"] = cid
	# las habilidades elegidas tienen que valer para el personaje (si cambias de personaje se limpian)
	var sk: Array = []
	for id in st["skills"]:
		if Db.skills.has(id) and Db.skill_fits(str(id), cid) and Db.skills[id]["activation"] != "estetica":
			sk.append(id)
	st["skills"] = sk
	var sub := _label("Laboratorio libre: prueba cualquier personaje (también los que no tienes) y cualquier habilidad de su posición, a cualquier nivel. Sin premios ni derrota.", 17, Color(WHITE, 0.75), f_semi)
	sub.position = Vector2(48, 92)
	p.add_child(sub)
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 126)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "PERSONAJE Y HABILIDADES", 860)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	c1.add_child(row)
	for c in Db.char_ids(true):
		var k: String = c
		var b := _button(str(Db.chars[c]["name"]), func(): st["cid"] = k; st["skills"] = []; go("streetlab"), ORANGE if c == cid else PANEL, 18, 112)
		b.custom_minimum_size = Vector2(112, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.name = "LabChar_" + c
		row.add_child(b)
	c1.add_child(_label("%s · %s%s" % [str(Db.chars[cid]["name"]), str(Db.pos_profile(cid).get("name", "")).to_upper(),
		"" if Save.is_unlocked(cid) else "  ·  NO FICHADO: prestado para el laboratorio"], 18, CYAN if Save.is_unlocked(cid) else ORANGE, f_semi))
	c1.add_child(_label("HABILIDADES A PROBAR (hasta %d, también las que no tienes)" % int(Db.skills_doc.get("slots", 2)), 18, WHITE, f_txt))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	c1.add_child(grid)
	for id in Db.skill_ids_for(Db.position_of(cid), cid):
		if Db.skills[id]["activation"] == "estetica":
			continue
		var sid: String = id
		var on: bool = sid in sk
		var mark := "" if Save.skill_unlocked(sid) else " 🔒"
		var b := _button(str(Db.skills[sid]["name"]) + mark, func():
			var cur: Array = st["skills"]
			if sid in cur:
				cur.erase(sid)
			elif cur.size() < int(Db.skills_doc.get("slots", 2)):
				cur.append(sid)
			go("streetlab"), CYAN if on else PANEL, 16, 276)
		b.custom_minimum_size = Vector2(276, 40)
		b.name = "LabSkill_" + sid
		grid.add_child(b)
	_opt_row(c1, "NIVEL", [[1, "NIVEL 1"], [2, "NIVEL 2"], [3, "NIVEL 3"]], int(st["lv"]), func(v): st["lv"] = int(v); go("streetlab"), "LabLv", 130)
	if not sk.is_empty():
		var eff := []
		for id in sk:
			eff.append("%s: %s" % [str(Db.skills[id]["name"]), ", ".join(Db.skill_effects_text(id, int(st["lv"])))])
		c1.add_child(_wrap("\n".join(eff), 15, Color(WHITE, 0.75)))
	var c2 := _col(cols, "LA JUGADA", 560)
	var defs := []
	for k in StreetLab.DEFENDERS.keys():
		defs.append([k, StreetLab.DEFENDERS[k]])
	_opt_row(c2, "DEFENSOR", defs.slice(0, 2), str(st["def"]), func(v): st["def"] = str(v); go("streetlab"), "LabDef", 180, 16)
	_opt_row(c2, "", defs.slice(2, 4), str(st["def"]), func(v): st["def"] = str(v); go("streetlab"), "LabDef", 180, 16)
	var sits := []
	for k in StreetLab.SITUATIONS.keys():
		sits.append([k, StreetLab.situation_name(k)])
	_opt_row(c2, "SITUACIÓN", sits.slice(0, 2), str(st["sit"]), func(v): st["sit"] = str(v); go("streetlab"), "LabSit", 180, 16)
	_opt_row(c2, "", sits.slice(2, 4), str(st["sit"]), func(v): st["sit"] = str(v); go("streetlab"), "LabSit", 180, 16)
	_opt_row(c2, "ENERGÍA", [[true, "INFINITA"], [false, "REAL"]], bool(st["inf"]), func(v): st["inf"] = bool(v); go("streetlab"), "LabInf", 180, 16)
	c2.add_child(_wrap("Cada jugada se recoloca sola al acabar (canasta, fallo, robo, tapón o 14 s). El panel dice la calidad de cada regate, si el defensor lo leyó o perdió el equilibrio, la probabilidad y el momento de cada tiro y cuántas veces se activó cada habilidad.", 15, Color(WHITE, 0.75)))
	var play := _button("ENTRAR AL LAB", func():
		st["sessions"] = int(st["sessions"]) + 1
		Save.save_game()
		_app().start_match(Modes.lab_cfg(cid, st["skills"], int(st["lv"]), str(st["def"]), str(st["sit"]), bool(st["inf"]))), ORANGE, 28, 520)
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.name = "Play"
	c2.add_child(play)

## CUSTOM MATCH
func _page_custommatch() -> void:
	var p := _new_page()
	_header(p, "CUSTOM MATCH")
	_back_to_modes(p)
	var c := Modes.state("custom")
	var sub := _label("Partido a tu medida contra la IA. Todo lo que eliges cambia el partido de verdad. Jugados %d · ganados %d." % [int(c["games"]), int(c["wins"])], 17, Color(WHITE, 0.75), f_semi)
	sub.position = Vector2(48, 92)
	p.add_child(sub)
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 126)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var set := func(k: String, v): c[k] = v; go("custommatch")
	var c1 := _col(cols, "REGLAS", 740)
	_opt_row(c1, "FORMATO", [[1, "1 VS 1"], [2, "2 VS 2"], [3, "3 VS 3"]], int(c["format"]), func(v): set.call("format", int(v)), "CmFmt", 130)
	var copts := []
	for cid in Db.court_ids():
		copts.append([cid, str(Db.court_def(cid).get("name", cid))])
	_opt_row(c1, "CANCHA", copts, str(c["court"]), func(v): set.call("court", str(v)), "CmCourt", 170, 16)
	var sco := []
	for k in Modes.CUSTOM_SCORING.keys():
		sco.append([k, Modes.CUSTOM_SCORING[k]])
	_opt_row(c1, "CANASTAS", sco, str(c["scoring"]), func(v): set.call("scoring", str(v)), "CmScore", 182, 15)
	_opt_row(c1, "EL MATE VALE", [[0, "LO NORMAL"], [3, "3 PUNTOS"], [4, "4 PUNTOS"]], int(c["dunk"]), func(v): set.call("dunk", int(v)), "CmDunk", 150, 16)
	_opt_row(c1, "GANA A", [[7, "7"], [11, "11"], [15, "15"], [21, "21"]], int(c["target"]), func(v): set.call("target", int(v)), "CmTarget", 100)
	_opt_row(c1, "TIEMPO", [[2, "2 MIN"], [3, "3 MIN"], [5, "5 MIN"], [10, "10 MIN"]], int(c["minutes"]), func(v): set.call("minutes", int(v)), "CmMin", 100)
	_opt_row(c1, "POSESIÓN", [[8, "8 S"], [12, "12 S"], [24, "24 S"]], int(c["clock"]), func(v): set.call("clock", int(v)), "CmClock", 100)
	var c2 := _col(cols, "RIVAL Y JUGADORES", 640)
	_opt_row(c2, "NIVEL IA", [[0.2, "MUY FÁCIL"], [0.5, "NORMAL"], [0.8, "DIFÍCIL"], [1.1, "LEYENDA"]], float(c["ai"]), func(v): set.call("ai", float(v)), "CmAi", 116, 15)
	var styles := []
	for k in (Db.modes.get("styles", {}) as Dictionary).keys():
		styles.append([k, str(Modes.style_def(k).get("name", "MIXTO")) if k != "" else "MIXTO"])
	_opt_row(c2, "ESTILO", styles.slice(0, 4), str(c["style"]), func(v): set.call("style", str(v)), "CmStyle", 116, 14)
	_opt_row(c2, "", styles.slice(4, 8), str(c["style"]), func(v): set.call("style", str(v)), "CmStyle", 116, 14)
	_opt_row(c2, "HABILIDADES", [[true, "SÍ"], [false, "NO (nadie)"]], bool(c["skills"]), func(v): set.call("skills", bool(v)), "CmSkills", 150, 16)
	_opt_row(c2, "TALENTOS", [[true, "SÍ"], [false, "NO"]], bool(c["talents"]), func(v): set.call("talents", bool(v)), "CmTal", 150, 16)
	_opt_row(c2, "ENERGÍA", [[1.0, "100 %"], [0.75, "75 %"], [0.5, "50 %"]], float(c["energy"]), func(v): set.call("energy", float(v)), "CmEnergy", 116, 16)
	c2.add_child(_wrap("Energía: la máxima de los 6 jugadores (menos energía = menos sprints y regates seguidos). Sin habilidades ni talentos, gana quien juega mejor, no quien tiene más.", 15, Color(WHITE, 0.7)))
	var play := _button("JUGAR", func(): Save.save_game(); _app().start_match(Modes.custom_cfg(c)), ORANGE, 30, 600)
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.name = "Play"
	c2.add_child(play)
