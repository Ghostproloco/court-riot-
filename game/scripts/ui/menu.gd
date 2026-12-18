## Menú principal sobre la cancha: tu personaje bota el balón al fondo.
## Páginas: principal, jugar, personajes, habilidades, personalización (pendiente), perfil y ajustes.
class_name MainMenu
extends "res://scripts/ui/menu_modes.gd"   # (v0.24) partido: menu_core.gd -> menu_modes.gd -> menu.gd
func _ready() -> void:
	f_big = load("res://assets/fonts/Anton-Regular.ttf")
	f_txt = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
	f_semi = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
	world = CourtWorld.new()
	add_child(world)
	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	_build_showcase()
	ui = CanvasLayer.new()
	add_child(ui)
	Sfx.crowd_on(true, -22.0)
	go(start_page)

# ------------------------------------------------------------------ fondo 3D

func _build_showcase(cid := "", outfit := {}) -> void:
	if cid == "":
		cid = Save.data["selected"]
	if outfit.is_empty():
		outfit = Save.outfit(cid)
	if dummy != null:
		dummy.queue_free()
	dummy = Player.new()
	dummy.setup(null, 0, 0, cid)
	dummy.outfit = outfit
	dummy.position = Vector3(-1.2, 0, 6.0)
	dummy.yaw = 0.35
	dummy.has_ball = true
	add_child(dummy)
	var v := PlayerVisual.new()
	dummy.add_child(v)
	v.setup(dummy)
	dummy.visual = v
	dummy.rotation.y = dummy.yaw
	if aura == null:
		aura = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2.4, 3.0)
		aura.mesh = qm
		var am := ShaderMaterial.new()
		am.shader = load("res://shaders/aura.gdshader")
		aura.material_override = am
		add_child(aura)
	aura.position = Vector3(-1.2, dummy.H * 0.5 + 0.1, 5.75)
	(aura.material_override as ShaderMaterial).set_shader_parameter("tint", Color("#ff7a1a"))
	if ball == null:
		ball = Ball.new()
		add_child(ball)
		ball.build_visual()
		ball.state = Ball.S.HELD
		ball.use_visual_override = true

func _process(dt: float) -> void:
	show_t += dt
	if intro_until >= 0.0 and show_t > intro_until:
		preview_anim = ""
		intro_until = -1.0
	if dummy != null and preview_anim != "":
		var info := Db.anim_info(preview_anim)
		var length: float = float(info.get("length", 1.0))
		dummy.state = preview_anim
		dummy.st = {"released": true, "delay": 0.0, "from": "R"}
		dummy.t = fmod(show_t, length + 0.6)
		if dummy.t > length:
			dummy.t = length - 0.001
		dummy.air = 0.0
	elif dummy != null and dummy.state != Player.FREE:
		dummy.state = Player.FREE
		dummy.t = 0.0
	if dummy != null and dummy.visual != null:
		dummy.visual.update(dt)
		ball.visual_pos = dummy.visual.ball_visual()
		ball.update_visual(dt)
	if cam_mode == "wardrobe" and dummy != null:
		if ward_spin:
			dummy.yaw += dt * 0.55
		dummy.rotation.y = dummy.yaw
		# (v0.17) acercar: la cámara se acerca y sube al torso; el personaje sigue centrado en su hueco
		var z := ward_zoom
		var hz := lerpf(1.0, dummy.H * 0.7, z)
		var dist := lerpf(4.6, 2.6, z)
		var sx := lerpf(0.9, 0.55, z)
		cam.position = Vector3(-1.2 - sx, lerpf(1.25, hz + 0.08, z), 6.0 + dist)
		cam.look_at(Vector3(-1.2 - sx - 0.15 * (1.0 - z) - 0.08 * z, hz, 6.0), Vector3.UP)
		return
	if cam_mode == "chars" and dummy != null:
		# (v0.9) PERSONAJES: de frente, cuerpo entero, entre la lista y la ficha; gira despacio
		dummy.yaw = 0.25 + sin(show_t * 0.5) * 0.6
		dummy.rotation.y = dummy.yaw
		var hc2 := dummy.H * 0.52
		cam.position = Vector3(-1.2 + 0.45, hc2 + 0.2, 6.0 + 4.4)
		cam.look_at(Vector3(-1.2 + 0.45, hc2 - 0.05, 6.0), Vector3.UP)
		return
	if main_view and preview_anim == "":
		# portada: personaje en el centro (algo a la izquierda: a la derecha van los modos), cámara casi frontal
		var a0 := sin(show_t * 0.15) * 0.12
		var hc := dummy.H * 0.55 if dummy != null else 1.0
		cam.position = Vector3(-1.2 + sin(a0) * 4.6 + 0.55, hc + 0.25, 6.0 + cos(a0) * 4.6)
		cam.look_at(Vector3(-1.2 + 0.55, hc - 0.05, 6.0), Vector3.UP)
		if dummy != null:
			dummy.yaw = lerp_angle(dummy.yaw, 0.15, clampf(dt * 3.0, 0.0, 1.0))
			dummy.rotation.y = dummy.yaw
		if tip_label != null and is_instance_valid(tip_label) and fmod(show_t, 6.0) < dt:
			tip_i += 1
			tip_label.text = TIPS[tip_i % TIPS.size()]
		return
	var a := show_t * 0.08
	cam.position = Vector3(-1.2 + sin(a) * 1.2 + 1.6, 1.6, 6.0 + 4.2)
	var tx := -1.25 if preview_anim != "" else -0.2
	cam.look_at(Vector3(tx, 1.15, 6.0), Vector3.UP)

# ------------------------------------------------------------------ ayudas de interfaz


func go(name: String) -> void:
	preview_anim = ""
	main_view = name == "main"
	if aura != null:
		aura.visible = main_view
	if cam_mode == "wardrobe" and name != "wardrobe" or cam_mode == "chars" and not name in ["chars", "sign"]:
		cam_mode = ""
		_build_showcase()
	# (v0.13) en FICHAR y TIENDA las fichas ocupan el centro: el personaje de fondo se esconde
	if dummy != null:
		dummy.visible = not name in ["shop", "inventory", "modes", "kotc", "cup", "league", "lastshot", "events", "rival",
			"contest", "dunk", "survival", "draft", "streetlab", "custommatch", "riotpass", "profile"]
		if ball != null:
			ball.visible = dummy.visible     # (v0.17) sin personaje, el balón tampoco (antes flotaba solo)
		_silhouette(false)
	match name:
		"wardrobe": _page_wardrobe()
		"progress": _page_progress()
		"career": _page_career()
		"main": _page_main()
		"play": _page_play()
		"chars": _page_chars()
		"skills": _page_skills()
		"moves": _page_moves()
		"train": _page_train()
		"custom": _page_custom()
		"profile": _page_profile()
		"missions": _page_missions()
		"settings": _page_settings()
		"sign": _page_sign()
		"shop": _page_shop()
		"inventory": _page_inventory()
		"modes": _page_modes()
		"kotc": _page_kotc()
		"cup": _page_cup()
		"league": _page_league()
		"lastshot": _page_lastshot()
		"events": _page_events()
		"rival": _page_rival()
		"contest": _page_contest()
		"dunk": _page_dunk()
		"survival": _page_survival()
		"draft": _page_draft()
		"streetlab": _page_lab()
		"custommatch": _page_custommatch()
		"riotpass": _page_riotpass()
		_: _page_main()


var left_open := true
var tip_i := 0
var tip_label: Label
var aura: MeshInstance3D


## Franja de tinta con borde irregular (arriba o abajo de la pantalla).
func _ink_band(c: Control, top: bool) -> void:
	var w := c.size.x
	var h := c.size.y
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 if top else 11
	var pts := PackedVector2Array()
	if top:
		pts.append(Vector2(0, 0))
		pts.append(Vector2(w, 0))
		var x := w
		while x > 0:
			pts.append(Vector2(x, h * rng.randf_range(0.72, 1.0)))
			x -= rng.randf_range(18, 46)
		pts.append(Vector2(0, h * 0.8))
	else:
		pts.append(Vector2(0, h))
		pts.append(Vector2(w, h))
		var x2 := w
		while x2 > 0:
			pts.append(Vector2(x2, h * rng.randf_range(0.0, 0.22)))
			x2 -= rng.randf_range(18, 46)
		pts.append(Vector2(0, h * 0.15))
	c.draw_colored_polygon(pts, Color(InkButton.INK, 0.86))
	# salpicaduras
	for i in 9:
		var px := rng.randf_range(0.05, 0.95) * w
		var py := (h + rng.randf_range(4, 20)) if top else rng.randf_range(-22, -4)
		c.draw_circle(Vector2(px, py), rng.randf_range(2, 6), Color(InkButton.INK, 0.7))

func _page_main() -> void:
	var p := _new_page()
	var vs := get_viewport().get_visible_rect().size
	var W := vs.x - p.offset_left + p.offset_right
	var H := vs.y
	var me: String = Save.data["selected"]
	var c: Dictionary = Db.chars[me]
	var prof: Dictionary = Save.data["profile"]
	# franjas de tinta arriba y abajo
	_painter(p, Rect2(-60, 0, W + 120, 96), func(cc): _ink_band(cc, true))
	_painter(p, Rect2(-60, H - 112, W + 120, 112), func(cc): _ink_band(cc, false))
	# --- perfil (arriba izquierda): emblema, nombre, nivel y barra de experiencia
	var pc := Button.new()
	pc.flat = true
	pc.focus_mode = Control.FOCUS_NONE
	pc.position = Vector2(14, 8)
	pc.size = Vector2(410, 82)
	pc.pressed.connect(func(): Sfx.play("ui_click", -6.0); go("profile"))
	p.add_child(pc)
	var xp_need := Save.xp_for_next(int(prof["level"]))
	var xp_k := clampf(float(prof["xp"]) / maxf(1.0, float(xp_need)), 0.0, 1.0)
	var pname := str(prof.get("name", "JUGADOR"))
	_painter(pc, Rect2(Vector2.ZERO, pc.size), func(cc):
		var ink := InkButton.INK
		cc.draw_colored_polygon(PackedVector2Array([Vector2(60, 10), Vector2(404, 10), Vector2(390, 74), Vector2(60, 74)]), Color(ink, 0.75))
		cc.draw_circle(Vector2(42, 42), 40, ink)
		cc.draw_circle(Vector2(42, 42), 35, ORANGE)
		cc.draw_circle(Vector2(42, 42), 35, Color(1, 1, 1, 0.0))
		Glyph.draw_glyph(cc, "ball", Vector2(42, 42), 24, Color("#ffd2a8"))
		cc.draw_string(f_big, Vector2(92, 40), pname, HORIZONTAL_ALIGNMENT_LEFT, 240, 28, WHITE)
		cc.draw_string(f_txt, Vector2(92, 66), "NV %d" % int(prof["level"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, CYAN)
		cc.draw_rect(Rect2(150, 52, 220, 14), ink)
		cc.draw_rect(Rect2(152, 54, 216 * xp_k, 10), ORANGE)
		cc.draw_string(f_semi, Vector2(300, 40), "%d/%d XP" % [int(prof["xp"]), xp_need], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(WHITE, 0.6)))
	# --- monedas (arriba derecha): solo se ganan jugando; no hay compras
	var coins := int(Save.data["coins"])
	_painter(p, Rect2(W - 250, 16, 230, 52), func(cc):
		cc.draw_colored_polygon(PackedVector2Array([Vector2(14, 0), Vector2(230, 0), Vector2(216, 52), Vector2(0, 52)]), Color(InkButton.INK, 0.8))
		Glyph.draw_glyph(cc, "coin", Vector2(34, 26), 18, WHITE)
		cc.draw_string(f_big, Vector2(62, 38), _thousands(coins), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, WHITE))
	# (v0.13) gemas, a la izquierda de las monedas: también solo se ganan jugando
	var gm := Button.new()
	gm.flat = true
	gm.focus_mode = Control.FOCUS_NONE
	gm.position = Vector2(W - 440, 16)
	gm.size = Vector2(180, 52)
	gm.pressed.connect(func(): Sfx.play("ui_click", -6.0); go("shop"))
	p.add_child(gm)
	var gcount := Save.gems()
	_painter(gm, Rect2(Vector2.ZERO, gm.size), func(cc):
		cc.draw_colored_polygon(PackedVector2Array([Vector2(14, 0), Vector2(180, 0), Vector2(166, 52), Vector2(0, 52)]), Color(InkButton.INK, 0.8))
		Glyph.draw_glyph(cc, "gem", Vector2(34, 26), 17, WHITE)
		cc.draw_string(f_big, Vector2(60, 38), _thousands(gcount), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#9ff0ff")))
	# --- progreso de la carrera (bajo las monedas)
	var cs: Array = Career.challenges()
	var done_n := 0
	for ch in cs:
		if Career.is_done(ch["id"]):
			done_n += 1
	var cw := Button.new()
	cw.flat = true
	cw.focus_mode = Control.FOCUS_NONE
	cw.position = Vector2(W - 330, 104)
	cw.size = Vector2(310, 60)
	cw.pressed.connect(func(): Sfx.play("ui_click", -6.0); go("career"))
	p.add_child(cw)
	var ck := float(done_n) / maxf(1.0, float(cs.size()))
	_painter(cw, Rect2(Vector2.ZERO, cw.size), func(cc):
		cc.draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(310, 0), Vector2(298, 60), Vector2(0, 60)]), Color(InkButton.INK, 0.72))
		Glyph.draw_glyph(cc, "trophy", Vector2(36, 30), 20, Color("#ffc23a"))
		cc.draw_string(f_big, Vector2(66, 27), "HISTORIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, WHITE)
		cc.draw_string(f_txt, Vector2(222, 27), "%d/%d" % [done_n, cs.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#ffc23a"))
		cc.draw_rect(Rect2(66, 36, 214, 12), InkButton.INK)
		cc.draw_rect(Rect2(68, 38, 210 * ck, 8), Color("#ffc23a")))
	# --- panel de accesos (izquierda), plegable
	var panel := Control.new()
	panel.position = Vector2(14, 112)
	panel.size = Vector2(330, 214)
	p.add_child(panel)
	var tiles := [["NOVEDADES", "news", func(): _popup("NOVEDADES", NEWS_V08)],
		["CÓMO SE JUEGA", "whistle", func(): _popup("CÓMO SE JUEGA", TIPS)],
		["AJUSTES", "gear", func(): go("settings")],
		["CRÉDITOS", "info", func(): _popup("CRÉDITOS", CREDITS)]]
	var grid := Control.new()
	grid.size = panel.size
	grid.visible = left_open
	panel.add_child(grid)
	_painter(grid, Rect2(0, 0, 286, 214), func(cc):
		cc.draw_rect(Rect2(0, 0, 286, 214), Color(InkButton.INK, 0.55)))
	for i in tiles.size():
		var t: Array = tiles[i]
		var b := InkButton.new()
		b.position = Vector2(10 + (i % 2) * 136, 10 + (i / 2) * 102)
		b.size = Vector2(130, 94)
		b.fill = Color("#2a2d33")
		b.skew = 0.0
		b.outline = 3.0
		b.shadow = Vector2(4, 4)
		b.glyph = t[1]
		b.glyph_col = Color("#ffd2a8")
		b.font_big = f_big
		b.font_sub = f_txt
		var cb: Callable = t[2]
		b.pressed.connect(func(): Sfx.play("ui_click", -6.0); cb.call())
		grid.add_child(b)
		var gl := _label(t[0], 17, WHITE, f_txt)
		gl.position = Vector2(0, 62)
		gl.size = Vector2(130, 24)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(gl)
		b.glyph_col = Color("#ffd2a8")
	# el icono va arriba, no a la izquierda: se redibuja centrado
	for b2 in grid.get_children():
		if b2 is InkButton:
			var ib: InkButton = b2
			var gk := ib.glyph
			ib.glyph = ""
			_painter(ib, Rect2(0, 0, 130, 60), func(cc): Glyph.draw_glyph(cc, gk, Vector2(65, 34), 22, Color("#ffd2a8")))
	var tog := InkButton.new()
	tog.position = Vector2(292 if left_open else 0, 80)
	tog.size = Vector2(40, 54)
	tog.fill = Color("#ff3b3b")
	tog.skew = 0.0
	tog.outline = 3.0
	tog.shadow = Vector2(3, 4)
	tog.glyph = "arrow_l" if left_open else "arrow_r"
	tog.pressed.connect(func(): Sfx.play("ui_click", -6.0); left_open = not left_open; go("main"))
	panel.add_child(tog)
	# --- modos (derecha): botones grandes con retrato
	var modes := [["PARTIDO", "3 CONTRA 3 · CONTRA LA IA", ORANGE, Color("#c8420a"), "mode_match", func(): go("play")],
		# (v0.18) MODOS: liga, copa, rey de la pista, último tiro y eventos (todo offline contra la IA)
		["MODOS", "LIGA · COPA · REY · LAST SHOT · EVENTO", Color("#e0409a"), Color("#9a1f62"), "mode_modes", func(): go("modes")],
		["STORY MODE", "%d DE %d DESAFÍOS" % [done_n, cs.size()], Color("#ffb21a"), Color("#d77a06"), "mode_career", func(): go("career")],
		["ENTRENAMIENTO", "%d EJERCICIOS" % Db.drills_doc.get("list", []).size(), CYAN, Color("#0b8796"), "mode_train", func(): go("train")]]
	var bw := 430.0
	var bh := 94.0
	for i in modes.size():
		var m: Array = modes[i]
		var r := Rect2(W - bw - 26 + i * 8, 176 + i * (bh + 12), bw, bh)
		var b := _ink(p, r, m[0], m[5], m[2], 44 if i < 3 else 36)
		b.name = "Main_" + str(m[4])
		b.fill2 = m[3]
		b.subtitle = m[1]
		b.sub_size = 19
		b.text_left = 0.07
		var tex_path := "res://assets/ui/%s.png" % m[4]
		if ResourceLoader.exists(tex_path):
			b.portrait = load(tex_path)
			b.portrait_rect = Rect2(bw - 170, -40, 160, bh + 36)
	# --- barra inferior: accesos redondos
	var nav := [["PERSONAJES", "person", "chars"], ["FICHAR", "pen", "sign"], ["HABILIDADES", "bolt", "skills"], ["VESTUARIO", "shirt", "wardrobe"],
		["PROGRESIÓN", "star", "progress"], ["MISIONES", "medal", "missions"], ["TIENDA", "cart", "shop"], ["INVENTARIO", "bag", "inventory"], ["RIOT PASS", "ticket", "riotpass"], ["PERFIL", "trophy", "profile"]]
	var pend := Quests.pending()
	for i in nav.size():
		var n: Array = nav[i]
		var b := InkButton.new()
		b.round_shape = true
		b.position = Vector2(28 + i * minf(112.0, (W - 56.0) / nav.size()), H - 104)
		b.size = Vector2(96, 100)
		b.fill = [ORANGE, Color("#1f8fff"), Color("#7a4cff"), Color("#ff3b6b"), Color("#ffb21a"), Color("#2fbf5a"), Color("#e0409a"), Color("#3ad17a"), Color("#ff5a2a"), CYAN][i]
		if n[2] == "missions" and pend > 0:
			b.badge = str(pend)
		if n[2] == "shop" and Save.login_state()["can"]:
			b.badge = "!"
		if n[2] == "riotpass" and _pass_pending() > 0:
			b.badge = str(_pass_pending())
		b.glyph = n[1]
		b.glyph_col = Color("#fffaf0")
		b.outline = 4.0
		b.shadow = Vector2(3, 4)
		b.title = n[0]
		b.title_size = 17
		b.font_big = f_txt
		b.font_sub = f_txt
		b.custom_minimum_size = b.size
		var dest: String = n[2]
		b.pressed.connect(func(): Sfx.play("ui_click", -6.0); go(dest))
		p.add_child(b)
		# el círculo ocupa el alto menos la etiqueta
		b.size = Vector2(96, 100)
	# --- consejo (abajo, encima de la barra)
	var tip := Control.new()
	tip.position = Vector2(18, H - 160)
	tip.size = Vector2(minf(620.0, W * 0.42), 40)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(tip)
	_painter(tip, Rect2(Vector2.ZERO, tip.size), func(cc):
		var w2: float = cc.size.x
		cc.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w2, 0), Vector2(w2 - 12, 40), Vector2(0, 40)]), Color(InkButton.INK, 0.78))
		cc.draw_string(f_big, Vector2(12, 29), "CONSEJO", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ff3b3b")))
	tip_label = _label(TIPS[tip_i % TIPS.size()], 18, WHITE, f_semi)
	tip_label.position = Vector2(104, 8)
	tip_label.size = Vector2(tip.size.x - 116, 26)
	tip_label.clip_text = true
	tip.add_child(tip_label)
	# --- nombre del personaje (bajo el personaje)
	var pos: Dictionary = Db.pos_profile(me)
	var plate := "%s  #%s  ·  %s  ·  NV %d" % [c["name"], c["number"], str(pos.get("name", c["role"])).to_upper(), Save.char_level(me)]
	var pl := _label(plate, 22, WHITE, f_big)
	pl.add_theme_constant_override("outline_size", 8)
	pl.add_theme_color_override("font_outline_color", InkButton.INK)
	pl.position = Vector2(W * 0.5 - 250, H - 138)
	pl.size = Vector2(500, 30)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(pl)
	var ver := _label("v0.28 · prototipo", 15, Color(WHITE, 0.5), f_semi)
	ver.position = Vector2(W - 150, H - 26)
	p.add_child(ver)
	if not login_shown and Save.login_state()["can"]:
		login_shown = true
		_login_popup()


func _page_play() -> void:
	var p := _new_page()
	_header(p, "PARTIDO RÁPIDO")
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style())
	box.position = Vector2(48, 120)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	box.add_child(vb)
	var me: String = Save.data["selected"]
	var who := "Controlas solo a %s (%s) todo el partido. Tus compañeros juegan solos: pídeles el balón." % [
		Db.chars[me]["name"], str(Db.pos_profile(me).get("name", "")).to_upper()]
	if Save.setting("control") == "team":
		who = "Modo equipo: controlas a quien lleva el balón (cámbialo en Ajustes)."
	vb.add_child(_label(who, 22, WHITE, f_semi))
	var eq: Array = []
	for id in Save.loadout(me):
		eq.append(Db.skills[id]["name"])
	vb.add_child(_label("Habilidades: " + (", ".join(eq) if not eq.is_empty() else "ninguna (equípalas en HABILIDADES)"), 20, CYAN, f_semi))
	vb.add_theme_constant_override("separation", 10)
	vb.add_child(_choice("FORMATO", "format", [[1, "1 VS 1"], [2, "2 VS 2"], [3, "3 VS 3"]]))
	# (v0.15) cancha: mismas medidas en todas; cambia el escenario y la luz. El fondo del menú la muestra.
	var copts: Array = []
	for cid in Db.court_ids():
		copts.append([cid, str(Db.court_def(cid).get("name", cid))])
	var csub := _label(_court_line(), 18, Color(WHITE, 0.7), f_semi)
	vb.add_child(_choice("CANCHA", "court", copts, func(v):
		_set_world(str(v))
		csub.text = _court_line()))
	vb.add_child(csub)
	vb.add_child(_choice("DIFICULTAD", "difficulty", [["easy", "FÁCIL"], ["normal", "NORMAL"], ["hard", "DIFÍCIL"]]))
	vb.add_child(_choice("TIEMPO", "minutes", [[2, "2 MIN"], [3, "3 MIN"], [5, "5 MIN"]]))
	vb.add_child(_choice("GANA QUIEN LLEGA A", "target", [[11, "11"], [15, "15"], [21, "21"]]))
	var rules := _label("Reglas de la casa (configurables): canasta de 2 o de 3 (fuera del arco), posesión de 12 s; tras robo o\nrebote defensivo hay que sacar el balón fuera del arco; empate al final: gana la siguiente canasta.", 19, Color(WHITE, 0.75), f_semi)
	vb.add_child(rules)
	# (v0.15) EMPEZAR fuera del panel, grande y abajo a la derecha (con la cancha ya no cabía dentro)
	var go_b := _button("EMPEZAR", func(): _app().start_match({"mode": "match"}), ORANGE, 40, 300)
	go_b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_b.custom_minimum_size = Vector2(300, 84)
	p.add_child(go_b)
	go_b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	go_b.offset_left = -340
	go_b.offset_top = -120
	go_b.offset_right = -40
	go_b.offset_bottom = -36


var chars_view := ""        # (v0.9) personaje que se mira en PERSONAJES (no tiene por qué ser el elegido)

## (v0.9) PERSONAJES: lista con caras a la izquierda, el personaje en grande en el centro (gira despacio)
## y su ficha a la derecha. Antes las fichas en fila tapaban el modelo.
func _page_chars() -> void:
	if chars_view == "" or not Db.chars.has(chars_view):
		chars_view = Save.data["selected"]
	var cid := chars_view
	var p := _new_page()
	_header(p, "PERSONAJES")
	cam_mode = "chars"
	_build_showcase(cid)
	# lista (izquierda)
	var ids: Array = Db.char_ids()
	for i in ids.size():
		var id: String = ids[i]
		var c: Dictionary = Db.chars[id]
		var b := _ink(p, Rect2(40 + (i % 2) * 8, 108 + i * 84, 300, 74), "%s  #%s" % [c["name"], c["number"]],
			func(): chars_view = id; go("chars"), ORANGE, 30)
		if not c["ready"]:
			b.modulate = Color(1, 1, 1, 0.5)
		b.subtitle = "%s%s" % [str(Db.pos_profile(id).get("name", c["role"])).to_upper(), "  ·  ELEGIDO" if Save.data["selected"] == id else ("" if Save.is_unlocked(id) else "  ·  SIN FICHAR")]
		if not Save.is_unlocked(id):
			b.modulate = Color(0.75, 0.75, 0.8)
		b.sub_size = 16
		b.fill = ORANGE if id == cid else Color("#2a2d33")
		b.fill2 = Color("#c8420a") if id == cid else Color("#1d1f24")
		b.text_left = 0.34
		var face := "res://assets/ui/face_%s.png" % id
		if ResourceLoader.exists(face):
			b.portrait = load(face)
			b.portrait_rect = Rect2(10, -6, 78, 80)
	# ficha (derecha)
	var c2: Dictionary = Db.chars[cid]
	var ready: bool = c2["ready"]
	var sel: bool = Save.data["selected"] == cid
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style(0.86))
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.position = Vector2(-470, 104)
	box.custom_minimum_size = Vector2(430, 0)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	box.add_child(vb)
	vb.add_child(_label("%s  #%s" % [c2["name"], c2["number"]], 44, ORANGE if ready else Color(WHITE, 0.5), f_big))
	var pp: Dictionary = Db.pos_profile(cid)
	vb.add_child(_label("%s · %s · %.2f m · NV %d · %s" % [_cat_name(cid), str(pp.get("name", c2["role"])).to_upper(), float(c2["height"]), Save.char_level(cid), Save.star_text(Save.star(cid))], 20, CYAN, f_semi))
	var sty := Db.style_of(cid)
	if sty["id"] != "":
		vb.add_child(_label("ESTILO %s · %s" % [sty["id"], sty["name"]], 17, ORANGE, f_semi))
	for k in ["speed", "handling", "three", "dunk", "rebound", "block"]:
		vb.add_child(_attr_bar(ATTR_NAMES[k], int(c2["attr"][k]), ready))
	var spec := _label(c2["specialty"], 17, Color(WHITE, 0.85), f_semi)
	spec.autowrap_mode = TextServer.AUTOWRAP_WORD
	spec.custom_minimum_size = Vector2(400, 0)
	vb.add_child(spec)
	var pw: Dictionary = RiotPower.def(cid)
	if not pw.is_empty():
		var pl := _label("RIOT POWER · %s — %s" % [pw["name"], pw["desc"]], 16, Color(str(pw.get("color", "#ffffff"))).lerp(WHITE, 0.25), f_semi)
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD
		pl.custom_minimum_size = Vector2(400, 0)
		vb.add_child(pl)
	if pp.has("base_move"):
		var bm := _label(str(pp["base_move"]), 16, CYAN, f_semi)
		bm.autowrap_mode = TextServer.AUTOWRAP_WORD
		bm.custom_minimum_size = Vector2(400, 0)
		vb.add_child(bm)
	if not ready:
		vb.add_child(_label("PRÓXIMAMENTE", 24, Color(WHITE, 0.55), f_big))
	elif not Save.is_unlocked(cid):
		vb.add_child(_label("SIN FICHAR · " + _price_text(cid), 19, Color(WHITE, 0.75), f_semi))
		var bf := _button("VER EN FICHAJES", func(): rec_sel = cid; go("sign"), Color("#1f8fff"), 26, 400)
		bf.alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(bf)
	elif sel:
		vb.add_child(_label("ELEGIDO", 28, ORANGE, f_big))
	else:
		var b2 := _button("ELEGIR A " + str(c2["name"]), func():
			Save.data["selected"] = cid
			Save.save_game()
			go("chars"), ORANGE, 26, 400)
		b2.alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(b2)
	if ready:
		var bm2 := _button("MOVIMIENTOS · TIROS, REGATES, MATES", func(): moves_cid = cid; moves_tab = "shots"; moves_sel = ""; go("moves"), Color("#7a4cff"), 20, 400)
		bm2.alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(bm2)

func _page_train() -> void:
	var p := _new_page()
	_header(p, "ENTRENAMIENTO")
	var me: String = Save.data["selected"]
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 112)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, "LIBRE", 360)
	c1.add_child(_button("TIRO LIBRE", func(): _app().start_match({"mode": "training"}), PANEL, 26, 320))
	c1.add_child(_wrap("Media pista para ti solo: tira, entra a canasta y repite.", 17, Color(WHITE, 0.75)))
	c1.add_child(_button("LABORATORIO DE CONTROLES", func(): _app().start_match({"mode": "lab"}), PANEL, 22, 320))
	c1.add_child(_wrap("Un compañero guarda el balón hasta que lo pidas; se registra cada pulsación (perdidas y duplicadas).", 17, Color(WHITE, 0.75)))
	var c2 := _col(cols, "EJERCICIOS GUIADOS · %s" % Db.chars[me]["name"], 700)
	c2.add_child(_wrap("Cada ejercicio te dice qué hacer, detecta si lo haces bien y, si fallas, te explica por qué con números. La primera vez que lo completas: +%d monedas y +%d XP." % [
		int(Db.drills_doc.get("reward", {}).get("coins", 40)), int(Db.drills_doc.get("reward", {}).get("xp", 60))], 17, Color(WHITE, 0.75)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	# (v0.7) 10 ejercicios no caben en la pantalla: lista con desplazamiento (arrastrar con el dedo)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(668, 372)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	sc.add_child(grid)
	c2.add_child(sc)
	for d in Db.drills_doc.get("list", []):
		var id: String = d["id"]
		var title: String = d["title"]
		var what: String = d["what"]
		if id == "posicion":
			var pp: Dictionary = Db.drills_doc.get("posicion", {}).get(Db.position_of(me), {})
			title = "POSICIÓN: " + str(pp.get("title", ""))
			what = str(pp.get("what", ""))
		var st = Save.data["drills"].get(id, {})
		var done: bool = st is Dictionary and st.get("done", false)
		var b := _button(("✓ " if done else "") + title, func(): _app().start_match({"mode": "drill", "drill": id}), ORANGE if not done else Color("#3a2a20"), 22, 320)
		b.custom_minimum_size = Vector2(320, 50)
		var cell := VBoxContainer.new()
		cell.add_child(b)
		var l := _wrap(what, 15, Color(WHITE, 0.7))
		l.custom_minimum_size = Vector2(320, 0)
		cell.add_child(l)
		grid.add_child(cell)

# ------------------------------------------------------------------ carrera

func _page_career() -> void:
	var p := _new_page()
	_header(p, "STORY MODE")
	var cs: Array = Career.challenges()
	if career_sel < 0 or career_sel >= cs.size():
		career_sel = 0
		for i in cs.size():
			if Career.unlocked(i) and not Career.is_done(cs[i]["id"]):
				career_sel = i
				break
	# (v0.11) pestañas de capítulo
	var cur_ch := Career.chapter_of(career_sel)
	var chs: Array = Career.chapters()
	var ch: Dictionary = chs[0] if not chs.is_empty() else {}
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(370, 34)
	tabs.add_theme_constant_override("separation", 8)
	p.add_child(tabs)
	for k in chs.size():
		var chd: Dictionary = chs[k]
		if str(chd["id"]) == cur_ch:
			ch = chd
		var first_i := int(Career.in_chapter(str(chd["id"]))[0]) if not Career.in_chapter(str(chd["id"])).is_empty() else 0
		var open_ch := Career.chapter_open(str(chd["id"]))
		var ch_done := 0
		for ci in Career.in_chapter(str(chd["id"])):
			if Career.is_done(cs[ci]["id"]):
				ch_done += 1
		# (v0.21) 8 capítulos: pestañas más estrechas, con ✓ cuando está completo
		var tb := _button(("✓ " if ch_done >= 5 else ("" if open_ch else "🔒 ")) + "CAP. %d" % (k + 1), func(): career_sel = first_i; go("career"),
			ORANGE if str(chd["id"]) == cur_ch else PANEL, 19, 128)
		tb.name = "Chapter_%d" % (k + 1)
		tb.custom_minimum_size = Vector2(128, 46)
		tabs.add_child(tb)
	var idxs: Array = Career.in_chapter(cur_ch)
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 112)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var c1 := _col(cols, str(ch.get("title", "")), 470)
	var done_n := 0
	for i in idxs:
		if Career.is_done(cs[i]["id"]):
			done_n += 1
	c1.add_child(_label("%d de %d superados" % [done_n, idxs.size()], 18, CYAN, f_semi))
	for n in idxs.size():
		var i: int = idxs[n]
		var c: Dictionary = cs[i]
		var ok := Career.is_done(c["id"])
		var open := Career.unlocked(i)
		var tag := "✓ " if ok else ("" if open else "🔒 ")
		var idx := i
		var b := _button("%s%d · %s" % [tag, n + 1, c["title"]], func(): career_sel = idx; go("career"),
			ORANGE if i == career_sel else (Color("#3a2a20") if ok else PANEL), 22, 420)
		b.custom_minimum_size = Vector2(420, 50)
		c1.add_child(b)
	var c: Dictionary = cs[career_sel]
	var su: Dictionary = c.get("setup", {})
	var num := idxs.find(career_sel) + 1
	var c2 := _col(cols, "%d · %s" % [num, c["title"]], 640)
	c2.add_child(_label(str(c.get("who", "")) + "  ·  " + Career.type_text(c) + "  ·  %d s" % int(su.get("time", 120)), 18, CYAN, f_semi))
	var rules := Career.rules_text(c)
	if rules != "":
		c2.add_child(_wrap("REGLAS: " + rules, 16, Color("#ffd27a")))
	if num == 1 and done_n == 0:
		c2.add_child(_wrap(str(ch.get("intro", "")), 17, Color(WHITE, 0.7)))
	var intro := _wrap(str(c.get("intro", "")), 19)
	intro.custom_minimum_size = Vector2(590, 0)
	c2.add_child(intro)
	if su.has("skills"):
		var sk := []
		for sid in su["skills"]:
			sk.append(str(Db.skills.get(sid, {}).get("name", sid)).to_upper())
		c2.add_child(_wrap("HABILIDADES PRESTADAS: " + ", ".join(sk) + " (solo en este desafío)", 17, Color("#c9a4ff")))
	c2.add_child(_label("OBJETIVOS", 20, WHITE, f_txt))
	for o in c.get("objectives", []):
		c2.add_child(_label("○ " + str(o["text"]), 17, WHITE, f_semi))
	for f in c.get("fails", []):
		c2.add_child(_label("✗ Pierdes si: " + str(f["text"]).to_lower(), 17, Color("#ff8a4a"), f_semi))
	var r: Dictionary = c.get("reward", {})
	var cid: String = Save.data["selected"] if str(su.get("human", "selected")) == "selected" else str(su["human"])
	var rtxt := "RECOMPENSA (una vez): +%d monedas · +%d XP" % [int(r.get("coins", 0)), int(r.get("xp", 0))]
	if r.has("item_slot"):
		rtxt += " · " + str(Db.items.get(Db.item_id(cid, str(r["item_slot"]), "alt"), {}).get("name", "prenda"))
	if Save.was_granted("career:" + str(c["id"])):
		rtxt = "Recompensa ya recibida. Puedes repetirlo para practicar."
	c2.add_child(_wrap(rtxt, 18, ORANGE))
	if cid != Save.data["selected"]:
		c2.add_child(_wrap("En este desafío juegas con %s." % Db.chars[cid]["name"], 17, CYAN))
	var e := Career.state(c["id"])
	if int(e.get("tries", 0)) > 0:
		c2.add_child(_label("Intentos: %d" % int(e["tries"]), 16, Color(WHITE, 0.6), f_semi))
	var tip := _wrap("CONSEJO: " + str(c.get("tip", "")), 15, Color(WHITE, 0.6))
	if str(c.get("tip", "")) != "":
		c2.add_child(tip)
	var play := _button("JUGAR DESAFÍO" if Career.unlocked(career_sel) else "BLOQUEADO: supera el anterior", func(): _app().start_match(Career.match_cfg(c["id"])), ORANGE, 26, 420)
	play.disabled = not Career.unlocked(career_sel)
	c2.add_child(play)

# ------------------------------------------------------------------ habilidades

const POS_ORDER := ["PG", "SG", "SF", "PF", "C"]

func _page_skills() -> void:
	var p := _new_page()
	var me: String = Save.data["selected"]
	var pos := Db.position_of(me)
	_header(p, "HABILIDADES")
	var slots := int(Db.skills_doc.get("slots", 2))
	var eq: Array = Save.loadout(me)
	var top := _label("%s · %s   ·   EQUIPADAS %d / %d   ·   MONEDAS %d" % [Db.chars[me]["name"], str(Db.pos_profile(me).get("name", pos)).to_upper(),
		eq.size(), slots, int(Save.data["coins"])], 22, CYAN, f_semi)
	top.position = Vector2(52, 102)
	p.add_child(top)
	var bmv := _button("MOVIMIENTOS", func(): moves_cid = me; go("moves"), Color("#7a4cff"), 18, 190)
	bmv.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bmv.position = Vector2(-240, 96)
	p.add_child(bmv)
	# lista (izquierda)
	var sc := ScrollContainer.new()
	sc.position = Vector2(48, 128)
	sc.size = Vector2(430, 0)
	sc.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	sc.offset_left = 48
	sc.offset_top = 140
	sc.offset_right = 48 + 400
	sc.offset_bottom = -16
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	var ids: Array = Db.skills.keys().filter(func(i): return not Db.skills[i].has("exclusive") or str(Db.skills[i]["exclusive"]) == me)
	# (v0.9) orden: de tu posición · equipadas · desbloqueadas · tipo (se activa sola, activa, pasiva, estética)
	var kind_o := ["contextual", "activa", "pasiva", "estetica"]
	ids.sort_custom(func(a, b):
		var ca: bool = Db.skill_fits(a, me)
		var cb: bool = Db.skill_fits(b, me)
		if ca != cb:
			return ca
		var ea: bool = a in eq
		var eb: bool = b in eq
		if ea != eb:
			return ea
		var ua: bool = Save.skill_unlocked(a)
		var ub: bool = Save.skill_unlocked(b)
		if ua != ub:
			return ua
		var ka := kind_o.find(Db.skills[a]["activation"])
		var kb := kind_o.find(Db.skills[b]["activation"])
		if ka != kb:
			return ka < kb
		return str(Db.skills[a]["name"]) < str(Db.skills[b]["name"]))
	if skill_sel == "" or not Db.skills.has(skill_sel):
		skill_sel = eq[0] if not eq.is_empty() else ids[0]
	for id in ids:
		var sk: Dictionary = Db.skills[id]
		var compat: bool = Db.skill_fits(id, me)
		var lv := Save.skill_level(id)
		var is_cos: bool = sk["activation"] == "estetica"
		var on_now: bool = id in eq or (is_cos and Save.cosmetic(me) == id)
		var state := "EQUIPADA" if on_now else ("BLOQUEADA · %d" % int(sk["unlock"]) if lv == 0 else "NV %d" % lv)
		if not compat:
			state = "NO ES DE TU POSICIÓN"
		var bg := ORANGE if id == skill_sel else (Color("#3a2a20") if id in eq else PANEL)
		var b := _button("%s  %s   ·   %s" % [ACT_TAG.get(sk["activation"], ""), str(sk["name"]).to_upper(), state], func(): skill_sel = id; go("skills"), bg, 19, 390)
		b.custom_minimum_size = Vector2(390, 52)
		if not compat or lv == 0:
			b.modulate = Color(1, 1, 1, 0.6)
		list.add_child(b)
	# detalle (derecha)
	_skill_detail(p, skill_sel, me, pos, eq, slots)

const ACT_NAMES := {"contextual": "SE ACTIVA SOLA", "pasiva": "PASIVA (SIEMPRE)", "activa": "ACTIVA: BOTÓN DE HABILIDAD",
	"estetica": "ESTÉTICA: NO OCUPA RANURA NI DA VENTAJA"}
const ACT_TAG := {"contextual": "◎", "pasiva": "○", "activa": "✸", "estetica": "▣"}   # símbolos que tiene la fuente de respaldo

func _skill_detail(p: Control, id: String, me: String, pos: String, eq: Array, slots: int) -> void:
	var sk: Dictionary = Db.skills[id]
	var lv := Save.skill_level(id)
	var compat: bool = Db.skill_fits(id, me)
	preview_anim = str(sk.get("anim", ""))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style(0.88))
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.position = Vector2(-540, 140)
	box.custom_minimum_size = Vector2(500, 0)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	box.add_child(vb)
	vb.add_child(_label(str(sk["name"]).to_upper(), 40, ORANGE, f_big))
	var posn: Array = []
	for q in sk["positions"]:
		posn.append(str(Db.positions[q].get("short", q)) if Db.positions.has(q) else q)
	vb.add_child(_label(ACT_NAMES.get(sk["activation"], "SE ACTIVA SOLA") + "  ·  " + " / ".join(posn), 18, CYAN, f_semi))
	var d := _label(str(sk["desc"]), 19, WHITE, f_semi)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD
	d.custom_minimum_size = Vector2(470, 0)
	vb.add_child(d)
	var tr := _label("Cuándo: " + str(sk["trigger"]), 18, Color(WHITE, 0.75), f_semi)
	tr.autowrap_mode = TextServer.AUTOWRAP_WORD
	tr.custom_minimum_size = Vector2(470, 0)
	vb.add_child(tr)
	if float(sk.get("cooldown", 0.0)) > 0.0:
		vb.add_child(_label("Recarga: %.1f s" % float(sk["cooldown"]), 18, Color(WHITE, 0.75), f_semi))
	var show_lv := maxi(lv, 1)
	vb.add_child(_label("EFECTO A NIVEL %d%s" % [show_lv, "" if lv > 0 else " (al comprarla)"], 20, WHITE, f_txt))
	for line in Db.skill_effects_text(id, show_lv):
		vb.add_child(_label("·  " + line, 18, WHITE, f_semi))
	var maxl := int(Db.skills_doc.get("max_level", 3))
	if lv > 0 and lv < maxl:
		vb.add_child(_label("CON LA MEJORA (NIVEL %d)" % (lv + 1), 20, CYAN, f_txt))
		for line in Db.skill_effects_text(id, lv + 1):
			vb.add_child(_label("·  " + line, 18, CYAN, f_semi))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)
	if lv == 0:
		var price := int(sk["unlock"])
		var b := _button("COMPRAR · %d" % price, func():
			if Save.buy_skill(id):
				Sfx.play("perfect", -8.0)
			go("skills"), ORANGE, 24, 230)
		b.disabled = int(Save.data["coins"]) < price
		hb.add_child(b)
	elif sk["activation"] == "estetica":
		# (v0.9) estética: no ocupa ranura; se elige una (o ninguna) por personaje
		if Save.cosmetic(me) == id:
			hb.add_child(_button("QUITAR", func(): Save.set_cosmetic(me, ""); go("skills"), PANEL, 24, 170))
		else:
			hb.add_child(_button("USAR", func(): Save.set_cosmetic(me, id); go("skills"), ORANGE, 24, 170))
	else:
		if compat:
			if id in eq:
				hb.add_child(_button("QUITAR", func():
					var e2: Array = Save.loadout(me)
					e2.erase(id)
					Save.set_loadout(me, e2)
					go("skills"), PANEL, 24, 170))
			else:
				var b2 := _button("EQUIPAR", func():
					var e3: Array = Save.loadout(me)
					if e3.size() >= slots:
						e3.pop_front()
					e3.append(id)
					Save.set_loadout(me, e3)
					go("skills"), ORANGE, 24, 170)
				hb.add_child(b2)
		var cost := Save.upgrade_cost(id)
		if cost > 0:
			var b3 := _button("MEJORAR · %d" % cost, func():
				if Save.upgrade_skill(id):
					Sfx.play("perfect", -8.0)
				go("skills"), PANEL, 24, 220)
			b3.disabled = int(Save.data["coins"]) < cost
			hb.add_child(b3)
		elif lv >= maxl:
			hb.add_child(_label("NIVEL MÁXIMO", 22, CYAN, f_big))
	if not compat:
		vb.add_child(_label("Tu personaje es %s: esta habilidad no se puede equipar." % str(Db.pos_profile(me).get("name", pos)), 18, ORANGE, f_semi))
	elif eq.size() >= slots and not id in eq and lv > 0 and sk["activation"] != "estetica":
		vb.add_child(_label("Ranuras llenas: al equipar se quita %s." % Db.skills[eq[0]]["name"], 17, Color(WHITE, 0.7), f_semi))
	vb.add_child(_label("Monedas: se ganan jugando (economía local de prueba, sin dinero real).", 16, Color(WHITE, 0.55), f_semi))


# ------------------------------------------------------------------ (Reborn C2) MOVIMIENTOS

var moves_cid := ""            # personaje cuyos movimientos se miran (el de PERSONAJES o el elegido)
var moves_tab := "shots"       # shots · dribbles · dunks
var moves_sel := ""

const MOVE_TABS := [["shots", "TIROS"], ["dribbles", "REGATES"], ["dunks", "MATES"], ["power", "PODER"]]
const POWER_ANIM := {"shot": "shoot", "dunk": "dunk_tomahawk", "dribble": "crossover", "steal": "steal", "wall": "block"}
const POWER_HOW := {"shot": "Lánzalo con balón y tira dentro de su alcance.", "dunk": "Lánzalo con balón y pulsa TIRAR yendo al aro.", "dribble": "Lánzalo con balón y haz un regate junto al defensor.", "steal": "Lánzalo en defensa, cerca del que lleva el balón.", "wall": "Lánzalo en defensa, cerca del aro: salta solo al tiro."}

## Lista de [id, nombre, anim, estado, ¿disponible?, texto] de la pestaña abierta para un personaje.
func _moves_rows(cid: String, tab: String) -> Array:
	var rows: Array = []
	var pos := Db.position_of(cid)
	var lvl := Save.char_level(cid)
	if tab == "shots":
		var cur := Save.shot_form(cid)
		for f in Db.shot_forms():
			var ok: bool = Save.shot_form_unlocked(cid, str(f["id"]))
			var state := "EQUIPADO" if str(f["id"]) == cur else ("NIVEL %d" % int(f["level"]) if not ok else "DISPONIBLE")
			rows.append([str(f["id"]), str(f["name"]), str(f["anim"]), state, ok, str(f.get("desc", ""))])
	elif tab == "dribbles":
		var doc: Dictionary = Db.dribbles_doc
		var base: Array = doc["allowed"].get(pos, ["cross"])
		var extra := {}     # regate → habilidad que lo da
		for sid in doc.get("skill_unlocks", {}):
			for m in doc["skill_unlocks"][sid]:
				if not m in base:
					extra[m] = sid
		for sid in doc.get("variants", {}):
			if doc["variants"][sid] is Dictionary:
				for m in doc["variants"][sid]:
					extra[str(doc["variants"][sid][m])] = sid
		var ids: Array = base.duplicate()
		for m in extra:
			if not m in ids:
				ids.append(m)
		for m in ids:
			var d: Dictionary = Db.drib(m)
			if d.is_empty():
				continue
			var how := "De tu posición (%s)." % str(Db.pos_profile(cid).get("name", pos))
			var ok: bool = m in base
			var state := "DE SERIE"
			if extra.has(m):
				var sid: String = extra[m]
				var sk: Dictionary = Db.skills.get(sid, {})
				ok = sid in Save.loadout(cid)
				state = "EQUIPADO" if ok else "HABILIDAD"
				how = "Con la habilidad %s%s." % [str(sk.get("name", sid)), "" if Db.skill_fits(sid, cid) else " (no es de tu posición)"]
			rows.append([m, str(d.get("name", m)).to_upper(), str(d.get("anim", m)), state, ok, str(d.get("desc", "")) + ". " + how])
	elif tab == "power":
		var pw: Dictionary = RiotPower.def(cid)
		if not pw.is_empty():
			var kd := str(pw.get("kind", ""))
			rows.append([cid, str(pw["name"]), str(POWER_ANIM.get(kd, "celebrate")), "RIOT POWER · %d s" % int(pw.get("dur", 6)), true,
				"%s %s La barra se llena jugando: moverte, defender encima, anotar, asistir, robar, taponar, rebotear y regatear. Con la barra llena, pulsa PODER (tecla E)." % [str(pw["desc"]), str(POWER_HOW.get(kd, ""))]])
	else:
		for k in Db.moves.get("dunks", []):
			var sid := str(k.get("skill", ""))
			var ok: bool = sid == "" or sid in Save.loadout(cid)
			var dk := float(Db.chars[cid]["attr"].get("dunk", 0)) / 100.0 if float(Db.chars[cid]["attr"].get("dunk", 0)) > 1.0 else float(Db.chars[cid]["attr"].get("dunk", 0))
			var state := "DE SERIE" if sid == "" else ("EQUIPADO" if ok else "HABILIDAD")
			var how := str(k["how"])
			if dk < 0.45:
				state = "SOLO EN DUNK BATTLE"
				how += " Con su atributo de mate, %s solo machaca en DUNK BATTLE." % str(Db.chars[cid]["name"])
			rows.append([str(k["id"]), str(k["name"]), str(k["anim"]), state, ok, how])
	return rows

func _page_moves() -> void:
	if moves_cid == "" or not Db.chars.has(moves_cid):
		moves_cid = Save.data["selected"]
	var cid := moves_cid
	if dummy == null or dummy.cid != cid:
		_build_showcase(cid)
	var p := _new_page()
	_header(p, "MOVIMIENTOS")
	# pestañas
	for i in MOVE_TABS.size():
		var t: Array = MOVE_TABS[i]
		var tb := _button(t[1], func(): moves_tab = t[0]; moves_sel = ""; go("moves"), ORANGE if moves_tab == t[0] else PANEL, 22, 128)
		tb.position = Vector2(48 + i * 134, 128)
		p.add_child(tb)
	var rows := _moves_rows(cid, moves_tab)
	if rows.is_empty():
		return
	var ids := rows.map(func(r): return r[0])
	if not moves_sel in ids:
		moves_sel = Save.shot_form(cid) if moves_tab == "shots" else str(ids[0])
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	sc.offset_left = 48
	sc.offset_top = 196
	sc.offset_right = 48 + 410
	sc.offset_bottom = -16
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	var row: Array = rows[0]
	for r in rows:
		if r[0] == moves_sel:
			row = r
		var bg := ORANGE if r[0] == moves_sel else (Color("#3a2a20") if r[3] == "EQUIPADO" else PANEL)
		var b := _button("%s   ·   %s" % [r[1], r[3]], func(): moves_sel = r[0]; go("moves"), bg, 20, 400)
		b.custom_minimum_size = Vector2(400, 52)
		if not r[4]:
			b.modulate = Color(1, 1, 1, 0.6)
		list.add_child(b)
	# detalle
	preview_anim = str(row[2]) if Db.anims.get(cid, {}).get("anims", {}).has(str(row[2])) else ""
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style(0.88))
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.position = Vector2(-540, 140)
	box.custom_minimum_size = Vector2(500, 0)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	box.add_child(vb)
	vb.add_child(_label("%s · NV %d · ESTILO %s" % [Db.chars[cid]["name"], Save.char_level(cid), str(Db.style_of(cid).get("name", "—"))], 16, Color(WHITE, 0.6), f_semi))
	vb.add_child(_label(str(row[1]), 40, ORANGE, f_big))
	vb.add_child(_label(str(row[3]), 19, CYAN, f_semi))
	var d := _label(str(row[5]), 19, WHITE, f_semi)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD
	d.custom_minimum_size = Vector2(470, 0)
	vb.add_child(d)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	if moves_tab == "shots":
		var f := Db.shot_form(str(row[0]))
		for line in f.get("show", []):
			vb.add_child(_label("·  " + str(line), 18, WHITE, f_semi))
		vb.add_child(hb)
		var ok: bool = row[4]
		if not ok:
			vb.add_child(_label("Se desbloquea con %s en nivel %d (ahora %d). Sube de nivel jugando con él." % [Db.chars[cid]["name"], int(f["level"]), Save.char_level(cid)], 18, ORANGE, f_semi))
		elif row[3] != "EQUIPADO":
			hb.add_child(_button("EQUIPAR", func():
				if Save.set_shot_form(cid, str(row[0])):
					Sfx.play("perfect", -8.0)
				go("moves"), ORANGE, 24, 170))
		if ok and Db.chars[cid]["ready"]:
			hb.add_child(_button("PROBAR", func():
				var c := Modes.lab_cfg(cid, Save.loadout(cid), 1, "normal", "top", true)
				c["shot_form"] = str(row[0])
				_app().start_match(c), PANEL, 24, 170))
	elif moves_tab == "power":
		vb.add_child(_label("«%s»" % str(RiotPower.def(cid).get("cry", "")), 20, Color(str(RiotPower.def(cid).get("color", "#ffffff"))), f_semi))
		vb.add_child(hb)
		if Db.chars[cid]["ready"]:
			hb.add_child(_button("PROBAR", func():
				var c := Modes.lab_cfg(cid, Save.loadout(cid), 1, "normal", "top", true)
				c["power_start"] = 1.0
				_app().start_match(c), PANEL, 24, 170))
	else:
		vb.add_child(hb)
		if Db.chars[cid]["ready"]:
			hb.add_child(_button("PROBAR", func(): _app().start_match(Modes.lab_cfg(cid, Save.loadout(cid), 1, "normal", "top", true)), PANEL, 24, 170))
		if row[3] == "HABILIDAD":
			hb.add_child(_button("VER HABILIDADES", func(): go("skills"), PANEL, 22, 230))
	if preview_anim == "":
		vb.add_child(_label("Sin vista previa: este personaje no tiene esta animación.", 16, Color(WHITE, 0.55), f_semi))
	if hb.get_children().any(func(c): return c is Button and c.text == "PROBAR"):
		vb.add_child(_label("PROBAR abre STREET LAB con este personaje: un defensor y balones sin fin.", 16, Color(WHITE, 0.55), f_semi))


func _page_custom() -> void:
	_page_wardrobe()

# ------------------------------------------------------------------ vestuario (v0.4)

func _char_tabs(p: Control, cur: String, on_pick: Callable) -> void:
	var hb := HBoxContainer.new()
	hb.position = Vector2(48, 104)
	hb.add_theme_constant_override("separation", 6)
	p.add_child(hb)
	for cid in Db.char_ids(true):
		var b := _button(Db.chars[cid]["name"], func(): on_pick.call(cid), ORANGE if cid == cur else PANEL, 22, 110)
		b.custom_minimum_size = Vector2(110, 46)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		hb.add_child(b)

func _page_wardrobe() -> void:
	if ward_cid == "" or not Db.chars.has(ward_cid):
		ward_cid = Save.data["selected"]
	var cid := ward_cid
	var p := _new_page()
	_header(p, "VESTUARIO")
	_char_tabs(p, cid, func(c): ward_cid = c; ward_sel = ""; go("wardrobe"))
	var eq: Dictionary = Save.outfit(cid)
	if ward_sel == "" or not Db.items.has(ward_sel) or Db.items[ward_sel]["cid"] != cid:
		ward_sel = Db.item_id(cid, "top", eq["top"])
	# vista previa: lo equipado con la prenda seleccionada puesta
	var prev := eq.duplicate()
	prev[Db.items[ward_sel]["slot"]] = Db.items[ward_sel]["var"]
	cam_mode = "wardrobe"
	_build_showcase(cid, prev)
	# lista de ranuras (izquierda)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style(0.86))
	box.position = Vector2(48, 162)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	box.add_child(vb)
	for slot in Db.wardrobe["order"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var l := _label(Db.wardrobe["slots"][slot], 22, Color(WHITE, 0.8), f_txt)
		l.custom_minimum_size = Vector2(130, 0)
		row.add_child(l)
		for it in Db.items_for(cid, slot):
			var id: String = it["id"]
			var tag := "BASE" if it["var"] == "base" else "ALTERNATIVA"
			var st := ""
			if eq[slot] == it["var"]:
				st = " ✓"
			elif not Save.owns(id):
				st = " · %d" % int(it["price"])
			var bg := ORANGE if id == ward_sel else (Color("#3a2a20") if eq[slot] == it["var"] else PANEL)
			var b := _button(tag + st, func(): ward_sel = id; go("wardrobe"), bg, 20, 170)
			b.custom_minimum_size = Vector2(170, 48)
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(b)
		vb.add_child(row)
	vb.add_child(_label("✓ = equipada · el número es el precio en monedas", 16, Color(WHITE, 0.55), f_semi))
	# detalle de la prenda (abajo a la izquierda)
	var it2: Dictionary = Db.items[ward_sel]
	var d := PanelContainer.new()
	d.add_theme_stylebox_override("panel", _panel_style(0.9))
	d.position = Vector2(48, 440)
	d.custom_minimum_size = Vector2(520, 0)
	p.add_child(d)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	d.add_child(dv)
	dv.add_child(_label(str(it2["name"]).to_upper(), 30, ORANGE, f_big))
	var ds := _label(str(it2["desc"]) + "  Solo estética: no cambia atributos.", 18, WHITE, f_semi)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD
	ds.custom_minimum_size = Vector2(480, 0)
	dv.add_child(ds)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	dv.add_child(hb)
	var reward_from := Career.item_source(ward_sel)
	if Save.owns(ward_sel):
		if eq[it2["slot"]] == it2["var"]:
			hb.add_child(_label("EQUIPADA", 26, CYAN, f_big))
		else:
			hb.add_child(_button("EQUIPAR Y GUARDAR", func():
				Save.equip_item(ward_sel)
				Sfx.play("perfect", -10.0)
				go("wardrobe"), ORANGE, 24, 280))
	else:
		var price := int(it2["price"])
		var bb := _button("COMPRAR · %d" % price, func():
			if Save.buy_item(ward_sel):
				Save.equip_item(ward_sel)
				Sfx.play("perfect", -8.0)
			go("wardrobe"), ORANGE, 24, 240)
		bb.disabled = int(Save.data["coins"]) < price
		hb.add_child(bb)
		hb.add_child(_label("MONEDAS %d" % int(Save.data["coins"]), 22, CYAN, f_semi))
	if reward_from != "" and not Save.owns(ward_sel):
		dv.add_child(_label("También se gana en la carrera: " + reward_from, 17, CYAN, f_semi))
	dv.add_child(_label("Se lleva en el partido y en el menú. Lo que tienes y lo equipado se guarda en el dispositivo.", 15, Color(WHITE, 0.55), f_semi))
	# (v0.17) probador: arrastrar para girar, botones de giro y de acercar
	var drag := Control.new()
	drag.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag.offset_left = 600
	drag.offset_top = 150
	drag.offset_right = -40
	drag.offset_bottom = -150
	drag.mouse_filter = Control.MOUSE_FILTER_PASS
	drag.gui_input.connect(func(ev):
		if ev is InputEventScreenDrag or (ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0):
			ward_spin = false
			if dummy != null:
				dummy.yaw += ev.relative.x * 0.012)
	p.add_child(drag)
	if not Save.owns(ward_sel):
		var pv := _label("PROBANDO: %s · aún no es tuya" % str(it2["name"]).to_upper(), 22, Color("#ffd23a"), f_txt)
		pv.add_theme_constant_override("outline_size", 6)
		pv.add_theme_color_override("font_outline_color", InkButton.INK)
		pv.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		pv.position = Vector2(-620, -132)
		p.add_child(pv)
	var ctl := HBoxContainer.new()
	ctl.add_theme_constant_override("separation", 8)
	ctl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ctl.position = Vector2(-620, -84)
	p.add_child(ctl)
	for e in [["‹ GIRAR", func(): ward_spin = false; dummy.yaw -= 0.6],
			["GIRAR ›", func(): ward_spin = false; dummy.yaw += 0.6],
			["ALEJAR" if ward_zoom > 0.5 else "ACERCAR", func(): ward_zoom = 0.0 if ward_zoom > 0.5 else 1.0; go("wardrobe")],
			["GIRO AUTO" if not ward_spin else "PARAR GIRO", func(): ward_spin = not ward_spin; go("wardrobe")]]:
		var cb: Callable = e[1]
		var bb2 := _button(e[0], cb, PANEL, 19, 140)
		bb2.custom_minimum_size = Vector2(140, 48)
		bb2.alignment = HORIZONTAL_ALIGNMENT_CENTER
		ctl.add_child(bb2)

# ------------------------------------------------------------------ progresión y talentos (v0.4)

# ------------------------------------------------------------------ (v0.13) FICHAR, TIENDA y premio diario
var login_shown := false

const BAG_GLYPH := {"drink_s": "bolt", "drink_l": "bolt", "ball": "ball"}

func _money_line() -> Label:
	var l := _label("MONEDAS %s   ·   GEMAS %s" % [_thousands(int(Save.data["coins"])), _thousands(Save.gems())], 22, CYAN, f_semi)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", InkButton.INK)
	return l

## Lo que da un premio, en texto: {coins, gems, bag:{...}}.
func _prize_text(r: Dictionary) -> String:
	var parts := []
	if int(r.get("coins", 0)) > 0:
		parts.append("%s monedas" % _thousands(int(r["coins"])))
	if int(r.get("gems", 0)) > 0:
		parts.append("%d gemas" % int(r["gems"]))
	for k in r.get("bag", {}).keys():
		parts.append("%d× %s" % [int(r["bag"][k]), str(Db.economy["items"][k]["name"]).to_lower()])
	return ", ".join(parts)

func _login_popup() -> void:
	var st := Save.login_state()
	var lines := ["Hoy (día %d de 7): %s." % [int(st["index"]) + 1, _prize_text(st["reward"])],
		"Un premio al día en un ciclo de 7 días. Si un día no entras, no pierdes el paso: sigues donde lo dejaste.",
		"Ya está en tu cuenta. Usa la fecha del móvil."]
	Save.claim_login()
	Sfx.play("reward", -6.0)
	_popup("PREMIO DIARIO", lines)

# ------------------------------------------------------------------ (v0.17) STREET RECRUITMENT
static var rec_sel := ""         # personaje elegido en la pantalla de fichajes (se recuerda al volver de la prueba)
var rec_tween: Tween
var rec_overlay: Control
var intro_until := -1.0          # la animación de presentación se reproduce una vez y vuelve a reposo
var sil_saved := {}              # materiales guardados mientras el personaje es una silueta

func _cat_color(cid: String) -> Color:
	return Color(str(Save.category_def(Save.category(cid)).get("color", "#ffffff")))

func _cat_name(cid: String) -> String:
	return str(Save.category_def(Save.category(cid)).get("name", Save.category(cid).to_upper()))

## Precio en texto: «150 GEMAS o 4.000 MONEDAS» / «DESAFÍOS».
func _price_text(cid: String) -> String:
	var pr := Save.sign_price(cid)
	if pr.get("challenge", false):
		return "SOLO CON RETOS"
	var parts := []
	if pr.has("gems"):
		parts.append("%d GEMAS" % int(pr["gems"]))
	if pr.has("coins"):
		parts.append("%s MONEDAS" % _thousands(int(pr["coins"])))
	return " o ".join(parts)

## Mejores y peores atributos (sin aguante ni aceleración, que no dicen mucho de su estilo).
func _attr_rank(cid: String) -> Array:
	var at: Dictionary = Db.chars[cid]["attr"]
	var keys: Array = at.keys().filter(func(k): return not k in ["stamina", "accel"])
	keys.sort_custom(func(a, b): return int(at[a]) > int(at[b]))
	return keys

func _page_sign() -> void:
	var ids: Array = Db.char_ids(true)
	if rec_sel == "" or not rec_sel in ids:
		rec_sel = ids[0]
		for id in ids:
			if not Save.is_unlocked(id):
				rec_sel = id
				break
	var cid := rec_sel
	var p := _new_page()
	_header(p, "STREET RECRUITMENT")
	cam_mode = "chars"
	_build_showcase(cid)
	_present()
	var ml := _money_line()
	ml.position = Vector2(48, 102)
	p.add_child(ml)
	# lista (izquierda)
	for i in ids.size():
		var id: String = ids[i]
		var c: Dictionary = Db.chars[id]
		var have := Save.is_unlocked(id)
		var b := _ink(p, Rect2(40, 136 + i * 66, 300, 58), "%s  #%s" % [c["name"], c["number"]],
			func(): rec_sel = id; go("sign"), ORANGE, 26)
		b.subtitle = "%s · %s · %s" % [_cat_name(id), c["position"], "FICHADO" if have else _price_text(id)]
		b.sub_size = 14
		b.fill = ORANGE if id == cid else Color("#2a2d33")
		b.fill2 = Color("#c8420a") if id == cid else Color("#1d1f24")
		b.text_left = 0.3
		if not have:
			b.modulate = Color(0.85, 0.85, 0.9)
		var face := "res://assets/ui/face_%s.png" % id
		if ResourceLoader.exists(face):
			b.portrait = load(face)
			b.portrait_rect = Rect2(8, -6, 66, 66)
	# fichaje sorpresa (debajo de la lista)
	var sd := Save.surprise_def()
	if sd.get("enabled", false):
		var why := Save.surprise_block()
		var sb := _button("FICHAJE SORPRESA · %d GEMAS" % int(sd.get("gems", 100)), _surprise_ask, Color("#7a4cff"), 20, 300)
		sb.position = Vector2(40, 144 + ids.size() * 66)
		sb.custom_minimum_size = Vector2(300, 46)
		sb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		sb.disabled = why != ""
		p.add_child(sb)
		if why != "":
			var wl := _label(why, 15, Color(WHITE, 0.6), f_semi)
			wl.position = Vector2(44, 194 + ids.size() * 66)
			p.add_child(wl)
	# ficha (derecha)
	var c2: Dictionary = Db.chars[cid]
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style(0.88))
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.position = Vector2(-500, 92)
	box.custom_minimum_size = Vector2(460, 0)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	box.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(_label("%s  #%s" % [c2["name"], c2["number"]], 40, ORANGE, f_big))
	var cat := _label(" " + _cat_name(cid) + " ", 22, InkButton.INK, f_big)
	var cs := StyleBoxFlat.new()
	cs.bg_color = _cat_color(cid)
	cs.set_corner_radius_all(4)
	cat.add_theme_stylebox_override("normal", cs)
	cat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(cat)
	vb.add_child(top)
	var pp: Dictionary = Db.pos_profile(cid)
	var have2 := Save.is_unlocked(cid)
	vb.add_child(_label("%s · %.2f m%s" % [str(pp.get("name", c2["role"])).to_upper(), float(c2["height"]),
		("  ·  %s  NV %d" % [Save.star_text(Save.star(cid)), Save.char_level(cid)]) if have2 else ""], 19, CYAN, f_semi))
	for k in ["speed", "handling", "passing", "three", "mid", "finish", "dunk", "rebound", "steal", "block"]:
		var row := _attr_bar(ATTR_NAMES.get(k, Db.ATTR_SHORT.get(k, k)), int(c2["attr"][k]), true)
		vb.add_child(row)
	var rk := _attr_rank(cid)
	var best := []
	for k in rk.slice(0, 3):
		best.append(str(Db.ATTR_SHORT.get(k, k)).to_lower())
	var worst := []
	for k in rk.slice(rk.size() - 2):
		worst.append(str(Db.ATTR_SHORT.get(k, k)).to_lower())
	var sp := _wrap("ESPECIALIDADES: %s. %s" % [", ".join(best), str(c2["specialty"])], 15, WHITE)
	sp.custom_minimum_size = Vector2(440, 0)
	vb.add_child(sp)
	vb.add_child(_label("DEBILIDADES: " + ", ".join(worst), 15, Color("#ff8a8a"), f_semi))
	var sig := str(c2.get("signature", ""))
	if Db.skills.has(sig):
		var s: Dictionary = Db.skills[sig]
		var excl: bool = s.get("exclusive", "") == cid
		var sl := _wrap("%s: %s — %s" % ["EXCLUSIVA" if excl else "HABILIDAD", str(s["name"]).to_upper(), str(s["desc"]).replace("(Exclusiva de %s) " % c2["name"], "")], 15, Color("#ffd23a"))
		sl.custom_minimum_size = Vector2(440, 0)
		vb.add_child(sl)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)
	var tb := _button("PROBAR GRATIS", func():
		rec_sel = cid
		_app().start_match({"mode": "training", "human": cid, "trial": true, "court": "block7"}), PANEL, 20, 150)
	tb.custom_minimum_size = Vector2(150, 46)
	tb.alignment = HORIZONTAL_ALIGNMENT_CENTER
	hb.add_child(tb)
	if have2:
		if Save.data["selected"] == cid:
			hb.add_child(_label("  FICHADO · ELEGIDO", 24, ORANGE, f_big))
		else:
			var bs := _button("ELEGIR", func():
				Save.data["selected"] = cid
				Save.save_game()
				go("sign"), ORANGE, 20, 150)
			bs.custom_minimum_size = Vector2(150, 46)
			bs.alignment = HORIZONTAL_ALIGNMENT_CENTER
			hb.add_child(bs)
			hb.add_child(_label(" FICHADO", 22, CYAN, f_big))
	else:
		var pr := Save.sign_price(cid)
		if pr.get("challenge", false):
			hb.add_child(_label("  SOLO CON RETOS", 20, Color(WHITE, 0.7), f_big))
			# (v0.24) retos del personaje SECRET, con su progreso; al cumplirlos todos, CONSEGUIR
			for ch in Save.secret_challenges(cid):
				var row := _label("%s %s · %d/%d" % ["✓" if ch["done"] else "○", ch["text"], int(ch["cur"]), int(ch["goal"])], 16,
					Color("#7ee08a") if ch["done"] else Color(WHITE, 0.8), f_semi)
				row.name = "Secret_" + str(ch["id"])
				vb.add_child(row)
			var bget := _button("CONSEGUIR", func():
				if Save.claim_secret(cid):
					Save.data["selected"] = cid
					Save.save_game()
					go("sign"), Color("#ff3a5c"), 20, 216)
			bget.name = "SecretClaim"
			bget.custom_minimum_size = Vector2(216, 46)
			bget.alignment = HORIZONTAL_ALIGNMENT_CENTER
			bget.disabled = not Save.secret_ready(cid)
			vb.add_child(bget)
		# los botones de fichar van en su propia fila: con dos monedas no caben al lado de PROBAR
		hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		vb.add_child(hb)
		for cur in ["gems", "coins"]:
			if not pr.has(cur):
				continue
			var curv: String = cur
			var price := int(pr[cur])
			var b2 := _button(("FICHAR · %d GEMAS" % price) if cur == "gems" else ("FICHAR · %s MON." % _thousands(price)), func():
				_sign_ask(cid, curv), Color("#1a8fb0") if cur == "gems" else ORANGE, 18, 216)
			b2.custom_minimum_size = Vector2(216, 46)
			b2.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b2.disabled = int(Save.data[cur]) < price
			hb.add_child(b2)
	var note := _wrap("Sin dinero real: monedas y gemas solo se ganan jugando. La prueba es un entrenamiento libre sin premios.", 14, Color(WHITE, 0.55))
	note.custom_minimum_size = Vector2(440, 0)
	vb.add_child(note)

## Presentación del personaje al seleccionarlo: celebración una vez y luego reposo.
func _present() -> void:
	preview_anim = "celebrate"
	intro_until = show_t + float(Db.anim_info("celebrate").get("length", 1.5))


func _sign_ask(cid: String, cur: String) -> void:
	var pr := Save.sign_price(cid)
	var price := int(pr[cur])
	var cur_t := ("%d gemas" % price) if cur == "gems" else ("%s monedas" % _thousands(price))
	var have := int(Save.data[cur])
	var gift: Dictionary = Db.economy.get("recruit", {}).get("gift", {})
	_confirm("¿FICHAR A %s?" % Db.chars[cid]["name"], [
		"Pagas %s (tienes %s; te quedan %s)." % [cur_t, _thousands(have), _thousands(have - price)],
		"Regalo de bienvenida: %s." % _prize_text({"bag": gift}),
		"No se puede deshacer."], "FICHAR", func():
			if Save.sign_char(cid, cur):
				_reveal(cid, true)
			else:
				go("sign"))

func _surprise_ask() -> void:
	var sd := Save.surprise_def()
	var lines := ["Pagas %d gemas (tienes %d) y te llega UNO de estos personajes, al azar. Nunca uno que ya tengas." % [int(sd.get("gems", 100)), Save.gems()]]
	var odds := []
	for e in Save.surprise_pool():
		odds.append("%s (%s) %.1f %%" % [Db.chars[e["cid"]]["name"], _cat_name(e["cid"]), float(e["p"]) * 100.0])
	lines.append("PROBABILIDADES: " + " · ".join(odds))
	lines.append("Es más barato que el fichaje directo porque no eliges y no trae regalo de bienvenida. Fichar directo sigue igual.")
	_confirm("FICHAJE SORPRESA", lines, "PAGAR %d GEMAS" % int(sd.get("gems", 100)), func():
		var got := Save.surprise_recruit()
		if got != "":
			rec_sel = got
			_reveal(got, false)
		else:
			go("sign"), Color("#7a4cff"))

## Animación de fichaje (se puede saltar): posición → silueta con luz de su categoría → nombre letra a letra
## → pose y sonido → «¡FICHADO!» y CONTINUAR.
func _reveal(cid: String, gift: bool) -> void:
	rec_sel = cid
	go("sign")
	if page == null:
		return
	preview_anim = ""
	intro_until = -1.0
	var col := _cat_color(cid)
	var ov := Control.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(ov)
	rec_overlay = ov
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(dim)
	var pos_l := _label(str(Db.pos_profile(cid).get("name", "")).to_upper(), 64, col, f_big)
	pos_l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pos_l.position = Vector2(-400, 70)
	pos_l.custom_minimum_size = Vector2(800, 0)
	pos_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pos_l.modulate.a = 0.0
	ov.add_child(pos_l)
	var name_l := _label("", 96, WHITE, f_big)
	name_l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	name_l.position = Vector2(-400, -250)
	name_l.custom_minimum_size = Vector2(800, 0)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_constant_override("outline_size", 14)
	name_l.add_theme_color_override("font_outline_color", InkButton.INK)
	ov.add_child(name_l)
	var done_l := _label("¡FICHADO!", 72, ORANGE, f_big)
	done_l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	done_l.position = Vector2(-400, -150)
	done_l.custom_minimum_size = Vector2(800, 0)
	done_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	done_l.add_theme_constant_override("outline_size", 12)
	done_l.add_theme_color_override("font_outline_color", InkButton.INK)
	done_l.visible = false
	ov.add_child(done_l)
	var sub_l := _label(("Regalo de bienvenida: %s." % _prize_text({"bag": Db.economy.get("recruit", {}).get("gift", {})})) if gift else "Fichaje sorpresa.", 22, CYAN, f_semi)
	sub_l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sub_l.position = Vector2(-400, -66)
	sub_l.custom_minimum_size = Vector2(800, 0)
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_l.visible = false
	ov.add_child(sub_l)
	var fin := func():
		if rec_tween != null and rec_tween.is_valid():
			rec_tween.kill()
		_silhouette(false)
		dim.color.a = 0.25
		pos_l.modulate.a = 1.0
		name_l.text = str(Db.chars[cid]["name"])
		done_l.visible = true
		sub_l.visible = true
		if is_instance_valid(aura):
			aura.visible = true
	var cont := _button("CONTINUAR", func():
		if is_instance_valid(aura):
			aura.visible = false
		go("sign"), ORANGE, 26, 240)
	cont.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cont.position = Vector2(-290, -90)
	cont.alignment = HORIZONTAL_ALIGNMENT_CENTER
	cont.visible = false
	ov.add_child(cont)
	var skip := _button("SALTAR ›", func():
		fin.call()
		cont.visible = true
		preview_anim = "celebrate"
		intro_until = show_t + 0.01, PANEL, 22, 170)
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.position = Vector2(-220, 30)
	skip.name = "Skip"
	ov.add_child(skip)
	# luz de la categoría detrás de la silueta
	if is_instance_valid(aura):
		aura.position = Vector3(-1.2, dummy.H * 0.5 + 0.1, 5.75)
		(aura.material_override as ShaderMaterial).set_shader_parameter("tint", col)
		aura.visible = true
	_silhouette(true)
	Sfx.play("whoosh", -4.0)
	var nm := str(Db.chars[cid]["name"])
	rec_tween = create_tween()
	rec_tween.tween_property(pos_l, "modulate:a", 1.0, 0.5)
	rec_tween.tween_property(dim, "color:a", 0.55, 0.7)
	rec_tween.tween_interval(0.4)
	rec_tween.tween_callback(func():
		_silhouette(false)
		Sfx.play("slam", -6.0)
		_present())
	rec_tween.tween_property(dim, "color:a", 0.25, 0.4)
	for i in nm.length():
		var n2 := nm.substr(0, i + 1)
		rec_tween.tween_callback(func(): name_l.text = n2)
		rec_tween.tween_interval(0.09)
	rec_tween.tween_callback(func():
		Sfx.play("reward", -4.0)
		fin.call()
		cont.visible = true
		skip.visible = false)

## Silueta: el personaje negro (materiales guardados y repuestos después).
func _silhouette(on: bool) -> void:
	if dummy == null:
		return
	if on:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.02, 0.02, 0.03)
		sil_saved = {}
		for mi in dummy.find_children("*", "MeshInstance3D", true, false):
			sil_saved[mi] = mi.material_override
			mi.material_override = m
	else:
		for mi in sil_saved.keys():
			if is_instance_valid(mi):
				mi.material_override = sil_saved[mi]
		sil_saved = {}

# ------------------------------------------------------------------ (v0.17) INVENTARIO
var inv_sel := "drink_s"
var inv_target := ""

const ITEM_GLYPH := {"drink_s": "bolt", "drink_l": "bolt", "ball": "ball", "manual": "news"}

func _item_icon(parent: Control, id: String, sz: float) -> void:
	var it: Dictionary = Db.economy["items"][id]
	var col := Color(str(it.get("color", "#ffffff")))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(sz, sz)
	parent.add_child(holder)
	_painter(holder, Rect2(0, 0, sz, sz), func(cc):
		cc.draw_circle(Vector2(sz, sz) * 0.5, sz * 0.48, InkButton.INK)
		cc.draw_circle(Vector2(sz, sz) * 0.5, sz * 0.42, col)
		Glyph.draw_glyph(cc, ITEM_GLYPH.get(id, "star"), Vector2(sz, sz) * 0.5, sz * 0.26, Color("#fffaf0")))

func _page_inventory() -> void:
	var items: Array = Db.economy["items"].keys()
	if not inv_sel in items:
		inv_sel = items[0]
	var it: Dictionary = Db.economy["items"][inv_sel]
	var for_char: bool = it.has("char_xp")
	var p := _new_page()
	_header(p, "INVENTARIO")
	var ml := _money_line()
	ml.position = Vector2(48, 96)
	p.add_child(ml)
	# lista de objetos
	var lb := VBoxContainer.new()
	lb.position = Vector2(48, 136)
	lb.add_theme_constant_override("separation", 8)
	p.add_child(lb)
	for id in items:
		var iid: String = id
		var d: Dictionary = Db.economy["items"][id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_item_icon(row, id, 54)
		var b := _button("%s  ×%d\n%s" % [d["name"], Save.bag_count(id), str(d.get("rarity", "")).to_upper()], func():
			inv_sel = iid
			inv_target = ""
			go("inventory"), ORANGE if id == inv_sel else PANEL, 19, 330)
		b.custom_minimum_size = Vector2(330, 62)
		row.add_child(b)
		lb.add_child(row)
	var gb := _button("COMPRAR EN LA TIENDA", func(): go("shop"), PANEL, 18, 390)
	gb.custom_minimum_size = Vector2(392, 44)
	lb.add_child(gb)
	# detalle y objetivo
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style(0.9))
	box.position = Vector2(470, 120)
	box.custom_minimum_size = Vector2(760, 0)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	box.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_item_icon(top, inv_sel, 84)
	var tv := VBoxContainer.new()
	tv.add_child(_label(str(it["name"]), 36, Color(str(it.get("color", "#ffffff"))), f_big))
	tv.add_child(_label("%s · tienes %d · %s" % [str(it.get("rarity", "")).to_upper(), Save.bag_count(inv_sel), str(it["text"])], 19, WHITE, f_semi))
	top.add_child(tv)
	vb.add_child(top)
	# objetivo: personaje (bebidas) o habilidad equipada del personaje elegido (balones y manuales)
	var owned: Array = Db.char_ids(true).filter(func(c): return Save.is_unlocked(c))
	var cid: String = ward_cid if ward_cid in owned else Save.data["selected"]
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	for c in owned:
		var cc: String = c
		var b2 := _button(Db.chars[c]["name"], func():
			ward_cid = cc
			inv_target = ""
			go("inventory"), ORANGE if c == cid else PANEL, 18, 96)
		b2.custom_minimum_size = Vector2(96, 42)
		b2.alignment = HORIZONTAL_ALIGNMENT_CENTER
		hb.add_child(b2)
	vb.add_child(hb)
	var target := cid
	if for_char:
		var mx := Save.char_max_now(cid)
		vb.add_child(_label("%s · %s · NIVEL %d / %d%s" % [Db.chars[cid]["name"], Save.star_text(Save.star(cid)), Save.char_level(cid), Save.star_max_level(cid),
			("  (tope de cuenta: %d)" % Save.char_level_cap()) if Save.char_level_cap() < Save.star_max_level(cid) else ""], 21, CYAN, f_semi))
		var e = Save.data["char_xp"].get(cid, {})
		var cx := int(e.get("xp", 0)) if e is Dictionary else 0
		var lvl := Save.char_level(cid)
		vb.add_child(_bar(float(cx), float(300 + 100 * (lvl - 1)), 700, ORANGE))
		vb.add_child(_label(("%d / %d XP para el nivel %d" % [cx, 300 + 100 * (lvl - 1), lvl + 1]) if lvl < mx else "Al tope: sube de cuenta o ASCIENDE (PROGRESIÓN) para seguir.", 17, Color(WHITE, 0.75), f_semi))
	else:
		var eq := Save.loadout(cid)
		if not inv_target in eq:
			inv_target = eq[0] if not eq.is_empty() else ""
		target = inv_target
		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 6)
		for sid in eq:
			var ss: String = sid
			var b3 := _button("%s NV %d" % [str(Db.skills[sid]["name"]).to_upper(), Save.skill_level(sid)], func():
				inv_target = ss
				go("inventory"), ORANGE if sid == inv_target else PANEL, 17, 230)
			b3.custom_minimum_size = Vector2(230, 42)
			sh.add_child(b3)
		vb.add_child(sh)
		if target == "":
			vb.add_child(_label("Equipa habilidades a este personaje en HABILIDADES.", 18, Color(WHITE, 0.7), f_semi))
		else:
			var need := Save.skill_xp_need(target)
			vb.add_child(_bar(float(Save.skill_xp(target)), float(maxi(1, need)), 700, Color("#b45cff")))
			vb.add_child(_label(("%d / %d XP de habilidad para el nivel %d" % [Save.skill_xp(target), need, Save.skill_level(target) + 1]) if need > 0 else "Nivel máximo (3).", 17, Color(WHITE, 0.75), f_semi))
	var useful := Save.useful_count(inv_sel, target) if target != "" else 0
	var ub := HBoxContainer.new()
	ub.add_theme_constant_override("separation", 10)
	vb.add_child(ub)
	var counts := []
	if useful >= 1:
		counts.append(1)
	if useful > 1:
		counts.append(useful)
	for n in counts:
		var nn: int = n
		var b4 := _button("USAR 1" if n == 1 else "USAR %d (lo que sirve)" % n, func(): _use_ask(inv_sel, target, nn, for_char), ORANGE, 22, 240)
		b4.custom_minimum_size = Vector2(240, 50)
		b4.alignment = HORIZONTAL_ALIGNMENT_CENTER
		ub.add_child(b4)
	if useful <= 0:
		ub.add_child(_label("No se puede usar ahora (%s)." % ("no tienes" if Save.bag_count(inv_sel) <= 0 else "ya está al tope"), 18, Color(WHITE, 0.65), f_semi))
	vb.add_child(_wrap("Nunca se gasta un objeto que no sirve: si llegas al tope, se para. «Lo que sirve» usa solo los necesarios para llegar al tope.", 15, Color(WHITE, 0.55)))

func _use_ask(item: String, target: String, n: int, for_char: bool) -> void:
	var it: Dictionary = Db.economy["items"][item]
	var who: String = Db.chars[target]["name"] if for_char else str(Db.skills[target]["name"]).to_upper()
	var amount := int(it.get("char_xp", it.get("skill_xp", 0))) * n
	_confirm("¿USAR %d× %s?" % [n, it["name"]], ["En %s: +%s XP en total (se para si llega al tope)." % [who, _thousands(amount)],
		"Te quedarán %d." % maxi(0, Save.bag_count(item) - n)], "USAR", func():
			var r := Save.use_drink(item, target, n) if for_char else Save.use_skill_item(item, target, n)
			go("inventory")
			if not r.is_empty():
				Sfx.play("perfect", -8.0)
				_popup("HECHO", ["Usados: %d." % int(r["used"]), "Nivel %d → %d." % [int(r["level_before"]), int(r["level"])]]))

func _page_shop() -> void:
	var p := _new_page()
	_header(p, "TIENDA")
	var ml := _money_line()
	ml.position = Vector2(48, 112)
	p.add_child(ml)
	var cols := HBoxContainer.new()
	cols.position = Vector2(48, 150)
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	# 1) premio diario
	var st := Save.login_state()
	var c1 := _col(cols, "PREMIO DIARIO", 330)
	var days: Array = st["days"]
	var cur := int(st["index"])
	for i in days.size():
		var done: bool = i < cur or (i == cur and false)
		var mark := "HOY" if i == cur and st["can"] else ("SIGUIENTE" if i == cur else ("✓" if i < cur else ""))
		c1.add_child(_label("DÍA %d · %s  %s" % [i + 1, _prize_text(days[i]), mark], 17,
			ORANGE if i == cur else (Color(WHITE, 0.5) if done else WHITE), f_semi))
	var lb := _button("RECOGER", func():
		var r := Save.claim_login()
		if r.get("granted", false):
			Sfx.play("reward", -6.0)
		go("shop"), ORANGE, 22, 220)
	lb.custom_minimum_size = Vector2(220, 48)
	lb.disabled = not st["can"]
	c1.add_child(lb)
	c1.add_child(_wrap("Uno al día; si un día no entras, no pierdes el paso.", 15, Color(WHITE, 0.6)))
	# 2) objetos
	var c2 := _col(cols, "OBJETOS", 470)
	for id in ["drink_s", "drink_l", "ball", "manual"]:
		var it: Dictionary = Db.economy["items"][id]
		var iid: String = id
		c2.add_child(_label("%s · %s · tienes %d" % [it["name"], str(it.get("rarity", "")).to_upper(), Save.bag_count(id)], 20, Color(str(it.get("color", "#ffffff"))).lightened(0.3), f_txt))
		c2.add_child(_label(str(it["text"]), 16, Color(WHITE, 0.7), f_semi))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		for cur2 in ["coins", "gems"]:
			var cv: String = cur2
			var price := int(it["shop_" + cur2])
			var b := _button(("%s MONEDAS" % _thousands(price)) if cur2 == "coins" else ("%d GEMAS" % price), func():
				if Save.shop_buy(iid, cv):
					Sfx.play("ui_click", -4.0)
				go("shop"), ORANGE if cur2 == "coins" else Color("#1a8fb0"), 18, 190)
			b.custom_minimum_size = Vector2(190, 44)
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.disabled = int(Save.data[cur2]) < price
			hb.add_child(b)
		c2.add_child(hb)
	c2.add_child(_wrap("Úsalos en INVENTARIO: las bebidas suben el nivel de un personaje; balones y manuales, sus habilidades equipadas.", 15, Color(WHITE, 0.6)))
	# 3) cambio de gemas
	var ex: Dictionary = Db.economy.get("exchange", {})
	var c3 := _col(cols, "CAMBIO", 300)
	c3.add_child(_wrap("%d gemas → %s monedas. No hay cambio al revés." % [int(ex.get("gems", 10)), _thousands(int(ex.get("coins", 500)))], 17))
	var eb := _button("CAMBIAR", func():
		if Save.exchange_gems():
			Sfx.play("ui_click", -4.0)
		go("shop"), Color("#1a8fb0"), 22, 220)
	eb.custom_minimum_size = Vector2(220, 48)
	eb.disabled = Save.gems() < int(ex.get("gems", 10))
	c3.add_child(eb)
	c3.add_child(_label("DE DÓNDE SALEN LAS GEMAS", 18, ORANGE, f_txt))
	var gr: Dictionary = Db.economy.get("gems_rewards", {})
	for l in ["Subir de nivel de cuenta: %d" % int(gr.get("account_level", 0)),
			"Cada misión del día: %d" % int(gr.get("mission", 0)),
			"Logros: %s por nivel" % "/".join((gr.get("achievement_tiers", []) as Array).map(func(x): return str(int(x)))),
			"Desafío de carrera (1.ª vez): %d" % int(gr.get("career_first", 0)),
			"Premio diario: días 3 y 7"]:
		c3.add_child(_label("· " + l, 15, Color(WHITE, 0.75), f_semi))
	c3.add_child(_wrap("Sin compras con dinero real.", 15, CYAN))

func _page_progress() -> void:
	if ward_cid == "" or not Db.chars.has(ward_cid):
		ward_cid = Save.data["selected"]
	var cid := ward_cid
	var p := _new_page()
	_header(p, "PROGRESIÓN")
	_char_tabs(p, cid, func(c): ward_cid = c; go("progress"))
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 48
	sc.offset_top = 160
	sc.offset_right = -48
	sc.offset_bottom = -12
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	sc.add_child(cols)
	# 1) cuenta
	var pr: Dictionary = Save.data["profile"]
	var c1 := _col(cols, "CUENTA · NIVEL %d" % pr["level"], 330)
	c1.add_child(_label("%d / %d XP para el nivel %d" % [pr["xp"], Save.xp_for_next(pr["level"]), pr["level"] + 1], 18, Color(WHITE, 0.75), f_semi))
	c1.add_child(_wrap("Sube con todo lo que juegas (partidos, carrera y ejercicios). Es común a todos los personajes.", 17))
	c1.add_child(_label("EFECTO AHORA", 20, WHITE, f_txt))
	c1.add_child(_label("· +%d %% de monedas por partido" % int(round(Save.coin_bonus() * 100.0)), 18, CYAN, f_semi))
	c1.add_child(_wrap("+5 % por nivel desde el 2, como mucho +25 % (nivel 6). No cambia nada dentro de la cancha.", 16, Color(WHITE, 0.65)))
	# 2) personaje y talentos
	var lvl := Save.char_level(cid)
	var lmax := Save.star_max_level(cid)
	var c2 := _col(cols, "%s · NIVEL %d / %d" % [Db.chars[cid]["name"], lvl, lmax], 520)
	var e = Save.data["char_xp"].get(cid, {})
	var cx := int(e.get("xp", 0)) if e is Dictionary else 0
	c2.add_child(_label(("%d / %d XP para el nivel %d" % [cx, 300 + 100 * (lvl - 1), lvl + 1]) if lvl < lmax else "Nivel máximo de esta estrella: ASCIENDE para seguir", 18, Color(WHITE, 0.75), f_semi))
	if lvl < lmax and lvl >= Save.char_level_cap():
		c2.add_child(_label("Tope: el nivel de personaje no pasa del nivel de cuenta (%d)." % Save.char_level_cap(), 16, Color("#ffb21a"), f_semi))
	# (v0.17) estrellas 1-5 (ascender con monedas al llegar al nivel máximo de la estrella) y bebidas de XP
	if Save.is_unlocked(cid):
		var an := Save.ascend_need(cid)
		var SD := Save.stars_def()
		var grow := HBoxContainer.new()
		grow.add_theme_constant_override("separation", 8)
		var gl := _label("%s  (+%d a todo)" % [Save.star_text(Save.star(cid)), int(SD["bonus"][Save.star(cid) - 1])], 24, Color("#ffd23a"), f_txt)
		gl.custom_minimum_size = Vector2(300, 0)
		grow.add_child(gl)
		var tb := _button("ASCENDER", func():
			if Save.ascend(cid):
				Sfx.play("reward", -6.0)
			go("progress"), ORANGE, 20, 150)
		tb.custom_minimum_size = Vector2(150, 42)
		tb.disabled = not an["ok"]
		grow.add_child(tb)
		c2.add_child(grow)
		if Save.star(cid) < 5:
			var nx := Save.star(cid) + 1
			c2.add_child(_label("A %d estrellas (+%d a todo, nivel máx. %d): nivel %d · %s monedas%s" % [nx, int(SD["bonus"][nx - 1]), int(SD["max_level"][nx - 1]),
				int(an["level"]), _thousands(int(an["coins"])), ("  — " + str(an["why"])) if str(an.get("why", "")) != "" else ""], 15, Color(WHITE, 0.7), f_semi))
		c2.add_child(_label("Límite de progresión: estrellas + talentos suman como mucho un 12 % de cada atributo (y nunca más de 99).", 14, Color(WHITE, 0.55), f_semi))
		var drow := HBoxContainer.new()
		drow.add_theme_constant_override("separation", 8)
		for did in ["drink_s", "drink_l"]:
			var dd: String = did
			var it: Dictionary = Db.economy["items"][did]
			var db := _button("%s (%d)" % [("BEBIDA +%s XP" % _thousands(int(it["char_xp"]))), Save.bag_count(did)], func():
				if not Save.use_drink(dd, cid).is_empty():
					Sfx.play("perfect", -10.0)
				go("progress"), PANEL, 17, 200)
			db.custom_minimum_size = Vector2(200, 40)
			db.disabled = Save.bag_count(did) <= 0 or lvl >= Save.char_max_now(cid)
			drow.add_child(db)
		var ib := _button("INVENTARIO", func(): ward_cid = cid; go("inventory"), PANEL, 17, 120)
		ib.custom_minimum_size = Vector2(120, 40)
		drow.add_child(ib)
		c2.add_child(drow)
	else:
		c2.add_child(_label("Sin fichar: fíchalo en FICHAR para subirlo.", 17, Color(WHITE, 0.7), f_semi))
	var pts := Save.talent_points(cid)
	var spent := Save.talent_spent(cid)
	c2.add_child(_label("TALENTOS · %d de %d puntos usados" % [spent, pts], 22, ORANGE, f_txt))
	c2.add_child(_wrap("Un punto en los niveles de personaje 2, 4, 6 y 8. Cada talento tiene 2 rangos. Límites: +4 por atributo y nunca más de 99. La IA no tiene talentos.", 16, Color(WHITE, 0.7)))
	var bonus := Save.talent_bonus(cid)
	for t in Db.talents_for(cid):
		var r := Save.talent_rank(cid, t["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var tl := _label("%s  %d/2" % [str(t["name"]).to_upper(), r], 22, WHITE if r > 0 else Color(WHITE, 0.8), f_txt)
		tl.custom_minimum_size = Vector2(300, 0)
		row.add_child(tl)
		var tid: String = t["id"]
		var add := _button("+1 RANGO", func():
			if Save.add_talent(cid, tid):
				Sfx.play("perfect", -10.0)
			go("progress"), ORANGE, 20, 150)
		add.custom_minimum_size = Vector2(150, 42)
		add.disabled = not Save.can_add_talent(cid, tid)
		row.add_child(add)
		c2.add_child(row)
		for k in t["per_rank"].keys():
			var basev := int(Db.chars[cid]["attr"].get(k, 50))
			var now := basev + int(bonus.get(k, 0))
			var nxt := mini(now + int(t["per_rank"][k]), mini(99, basev + int(Db.talents_doc.get("cap_per_attr", 4))))
			var txt := "· +%d %s por rango: %d → %d" % [int(t["per_rank"][k]), Db.ATTR_SHORT.get(k, k), now, nxt]
			var m0 := Db.attr_meaning(k, now / 100.0)
			var m1 := Db.attr_meaning(k, nxt / 100.0)
			if m0 != "":
				txt += "  (" + m0 + (" → " + m1.split(": ")[1] if m1 != m0 and ": " in m1 else "") + ")"
			c2.add_child(_label(txt, 16, CYAN if r > 0 else Color(WHITE, 0.7), f_semi))
	var rb := _button("REINICIAR TALENTOS (gratis)", func(): Save.reset_talents(cid); go("progress"), PANEL, 18, 300)
	rb.custom_minimum_size = Vector2(300, 42)
	rb.disabled = spent == 0
	c2.add_child(rb)
	# 3) habilidades
	var c3 := _col(cols, "HABILIDADES", 330)
	c3.add_child(_wrap("Cada habilidad tiene nivel 1 a 3 y se mejora con monedas (150 y 300). Se equipan 3 por personaje.", 16, Color(WHITE, 0.7)))
	for id in Save.loadout(cid):
		var lv := Save.skill_level(id)
		c3.add_child(_label("%s · NV %d" % [str(Db.skills[id]["name"]).to_upper(), lv], 20, WHITE, f_txt))
		for line in Db.skill_effects_text(id, lv):
			c3.add_child(_label("· " + line, 16, CYAN, f_semi))
	var gb := _button("VER HABILIDADES", func(): go("skills"), PANEL, 20, 260)
	gb.custom_minimum_size = Vector2(260, 44)
	c3.add_child(gb)


func _page_profile() -> void:
	var p := _new_page()
	_header(p, "PERFIL")
	var pr: Dictionary = Save.data["profile"]
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style())
	box.position = Vector2(48, 120)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	box.add_child(vb)
	vb.add_child(_label("NIVEL %d" % pr["level"], 48, ORANGE, f_big))
	var nxt := Save.xp_for_next(pr["level"])
	var bar := ProgressBar.new()
	bar.max_value = nxt
	bar.value = pr["xp"]
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(420, 14)
	var fg := StyleBoxFlat.new()
	fg.bg_color = ORANGE
	bar.add_theme_stylebox_override("fill", fg)
	vb.add_child(bar)
	vb.add_child(_label("%d / %d XP para el nivel %d" % [pr["xp"], nxt, pr["level"] + 1], 20, Color(WHITE, 0.7), f_semi))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	vb.add_child(g)
	var pct := "—" if pr["fga"] == 0 else "%d%%" % int(round(100.0 * pr["fgm"] / pr["fga"]))
	for row in [["PARTIDOS", pr["games"]], ["VICTORIAS", pr["wins"]], ["PUNTOS", pr["points"]], ["ASISTENCIAS", pr["assists"]],
			["REBOTES", pr["rebounds"]], ["ROBOS", pr["steals"]], ["TAPONES", pr["blocks"]], ["% TIRO", pct]]:
		g.add_child(_label(row[0], 24, Color(WHITE, 0.7), f_semi))
		g.add_child(_label(str(row[1]), 24, WHITE, f_big))
	var tr: Dictionary = Save.data["training"]
	vb.add_child(_label("Entrenamiento: %d de %d · %d perfectos" % [tr["makes"], tr["attempts"], tr["perfects"]], 20, CYAN, f_semi))
	_profile_history(p)

## (v0.22) Columna derecha del perfil: récords y los últimos 30 partidos.
func _profile_history(p: Control) -> void:
	var vs := get_viewport().get_visible_rect().size
	var h: Array = Save.data.get("history", [])
	var box := PanelContainer.new()
	box.name = "ProfileHistory"
	box.add_theme_stylebox_override("panel", _panel_style(0.88))
	box.position = Vector2(560, 112)
	box.size = Vector2(maxf(420.0, vs.x - 560 - 40), vs.y - 112 - 16)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	box.add_child(vb)
	# récords sacados del historial y del guardado
	var best := {}
	var mvps := 0
	var by_char := {}
	for e in h:
		if not e is Dictionary:
			continue
		if best.is_empty() or int(e.get("pts", 0)) > int(best.get("pts", 0)):
			best = e
		if bool(e.get("mvp", false)):
			mvps += 1
		var cid := str(e.get("cid", ""))
		by_char[cid] = int(by_char.get(cid, 0)) + 1
	var fav := ""
	for k in by_char.keys():
		if fav == "" or int(by_char[k]) > int(by_char[fav]):
			fav = k
	var cels := 0
	for sid in Db.skills.keys():
		if str(Db.skills[sid].get("activation", "")) == "estetica" and Save.skill_unlocked(sid):
			cels += 1
	vb.add_child(_label("RÉCORDS", 28, ORANGE, f_big))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	vb.add_child(g)
	var fav_txt := "—" if fav == "" else "%s (%d partidos)" % [str(Db.chars.get(fav, {}).get("name", fav)), int(by_char[fav])]
	var best_txt := "—" if best.is_empty() else "%d puntos · %s · %s" % [int(best.get("pts", 0)), str(best.get("mode", "")), str(best.get("date", ""))]
	for row in [["MEJOR PARTIDO", best_txt], ["MVP", "%d de los últimos %d" % [mvps, h.size()]], ["FAVORITO", fav_txt],
			["RIOT PASS", "nivel %d de %d" % [Save.pass_tier(), Save.pass_tiers().size()]], ["CELEBRACIONES", str(cels)]]:
		g.add_child(_label(row[0], 18, Color(WHITE, 0.65), f_semi))
		g.add_child(_label(str(row[1]), 18, WHITE, f_txt))
	vb.add_child(_label("HISTORIAL · últimos %d partidos" % h.size(), 24, CYAN, f_big))
	if h.is_empty():
		vb.add_child(_wrap("Todavía no hay partidos guardados. Aquí aparecerán los 30 últimos: modo, rival, marcador, tus números y si fuiste MVP.", 17, Color(WHITE, 0.7)))
		return
	var sc := ScrollContainer.new()
	sc.name = "HistoryScroll"
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)
	for e in h:
		if not e is Dictionary:
			continue
		var won := bool(e.get("won", false))
		var sco: Array = e.get("score", [0, 0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var wl := _label("V" if won else "D", 22, Color("#2fbf5a") if won else Color("#ff4d4d"), f_big)
		wl.custom_minimum_size = Vector2(26, 0)
		row.add_child(wl)
		var mid := VBoxContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.add_theme_constant_override("separation", 0)
		row.add_child(mid)
		var cname := str(Db.chars.get(str(e.get("cid", "")), {}).get("name", e.get("cid", "")))
		mid.add_child(_label("%s · %dx%d · %s  %d-%d  vs %s" % [str(e.get("mode", "")), int(e.get("fmt", 3)), int(e.get("fmt", 3)), cname,
			int(sco[0]) if sco.size() > 0 else 0, int(sco[1]) if sco.size() > 1 else 0, str(e.get("rival", ""))], 17, WHITE, f_txt))
		mid.add_child(_label("%s · %d PTS · %d REB · %d AST · %d ROB · %d TAP%s" % [str(e.get("date", "")), int(e.get("pts", 0)), int(e.get("reb", 0)),
			int(e.get("ast", 0)), int(e.get("stl", 0)), int(e.get("blk", 0)), "  ★ MVP" if bool(e.get("mvp", false)) else ""], 15, Color(WHITE, 0.62), f_semi))

func _pass_pending() -> int:
	var n := 0
	for i in range(1, Save.pass_tier() + 1):
		if Save.pass_can_claim(i):
			n += 1
	return n

## (v0.22) RIOT PASS: pase de temporada GRATIS. Se llena con la misma XP que ganas jugando.
func _page_riotpass() -> void:
	var p := _new_page()
	_header(p, "RIOT PASS")
	var vs := get_viewport().get_visible_rect().size
	var pd := Save.pass_def()
	var tiers := Save.pass_tiers()
	var tier := Save.pass_tier()
	var pg := Save.pass_progress()
	var sub := _label(str(pd.get("name", "TEMPORADA 1")) + " · GRATIS: no hay pase de pago ni compras", 22, Color("#ffd35c"), f_big)
	sub.position = Vector2(420, 30)
	p.add_child(sub)
	if quest_msg != "":
		var qm := _label(quest_msg, 20, Color("#7dff9a"), f_big)
		qm.name = "PassMsg"
		qm.position = Vector2(420, 62)
		p.add_child(qm)
		quest_msg = ""
	# barra del nivel actual
	var top := _painter(p, Rect2(48, 104, vs.x - 96, 70), func(cc):
		cc.draw_rect(Rect2(0, 0, vs.x - 96, 70), Color(InkButton.INK, 0.7))
		cc.draw_string(f_big, Vector2(16, 44), "NIVEL %d / %d" % [tier, tiers.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 34, WHITE)
		var bx := 280.0
		var bw := minf(520.0, vs.x - 96 - bx - 300)
		cc.draw_rect(Rect2(bx, 26, bw, 18), Color(WHITE, 0.15))
		cc.draw_rect(Rect2(bx, 26, bw * float(pg.x) / maxf(1.0, float(pg.y)), 18), ORANGE)
		var t := "COMPLETO" if tier >= tiers.size() else "%d / %d XP para el nivel %d" % [pg.x, pg.y, tier + 1]
		cc.draw_string(f_semi, Vector2(bx + bw + 16, 42), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(WHITE, 0.75)))
	top.name = "PassTop"
	var pend := _pass_pending()
	if pend > 0:
		var all := _button("RECOGER TODO (%d)" % pend, func():
			var got := 0
			for i in range(1, Save.pass_tier() + 1):
				if Save.pass_can_claim(i):
					Save.pass_claim(i)
					got += 1
			Sfx.play("reward", -4.0)
			quest_msg = "RECOGIDOS %d NIVELES" % got
			go("riotpass"), Color("#2fbf5a"), 20, 240)
		all.name = "PassClaimAll"
		all.position = Vector2(vs.x - 48 - 250, 114)
		all.size = Vector2(240, 50)
		p.add_child(all)
	# fila de niveles con desplazamiento horizontal
	var sc := ScrollContainer.new()
	sc.name = "PassScroll"
	sc.position = Vector2(48, 186)
	sc.size = Vector2(vs.x - 96, 262)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sc.add_child(row)
	for i in tiers.size():
		var n := i + 1
		var t: Dictionary = tiers[i]
		var reached := n <= tier
		var claimed := Save.pass_claimed(n)
		var special := t.has("skill") or n % 10 == 0
		var card := PanelContainer.new()
		card.name = "Tier_%d" % n
		var sb := _panel_style(0.92)
		sb.bg_color = Color("#3a2a12") if special else Color(ASPHALT, 0.92)
		if reached and not claimed:
			sb.border_color = Color("#2fbf5a")
			sb.set_border_width_all(3)
		elif special:
			sb.border_color = Color("#ffb21a")
			sb.set_border_width_all(2)
		card.add_theme_stylebox_override("panel", sb)
		card.custom_minimum_size = Vector2(150, 250)
		row.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)
		vb.add_child(_label("NIVEL %d" % n, 24, ORANGE if reached else Color(WHITE, 0.5), f_big))
		var gk := "coin"
		if t.has("skill"):
			gk = "star"
		elif int(t.get("gems", 0)) > 0:
			gk = "gem"
		elif not (t.get("bag", {}) as Dictionary).is_empty():
			gk = "bag"
		var ic := _painter(vb, Rect2(0, 0, 130, 56), func(cc):
			Glyph.draw_glyph(cc, gk, Vector2(65, 28), 24, Color("#ffd35c") if special else Color(WHITE, 0.85)))
		ic.custom_minimum_size = Vector2(130, 56)
		var rl := _label(Save.pass_reward_text(t), 16, WHITE if reached else Color(WHITE, 0.6), f_semi)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD
		rl.custom_minimum_size = Vector2(130, 70)
		vb.add_child(rl)
		if claimed:
			vb.add_child(_label("✓ RECOGIDO", 18, Color("#7dff9a"), f_big))
		elif reached:
			var nn := n
			var cb := _button("RECOGER", func():
				var res := Save.pass_claim(nn)
				Sfx.play("reward", -4.0)
				quest_msg = "NIVEL %d: %s" % [nn, Save.pass_reward_text(Save.pass_tiers()[nn - 1])]
				if res.has("skill"):
					quest_msg += " · equípala en HABILIDADES"
				go("riotpass"), Color("#2fbf5a"), 18, 130)
			cb.name = "Claim_%d" % n
			cb.custom_minimum_size = Vector2(130, 44)
			vb.add_child(cb)
		else:
			vb.add_child(_label("🔒 %d XP" % (n * int(pd.get("xp_per_tier", 350))), 16, Color(WHITE, 0.45), f_semi))
	# lleva la fila al primer nivel pendiente
	var first := clampi(tier - 1, 0, maxi(0, tiers.size() - 1))
	for i in range(1, tier + 1):
		if Save.pass_can_claim(i):
			first = i - 1
			break
	sc.set_deferred("scroll_horizontal", int(first * 160))
	var info := _wrap("Cómo se llena: con la misma experiencia de cuenta que ganas en cualquier partido, desafío, ejercicio o misión (%d XP por nivel). Todo es gratis y local; no hay versión de pago, ni compras, ni temporada en línea. Las celebraciones de los niveles 5, 15 y 25 se equipan en HABILIDADES." % int(pd.get("xp_per_tier", 350)), 17, Color(WHITE, 0.72))
	info.position = Vector2(48, 456)
	info.size = Vector2(vs.x - 96, 60)
	p.add_child(info)

# ------------------------------------------------------------------ misiones y logros (v0.11)


func _claim_msg(res: Dictionary) -> void:
	if not res.get("granted", false):
		quest_msg = ""
		return
	Sfx.play("reward", -4.0)
	quest_msg = "RECOGIDO: " + _reward_text(res)
	var acc: Dictionary = res.get("account", {})
	if int(acc.get("levels", 0)) > 0:
		quest_msg += " · ¡NIVEL %d!" % int(Save.data["profile"]["level"])

func _page_missions() -> void:
	var p := _new_page()
	_header(p, "MISIONES")
	if quest_msg != "":
		var qm := _label(quest_msg, 22, Color("#7dff9a"), f_big)
		qm.position = Vector2(420, 44)
		p.add_child(qm)
		quest_msg = ""
	var cols := HBoxContainer.new()
	cols.set_anchors_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 48
	cols.offset_top = 112
	cols.offset_right = -48
	cols.offset_bottom = -12
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	# 1) misiones de hoy
	var c1 := _col(cols, "MISIONES DE HOY", 470)
	c1.add_child(_wrap("Cambian cada día (fecha del móvil). Cuentan los partidos, la carrera y los ejercicios. Recoge la recompensa a mano.", 16, Color(WHITE, 0.7)))
	for m in Quests.daily():
		var d: Dictionary = m["def"]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		c1.add_child(row)
		var top := HBoxContainer.new()
		row.add_child(top)
		var tl := _label(("✓ " if m["claimed"] else "") + str(d["text"]), 20, Color(WHITE, 0.55) if m["claimed"] else WHITE, f_txt)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD
		top.add_child(tl)
		top.add_child(_label("%d / %d" % [m["cur"], m["goal"]], 20, CYAN, f_big))
		row.add_child(_bar(m["cur"], m["goal"], 420, Color("#2fbf5a") if m["done"] else ORANGE))
		var bot := HBoxContainer.new()
		row.add_child(bot)
		var rl := _label(_reward_text(d.get("reward", {})), 17, Color("#ffd35c"), f_semi)
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bot.add_child(rl)
		if m["done"] and not m["claimed"]:
			var id: String = d["id"]
			var cb := _button("RECOGER", func(): _claim_msg(Quests.claim_mission(id)); go("missions"), Color("#2fbf5a"), 18, 130)
			cb.custom_minimum_size = Vector2(130, 40)
			bot.add_child(cb)
		var sep := HSeparator.new()
		sep.add_theme_constant_override("separation", 8)
		c1.add_child(sep)
	c1.add_child(_label("Misiones cumplidas en total: %d" % int(Save.data["stats"].get("missions_done", 0)), 17, Color(WHITE, 0.6), f_semi))
	# 2) logros (con desplazamiento)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style(0.88))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(box)
	var outer := VBoxContainer.new()
	box.add_child(outer)
	var got := 0
	var total := 0
	for a in Db.missions_doc.get("achievements", []):
		var s := Quests.achievement_state(a["id"])
		got += int(s["claimed"])
		total += int(s["max"])
	outer.add_child(_label("LOGROS · %d / %d niveles" % [got, total], 28, ORANGE, f_big))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	var rw: Array = Db.missions_doc.get("tier_rewards", [])
	for a in Db.missions_doc.get("achievements", []):
		var s := Quests.achievement_state(a["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		# niveles: dorado = recogido, verde = alcanzado sin recoger, hueco = falta
		var nc := int(s["claimed"])
		var nr := int(s["reached"])
		var nm := int(s["max"])
		var tw := _painter(row, Rect2(0, 0, 76, 30), func(cc):
			for k in nm:
				var ctr := Vector2(13 + k * 25, 15)
				if k < nc:
					Glyph.draw_glyph(cc, "star", ctr, 11, Color("#ffd35c"))
				elif k < nr:
					cc.draw_circle(ctr, 9, Color("#2fbf5a"))
				else:
					cc.draw_arc(ctr, 8, 0, TAU, 20, Color(WHITE, 0.35), 2.0))
		tw.custom_minimum_size = Vector2(76, 30)
		tw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var mid := VBoxContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.add_theme_constant_override("separation", 2)
		row.add_child(mid)
		var lvl: String = ["", " I", " II", " III"][clampi(int(s["claimed"]), 0, 3)]
		mid.add_child(_label(str(a["name"]) + lvl, 21, WHITE, f_big))
		var full := int(s["reached"]) >= int(s["max"])
		var goal := int(s["next"])
		var txt := str(a["text"]).replace("{n}", str(goal))
		mid.add_child(_label(("COMPLETO · " if full and int(s["claimed"]) >= int(s["max"]) else "") + txt + ("" if full else "  (%d / %d)" % [mini(int(s["cur"]), goal), goal]), 16, Color(WHITE, 0.7), f_semi))
		if not full:
			mid.add_child(_bar(int(s["cur"]), goal, 300, ORANGE))
		if int(s["claimed"]) < int(s["reached"]):
			var id2: String = a["id"]
			var r2: Dictionary = rw[mini(int(s["claimed"]), rw.size() - 1)] if not rw.is_empty() else {}
			var cb2 := _button("RECOGER", func(): _claim_msg(Quests.claim_achievement(id2)); go("missions"), Color("#2fbf5a"), 18, 130)
			cb2.custom_minimum_size = Vector2(130, 40)
			cb2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cb2.tooltip_text = _reward_text(r2)
			row.add_child(cb2)

func _page_settings() -> void:
	var p := _new_page()
	_header(p, "AJUSTES")
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 48
	sc.offset_top = 116
	sc.offset_right = -48
	sc.offset_bottom = -16
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style())
	sc.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)
	vb.add_child(_choice("CONTROL", "control", [["single", "MI PERSONAJE"], ["team", "EQUIPO"]]))
	vb.add_child(_label("Mi personaje: controlas al mismo jugador todo el partido. Equipo: el control pasa al que tiene el balón.", 17, Color(WHITE, 0.65), f_semi))
	vb.add_child(_choice("JOYSTICK", "joystick", [["floating", "FLOTANTE"], ["fixed", "FIJO"]]))
	vb.add_child(_choice("MANO", "lefty", [[false, "DIESTRO"], [true, "ZURDO"]]))
	vb.add_child(_label("Zurdo: el joystick pasa a la derecha y los botones a la izquierda.", 17, Color(WHITE, 0.65), f_semi))
	vb.add_child(_slider("SENSIBILIDAD JOYSTICK", "stick_sens", 0.6, 1.6, 0.05))
	vb.add_child(_slider("ZONA MUERTA", "deadzone", 0.0, 0.5, 0.01))
	vb.add_child(_slider("TAMAÑO INTERFAZ", "ui_scale", 0.7, 1.4, 0.05))
	vb.add_child(_slider("TAMAÑO BOTONES", "button_size", 0.7, 1.5, 0.05))
	vb.add_child(_slider("OPACIDAD BOTONES", "opacity", 0.2, 1.0, 0.05))
	vb.add_child(_choice("MEDIDOR DE TIRO", "meter", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_choice("RUEDA DE REGATES", "drib_wheel", [["always", "SIEMPRE"], ["training", "ENTRENAMIENTO"], ["never", "NUNCA"]]))
	vb.add_child(_label("Con balón, los iconos alrededor del joystick dicen qué regate sale en cada dirección; bajo REGATE se ve el que saldría ahora.", 17, Color(WHITE, 0.65), f_semi))
	vb.add_child(_choice("ARCO DE DEFENSA", "guard_arc", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_label("En defensa, un arco delante del rival que marcas: verde si estás bien colocado (entre él y el aro, a 0,8–1,7 m), rojo si no. Solo se oculta el dibujo: el efecto sigue.", 17, Color(WHITE, 0.65), f_semi))
	vb.add_child(_choice("VIBRACIÓN", "vibration", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_label("En mates, tapones y robos. Solo vibra donde el sistema lo permite (Safari en iPhone no lo permite).", 17, Color(WHITE, 0.65), f_semi))
	var rb := _button("RESTAURAR CONTROLES", func():
		Save.reset_controls()
		go("settings"), PANEL, 22, 320)
	vb.add_child(rb)
	vb.add_child(_choice("CÁMARA", "camera", [["near", "CERCA"], ["normal", "NORMAL"], ["far", "LEJOS"]]))
	vb.add_child(_label("Distancia de la cámara del partido. Si el balón o tu jugador se salen de la imagen, se aleja sola igual.", 17, Color(WHITE, 0.65), f_semi))
	vb.add_child(_choice("EFECTOS", "fx", [["low", "BAJOS"], ["normal", "NORMALES"], ["high", "ALTOS"]]))
	vb.add_child(_label("Chispas y anillos en mates, triples, tiros perfectos, tapones y robos. BAJOS: menos chispas y sin anillos.", 17, Color(WHITE, 0.65), f_semi))
	vb.add_child(_choice("SACUDIDA CÁMARA", "shake", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_choice("CALIDAD", "quality", [["low", "BAJA"], ["medium", "MEDIA"], ["high", "ALTA"]]))
	vb.add_child(_slider("VOLUMEN", "sfx", 0.0, 1.0, 0.05))
	vb.add_child(_slider("MÚSICA", "music", 0.0, 1.0, 0.05))
	vb.add_child(_choice("REPETICIONES", "replays", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_label("Repetición a cámara lenta de los mates (toca la pantalla para saltarla). La música es propia, generada para el juego.", 17, Color(WHITE, 0.65), f_semi))
	vb.add_child(_choice("PÚBLICO", "crowd", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_label("Los 4 botones no se mueven; su función cambia según la situación (el botón parpadea al cambiar):", 18, Color(WHITE, 0.8), f_semi))
	vb.add_child(_label("Con balón: TIRAR (toque = finta, mantener = tiro) · PASAR · REGATE + dirección del joystick (o ESPALDAS cerca de la zona) · SPRINT", 18, Color(WHITE, 0.7), f_semi))
	vb.add_child(_label("Sin balón: PEDIR · PANTALLA · CORTE · SPRINT · En defensa: TAPÓN · DEFENSA (mantener) · ROBAR · SPRINT", 18, Color(WHITE, 0.7), f_semi))
	vb.add_child(_label("Teclado: WASD · Espacio/J botón 1 · K botón 2 · L botón 3 · Shift sprint · Esc pausa. Mando: A · B · X · RB.", 18, Color(WHITE, 0.7), f_semi))


## (v0.15) Línea bajo el selector de cancha: nombre y ambiente.
func _court_line() -> String:
	var c: Dictionary = Db.court_def(str(Save.setting("court")))
	return "%s · %s · mismas medidas y reglas en todas las canchas" % [str(c.get("name", "")), str(c.get("sub", ""))]

## (v0.15) Cambia el escenario de fondo del menú por otra cancha.
func _set_world(id: String) -> void:
	if world != null and world.court_id == id:
		return
	if world != null:
		remove_child(world)      # fuera ya: dos WorldEnvironment a la vez no valen
		world.queue_free()
	world = CourtWorld.new(id)
	add_child(world)
