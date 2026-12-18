## Interfaz del partido: marcador, tiempo, reloj de posesión, posesión, regla de sacar el balón,
## avisos breves, medidor de tiro, energía, pausa y pantalla de resultados.
class_name Hud
extends CanvasLayer

const ORANGE := Color("#ff6a1a")
const CYAN := Color("#16c6d8")
const WHITE := Color("#f2ede4")
const ASPHALT := Color("#1d1f24")

var game
var root: Control
var f_big: Font
var f_txt: Font
var score_l := []
var clock_l: Label
var shot_l: Label
var poss_l := []
var clear_l: Label
var toast_l: Label
var banner_l: Label
var train_l: Label
var draw_layer: Control
var pause_panel: Control
var results_panel: Control
var fb_text := ""
var fb_col := WHITE
var fb_t := 0.0
var fb_why := ""      # (v0.14) segunda línea: por qué era difícil y la probabilidad
var toast_tw: Tween
var skill_l: Label
var lab_l: Label
var sc_box: PanelContainer       # desafío / ejercicio: objetivos en vivo
var sc_l: RichTextLabel
var intro_panel: Control
var mode_out := {}            # (v0.18) resultado del modo (rey de la pista, copa, liga) de este partido
var dunk_panel: Control = null   # (v0.19) DUNK BATTLE: elegir el mate antes de cada intento
var dunk_built := -1
const SEM_NAMES := {"shoot": "TIRAR", "call": "PEDIR", "jump": "SALTO", "pass": "PASAR", "screen": "PANTALLA",
	"guard": "DEFENSA", "switch": "CAMBIO", "move": "REGATE", "cut": "CORTE", "steal": "ROBAR", "box": "BLOQUEAR"}
var skill_tw: Tween
var banner_tw: Tween

func setup(g) -> void:
	game = g
	layer = 4
	f_big = load("res://assets/fonts/Anton-Regular.ttf")
	f_txt = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# (v0.12) tamaño = pantalla / escala de la interfaz. Antes se anclaba a toda la pantalla y además se le daba
	# tamaño: Godot avisaba y descartaba el tamaño (con escala ≠ 1 el HUD se salía o quedaba pequeño)
	var s := float(Save.setting("ui_scale"))
	root.scale = Vector2(s, s)
	root.size = root.get_viewport_rect().size / s
	get_viewport().size_changed.connect(func(): root.size = root.get_viewport_rect().size / maxf(root.scale.x, 0.01))
	draw_layer = Control.new()
	draw_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw_layer.draw.connect(_draw_overlay)
	add_child(draw_layer)
	_scoreboard()
	clear_l = _label("", 22, ORANGE, f_big)
	clear_l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	clear_l.position = Vector2(-200, 96)
	clear_l.size = Vector2(400, 30)
	clear_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(clear_l)
	toast_l = _label("", 40, WHITE, f_big)
	toast_l.set_anchors_preset(Control.PRESET_CENTER)
	toast_l.position = Vector2(-400, -170)
	toast_l.size = Vector2(800, 60)
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_l.add_theme_constant_override("outline_size", 10)
	toast_l.add_theme_color_override("font_outline_color", ASPHALT)
	toast_l.modulate.a = 0.0
	root.add_child(toast_l)
	banner_l = _label("", 64, WHITE, f_big)
	banner_l.set_anchors_preset(Control.PRESET_CENTER)
	banner_l.position = Vector2(-500, -60)
	banner_l.size = Vector2(1000, 100)
	banner_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_l.add_theme_constant_override("outline_size", 14)
	banner_l.add_theme_color_override("font_outline_color", ASPHALT)
	banner_l.modulate.a = 0.0
	root.add_child(banner_l)
	skill_l = _label("", 30, WHITE, f_big)
	skill_l.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	skill_l.position = Vector2(30, -120)
	skill_l.size = Vector2(520, 44)
	skill_l.add_theme_constant_override("outline_size", 8)
	skill_l.add_theme_color_override("font_outline_color", ASPHALT)
	skill_l.modulate.a = 0.0
	root.add_child(skill_l)
	if game.lab:
		lab_l = _label("", 17, WHITE, f_txt)
		lab_l.position = Vector2(24, 64)
		lab_l.add_theme_constant_override("outline_size", 6)
		lab_l.add_theme_color_override("font_outline_color", ASPHALT)
		root.add_child(lab_l)
	train_l = _label("", 22, WHITE, f_txt)
	train_l.position = Vector2(24, 20)
	train_l.add_theme_constant_override("outline_size", 8)     # (v0.17) legible sobre el cielo claro
	train_l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.06))
	train_l.visible = game.training and game.scenario == null
	root.add_child(train_l)
	var pb := Button.new()
	pb.text = "II"
	pb.add_theme_font_override("font", f_big)
	pb.add_theme_font_size_override("font_size", 28)
	pb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pb.position = Vector2(-96, 16)
	pb.size = Vector2(72, 60)
	pb.focus_mode = Control.FOCUS_NONE
	_style_button(pb, Color(ASPHALT, 0.8))
	pb.pressed.connect(toggle_pause)
	root.add_child(pb)

func _label(t: String, size: int, col: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _style_button(b: Button, bg: Color, fg := WHITE) -> void:
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg if st != "pressed" else bg.lightened(0.2)
		if st == "hover":
			sb.bg_color = bg.lightened(0.08)
		sb.corner_radius_top_left = 6
		sb.corner_radius_top_right = 6
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)

func _scoreboard() -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ASPHALT, 0.88)
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.border_width_bottom = 4
	sb.border_color = ORANGE
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.position = Vector2(-260, 0)
	panel.custom_minimum_size = Vector2(520, 84)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	panel.add_child(hb)
	for t in 2:
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", -8)
		var n := _label(Match.TEAM_NAMES[t] if t == 0 else str(game.cfg.get("rival_name", Match.TEAM_NAMES[1])), 18, ORANGE if t == 0 else CYAN, f_txt)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sc := _label("0", 44, WHITE, f_big)
		sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sc.custom_minimum_size = Vector2(110, 0)
		vb.add_child(n)
		vb.add_child(sc)
		score_l.append(sc)
		var pl := Panel.new()
		var dot := StyleBoxFlat.new()
		dot.bg_color = ORANGE if t == 0 else CYAN
		dot.set_corner_radius_all(7)
		pl.add_theme_stylebox_override("panel", dot)
		pl.custom_minimum_size = Vector2(14, 14)
		pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		poss_l.append(pl)
		if t == 0:
			hb.add_child(vb)
			hb.add_child(pl)
			var mid := VBoxContainer.new()
			mid.add_theme_constant_override("separation", -6)
			clock_l = _label("3:00", 30, WHITE, f_big)
			clock_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			shot_l = _label("12", 26, ORANGE, f_big)
			shot_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mid.add_child(clock_l)
			mid.add_child(shot_l)
			mid.custom_minimum_size = Vector2(90, 0)
			hb.add_child(mid)
		else:
			hb.add_child(pl)
			hb.add_child(vb)
	panel.visible = not game.training

## (v0.28) RIOT POWER: «corte» de anime al lanzar un poder. Franja en diagonal con el retrato, el nombre del poder
## y su grito; el partido está congelado mientras entra (Match.power.freeze). El tuyo entra por la izquierda en tu
## color; el del rival, por la derecha.
var cut_node: Control
var cut_t := 0.0
var cut := {}
const CUT_LEN := 1.25
func power_cutin(p, d: Dictionary) -> void:
	if cut_node == null:
		cut_node = Control.new()
		cut_node.set_anchors_preset(Control.PRESET_FULL_RECT)
		cut_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cut_node)
		cut_node.draw.connect(_draw_cut)
	var face := "res://assets/ui/face_%s.png" % p.cid
	cut = {"name": str(d.get("name", "PODER")), "cry": str(d.get("cry", "")), "col": Color(str(d.get("color", "#ffffff"))),
		"who": str(Db.chars[p.cid]["name"]), "mine": p.team == 0, "tex": load(face) if ResourceLoader.exists(face) else null}
	cut_t = 0.0001

func _draw_cut() -> void:
	if cut_t <= 0.0 or cut.is_empty():
		return
	var vs := cut_node.size
	var W := vs.x
	var H := vs.y
	var kin := clampf(cut_t / 0.13, 0.0, 1.0)
	kin = 1.0 - (1.0 - kin) * (1.0 - kin)
	var kout := clampf((cut_t - (CUT_LEN - 0.22)) / 0.22, 0.0, 1.0)
	var mine: bool = cut["mine"]
	var sgn := 1.0 if mine else -1.0
	var slide := (-(1.0 - kin) + kout) * W * 1.1 * sgn
	var col: Color = cut["col"]
	var ink := Color(0.04, 0.04, 0.06)
	var y0 := H * 0.27
	var y1 := H * 0.73
	var sk := H * 0.11 * sgn
	# velo oscuro
	cut_node.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.38 * kin * (1.0 - kout)))
	# franja
	var band := PackedVector2Array([Vector2(-80 + sk + slide, y0), Vector2(W + 80 + sk + slide, y0), Vector2(W + 80 - sk + slide, y1), Vector2(-80 - sk + slide, y1)])
	cut_node.draw_colored_polygon(band, Color(ink, 0.93))
	var th := H * 0.028
	cut_node.draw_colored_polygon(PackedVector2Array([Vector2(-80 + sk + slide, y0 - th), Vector2(W + 80 + sk + slide, y0 - th), Vector2(W + 80 + sk + slide, y0), Vector2(-80 + sk + slide, y0)]), col)
	cut_node.draw_colored_polygon(PackedVector2Array([Vector2(-80 - sk + slide, y1), Vector2(W + 80 - sk + slide, y1), Vector2(W + 80 - sk + slide, y1 + th), Vector2(-80 - sk + slide, y1 + th)]), col)
	# líneas de velocidad
	for i in 14:
		var ly := y0 + (y1 - y0) * (0.06 + 0.88 * fmod(i * 0.381, 1.0))
		var ph := fmod(cut_t * (2.6 + fmod(i * 0.73, 1.0) * 2.2) + i * 0.17, 1.0)
		var lx := (ph * 1.5 - 0.25) * W
		if not mine:
			lx = W - lx
		var ll := W * (0.10 + 0.14 * fmod(i * 0.57, 1.0))
		cut_node.draw_line(Vector2(lx + slide, ly), Vector2(lx - ll * sgn + slide, ly), Color(col.lerp(Color.WHITE, 0.5), 0.35), 2.0 + fmod(i * 1.3, 3.0))
	# retrato
	var ph2 := (y1 - y0) * 1.32
	var px := (W * 0.07 if mine else W * 0.93 - ph2) + slide * 1.25
	if cut["tex"] != null:
		var tex: Texture2D = cut["tex"]
		var asp := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
		cut_node.draw_texture_rect(tex, Rect2(px + 6, y1 - ph2 + 6, ph2 * asp, ph2), false, Color(col, 0.55))
		cut_node.draw_texture_rect(tex, Rect2(px, y1 - ph2, ph2 * asp, ph2), false)
	# textos
	var name: String = cut["name"]
	var fs := int(H * 0.17)
	var tw := f_big.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > W * 0.56:
		fs = int(fs * W * 0.56 / tw)
		tw = f_big.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var tx := (W * 0.36 if mine else W * 0.64 - tw) + slide * 0.8
	var ty := (y0 + y1) * 0.5 + fs * 0.3
	var head := "RIOT POWER · %s" % cut["who"] if mine else "PODER RIVAL · %s" % cut["who"]
	cut_node.draw_string(f_txt, Vector2(tx, ty - fs * 0.98), head, HORIZONTAL_ALIGNMENT_LEFT, -1, int(H * 0.05), Color(1, 1, 1, 0.85))
	cut_node.draw_string(f_big, Vector2(tx + 5, ty + 5), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.8))
	cut_node.draw_string(f_big, Vector2(tx, ty), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lerp(Color.WHITE, 0.25))
	cut_node.draw_string(f_txt, Vector2(tx, ty + H * 0.075), str(cut["cry"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(H * 0.058), Color.WHITE)
	# destello de entrada
	if cut_t < 0.12:
		cut_node.draw_rect(Rect2(Vector2.ZERO, vs), Color(col.lerp(Color.WHITE, 0.6), 0.55 * (1.0 - cut_t / 0.12)))

func _process(dt: float) -> void:
	if cut_t > 0.0:
		cut_t += dt
		if cut_t > CUT_LEN:
			cut_t = 0.0
		cut_node.queue_redraw()
	var r = game.rules
	score_l[0].text = str(r.score[0])
	score_l[1].text = str(r.score[1])
	var tl := maxf(r.time_left, 0.0)
	clock_l.text = "PRÓRROGA" if r.overtime else "%d:%02d" % [int(tl) / 60, int(tl) % 60]
	shot_l.text = str(int(ceil(r.shot_clock)))
	shot_l.add_theme_color_override("font_color", Color("#ff3b3b") if r.shot_clock <= 3.0 else WHITE)
	poss_l[0].modulate.a = 1.0 if r.possession == 0 else 0.12
	poss_l[1].modulate.a = 1.0 if r.possession == 1 else 0.12
	if r.need_clear and game.phase == "live":
		clear_l.text = "SACA EL BALÓN FUERA DEL ARCO" if r.possession == 0 else "EL RIVAL DEBE SACAR EL BALÓN"
		clear_l.add_theme_color_override("font_color", ORANGE if r.possession == 0 else CYAN)
		clear_l.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() / 120.0)
	else:
		clear_l.text = ""
	if lab_l != null:
		lab_l.text = lab_text()
	if sc_l != null and game.scenario != null:
		sc_l.text = scenario_text(game.scenario)
	if game.scenario is DunkBattle:
		_dunk_chooser(game.scenario)
	if game.training and not game.lab and game.scenario == null:
		var tr: Dictionary = Save.data["training"]
		train_l.text = "ENTRENAMIENTO  ·  ACIERTOS %d / %d  ·  PERFECTOS %d" % [tr["makes"], tr["attempts"], tr["perfects"]]
		if game.cfg.get("trial", false):
			# (v0.17) prueba gratis desde STREET RECRUITMENT: sin premios; PAUSA → MENÚ vuelve a los fichajes
			train_l.text = "PRUEBA GRATIS DE %s  ·  sin premios  ·  PAUSA → SALIR vuelve a FICHAR" % Db.chars[str(game.cfg.get("human", "kai"))]["name"]
	fb_t = maxf(0.0, fb_t - dt)
	draw_layer.queue_redraw()

## Registro del laboratorio: cada pulsación con su situación inicial, duración real y resultado.
## Perdida = pulsación válida sin resultado tras 1,5 s; duplicada = más de un resultado.
func lab_text() -> String:
	var hi = game.human_input
	var n := 0
	var lost := 0
	var dup := 0
	var ign := 0
	var lines: Array = []
	for e in hi.presses:
		n += 1
		var r: String = e["result"]
		if r.begins_with("ignorada"):
			ign += 1
		elif r == "" and game.sim_time - float(e["t"]) > 1.5 or r.begins_with("perdida"):
			lost += 1
		elif r.contains(" + "):
			dup += 1
	for k in range(maxi(0, hi.presses.size() - 8), hi.presses.size()):
		var e: Dictionary = hi.presses[k]
		var ms := "" if int(e["ms"]) < 0 else " %d ms" % e["ms"]
		var r2: String = e["result"] if e["result"] != "" else "…"
		lines.append("#%d %s%s → %s" % [e["id"], SEM_NAMES.get(e["sem"], e["sem"]), ms, r2.to_upper()])
	return "LABORATORIO DE CONTROLES · PEDIR para recibir · toque corto = finta\nPULSACIONES %d · PERDIDAS %d · DUPLICADAS %d · IGNORADAS %d\n%s" % [
		n, lost, dup, ign, "\n".join(lines)]

func toast(text: String, col: Color, dur := 1.0) -> void:
	toast_l.text = text
	toast_l.add_theme_color_override("font_color", col)
	if toast_tw:
		toast_tw.kill()
	toast_l.modulate.a = 1.0
	toast_l.scale = Vector2(1.15, 1.15)
	toast_l.pivot_offset = toast_l.size / 2
	toast_tw = create_tween()
	toast_tw.tween_property(toast_l, "scale", Vector2.ONE, 0.12)
	toast_tw.tween_interval(dur)
	toast_tw.tween_property(toast_l, "modulate:a", 0.0, 0.25)

## Aviso de habilidad activada (tuya en naranja, del rival en cian).
func skill_flash(name: String, mine: bool, prefix := "") -> void:
	skill_l.text = (prefix if prefix != "" else ("HABILIDAD · " if mine else "RIVAL · ")) + name.to_upper()
	skill_l.add_theme_color_override("font_color", ORANGE if mine else CYAN)
	if skill_tw:
		skill_tw.kill()
	skill_l.modulate.a = 1.0
	skill_l.position.x = 10
	skill_tw = create_tween()
	skill_tw.tween_property(skill_l, "position:x", 30.0, 0.12)
	skill_tw.tween_interval(0.9)
	skill_tw.tween_property(skill_l, "modulate:a", 0.0, 0.3)

func banner(text: String, dur := 1.0) -> void:
	banner_l.text = text
	if banner_tw:
		banner_tw.kill()
	banner_l.modulate.a = 1.0
	banner_tw = create_tween()
	banner_tw.tween_interval(dur)
	banner_tw.tween_property(banner_l, "modulate:a", 0.0, 0.3)

## (v0.14) Tras soltar: el momento (PERFECTO, BUEN TIRO, TEMPRANO, TARDE, MUY...) y debajo por qué era difícil
## (FUERA DE RANGO, TIRO FORZADO, BIEN DEFENDIDO, DESEQUILIBRADO) con la probabilidad que tenía.
func shot_feedback(info: Dictionary, make: bool) -> void:
	var v: Dictionary = Match.shot_verdict(info)
	var timing := str(info.get("timing", ""))
	fb_text = v["label"]
	fb_col = v["color"]
	fb_why = ("%s · %d %%" % [v["why"], int(round(100.0 * float(v["p"])))]) if v["why"] != "" else "%d %%" % int(round(100.0 * float(v["p"])))
	fb_t = 1.3
	if game.training and timing == "perfect":
		Save.data["training"]["perfects"] += 1

## Medidor de tiro junto al jugador controlado (breve y claro) y barra de energía.
func _draw_overlay() -> void:
	var p = game.controlled
	if p == null or game.cam == null or game.phase == "over":
		return
	var head: Vector3 = p.global_position + Vector3.UP * (p.H + 0.55 + p.air)
	if game.cam.is_position_behind(head):
		return
	var sp: Vector2 = game.cam.unproject_position(head)
	var x := sp.x + 46.0
	var y := sp.y - 20.0
	if p.state == Player.SHOOT and not p.st.get("released", true) and Save.setting("meter"):
		# barra vertical: abajo = inicio del tiro, arriba = último momento posible; franja verde = perfecto
		var rel := Db.ev("shoot", "release")
		var t0 := 0.1
		var t1 := rel + float(Db.rules["shot_timing"]["auto_release"])
		var hgt := 110.0
		var pw := Match.perfect_window(p)
		var fy := func(tt: float) -> float: return y + hgt * (1.0 - clampf((tt - t0) / (t1 - t0), 0.0, 1.0))
		draw_layer.draw_rect(Rect2(x - 3, y - 3, 20, hgt + 6), Color(ASPHALT, 0.85))
		var gy0: float = fy.call(rel + pw)
		var gy1: float = fy.call(rel - pw)
		# (v0.14) franja blanca = buen tiro; verde = perfecto; por encima, tarde (y si no sueltas, sale solo TARDE)
		var gd := float(Db.rules["shot_timing"]["good"])
		var by0: float = fy.call(rel + gd)
		var by1: float = fy.call(rel - gd)
		draw_layer.draw_rect(Rect2(x, by0, 14, by1 - by0), Color(WHITE, 0.18))
		draw_layer.draw_rect(Rect2(x, gy0, 14, gy1 - gy0), Color("#4be37a", 0.45))
		var cy: float = fy.call(p.t)
		var col := ORANGE
		if absf(p.t - rel) <= pw:
			col = Color("#4be37a")
		elif p.t > rel + pw:
			col = Color("#ff3b3b")
		draw_layer.draw_rect(Rect2(x, cy, 14, y + hgt - cy), Color(col, 0.95))
		draw_layer.draw_rect(Rect2(x - 5, cy - 2, 24, 4), WHITE)
		# (v0.14) presión del defensor junto al medidor: barra roja = cuánto te tapa ahora mismo
		var pr: float = game.contest(p)
		draw_layer.draw_rect(Rect2(x + 20, y - 3, 8, hgt + 6), Color(ASPHALT, 0.85))
		draw_layer.draw_rect(Rect2(x + 21, y + hgt * (1.0 - pr), 6, hgt * pr), Color("#ff3b3b", 0.9))
		draw_layer.draw_string(f_txt, Vector2(x + 32, y + 12), "PRESIÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(WHITE, 0.7))
	if fb_t > 0.0:
		var fs := 30
		draw_layer.draw_string(f_big, Vector2(x - 40, y - 12), fb_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(fb_col, minf(1.0, fb_t * 2.5)))
		if fb_why != "":
			draw_layer.draw_string(f_txt, Vector2(x - 40, y + 12), fb_why, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(WHITE, minf(0.9, fb_t * 2.5)))
	# energía
	var vs := draw_layer.get_viewport_rect().size
	var ex := 40.0
	var ey := vs.y - 330.0 * float(Save.setting("ui_scale"))
	draw_layer.draw_rect(Rect2(ex, ey, 160, 10), Color(ASPHALT, 0.7))
	draw_layer.draw_rect(Rect2(ex, ey, 160 * p.energy, 10), CYAN if p.energy > 0.25 else ORANGE)
	var pos_name: String = str(p.prof.get("short", p.position_id))
	draw_layer.draw_string(f_txt, Vector2(ex, ey - 6), "ENERGÍA · %s · %s" % [Db.chars[p.cid]["name"], pos_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(WHITE, 0.8))
	# (v0.28) RIOT POWER: barra del poder encima de la energía
	if game.power.enabled and not RiotPower.def(p.cid).is_empty():
		var pd: Dictionary = RiotPower.def(p.cid)
		var pc := Color(str(pd.get("color", "#ffffff")))
		var py := ey - 46.0
		var on: bool = p.power_on > 0.0
		var full: bool = p.power >= 1.0
		var frac: float = clampf(p.power_on / maxf(0.1, float(pd.get("dur", 6.0))), 0.0, 1.0) if on else p.power
		var blink := 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.012)
		draw_layer.draw_rect(Rect2(ex, py, 160, 10), Color(ASPHALT, 0.7))
		draw_layer.draw_rect(Rect2(ex, py, 160 * frac, 10), pc.lerp(WHITE, blink * 0.5) if (full or on) else Color(pc, 0.85))
		var txt := "%s · %.0f s" % [pd["name"], ceilf(p.power_on)] if on else ("¡%s LISTO!" % pd["name"] if full else "PODER · %s" % pd["name"])
		draw_layer.draw_string(f_txt, Vector2(ex, py - 6), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(pc.lerp(WHITE, 0.4), blink if full else 0.85))
	# habilidades equipadas: nombre y recarga
	var sy := ey + 30.0
	for id in p.skills.keys():
		var cd: float = p.skill_cd.get(id, 0.0)
		var ready := cd <= 0.0
		var nm: String = Db.skills[id]["name"]
		draw_layer.draw_rect(Rect2(ex, sy - 15, 8, 8), CYAN if ready else Color(WHITE, 0.3))
		draw_layer.draw_string(f_txt, Vector2(ex + 14, sy - 6), nm + ("" if ready else "  %.1f" % cd), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(WHITE, 0.85 if ready else 0.45))
		sy += 20.0

# ------------------------------------------------------------------ pausa

func toggle_pause() -> void:
	if game.phase == "over":
		return
	if game.replay != null and game.replay.playing:
		game.replay.stop()        # (v0.22) pausa durante la repetición: la salta
		return
	game.paused = not game.paused
	if game.paused:
		VInput.clear()
		pause_panel = _menu_panel("PAUSA", [["CONTINUAR", toggle_pause], ["REINICIAR", _restart], ["SALIR AL MENÚ", _to_menu]])
		var warn: String = {"kotc": "KING OF THE COURT: reiniciar o salir cuenta como DERROTA y la racha vuelve a 0.",
			"survival": "SURVIVAL COURT: reiniciar o salir cuenta como DERROTA y la serie termina.",
			"draft": "DRAFT CHALLENGE: reiniciar o salir cuenta como DERROTA y el draft termina."}.get(str(game.cfg.get("series", "")), "")
		if warn != "":
			# (v0.18) en KING OF THE COURT (v0.19: y en SURVIVAL y DRAFT) salir o reiniciar cuenta como derrota
			var wl := _label(warn, 22, ORANGE, f_txt)
			wl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
			wl.position = Vector2(-430, -70)
			wl.custom_minimum_size = Vector2(860, 0)
			wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pause_panel.add_child(wl)
	elif pause_panel != null:
		pause_panel.queue_free()
		pause_panel = null
	Sfx.play("ui_click", -6.0)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		toggle_pause()

func _menu_panel(title: String, items: Array) -> Control:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.06, 0.75)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-180, -150)
	vb.custom_minimum_size = Vector2(360, 300)
	vb.add_theme_constant_override("separation", 14)
	bg.add_child(vb)
	var t := _label(title, 56, WHITE, f_big)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.add_theme_font_override("font", f_big)
		b.add_theme_font_size_override("font_size", 30)
		b.custom_minimum_size = Vector2(360, 64)
		_style_button(b, ORANGE if it == items[0] else Color("#2a2d33"))
		b.pressed.connect(it[1])
		vb.add_child(b)
	return bg

## (v0.19) Otra vez con rivales nuevos (nueva semilla).
func _restart_new_seed() -> void:
	var c: Dictionary = game.cfg.duplicate(true)
	c["seed"] = int(Time.get_ticks_usec() & 0x7fffffff)
	get_tree().get_first_node_in_group("app").start_match(c)

func _restart() -> void:
	get_tree().get_first_node_in_group("app").start_match(game.cfg)

func _to_menu() -> void:
	get_tree().get_first_node_in_group("app").show_menu(menu_page())

## (v0.18) Página a la que se vuelve: la del modo del partido (o FICHAR tras una prueba gratis).
func menu_page() -> String:
	if game.cfg.get("trial", false):
		return "sign"
	if bool(game.cfg.get("custom", false)):
		return "custommatch"
	if game.cfg.has("challenge"):
		return "career"          # (v0.21) también los concursos de la historia
	var series := str(game.cfg.get("series", ""))
	if series != "":
		return series
	match str(game.cfg.get("mode", "")):
		"lastshot": return "lastshot"
		"contest": return "contest"
		"dunk": return "dunk"
		"streetlab": return "streetlab"
		"event": return "events"
		"career": return "career"
		"drill": return "train"
	return "main"

# ------------------------------------------------------------------ resultados

## (v0.22) Nombre del modo de un partido, para el historial del perfil.
static func mode_label(cfg: Dictionary) -> String:
	if bool(cfg.get("custom", false)):
		return "CUSTOM MATCH"
	match str(cfg.get("series", "")):
		"league": return "STREET LEAGUE"
		"cup": return "RIOT CUP"
		"kotc": return "KING OF THE COURT"
		"rival": return "RIVAL NIGHT"
		"survival": return "SURVIVAL COURT"
		"draft": return "DRAFT CHALLENGE"
	match str(cfg.get("mode", "")):
		"career": return "STORY MODE"
		"lastshot": return "LAST SHOT"
		"event": return "EVENTO"
	return "PARTIDO RÁPIDO"

## XP: 100 por jugar, +150 si ganas, +5 por punto, +8 por asistencia, +4 por rebote, +10 por robo o tapón.
## Monedas (economía local de prueba, ver KNOWN_ISSUES): 20 por jugar, +30 si ganas, +1 por punto propio.
static func coins_for(result: Dictionary) -> int:
	var c := 20
	for p in result["players"]:
		if p["human"]:
			c += int(p["stats"]["pts"])
			if p["team"] == result["winner"]:
				c += 30
	return c

static func xp_for(result: Dictionary) -> int:
	var xp := 100
	for p in result["players"]:
		if p["human"]:
			var s: Dictionary = p["stats"]
			xp += s["pts"] * 5 + s["ast"] * 8 + s["reb"] * 4 + (s["stl"] + s["blk"]) * 10
			if p["team"] == result["winner"]:
				xp += 150
	return xp

## (v0.14) Línea de premios: MVP, mejor anotador, asistente, reboteador y defensor (solo con lo registrado).
static func awards_text(result: Dictionary) -> String:
	var aw: Dictionary = result.get("awards", {})
	var ps: Array = result.get("players", [])
	var parts := []
	for e in [["mvp", "MVP", ""], ["scorer", "ANOTADOR", "pts"], ["assister", "ASISTENTE", "ast"], ["rebounder", "REBOTES", "reb"], ["defender", "DEFENSOR", ""]]:
		var i := int(aw.get(e[0], -1))
		if i < 0 or i >= ps.size():
			continue
		var nm: String = Db.chars[ps[i]["cid"]]["name"]
		var extra := ""
		if e[2] != "":
			extra = " (%d)" % int(ps[i]["stats"].get(e[2], 0))
		elif e[0] == "mvp":
			extra = " (%.1f)" % float(ps[i].get("rating", 0.0))
		elif e[0] == "defender":
			extra = " (%d rob · %d tap)" % [int(ps[i]["stats"].get("stl", 0)), int(ps[i]["stats"].get("blk", 0))]
		parts.append("%s: %s%s" % [e[1], nm, extra])
	return "   ·   ".join(parts)

func show_results(result: Dictionary) -> void:
	VInput.clear()
	var won: bool = result["winner"] == 0
	var my_cid: String = game.controlled.cid if game.controlled != null else Save.data["selected"]
	# (v0.14) MVP: si el MVP es tu jugador, un pequeño extra (data/economy.json → mvp_bonus)
	var aw: Dictionary = result.get("awards", {})
	var mvp_i := int(aw.get("mvp", -1))
	var my_mvp: bool = mvp_i >= 0 and result["players"][mvp_i]["human"]
	var mb: Dictionary = Db.economy.get("mvp_bonus", {}) if my_mvp else {}
	# (v0.17) premio fijo por formato y resultado (data/economy.json → match), MVP y primera victoria del día
	var rw := Save.match_rewards(int(game.cfg.get("format", 3)), won, my_mvp)
	var xp := int(rw["xp"])
	var coins := int(rw["coins"])
	var gems := int(rw["gems"])
	# una sola entrega por partido (clave única del partido): volver a mostrar esta pantalla no paga dos veces
	# (v0.19) DRAFT: con un personaje prestado (no fichado), su experiencia va a tu personaje elegido
	var xp_cid: String = Save.data["selected"] if bool(game.cfg.get("loan", false)) else my_cid
	var gr := {"coins": coins, "xp": xp, "char": xp_cid, "char_xp": xp, "gems": gems}
	if rw.get("first_win", false):
		gr["first_win_day"] = rw["first_win_day"]
	var g := Save.grant(game.match_id, gr)
	if g["granted"]:
		var prof: Dictionary = Save.data["profile"]
		prof["games"] += 1
		if won:
			prof["wins"] += 1
		if my_mvp:
			prof["mvp"] += 1
		for p in result["players"]:
			if p["human"]:
				for k in ["pts", "ast", "reb", "stl", "blk", "fgm", "fga", "tov", "tpm", "dnk"]:
					var key: String = {"pts": "points", "ast": "assists", "reb": "rebounds", "stl": "steals", "blk": "blocks", "fgm": "fgm", "fga": "fga",
						"tov": "turnovers", "tpm": "tpm", "dnk": "dunks"}[k]
					prof[key] += p["stats"][k]
		# (v0.22) historial del PERFIL
		var mine: Dictionary = {}
		for p in result["players"]:
			if p["human"]:
				mine = p["stats"]
		Save.add_history({"id": game.match_id, "date": Time.get_date_string_from_system(), "mode": mode_label(game.cfg),
			"cid": my_cid, "won": won, "score": [int(result["score"][0]), int(result["score"][1])],
			"rival": str(game.cfg.get("rival_name", "BLOCK 7")), "fmt": int(game.cfg.get("format", 3)), "mvp": my_mvp,
			"pts": int(mine.get("pts", 0)), "reb": int(mine.get("reb", 0)), "ast": int(mine.get("ast", 0)),
			"stl": int(mine.get("stl", 0)), "blk": int(mine.get("blk", 0))})
		Save.save_game()
	var lv: Dictionary = g.get("account", {"level_before": Save.data["profile"]["level"], "level": Save.data["profile"]["level"], "xp": Save.data["profile"]["xp"], "next": Save.xp_for_next(Save.data["profile"]["level"])})
	var clv: Dictionary = g.get("char", {"level_before": Save.char_level(xp_cid), "level": Save.char_level(xp_cid)})
	if not g["granted"]:
		xp = 0
		coins = 0
		gems = 0
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.06, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	results_panel = bg
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-430, -320)
	vb.custom_minimum_size = Vector2(860, 640)
	vb.add_theme_constant_override("separation", 6)
	bg.add_child(vb)
	var t := _label("VICTORIA" if won else "DERROTA", 76, ORANGE if won else CYAN, f_big)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var sc := _label("RIOT  %d  —  %d  %s" % [result["score"][0], result["score"][1], str(game.cfg.get("rival_name", "BLOCK 7"))], 34, WHITE, f_big)
	sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 20)
	vb.add_child(grid)
	for h in ["JUGADOR", "PTS", "AST", "REB", "ROB", "TAP", "PÉR", "TC", "%", "VAL"]:
		grid.add_child(_label(h, 20, Color(WHITE, 0.6), f_txt))
	var pi := -1
	for p in result["players"]:
		pi += 1
		var s: Dictionary = p["stats"]
		var nm: String = ("» " if p["human"] else "") + Db.chars[p["cid"]]["name"] + (" (R)" if p["team"] == 0 else (" (RIV)" if game.cfg.has("rival_name") else " (B7)"))
		if pi == mvp_i:
			nm += " MVP"
		var col := ORANGE if p["team"] == 0 else CYAN
		var pct := "—" if s["fga"] == 0 else "%d%%" % int(round(100.0 * s["fgm"] / s["fga"]))
		var cells := [nm, s["pts"], s["ast"], s["reb"], s["stl"], s["blk"], s.get("tov", 0), "%d/%d" % [s["fgm"], s["fga"]], pct,
			"%.1f" % float(p.get("rating", 0.0))]
		for ci in cells.size():
			# (v0.12) antes comparaba cada valor (números) con el nombre (texto): error de script que cortaba
			# la pantalla de resultados a medias
			grid.add_child(_label(str(cells[ci]), 22, col if ci == 0 else WHITE, f_txt))
	var al := _label(awards_text(result), 20, Color(WHITE, 0.8), f_txt)
	al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(al)
	if my_mvp and g["granted"]:
		var ml := _label("¡ERES EL MVP!  +%d monedas · +%d XP · +%d gema" % [int(mb.get("coins", 0)), int(mb.get("xp", 0)), int(mb.get("gems", 0))], 22, Color("#ffd23a"), f_txt)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(ml)
	var xl := _label("+%d XP   ·   NIVEL %d   (%d / %d)" % [xp, lv["level"], lv["xp"], lv["next"]], 28, WHITE, f_big)
	if lv["level"] > lv["level_before"]:
		xl.text += "   ¡SUBES DE NIVEL!"
	xl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(xl)
	if rw.get("first_win", false) and g["granted"]:
		var fl := _label("¡PRIMERA VICTORIA DEL DÍA!  (incluida abajo)", 22, Color("#ffd23a"), f_txt)
		fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(fl)
	var cl := _label("+%d MONEDAS · +%d GEMAS (total %d)   ·   %s NIVEL %d%s" % [coins, gems, int(Save.data["coins"]), Db.chars[xp_cid]["name"],
		clv["level"], "  ¡SUBE!" if clv["level"] > clv["level_before"] else ""], 24, CYAN, f_txt)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cl)
	# (v0.18) partido de un modo (rey de la pista, copa, liga): avanza el modo y ofrece el siguiente partido
	var items := [["REPETIR", _restart], ["MENÚ", _to_menu]]
	if str(game.cfg.get("series", "")) != "":
		mode_out = Modes.on_result(game.cfg, result, game.match_id)
		vb.add_theme_constant_override("separation", 2)
		var mt := _label(str(mode_out.get("title", "")) + "   ·   " + "   ·   ".join(mode_out.get("lines", []) as Array), 21, Color("#ffd23a"), f_txt)
		mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mt.custom_minimum_size = Vector2(860, 0)
		vb.add_child(mt)
		items = []
		var nxt: Dictionary = mode_out.get("next", {})
		if not nxt.is_empty():
			items.append([str(mode_out.get("next_text", "SIGUIENTE")), func(): get_tree().get_first_node_in_group("app").start_match(nxt)])
		items.append(["MENÚ", _to_menu])
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 20)
	vb.add_child(hb)
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.name = "Next" if it == items[0] and it[0] != "REPETIR" and it[0] != "MENÚ" else str(it[0])
		b.add_theme_font_override("font", f_big)
		b.add_theme_font_size_override("font_size", 30)
		b.custom_minimum_size = Vector2(280, 64)
		_style_button(b, ORANGE if it == items[0] else Color("#2a2d33"))
		b.pressed.connect(it[1])
		hb.add_child(b)

# ------------------------------------------------------------------ desafíos y ejercicios

## Panel de objetivos (arriba a la izquierda) e introducción con EMPEZAR (el partido espera en pausa).
func scenario_start(sc) -> void:
	sc_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ASPHALT, 0.78)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sc_box.add_theme_stylebox_override("panel", sb)
	sc_box.position = Vector2(20, 16)
	sc_box.custom_minimum_size = Vector2(430, 0)
	sc_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_l = RichTextLabel.new()
	sc_l.bbcode_enabled = true
	sc_l.fit_content = true
	sc_l.scroll_active = false
	sc_l.custom_minimum_size = Vector2(430, 0)
	sc_l.add_theme_font_override("normal_font", f_txt)
	sc_l.add_theme_font_override("bold_font", f_big)
	sc_l.add_theme_font_size_override("normal_font_size", 19)
	sc_l.add_theme_font_size_override("bold_font_size", 22)
	sc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_box.add_child(sc_l)
	root.add_child(sc_box)
	sc_l.text = scenario_text(sc)
	if sc.has_method("intro"):
		# (v0.19) concursos: su propia presentación
		var d: Dictionary = sc.intro()
		_intro(str(d["title"]), str(d["body"]), str(d["small"]), str(d["goals"]))
	elif sc.kind == "drill":
		_intro(sc.title, sc.what, str(sc.def.get("detail", "")), "Objetivo: %d aciertos. Si fallas te diremos por qué y se repite." % sc.goal)
	else:
		var objs := []
		for o in sc.objectives_status():
			objs.append(("✗ " if o["fail"] else "• ") + str(o["text"]))
		var su: Dictionary = sc.def.get("setup", {})
		var sub := "%s · %s · %d s" % [str(sc.def.get("who", "")), ["", "1 CONTRA 1", "2 CONTRA 2", "3 CONTRA 3"][int(su.get("format", 3))], int(su.get("time", 120))]
		if sc.kind in ["lastshot", "event"]:
			# (v0.18) marcador, tiempo y balón de la situación
			var s0: Array = su.get("score", [0, 0])
			sub = "%s · MARCADOR %d - %d · QUEDAN %d s · BALÓN %s" % [["", "1 CONTRA 1", "2 CONTRA 2", "3 CONTRA 3"][int(su.get("format", 3))],
				int(s0[0]), int(s0[1]), int(su.get("time", 60)), "TUYO" if int(su.get("first", 0)) == 0 else "DEL RIVAL"]
			if str(sc.def.get("theme", "")) != "":
				sub += "\nTEMA DE LA SEMANA: " + str(sc.def["theme"])
			if str(su.get("human", "selected")) != Save.data["selected"] and str(su.get("human", "selected")) != "selected":
				sub += "\nJuegas con %s (prestado: no se ficha)." % str(Db.chars[str(su["human"])]["name"])
		_intro(str(sc.def["title"]), str(sc.def.get("intro", "")), sub + "\n" + str(sc.def.get("tip", "")), "\n".join(objs))

func _intro(title: String, body: String, small: String, goals: String) -> void:
	game.paused = true
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.06, 0.8)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	intro_panel = bg
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-400, -230)
	vb.custom_minimum_size = Vector2(800, 0)
	vb.add_theme_constant_override("separation", 10)
	bg.add_child(vb)
	var t := _label(title, 54, ORANGE, f_big)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	for pair in [[body, 25, WHITE], [small, 20, Color(WHITE, 0.7)], [goals, 22, CYAN]]:
		if str(pair[0]) == "":
			continue
		var l := _label(str(pair[0]), pair[1], pair[2], f_txt)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(800, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	var b := Button.new()
	b.text = "EMPEZAR"
	b.add_theme_font_override("font", f_big)
	b.add_theme_font_size_override("font_size", 32)
	b.custom_minimum_size = Vector2(300, 66)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_button(b, ORANGE)
	b.pressed.connect(func():
		bg.queue_free()
		intro_panel = null
		VInput.clear()
		game.paused = false)
	vb.add_child(b)

func scenario_text(sc) -> String:
	if sc.has_method("hud_text"):
		return sc.hud_text()
	var out := "[b]%s[/b]\n" % (sc.title if sc.kind == "drill" else str(sc.def["title"]))
	if sc.kind == "drill":
		out += "%s\n[color=#16c6d8]ACIERTOS %d / %d[/color]  ·  intentos %d\n" % [sc.what, sc.ok_count, sc.goal, sc.tries]
		if sc.feedback != "":
			out += "[color=%s]%s[/color]" % ["#7ee08a" if sc.feedback_ok else "#ff8a4a", sc.feedback]
		return out
	for o in sc.objectives_status():
		var col := "#7ee08a" if o["ok"] else ("#ff8a4a" if o["fail"] else "#f2ede4")
		var mark := "✓" if o["ok"] else ("!" if o["fail"] else "○")
		out += "[color=%s]%s %s  %d/%d[/color]\n" % [col, mark, o["text"], o["cur"], o["goal"]]
	return out.strip_edges()

## Resultado del desafío o ejercicio: victoria/derrota con el motivo, recompensa (o «ya recibida») y
## REINTENTAR / SIGUIENTE / MENÚ.
func show_scenario_result(sc) -> void:
	VInput.clear()
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.06, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	results_panel = bg
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-420, -230)
	vb.custom_minimum_size = Vector2(840, 0)
	vb.add_theme_constant_override("separation", 10)
	bg.add_child(vb)
	var head := ("SUPERADO" if sc.won else "NO SUPERADO") if sc.kind in ["career", "lastshot", "event"] else ("EJERCICIO COMPLETADO" if sc.won else "OTRA VEZ")
	if sc.has_method("result_head"):
		head = sc.result_head()
	if dunk_panel != null:
		dunk_panel.visible = false
	var t := _label(head, 68, ORANGE if sc.won else CYAN, f_big)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var why := _label(sc.why, 26, WHITE, f_txt)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.custom_minimum_size = Vector2(840, 0)
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(why)
	var st := _label(scenario_text(sc).replace("[b]", "").replace("[/b]", ""), 20, Color(WHITE, 0.8), f_txt)
	# quita las etiquetas de color del texto de objetivos
	var re := RegEx.new()
	re.compile("\\[/?color[^\\]]*\\]")
	st.text = re.sub(st.text, "", true)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.custom_minimum_size = Vector2(840, 0)
	if not sc.kind in ["contest", "contest_x", "dunk"]:
		vb.add_child(st)     # (v0.19) en el concurso de triples el resumen ya va en las líneas del resultado
	var rw := ""
	if "result_lines" in sc:
		rw = "\n".join(sc.result_lines)     # (v0.19) concursos: puntos, clasificación y premios
	elif sc.won:
		var g: Dictionary = sc.reward_out
		if g.get("granted", false):
			var parts := ["+%d MONEDAS" % int(g.get("coins", 0))]
			var r: Dictionary = sc.reward_for()
			if int(r.get("xp", 0)) > 0:
				parts.append("+%d XP" % int(r["xp"]))
			if int(g.get("gems", 0)) > 0:
				parts.append("+%d GEMAS" % int(g["gems"]))
			for it in g.get("items", []):
				parts.append("PRENDA NUEVA: " + str(Db.items[it]["name"]).to_upper())
			rw = "RECOMPENSA  ·  " + "   ·   ".join(parts)
		else:
			rw = "Recompensa ya recibida la primera vez (no se repite)."
	if rw != "":
		var rl := _label(rw, 26, ORANGE, f_big)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.custom_minimum_size = Vector2(840, 0)
		vb.add_child(rl)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 20)
	vb.add_child(hb)
	var items := [["REINTENTAR", _restart]]
	if sc.kind in ["contest", "dunk"]:
		items = [["OTRA VEZ", _restart_new_seed]]
	var nxt := _next_cfg(sc)
	if sc.won and not nxt.is_empty():
		items = [["SIGUIENTE", func(): get_tree().get_first_node_in_group("app").start_match(nxt)], ["REPETIR", _restart]]
	items.append(["MENÚ", _to_menu])
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.add_theme_font_override("font", f_big)
		b.add_theme_font_size_override("font_size", 30)
		b.custom_minimum_size = Vector2(230, 64)
		_style_button(b, ORANGE if it == items[0] else Color("#2a2d33"))
		b.pressed.connect(it[1])
		hb.add_child(b)

func _next_cfg(sc) -> Dictionary:
	if sc.kind == "lastshot":
		var ls: Array = Events.lastshot_list()
		for i in ls.size() - 1:
			if ls[i]["id"] == sc.def["id"] and Events.lastshot_open(i + 1):
				return Events.lastshot_cfg(str(ls[i + 1]["id"]))
		return {}
	var cur_id: String = str(sc.story.get("id", "")) if not sc.story.is_empty() else (str(sc.def["id"]) if sc.kind == "career" else "")
	if cur_id == "":
		return {}
	var cs: Array = Career.challenges()
	for i in cs.size() - 1:
		if cs[i]["id"] == cur_id:
			return Career.match_cfg(cs[i + 1]["id"])
	return {}

# ------------------------------------------------------------------ (v0.19) DUNK BATTLE

## Panel para elegir el mate (y si va solo o en alley-oop) entre intentos.
func _dunk_chooser(sc) -> void:
	var want: bool = sc.phase == "choose" and not sc.done and intro_panel == null and pause_panel == null
	if not want:
		if dunk_panel != null:
			dunk_panel.visible = false
		return
	if dunk_panel != null and dunk_built == sc.n_att and dunk_panel.visible:
		return
	if dunk_panel != null:
		dunk_panel.queue_free()
	dunk_built = sc.n_att
	var bg := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ASPHALT, 0.9)
	sb.set_corner_radius_all(10)
	sb.border_width_bottom = 4
	sb.border_color = ORANGE
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	bg.add_theme_stylebox_override("panel", sb)
	bg.set_anchors_preset(Control.PRESET_CENTER)
	bg.position = Vector2(-430, -60)
	bg.custom_minimum_size = Vector2(860, 0)
	root.add_child(bg)
	dunk_panel = bg
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	bg.add_child(vb)
	var rd: Array = sc.C.get("rounds", [])
	var t := _label("ELIGE EL MATE · %s %d/%d" % [str(rd[sc.round_i]["name"]), sc.att_i + 1, int(rd[sc.round_i]["dunks"])], 30, ORANGE, f_big)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	var dunks: Dictionary = sc.C.get("dunks", {})
	for id in dunks.keys():
		var b := Button.new()
		var n := int(sc.used.get(id, 0))
		b.text = "%s\nDIF %d%s" % [str(dunks[id]["name"]), int(dunks[id]["diff"]), (" · USADO %d" % n) if n > 0 else ""]
		b.name = "Dunk_" + id
		b.add_theme_font_override("font", f_txt)
		b.add_theme_font_size_override("font_size", 22)
		b.custom_minimum_size = Vector2(196, 78)
		b.focus_mode = Control.FOCUS_NONE
		_style_button(b, ORANGE if sc.choice == id else Color("#2a2d33"))
		b.pressed.connect(func(): sc.choose(id, sc.alley); dunk_built = -1)
		hb.add_child(b)
	var hb2 := HBoxContainer.new()
	hb2.alignment = BoxContainer.ALIGNMENT_CENTER
	hb2.add_theme_constant_override("separation", 10)
	vb.add_child(hb2)
	for opt in [[false, "SOLO"], [true, "ALLEY-OOP (+3)"]]:
		var b2 := Button.new()
		b2.text = opt[1]
		b2.name = "Alley_" + ("si" if opt[0] else "no")
		b2.add_theme_font_override("font", f_big)
		b2.add_theme_font_size_override("font_size", 24)
		b2.custom_minimum_size = Vector2(230, 56)
		b2.focus_mode = Control.FOCUS_NONE
		_style_button(b2, CYAN if sc.alley == opt[0] else Color("#2a2d33"))
		var v: bool = opt[0]
		b2.pressed.connect(func(): sc.choose(sc.choice, v); dunk_built = -1)
		hb2.add_child(b2)
	var go := Button.new()
	go.text = "¡A MACHACAR!"
	go.name = "DunkGo"
	go.add_theme_font_override("font", f_big)
	go.add_theme_font_size_override("font_size", 28)
	go.custom_minimum_size = Vector2(280, 56)
	go.focus_mode = Control.FOCUS_NONE
	_style_button(go, ORANGE)
	go.pressed.connect(func(): VInput.clear(); sc.begin_attempt())
	hb2.add_child(go)
	var tip := _label("Repetir un mate puntúa menos (variedad). Más difícil = más puntos, pero tienes %d s." % int(sc.C.get("attempt_time", 12.0)), 18, Color(WHITE, 0.7), f_txt)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tip)
