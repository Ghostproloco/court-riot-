## Menú principal sobre la cancha: tu personaje bota el balón al fondo.
## Páginas: principal, jugar, personajes, habilidades, personalización (pendiente), perfil y ajustes.
class_name MainMenu
extends Node3D

const ORANGE := Color("#ff6a1a")
const CYAN := Color("#16c6d8")
const WHITE := Color("#f2ede4")
const ASPHALT := Color("#1d1f24")
const PANEL := Color("#2a2d33")

const ATTR_NAMES := {"speed": "VELOCIDAD", "handling": "MANEJO", "passing": "PASE", "three": "TRIPLE", "mid": "MEDIA DIST.",
	"finish": "BANDEJA", "dunk": "MATE", "steal": "ROBO", "block": "TAPÓN", "rebound": "REBOTE", "strength": "FUERZA",
	"jump": "SALTO", "stamina": "AGUANTE"}

var start_page := "main"
var ui: CanvasLayer
var page: Control
var f_big: Font
var f_txt: Font
var f_semi: Font
var dummy: Player
var ball: Ball
var cam: Camera3D
var show_t := 0.0
var preview_anim := ""      # animación de vista previa de una habilidad (personaje del fondo)
var skill_sel := ""

func _ready() -> void:
	f_big = load("res://assets/fonts/Anton-Regular.ttf")
	f_txt = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
	f_semi = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
	add_child(CourtWorld.new())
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

func _build_showcase() -> void:
	if dummy != null:
		dummy.queue_free()
	dummy = Player.new()
	dummy.setup(null, 0, 0, Save.data["selected"])
	dummy.position = Vector3(-1.2, 0, 6.0)
	dummy.yaw = 0.35
	dummy.has_ball = true
	add_child(dummy)
	var v := PlayerVisual.new()
	dummy.add_child(v)
	v.setup(dummy)
	dummy.visual = v
	dummy.rotation.y = dummy.yaw
	if ball == null:
		ball = Ball.new()
		add_child(ball)
		ball.build_visual()
		ball.state = Ball.S.HELD
		ball.use_visual_override = true

func _process(dt: float) -> void:
	show_t += dt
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
	var a := show_t * 0.08
	cam.position = Vector3(-1.2 + sin(a) * 1.2 + 1.6, 1.6, 6.0 + 4.2)
	var tx := -1.25 if preview_anim != "" else -0.2
	cam.look_at(Vector3(tx, 1.15, 6.0), Vector3.UP)

# ------------------------------------------------------------------ ayudas de interfaz

func _label(t: String, size: int, col := WHITE, font: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font if font != null else f_txt)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _button(t: String, cb: Callable, bg := PANEL, size := 30, min_w := 320.0) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", f_big)
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(min_w, 66)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		if st == "hover" or st == "focus":
			sb.bg_color = bg.lightened(0.1)
		elif st == "pressed":
			sb.bg_color = bg.lightened(0.22)
		elif st == "disabled":
			sb.bg_color = Color(bg, 0.45)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 20
		sb.content_margin_right = 20
		sb.skew = Vector2(-0.12, 0)
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, WHITE)
	b.add_theme_color_override("font_disabled_color", Color(WHITE, 0.4))
	b.pressed.connect(func(): Sfx.play("ui_click", -6.0); cb.call())
	return b

func _panel_style(alpha := 0.86) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ASPHALT, alpha)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb

func _new_page() -> Control:
	if page != null:
		page.queue_free()
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(page)
	# área segura (muesca del móvil)
	var sa := DisplayServer.get_display_safe_area()
	var ws := DisplayServer.window_get_size()
	var vs := get_viewport().get_visible_rect().size
	if sa.size.x > 0 and ws.x > 0:
		var k := vs.x / float(ws.x)
		page.offset_left = sa.position.x * k
		page.offset_right = -(ws.x - sa.end.x) * k
	return page

func _header(p: Control, title: String, back := true) -> void:
	var t := _label(title, 58, WHITE, f_big)
	t.position = Vector2(48, 24)
	p.add_child(t)
	if back:
		var b := _button("‹ VOLVER", func(): go("main"), PANEL, 24, 170)
		b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		b.position = Vector2(-220, 34)
		p.add_child(b)

func go(name: String) -> void:
	preview_anim = ""
	match name:
		"main": _page_main()
		"play": _page_play()
		"chars": _page_chars()
		"skills": _page_skills()
		"train": _page_train()
		"custom": _page_custom()
		"profile": _page_profile()
		"settings": _page_settings()
		_: _page_main()

func _app():
	return get_tree().get_first_node_in_group("app")

# ------------------------------------------------------------------ páginas

func _page_main() -> void:
	var p := _new_page()
	var logo := _label("COURT", 108, WHITE, f_big)
	logo.position = Vector2(56, 22)
	p.add_child(logo)
	var logo2 := _label("RIOT", 108, ORANGE, f_big)
	logo2.position = Vector2(56, 122)
	p.add_child(logo2)
	var sub := _label("3 CONTRA 3 · CANCHA BLOCK 7", 22, CYAN, f_semi)
	sub.position = Vector2(62, 252)
	p.add_child(sub)
	var vb := VBoxContainer.new()
	vb.position = Vector2(56, 300)
	vb.add_theme_constant_override("separation", 6)
	p.add_child(vb)
	vb.add_child(_button("JUGAR", func(): go("play"), ORANGE, 34))
	vb.add_child(_button("ENTRENAMIENTO", func(): go("train")))
	vb.add_child(_button("PERSONAJES", func(): go("chars")))
	vb.add_child(_button("HABILIDADES", func(): go("skills")))
	vb.add_child(_button("PERFIL", func(): go("profile")))
	vb.add_child(_button("AJUSTES", func(): go("settings")))
	var c: Dictionary = Db.chars[Save.data["selected"]]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel_style(0.7))
	card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	card.position = Vector2(-330, -128)
	card.custom_minimum_size = Vector2(290, 0)
	p.add_child(card)
	var cv := VBoxContainer.new()
	card.add_child(cv)
	cv.add_child(_label("%s  #%s" % [c["name"], c["number"]], 38, ORANGE, f_big))
	var prof: Dictionary = Save.data["profile"]
	var pos: Dictionary = Db.pos_profile(Save.data["selected"])
	cv.add_child(_label("%s · NIVEL %d" % [str(pos.get("name", c["role"])).to_upper(), Save.char_level(Save.data["selected"])], 22, WHITE, f_semi))
	cv.add_child(_label("MONEDAS %d · CUENTA NIVEL %d" % [int(Save.data["coins"]), prof["level"]], 18, CYAN, f_semi))
	var ver := _label("v0.1 · prototipo", 16, Color(WHITE, 0.5), f_semi)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(58, -34)
	p.add_child(ver)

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
	vb.add_child(_choice("FORMATO", "format", [[1, "1 VS 1"], [2, "2 VS 2"], [3, "3 VS 3"]]))
	vb.add_child(_choice("DIFICULTAD", "difficulty", [["easy", "FÁCIL"], ["normal", "NORMAL"], ["hard", "DIFÍCIL"]]))
	vb.add_child(_choice("TIEMPO", "minutes", [[2, "2 MIN"], [3, "3 MIN"], [5, "5 MIN"]]))
	vb.add_child(_choice("GANA QUIEN LLEGA A", "target", [[11, "11"], [15, "15"], [21, "21"]]))
	var rules := _label("Reglas de la casa (configurables): canasta de 2 o de 3 (fuera del arco), posesión de 12 s; tras robo o\nrebote defensivo hay que sacar el balón fuera del arco; empate al final: gana la siguiente canasta.", 19, Color(WHITE, 0.75), f_semi)
	vb.add_child(rules)
	var go_b := _button("EMPEZAR", func(): _app().start_match({"mode": "match"}), ORANGE, 36)
	vb.add_child(go_b)

## Fila de opciones que guarda un ajuste al pulsarlas.
func _choice(title: String, key: String, opts: Array) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var l := _label(title, 24, Color(WHITE, 0.8), f_txt)
	l.custom_minimum_size = Vector2(240, 0)
	hb.add_child(l)
	var buttons := []
	for o in opts:
		var val = o[0]
		var b := _button(o[1], func(): pass, PANEL, 24, 120)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.toggle_mode = true
		buttons.append(b)
		hb.add_child(b)
	for i in opts.size():
		var val = opts[i][0]
		var b: Button = buttons[i]
		b.button_pressed = Save.setting(key) == val
		_tint(b, b.button_pressed)
		b.pressed.connect(func():
			Save.set_setting(key, val)
			for j in buttons.size():
				buttons[j].button_pressed = j == i
				_tint(buttons[j], j == i))
	return hb

func _tint(b: Button, on: bool) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
		sb.bg_color = ORANGE if on else PANEL
		if st == "hover":
			sb.bg_color = sb.bg_color.lightened(0.1)
		b.add_theme_stylebox_override(st, sb)

func _page_chars() -> void:
	var p := _new_page()
	_header(p, "PERSONAJES")
	var sc := ScrollContainer.new()
	sc.position = Vector2(48, 116)
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 48
	sc.offset_top = 116
	sc.offset_right = -48
	sc.offset_bottom = -20
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	sc.add_child(hb)
	for cid in Db.char_ids():
		hb.add_child(_char_card(cid))

func _char_card(cid: String) -> Control:
	var c: Dictionary = Db.chars[cid]
	var ready: bool = c["ready"]
	var sel: bool = Save.data["selected"] == cid
	var card := PanelContainer.new()
	var sb := _panel_style(0.9 if ready else 0.6)
	if sel:
		sb.border_width_top = 4
		sb.border_color = ORANGE
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(300, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	card.add_child(vb)
	vb.add_child(_label("%s  #%s" % [c["name"], c["number"]], 40, ORANGE if ready else Color(WHITE, 0.5), f_big))
	var pp: Dictionary = Db.pos_profile(cid)
	vb.add_child(_label("%s · %.2f m · NV %d" % [str(pp.get("name", c["role"])).to_upper(), float(c["height"]), Save.char_level(cid)], 20, CYAN, f_semi))
	for k in ["speed", "handling", "three", "dunk", "rebound", "block"]:
		vb.add_child(_attr_bar(ATTR_NAMES[k], int(c["attr"][k]), ready))
	var spec := _label(c["specialty"], 17, Color(WHITE, 0.8), f_semi)
	spec.autowrap_mode = TextServer.AUTOWRAP_WORD
	spec.custom_minimum_size = Vector2(256, 70)
	vb.add_child(spec)
	if pp.has("base_move"):
		var bm := _label(str(pp["base_move"]), 16, CYAN, f_semi)
		bm.autowrap_mode = TextServer.AUTOWRAP_WORD
		bm.custom_minimum_size = Vector2(256, 60)
		vb.add_child(bm)
	if not ready:
		vb.add_child(_label("PRÓXIMAMENTE", 24, Color(WHITE, 0.55), f_big))
	elif sel:
		vb.add_child(_label("ELEGIDO", 26, ORANGE, f_big))
	else:
		var b := _button("ELEGIR", func():
			Save.data["selected"] = cid
			Save.save_game()
			_build_showcase()
			go("chars"), ORANGE, 24, 256)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(b)
	return card

func _page_train() -> void:
	var p := _new_page()
	_header(p, "ENTRENAMIENTO")
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style())
	box.position = Vector2(48, 120)
	p.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	box.add_child(vb)
	vb.add_child(_button("TIRO LIBRE", func(): _app().start_match({"mode": "training"}), ORANGE, 30, 420))
	vb.add_child(_label("Media pista para ti solo: tira, entra a canasta y repite.", 20, Color(WHITE, 0.75), f_semi))
	vb.add_child(_button("LABORATORIO DE CONTROLES", func(): _app().start_match({"mode": "lab"}), PANEL, 30, 420))
	vb.add_child(_label("Un compañero guarda el balón hasta que lo pidas. Prueba pedir, recibir, tirar y fintas;\nen pantalla se registra cada pulsación (perdidas y duplicadas).", 20, Color(WHITE, 0.75), f_semi))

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
	var ids: Array = Db.skills.keys()
	ids.sort_custom(func(a, b):
		var ca: bool = pos in Db.skills[a]["positions"]
		var cb: bool = pos in Db.skills[b]["positions"]
		if ca != cb:
			return ca
		return POS_ORDER.find(Db.skills[a]["positions"][0]) < POS_ORDER.find(Db.skills[b]["positions"][0]))
	if skill_sel == "" or not Db.skills.has(skill_sel):
		skill_sel = eq[0] if not eq.is_empty() else ids[0]
	for id in ids:
		var sk: Dictionary = Db.skills[id]
		var compat: bool = pos in sk["positions"]
		var lv := Save.skill_level(id)
		var state := "EQUIPADA" if id in eq else ("BLOQUEADA · %d" % int(sk["unlock"]) if lv == 0 else "NV %d" % lv)
		if not compat:
			state = "NO ES DE TU POSICIÓN"
		var bg := ORANGE if id == skill_sel else (Color("#3a2a20") if id in eq else PANEL)
		var b := _button("%s   ·   %s" % [str(sk["name"]).to_upper(), state], func(): skill_sel = id; go("skills"), bg, 19, 390)
		b.custom_minimum_size = Vector2(390, 52)
		if not compat or lv == 0:
			b.modulate = Color(1, 1, 1, 0.6)
		list.add_child(b)
	# detalle (derecha)
	_skill_detail(p, skill_sel, me, pos, eq, slots)

func _skill_detail(p: Control, id: String, me: String, pos: String, eq: Array, slots: int) -> void:
	var sk: Dictionary = Db.skills[id]
	var lv := Save.skill_level(id)
	var compat: bool = pos in sk["positions"]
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
	vb.add_child(_label(("PASIVA" if sk["activation"] == "pasiva" else "SE ACTIVA SOLA") + "  ·  " + " / ".join(posn), 18, CYAN, f_semi))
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
	elif eq.size() >= slots and not id in eq and lv > 0:
		vb.add_child(_label("Ranuras llenas: al equipar se quita %s." % Db.skills[eq[0]]["name"], 17, Color(WHITE, 0.7), f_semi))
	vb.add_child(_label("Monedas: se ganan jugando (economía local de prueba, sin dinero real).", 16, Color(WHITE, 0.55), f_semi))

func _attr_bar(name: String, v: int, ready: bool) -> Control:
	var hb := HBoxContainer.new()
	var l := _label(name, 18, Color(WHITE, 0.75), f_semi)
	l.custom_minimum_size = Vector2(110, 0)
	hb.add_child(l)
	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.value = v
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(110, 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#3a3d44")
	var fg := StyleBoxFlat.new()
	fg.bg_color = (ORANGE if v >= 85 else CYAN) if ready else Color(WHITE, 0.3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	hb.add_child(bar)
	hb.add_child(_label(" %d" % v, 18, WHITE, f_txt))
	return hb

func _page_custom() -> void:
	var p := _new_page()
	_header(p, "PERSONALIZACIÓN")
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style())
	box.position = Vector2(48, 130)
	p.add_child(box)
	var l := _label("PENDIENTE · HITO 4\n\nAquí irán equipaciones, zapatillas y celebraciones que se desbloquean jugando\n(solo cosméticos, sin pagos). Todavía no está hecho.", 24, WHITE, f_semi)
	box.add_child(l)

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
	vb.add_child(_slider("ZONA MUERTA", "deadzone", 0.0, 0.5, 0.01))
	vb.add_child(_slider("TAMAÑO INTERFAZ", "ui_scale", 0.7, 1.4, 0.05))
	vb.add_child(_slider("TAMAÑO BOTONES", "button_size", 0.7, 1.5, 0.05))
	vb.add_child(_slider("OPACIDAD BOTONES", "opacity", 0.2, 1.0, 0.05))
	vb.add_child(_choice("MEDIDOR DE TIRO", "meter", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_choice("SACUDIDA CÁMARA", "shake", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_choice("CALIDAD", "quality", [["low", "BAJA"], ["medium", "MEDIA"], ["high", "ALTA"]]))
	vb.add_child(_slider("VOLUMEN", "sfx", 0.0, 1.0, 0.05))
	vb.add_child(_choice("PÚBLICO", "crowd", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_label("Los 4 botones no se mueven; su función cambia según la situación (el botón parpadea al cambiar):", 18, Color(WHITE, 0.8), f_semi))
	vb.add_child(_label("Con balón: TIRAR (toque = finta, mantener = tiro) · PASAR · REGATE/GIRO/ESPALDAS · SPRINT", 18, Color(WHITE, 0.7), f_semi))
	vb.add_child(_label("Sin balón: PEDIR · PANTALLA · CORTE · SPRINT · En defensa: TAPÓN · DEFENSA (mantener) · ROBAR · SPRINT", 18, Color(WHITE, 0.7), f_semi))
	vb.add_child(_label("Teclado: WASD · Espacio/J botón 1 · K botón 2 · L botón 3 · Shift sprint · Esc pausa. Mando: A · B · X · RB.", 18, Color(WHITE, 0.7), f_semi))

func _slider(title: String, key: String, lo: float, hi: float, step: float) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var l := _label(title, 24, Color(WHITE, 0.8), f_txt)
	l.custom_minimum_size = Vector2(240, 0)
	hb.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(Save.setting(key))
	s.custom_minimum_size = Vector2(320, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(s)
	var v := _label("%.2f" % s.value, 22, WHITE, f_big)
	hb.add_child(v)
	s.value_changed.connect(func(x: float):
		v.text = "%.2f" % x
		Save.set_setting(key, x))
	return hb
