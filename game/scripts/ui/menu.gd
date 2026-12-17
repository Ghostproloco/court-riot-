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
var cam_mode := ""          # "wardrobe": cámara de cuerpo entero y el personaje gira
var ward_cid := ""          # personaje del vestuario / progresión
var ward_sel := ""          # prenda en vista previa
var career_sel := -1        # desafío seleccionado en la carrera
var main_view := false      # (v0.8) portada: personaje en el centro con aura
var quest_msg := ""         # (v0.11) aviso tras recoger una recompensa
var world: CourtWorld       # (v0.15) escenario de fondo: la cancha elegida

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
		dummy.yaw += dt * 0.55
		dummy.rotation.y = dummy.yaw
		cam.position = Vector3(-1.2 - 0.9, 1.25, 6.0 + 4.6)
		cam.look_at(Vector3(-1.2 - 1.05, 1.0, 6.0), Vector3.UP)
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
	main_view = name == "main"
	if aura != null:
		aura.visible = main_view
	if cam_mode == "wardrobe" and name != "wardrobe" or cam_mode == "chars" and name != "chars":
		cam_mode = ""
		_build_showcase()
	# (v0.13) en FICHAR y TIENDA las fichas ocupan el centro: el personaje de fondo se esconde
	if dummy != null:
		dummy.visible = not name in ["sign", "shop"]
	match name:
		"wardrobe": _page_wardrobe()
		"progress": _page_progress()
		"career": _page_career()
		"main": _page_main()
		"play": _page_play()
		"chars": _page_chars()
		"skills": _page_skills()
		"train": _page_train()
		"custom": _page_custom()
		"profile": _page_profile()
		"missions": _page_missions()
		"settings": _page_settings()
		"sign": _page_sign()
		"shop": _page_shop()
		_: _page_main()

func _app():
	return get_tree().get_first_node_in_group("app")

# ------------------------------------------------------------------ páginas

const NEWS_V08 := [
	"v0.16 · BLOQUEO DE REBOTE: con el balón en el aire, mantén BLOQUEAR (el botón de PASAR) y te pones de espaldas entre el rival y el aro, empujándolo hacia atrás. La fuerza decide quién gana. La IA también bloquea.",
	"v0.16 · RITMO MÁS PAUSADO: los jugadores corren y arrancan algo más despacio (frenan rápido), el pase es un poco más lento y hay más pausa tras cada canasta.",
	"v0.16 · El aviso de canasta dice el EQUIPO que anota («¡TRIPLE DE RIOT!»), no el personaje.",
	"v0.15 · CANCHAS NUEVAS: PIER 9 y SKYLINE (PARTIDO → CANCHA) · EFECTOS DE JUGADA · CÁMARA CERCA / NORMAL / LEJOS.",
	"v0.14 · SOLTAR A TIEMPO IMPORTA (mantener TIRAR sale TARDE), veredicto del tiro, tapón y rebote arreglados, MVP y premios, modo ZURDO y sensibilidad.",
	"Antes: v0.13 fichajes, gemas, tienda y grados · v0.12 bote de verdad · v0.11 misiones y logros · v0.10 alley-oop y gancho · v0.9 mates y 31 habilidades · v0.8 personajes anime.",
]
const TIPS := [
	"Tras un tiro, mantén BLOQUEAR: te pones entre tu rival y el aro y lo sacas hacia atrás. Suelta y pulsa REBOTE cuando el balón baje.",
	"Cambia de cancha en PARTIDO: Block 7, Pier 9 o Skyline. Solo cambia el escenario; las reglas son las mismas.",
	"Suelta TIRAR en la franja verde del medidor: si lo mantienes, el tiro sale solo pero TARDE.",
	"La barra roja junto al medidor es la PRESIÓN del defensor: con ella alta, busca otro tiro o pasa.",
	"Las gemas salen de logros, misiones, la carrera, el premio diario y subir de nivel: úsalas para FICHAR.",
	"Entrena el GRADO de tu jugador en PROGRESIÓN: necesita nivel, balones de entrenamiento y monedas.",
	"Defiende con el arco VERDE: entre tu rival y el aro, a un paso.",
	"Cada regate se recarga: si el botón REGATE muestra segundos, haz otro regate distinto.",
	"Pasa cuando tu compañero corte al aro: pase alto, alley-oop.",
	"Desliza el dedo en el botón de regate para elegir el movimiento.",
	"Suelta el tiro en la zona verde del indicador para un tiro perfecto.",
	"Tras robo o rebote defensivo, saca el balón fuera del arco.",
	"Un regate bien leído deja al defensor desequilibrado: aprovecha y tira.",
]
const CREDITS := [
	"Personajes: bases anime de muestra de VRoid Studio (pixiv), publicadas en dominio público (CC0) en OpenGameArt.",
	"Ropa, zapatillas, esqueleto, animaciones, cancha, sonidos e interfaz: hechos para COURT RIOT con los scripts del repositorio.",
	"Fuentes: Anton y Barlow Condensed (SIL OFL); símbolos de DejaVu y GNU FreeFont.",
	"Motor: Godot 4 (MIT).",
]

var left_open := true
var tip_i := 0
var tip_label: Label
var aura: MeshInstance3D

## Dibujo libre en un Control (sin escena): la función recibe el propio Control.
func _painter(parent: Control, rect: Rect2, fn: Callable) -> Control:
	var c := Control.new()
	c.position = rect.position
	c.size = rect.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): fn.call(c))
	parent.add_child(c)
	return c

func _ink(parent: Control, rect: Rect2, title: String, cb: Callable, fill: Color, tsize := 40) -> InkButton:
	var b := InkButton.new()
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.fill = fill
	b.title = title
	b.title_size = tsize
	b.font_big = f_big
	b.font_sub = f_txt
	b.pressed.connect(func(): Sfx.play("ui_click", -6.0); cb.call())
	parent.add_child(b)
	return b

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
		cc.draw_string(f_big, Vector2(66, 27), "CARRERA", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, WHITE)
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
		["CARRERA", "%d DE %d DESAFÍOS" % [done_n, cs.size()], Color("#ffb21a"), Color("#d77a06"), "mode_career", func(): go("career")],
		["ENTRENAMIENTO", "%d EJERCICIOS" % Db.drills_doc.get("list", []).size(), CYAN, Color("#0b8796"), "mode_train", func(): go("train")]]
	var bw := 430.0
	var bh := 118.0
	for i in modes.size():
		var m: Array = modes[i]
		var r := Rect2(W - bw - 26 + i * 10, 186 + i * (bh + 18), bw, bh)
		var b := _ink(p, r, m[0], m[5], m[2], 50 if i < 2 else 40)
		b.fill2 = m[3]
		b.subtitle = m[1]
		b.sub_size = 19
		b.text_left = 0.07
		var tex_path := "res://assets/ui/%s.png" % m[4]
		if ResourceLoader.exists(tex_path):
			b.portrait = load(tex_path)
			b.portrait_rect = Rect2(bw - 200, -58, 190, bh + 50)
	# --- barra inferior: accesos redondos
	var nav := [["PERSONAJES", "person", "chars"], ["FICHAR", "pen", "sign"], ["HABILIDADES", "bolt", "skills"], ["VESTUARIO", "shirt", "wardrobe"],
		["PROGRESIÓN", "star", "progress"], ["MISIONES", "medal", "missions"], ["TIENDA", "cart", "shop"], ["PERFIL", "trophy", "profile"]]
	var pend := Quests.pending()
	for i in nav.size():
		var n: Array = nav[i]
		var b := InkButton.new()
		b.round_shape = true
		b.position = Vector2(28 + i * 112, H - 104)
		b.size = Vector2(96, 100)
		b.fill = [ORANGE, Color("#1f8fff"), Color("#7a4cff"), Color("#ff3b6b"), Color("#ffb21a"), Color("#2fbf5a"), Color("#e0409a"), CYAN][i]
		if n[2] == "missions" and pend > 0:
			b.badge = str(pend)
		if n[2] == "shop" and Save.login_state()["can"]:
			b.badge = "!"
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
	var ver := _label("v0.16 · prototipo", 15, Color(WHITE, 0.5), f_semi)
	ver.position = Vector2(W - 150, H - 26)
	p.add_child(ver)
	if not login_shown and Save.login_state()["can"]:
		login_shown = true
		_login_popup()

func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out

## Ventana sencilla con título, líneas de texto y botón de cerrar.
func _popup(title: String, lines: Array) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(dim)
	var box := PanelContainer.new()
	var sb := _panel_style(0.97)
	sb.border_color = InkButton.INK
	sb.set_border_width_all(4)
	box.add_theme_stylebox_override("panel", sb)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(760, 0)
	dim.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)
	vb.add_child(_label(title, 40, ORANGE, f_big))
	for l in lines:
		var wl := _wrap("• " + str(l), 20)
		wl.custom_minimum_size = Vector2(700, 0)
		vb.add_child(wl)
	var close := _button("CERRAR", func(): dim.queue_free(), PANEL, 26, 200)
	close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(close)
	await get_tree().process_frame
	box.position = (page.size - box.size) * 0.5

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

## Fila de opciones que guarda un ajuste al pulsarlas.
func _choice(title: String, key: String, opts: Array, on_change := Callable()) -> Control:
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
				_tint(buttons[j], j == i)
			if on_change.is_valid():
				on_change.call(val))
	return hb

func _tint(b: Button, on: bool) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
		sb.bg_color = ORANGE if on else PANEL
		if st == "hover":
			sb.bg_color = sb.bg_color.lightened(0.1)
		b.add_theme_stylebox_override(st, sb)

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
		var b := _ink(p, Rect2(40 + (i % 2) * 8, 112 + i * 92, 300, 80), "%s  #%s" % [c["name"], c["number"]],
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
			b.portrait_rect = Rect2(10, -8, 86, 88)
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
	vb.add_child(_label("%s · %.2f m · NV %d · GRADO %s" % [str(pp.get("name", c2["role"])).to_upper(), float(c2["height"]), Save.char_level(cid), Save.grade_name(cid)], 20, CYAN, f_semi))
	for k in ["speed", "handling", "three", "dunk", "rebound", "block"]:
		vb.add_child(_attr_bar(ATTR_NAMES[k], int(c2["attr"][k]), ready))
	var spec := _label(c2["specialty"], 17, Color(WHITE, 0.85), f_semi)
	spec.autowrap_mode = TextServer.AUTOWRAP_WORD
	spec.custom_minimum_size = Vector2(400, 0)
	vb.add_child(spec)
	if pp.has("base_move"):
		var bm := _label(str(pp["base_move"]), 16, CYAN, f_semi)
		bm.autowrap_mode = TextServer.AUTOWRAP_WORD
		bm.custom_minimum_size = Vector2(400, 0)
		vb.add_child(bm)
	if not ready:
		vb.add_child(_label("PRÓXIMAMENTE", 24, Color(WHITE, 0.55), f_big))
	elif not Save.is_unlocked(cid):
		var pr := Save.sign_price(cid)
		vb.add_child(_label("SIN FICHAR · %s monedas o %d gemas" % [_thousands(int(pr["coins"])), int(pr["gems"])], 19, Color(WHITE, 0.75), f_semi))
		var bf := _button("FICHAR", func(): go("sign"), Color("#1f8fff"), 26, 400)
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
	_header(p, "CARRERA")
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
	tabs.position = Vector2(330, 34)
	tabs.add_theme_constant_override("separation", 10)
	p.add_child(tabs)
	for k in chs.size():
		var chd: Dictionary = chs[k]
		if str(chd["id"]) == cur_ch:
			ch = chd
		var first_i := int(Career.in_chapter(str(chd["id"]))[0]) if not Career.in_chapter(str(chd["id"])).is_empty() else 0
		var open_ch := Career.chapter_open(str(chd["id"]))
		var tb := _button(("" if open_ch else "🔒 ") + "CAPÍTULO %d" % (k + 1), func(): career_sel = first_i; go("career"),
			ORANGE if str(chd["id"]) == cur_ch else PANEL, 22, 190)
		tb.custom_minimum_size = Vector2(190, 48)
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
	c2.add_child(_label(str(c.get("who", "")) + "  ·  " + ["", "1 CONTRA 1", "2 CONTRA 2", "3 CONTRA 3"][int(su.get("format", 3))] + "  ·  %d s" % int(su.get("time", 120)), 18, CYAN, f_semi))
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
	# (v0.9) orden: de tu posición · equipadas · desbloqueadas · tipo (se activa sola, activa, pasiva, estética)
	var kind_o := ["contextual", "activa", "pasiva", "estetica"]
	ids.sort_custom(func(a, b):
		var ca: bool = pos in Db.skills[a]["positions"]
		var cb: bool = pos in Db.skills[b]["positions"]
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
		var compat: bool = pos in sk["positions"]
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

func _page_sign() -> void:
	var p := _new_page()
	_header(p, "FICHAR")
	var info := _wrap("Ficha jugadores con monedas o gemas. Las gemas solo se ganan jugando: logros, misiones, primer desafío superado de la carrera, premio diario y subir de nivel de cuenta. No hay compras con dinero real. Al fichar te regalan 1 bebida pequeña y 1 balón de entrenamiento.", 17, Color(WHITE, 0.8))
	info.position = Vector2(48, 116)
	info.add_theme_constant_override("outline_size", 6)
	info.add_theme_color_override("font_outline_color", InkButton.INK)
	info.custom_minimum_size = Vector2(1000, 0)
	p.add_child(info)
	var ml := _money_line()
	ml.position = Vector2(48, 164)
	p.add_child(ml)
	var row := HBoxContainer.new()
	row.position = Vector2(40, 200)
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	for cid in Db.char_ids():
		var c: Dictionary = Db.chars[cid]
		if not c.get("ready", false):
			continue      # personajes sin modelo terminado (VEX): no se pueden fichar
		var have := Save.is_unlocked(cid)
		var col := _col(row, str(c["name"]), 222)
		var face := "res://assets/ui/face_%s.png" % cid
		if ResourceLoader.exists(face):
			var tr := TextureRect.new()
			tr.texture = load(face)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(180, 150)
			if not have:
				tr.modulate = Color(0.55, 0.55, 0.6)
			col.add_child(tr)
		col.add_child(_label("%s · %.2f m" % [str(Db.pos_profile(cid).get("name", c["role"])).to_upper(), float(c["height"])], 17, CYAN, f_semi))
		var best := []
		var at: Dictionary = c["attr"]
		var keys := at.keys()
		keys.sort_custom(func(a, b): return int(at[a]) > int(at[b]))
		for k in keys.slice(0, 3):
			best.append("%s %d" % [Db.ATTR_SHORT.get(k, k), int(at[k])])
		col.add_child(_label(" · ".join(best), 15, Color(WHITE, 0.75), f_semi))
		if have:
			col.add_child(_label("FICHADO · GRADO %s" % Save.grade_name(cid), 20, ORANGE, f_big))
			if Save.data["selected"] != cid:
				var bsel := _button("ELEGIR", func():
					Save.data["selected"] = cid
					Save.save_game()
					go("sign"), PANEL, 20, 190)
				bsel.custom_minimum_size = Vector2(190, 46)
				col.add_child(bsel)
			else:
				col.add_child(_label("ELEGIDO", 20, CYAN, f_big))
		else:
			var pr := Save.sign_price(cid)
			for cur in ["coins", "gems"]:
				var curv: String = cur
				var txt := "%s MONEDAS" % _thousands(int(pr["coins"])) if cur == "coins" else "%d GEMAS" % int(pr["gems"])
				var b := _button(txt, func():
					var okk := Save.sign_char(cid, curv)
					go("sign")
					if okk:
						Sfx.play("reward", -6.0)
						_popup("¡FICHADO!", ["%s se une a tu plantilla." % c["name"], "Regalo de bienvenida: 1 bebida pequeña y 1 balón de entrenamiento."]), ORANGE if cur == "coins" else Color("#1a8fb0"), 19, 190)
				b.custom_minimum_size = Vector2(190, 46)
				b.alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.disabled = int(Save.data[cur]) < int(pr[cur])
				col.add_child(b)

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
	for id in ["drink_s", "drink_l", "ball"]:
		var it: Dictionary = Db.economy["items"][id]
		var iid: String = id
		c2.add_child(_label("%s · tienes %d" % [it["name"], Save.bag_count(id)], 21, WHITE, f_txt))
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
	c2.add_child(_wrap("Las bebidas se usan en PROGRESIÓN y los balones sirven para ENTRENAR el grado de un personaje.", 15, Color(WHITE, 0.6)))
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
	var c2 := _col(cols, "%s · NIVEL %d / 10" % [Db.chars[cid]["name"], lvl], 520)
	var e = Save.data["char_xp"].get(cid, {})
	var cx := int(e.get("xp", 0)) if e is Dictionary else 0
	c2.add_child(_label(("%d / %d XP para el nivel %d" % [cx, 300 + 100 * (lvl - 1), lvl + 1]) if lvl < 10 else "Nivel máximo", 18, Color(WHITE, 0.75), f_semi))
	if lvl < 10 and lvl >= Save.char_level_cap():
		c2.add_child(_label("Tope: el nivel de personaje no pasa del nivel de cuenta (%d)." % Save.char_level_cap(), 16, Color("#ffb21a"), f_semi))
	# (v0.13) grado (C→B→A→S) con balones de entrenamiento, y bebidas de XP
	if Save.is_unlocked(cid):
		var gn := Save.train_need(cid)
		var G: Dictionary = Db.economy.get("grades", {})
		var grow := HBoxContainer.new()
		grow.add_theme_constant_override("separation", 8)
		var gl := _label("GRADO %s  (+%d a todo)" % [Save.grade_name(cid), int(G["bonus"][Save.grade(cid)])], 22, ORANGE, f_txt)
		gl.custom_minimum_size = Vector2(300, 0)
		grow.add_child(gl)
		var tb := _button("ENTRENAR", func():
			if Save.train_grade(cid):
				Sfx.play("perfect", -8.0)
			go("progress"), ORANGE, 20, 150)
		tb.custom_minimum_size = Vector2(150, 42)
		tb.disabled = not gn["ok"]
		grow.add_child(tb)
		c2.add_child(grow)
		if Save.grade(cid) < 3:
			var nx := Save.grade(cid) + 1
			c2.add_child(_label("Al grado %s (+%d a todo): nivel %d · %d balones (tienes %d) · %s monedas%s" % [G["names"][nx], int(G["bonus"][nx]),
				int(gn["level"]), int(gn["balls"]), Save.bag_count("ball"), _thousands(int(gn["coins"])),
				("  — " + str(gn["why"])) if str(gn.get("why", "")) != "" else ""], 15, Color(WHITE, 0.7), f_semi))
		var drow := HBoxContainer.new()
		drow.add_theme_constant_override("separation", 8)
		for did in ["drink_s", "drink_l"]:
			var dd: String = did
			var it: Dictionary = Db.economy["items"][did]
			var db := _button("%s (%d)" % [("BEBIDA +%d XP" % int(it["char_xp"])), Save.bag_count(did)], func():
				if not Save.use_drink(dd, cid).is_empty():
					Sfx.play("perfect", -10.0)
				go("progress"), PANEL, 17, 200)
			db.custom_minimum_size = Vector2(200, 40)
			db.disabled = Save.bag_count(did) <= 0 or lvl >= mini(10, Save.char_level_cap())
			drow.add_child(db)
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

func _col(parent: Control, title: String, w: float) -> VBoxContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style(0.88))
	box.custom_minimum_size = Vector2(w, 0)
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	parent.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	box.add_child(vb)
	vb.add_child(_label(title, 28, ORANGE, f_big))
	return vb

func _wrap(t: String, size: int, col := WHITE) -> Label:
	var l := _label(t, size, col, f_semi)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(280, 0)
	return l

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

# ------------------------------------------------------------------ misiones y logros (v0.11)

func _bar(v: float, mx: float, w: float, col: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = maxf(1.0, mx)
	bar.value = v
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(w, 10)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fg)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(WHITE, 0.12)
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	return bar

func _reward_text(r: Dictionary) -> String:
	var parts := []
	if int(r.get("coins", 0)) > 0:
		parts.append("+%d monedas" % int(r["coins"]))
	if int(r.get("xp", 0)) > 0:
		parts.append("+%d XP" % int(r["xp"]))
	if int(r.get("gems", 0)) > 0:
		parts.append("+%d gemas" % int(r["gems"]))
	return " · ".join(parts)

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
	vb.add_child(_choice("PÚBLICO", "crowd", [[true, "SÍ"], [false, "NO"]]))
	vb.add_child(_label("Los 4 botones no se mueven; su función cambia según la situación (el botón parpadea al cambiar):", 18, Color(WHITE, 0.8), f_semi))
	vb.add_child(_label("Con balón: TIRAR (toque = finta, mantener = tiro) · PASAR · REGATE + dirección del joystick (o ESPALDAS cerca de la zona) · SPRINT", 18, Color(WHITE, 0.7), f_semi))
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
