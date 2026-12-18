## Menú (v0.24, partido en tres archivos por herencia): esta es la base, con los colores, el estado común y las
## ayudas de interfaz (etiquetas, botones, paneles, ventanas). menu_modes.gd añade las páginas de los modos
## offline y menu.gd (MainMenu) el resto. Ninguna llamada cambia: todo sigue siendo el mismo objeto.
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
var ward_spin := true       # (v0.17) probador: giro automático (se para al girar a mano)
var ward_zoom := 0.0        # (v0.17) probador: 0 = cuerpo entero, 1 = de cerca (torso y cabeza)
var career_sel := -1        # desafío seleccionado en la carrera
var main_view := false      # (v0.8) portada: personaje en el centro con aura
var quest_msg := ""         # (v0.11) aviso tras recoger una recompensa
var world: CourtWorld       # (v0.15) escenario de fondo: la cancha elegida

## Cambia de página. Lo implementa MainMenu (menu.gd); aquí solo existe para que las páginas de la base lo llamen.
func go(_name: String) -> void:
	pass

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

func _app():
	return get_tree().get_first_node_in_group("app")

# ------------------------------------------------------------------ páginas

const NEWS_V08 := [
	"v0.28 · RIOT POWER: cada personaje tiene su poder. La barra se llena jugando (moverte, defender, anotar, robar, taponar, rebotear, regatear) y con ella llena pulsas PODER.",
	"v0.28 · Nueve poderes: RELÁMPAGO, GOLPE DE MANO, SUPERNOVA, ECLIPSE, TIRO FANTASMA, LLUVIA DE ESTRELLAS, SANGRE HELADA, TERREMOTO y MURALLA. Míralos en MOVIMIENTOS → PODER.",
	"v0.28 · Los rivales también cargan y lanzan su poder: verás el aviso en pantalla y su aura. Los jugadores miran al balón y piden el pase cuando están solos.",
	"v0.27 · Nueva pantalla MOVIMIENTOS (desde PERSONAJES o HABILIDADES): tiros, regates y mates con vista previa y botón PROBAR.",
	"v0.27 · Formas de tiro por nivel del personaje: RÁPIDO (nivel 3) sale antes; ALTO (nivel 5) es más difícil de tapar. Equipa una en MOVIMIENTOS.",
	"v0.27 · «Tobillos rotos» de verdad: si el defensor se lanza al lado equivocado y le sales por el otro, resbala, cae sobre la rodilla y se levanta.",
	"v0.26 · Cada personaje tiene su ESTILO de movimiento (TÉCNICO, TIRADOR, POTENCIA, GUARDIÁN, ESPECTÁCULO, ACRÓBATA, FLUIDO): míralo en PERSONAJES.",
	"v0.26 · Caras propias: ojos, mandíbula y barbilla distintos para cada personaje. ZURI estrena peinado.",
	"v0.25 · PROJECT REBORN: los 9 personajes con proporciones nuevas (brazo, antebrazo y muslo corregidos) y complexión según su posición: ROCCO y BRICK ya parecen fuertes.",
	"v0.25 · Defensa nueva: base ancha, cadera baja y una mano alta. Las animaciones se mueven con más continuidad y las zapatillas ya no se estiran al separar los pies.",
	"v0.24 · Personajes nuevos: ZURI (ICON, alera veterana que no falla con el reloj quemando) y OMEN (SECRET: no se compra, se consigue con 4 retos en FICHAR).",
	"v0.24 · 3 canchas nuevas: UNDERPASS (bajo el puente, de noche), GREEN PARK (parque por la mañana) y SUNSET BEACH (playa al atardecer). Ya son 6.",
	"v0.24 · 3 regates nuevos con habilidad: DOBLE CRUCE, AMAGO Y CRUCE y TIJERA. Equípalos en HABILIDADES y salen con la misma dirección del joystick.",
	"v0.23 · ÓRDENES a tus compañeros (botón sobre el joystick, o teclas 1, 2 y 3): PANTALLA, CORTE y ABRIR. El compañero que pide el balón se marca en verde.",
	"v0.23 · La IA juega bloqueo y continuación (rueda al aro o se abre al triple) y guarda energía para el final. Los mates con un defensor encima se pueden salir del aro.",
	"v0.23 · Con el balón ya no te sales de la pista, y tocarlo pisando fuera es fuera. Los regates desequilibran por grados, hasta los TOBILLOS ROTOS.",
	"v0.22 · RIOT PASS gratis (botón de la portada): 30 niveles que se llenan con la misma XP de cuenta que ganas jugando. Monedas, gemas, objetos y 3 celebraciones nuevas (Bíceps, Silencio y Corazón). No hay pase de pago.",
	"v0.22 · Repetición a cámara lenta de los mates y alley-oops, desde una cámara junto al aro. Toca la pantalla para saltarla; se apaga en AJUSTES.",
	"v0.22 · Música propia en el menú y en el partido, con su volumen en AJUSTES. PERFIL nuevo: historial de los 30 últimos partidos, mejor partido, MVP y personaje favorito.",
	"v0.21 · STORY MODE completo: 8 capítulos y 40 desafíos (antes 2 y 10). Seis capítulos nuevos en PIER 9, SKYLINE, la Copa del Río, una noche de apagón, la liga de la ciudad y la leyenda del asfalto.",
	"v0.21 · Desafíos de tipos distintos: concursos de triples y de mates con una meta, finales ajustados (empezar perdiendo con segundos en el reloj, sin prórroga), defensas, 1 contra 1, reglas de calle (1 y 2, triple de 4, mate de 3, posesión de 8 s, energía al 50-60 %, sin habilidades) y objetivos nuevos: desequilibrar, bloquear el rebote y poner pantallas.",
	"v0.20 · STREET LAB (MODOS): laboratorio libre con cualquier personaje (también los no fichados) y cualquier habilidad de su posición a nivel 1, 2 o 3. Eliges defensor (ninguno, maniquí, IA normal o difícil), situación (frontal, ala, poste bajo, contraataque) y energía infinita. El panel explica con números cada regate, tiro y habilidad.",
	"v0.20 · CUSTOM MATCH (MODOS): partido a medida. Formato, cancha, valor de las canastas (2 y 3, 1 y 2, 2 y 4), lo que vale el mate, a cuánto se gana, tiempo, posesión, nivel y estilo de la IA, con o sin habilidades y talentos, y energía máxima.",
	"v0.20 · Misiones y logros nuevos de los modos: jugar y ganar modos, puntos en TRIPLE CONTEST y DUNK BATTLE, finales de LAST SHOT y títulos de RIOT CUP.",
	"v0.19 · MÁS MODOS en MODOS: TRIPLE CONTEST (5 posiciones contra el reloj, balones RIOT y ESTRELLA, racha EN LLAMAS), DUNK BATTLE (eliges el mate y los jueces puntúan dificultad, ejecución, variedad y tiempo), SURVIVAL COURT (partidos seguidos con cansancio que se arrastra) y DRAFT CHALLENGE (equipo de cartas al azar, también personajes no fichados).",
	"v0.19 · En SURVIVAL y DRAFT, salir de un partido a medias cuenta como derrota. El cansancio de SURVIVAL no se recupera pagando.",
	"v0.18 · MODOS OFFLINE (botón MODOS en la portada): STREET LEAGUE (13 divisiones de BRONCE III a LEYENDA, PL, ascensos y retos), RIOT CUP (torneo de 8 con cuadro guardado y trofeos), KING OF THE COURT (1 contra 1 en racha, hitos 3-5-10-15-20), LAST SHOT (20 finales de partido), RIVAL NIGHT (7 equipos con estrategias distintas) y EVENTO DE HOY (uno por día con tema semanal).",
	"v0.18 · Todos los rivales de los modos son equipos de la IA: no hay jugadores conectados ni clasificación mundial. La IA mejora de forma gradual y cada equipo tiene su estilo (triples, gigantes, regate, defensa, velocidad, mates, pase).",
	"v0.18 · CANASTA SOBRE LA BOCINA: si el tiempo se acaba con el tiro en el aire, la canasta vale.",
	"v0.17 · STREET RECRUITMENT con el personaje en 3D, PRUEBA GRATIS y FICHAJE SORPRESA · VEX y MIRA · ESTRELLAS 1-5, INVENTARIO y probador.",
	"v0.16 · BLOQUEO DE REBOTE: con el balón en el aire, mantén BLOQUEAR (el botón de PASAR) y te pones de espaldas entre el rival y el aro, empujándolo hacia atrás. La fuerza decide quién gana. La IA también bloquea.",
	"v0.16 · RITMO MÁS PAUSADO: los jugadores corren y arrancan algo más despacio (frenan rápido), el pase es un poco más lento y hay más pausa tras cada canasta.",
	"v0.16 · El aviso de canasta dice el EQUIPO que anota («¡TRIPLE DE RIOT!»), no el personaje.",
	"v0.15 · CANCHAS NUEVAS: PIER 9 y SKYLINE (PARTIDO → CANCHA) · EFECTOS DE JUGADA · CÁMARA CERCA / NORMAL / LEJOS.",
	"v0.14 · SOLTAR A TIEMPO IMPORTA (mantener TIRAR sale TARDE), veredicto del tiro, tapón y rebote arreglados, MVP y premios, modo ZURDO y sensibilidad.",
	"Antes: v0.13 fichajes, gemas, tienda y grados · v0.12 bote de verdad · v0.11 misiones y logros · v0.10 alley-oop y gancho · v0.9 mates y 31 habilidades · v0.8 personajes anime.",
]
const TIPS := [
	"El anillo de color a tus pies avisa de que tu RIOT POWER está listo. Guárdalo para la jugada que decide el partido.",
	"Los poderes de tiro no se pueden taponar; contra MURALLA (ROCCO) no tires cerca de él mientras le dure el aura.",
	"Sube de nivel a tu personaje y desbloquea formas de tiro en MOVIMIENTOS: RÁPIDO (nivel 3) para soltar antes del cierre; ALTO (nivel 5) contra defensores altos.",
	"OMEN no se vende: mira sus 4 retos en FICHAR. Robos, tobillos rotos, partidos ajustados y STORY MODE: todo cuenta desde cualquier modo.",
	"Con DOBLE CRUCE equipado, tu crossover cruza dos veces: el defensor que muerde el primero queda vendido, pero no lo hagas pegado a él.",
	"ÓRDENES: toca el botón sobre el joystick con el balón. PANTALLA trae a un compañero a bloquear a tu defensor: espera a que llegue y sal por su lado.",
	"Tras una PANTALLA, el compañero rueda al aro o se abre al triple. Si su anillo se pone verde, está pidiendo el balón.",
	"Un mate con un defensor saltando encima puede salirse. Si te tapan el aro, bandeja o pase.",
	"Coger un balón suelto o recibir un pase pisando fuera de la pista es fuera: saque para el rival.",
	"RIOT PASS: no hace falta jugar a nada especial; cada partido, desafío o misión suma. Recoge los niveles con RECOGER TODO.",
	"Celebraciones: se equipan en HABILIDADES, en el hueco de la estética. No cambian nada del juego.",
	"STORY MODE: en los finales ajustados el empate es derrota. Mira el marcador y el reloj antes de elegir tiro.",
	"STREET LAB: prueba una habilidad bloqueada antes de fichar al personaje. Sin premios ni derrota: sal con PAUSA.",
	"CUSTOM MATCH con habilidades y talentos en NO: gana quien juega mejor, no quien tiene más.",
	"TRIPLE CONTEST: tras soltar, el siguiente balón ya es tuyo. 3 aciertos seguidos y estás EN LLAMAS: +1 en los 3 siguientes.",
	"DUNK BATTLE: repetir el mismo mate puntúa cada vez menos. Alterna mates, lados y alley-oops.",
	"SURVIVAL COURT: correr y regatear cansa para los partidos siguientes. Dosifica el SPRINT.",
	"En MODOS → KING OF THE COURT, salir de un partido a medias cuenta como derrota: la racha vuelve a 0.",
	"LAST SHOT no tiene prórroga: si empatas, pierdes. Un tiro soltado antes de la bocina vale aunque entre después.",
	"Tras un tiro, mantén BLOQUEAR: te pones entre tu rival y el aro y lo sacas hacia atrás. Suelta y pulsa REBOTE cuando el balón baje.",
	"Cambia de cancha en PARTIDO: Block 7, Pier 9 o Skyline. Solo cambia el escenario; las reglas son las mismas.",
	"Suelta TIRAR en la franja verde del medidor: si lo mantienes, el tiro sale solo pero TARDE.",
	"La barra roja junto al medidor es la PRESIÓN del defensor: con ella alta, busca otro tiro o pasa.",
	"Las gemas salen de logros, misiones, la carrera, el premio diario y subir de nivel: úsalas para FICHAR.",
	"Al llegar al nivel máximo de su estrella, ASCIENDE a tu jugador en PROGRESIÓN: más nivel máximo y +2 a todo.",
	"En FICHAR puedes PROBAR GRATIS a cualquier personaje en un entrenamiento libre antes de pagar.",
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
	"Ropa, zapatillas, esqueleto, animaciones, cancha, sonidos, música e interfaz: hechos para COURT RIOT con los scripts del repositorio (la música, con tools/gen_music.py).",
	"Fuentes: Anton y Barlow Condensed (SIL OFL); símbolos de DejaVu y GNU FreeFont.",
	"Motor: Godot 4 (MIT).",
]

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
		Save.set_setting(key, x)
		if key == "music":
			Sfx.music_refresh())
	return hb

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

## Ventana de confirmación con SÍ / NO.
func _confirm(title: String, lines: Array, yes_text: String, on_yes: Callable, col := ORANGE) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(dim)
	var box := PanelContainer.new()
	var sb := _panel_style(0.97)
	sb.border_color = InkButton.INK
	sb.set_border_width_all(4)
	box.add_theme_stylebox_override("panel", sb)
	box.custom_minimum_size = Vector2(720, 0)
	dim.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)
	vb.add_child(_label(title, 38, ORANGE, f_big))
	for l in lines:
		var wl := _wrap(str(l), 20)
		wl.custom_minimum_size = Vector2(680, 0)
		vb.add_child(wl)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	var no := _button("CANCELAR", func(): dim.queue_free(), PANEL, 24, 220)
	no.alignment = HORIZONTAL_ALIGNMENT_CENTER
	hb.add_child(no)
	var yes := _button(yes_text, func():
		dim.queue_free()
		on_yes.call(), col, 24, 260)
	yes.alignment = HORIZONTAL_ALIGNMENT_CENTER
	yes.name = "Yes"
	hb.add_child(yes)
	await get_tree().process_frame
	if is_instance_valid(box):
		box.position = (page.size - box.size) * 0.5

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

## Dibujo libre en un Control (sin escena): la función recibe el propio Control.
func _painter(parent: Control, rect: Rect2, fn: Callable) -> Control:
	var c := Control.new()
	c.position = rect.position
	c.size = rect.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): fn.call(c))
	parent.add_child(c)
	return c

func _reward_text(r: Dictionary) -> String:
	var parts := []
	if int(r.get("coins", 0)) > 0:
		parts.append("+%d monedas" % int(r["coins"]))
	if int(r.get("xp", 0)) > 0:
		parts.append("+%d XP" % int(r["xp"]))
	if int(r.get("gems", 0)) > 0:
		parts.append("+%d gemas" % int(r["gems"]))
	return " · ".join(parts)
