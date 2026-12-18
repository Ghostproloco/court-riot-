## (v0.22) Repetición de los mates: graba lo que se dibuja (posiciones, giros, animación y su punto, balón) de
## los últimos 4 s y, tras un mate o alley-oop, lo vuelve a poner a cámara lenta desde una cámara baja junto al
## aro. Mientras dura, el partido está parado (no corre el reloj). Tocar la pantalla la salta.
## No graba nada sin pantalla (pruebas y simulaciones) ni si la repetición está desactivada en AJUSTES.
class_name Replay
extends Node

const KEEP := 4.0          # segundos guardados
const BEFORE := 1.6        # segundos antes del mate que se ven
const AFTER := 0.8         # y después
const SPEED := 0.5         # cámara lenta
const WAIT := 0.9          # espera tras el mate antes de empezar (deja ver la caída y el público)

var game
var frames: Array = []     # [{dt, ball, pl: [[pos, rot_y, model_rot_y, model_y, anim, anim_pos]]}]
var playing := false
var pending := -1.0        # cuenta atrás hasta empezar (-1 = nada pendiente)
var mark := 0              # fotograma del mate
var focus                  # jugador que machacó
var _i := 0.0              # fotograma que se reproduce (con decimales)
var _end := 0
var _was_paused := false
var _cam: Camera3D
var _ui: CanvasLayer
var _angle := 0.0
var played := 0            # repeticiones vistas en el partido (pruebas)
var _target := Vector3.ZERO
var _hidden := []          # capas del partido (HUD, controles) escondidas mientras dura

func setup(g) -> void:
	game = g

func enabled() -> bool:
	return game != null and not game.headless and bool(Save.setting("replays"))

## Llamar cada fotograma dibujado (Match._process), después de colocar a los jugadores.
func record(dt: float) -> void:
	if playing or not enabled() or game.paused:
		return
	var pl := []
	for p in game.players:
		var v = p.visual
		if v == null or v.ap == null:
			pl.append(null)
			continue
		pl.append([p.position, v.rotation.y, v.model.rotation.y, v.model.position.y, str(v.ap.current_animation), v.ap.current_animation_position])
	frames.append({"dt": dt, "ball": game.ball.mesh.global_position if game.ball.mesh != null else game.ball.position, "pl": pl})
	var total := 0.0
	for f in frames:
		total += float(f["dt"])
	while total > KEEP and frames.size() > 2:
		total -= float(frames[0]["dt"])
		frames.pop_front()
		mark -= 1
	if pending >= 0.0:
		pending -= dt
		if pending < 0.0:
			start()

## Un mate: la repetición empezará en WAIT segundos.
func trigger(p) -> void:
	if not enabled() or playing or pending >= 0.0:
		return
	focus = p
	mark = frames.size()
	pending = WAIT

func start() -> void:
	pending = -1.0
	if frames.size() < 10 or game.phase == "over" or game.rules.over:
		return
	# desde BEFORE segundos antes del mate hasta el final de lo grabado (WAIT después)
	var t := 0.0
	var first := clampi(mark, 0, frames.size() - 1)
	while first > 0 and t < BEFORE:
		t += float(frames[first]["dt"])
		first -= 1
	var last := clampi(mark, 0, frames.size() - 1)
	t = 0.0
	while last < frames.size() - 1 and t < AFTER:
		last += 1
		t += float(frames[last]["dt"])
	_i = float(first)
	_end = last
	playing = true
	played += 1
	_was_paused = game.paused
	game.paused = true
	VInput.clear()
	_angle = 0.0
	_target = Vector3.ZERO
	_hidden.clear()
	for k in ["hud", "touch"]:
		var layer = game.get(k)
		if layer != null and layer is CanvasLayer and layer.visible:
			layer.visible = false
			_hidden.append(layer)
	_cam = Camera3D.new()
	_cam.fov = 58.0
	game.add_child(_cam)
	_cam.current = true
	_build_ui()
	_apply(int(_i))
	_place_cam(true)

## Avanza la repetición (Match._process la llama en lugar de dibujar el partido).
func tick(dt: float) -> void:
	if not playing:
		return
	var budget := dt * SPEED
	while budget > 0.0 and int(_i) < _end:
		var fd := float(frames[int(_i)]["dt"])
		var rest := fd * (1.0 - (_i - floorf(_i)))
		if budget >= rest:
			budget -= rest
			_i = floorf(_i) + 1.0
		else:
			_i += budget / maxf(fd, 1e-4)
			budget = 0.0
	_apply(int(_i))
	_angle += dt * 0.25
	_place_cam()
	if int(_i) >= _end:
		stop()

func _apply(k: int) -> void:
	var f: Dictionary = frames[clampi(k, 0, frames.size() - 1)]
	for j in game.players.size():
		var e = f["pl"][j] if j < (f["pl"] as Array).size() else null
		if e == null:
			continue
		var p = game.players[j]
		var v = p.visual
		p.position = e[0]
		v.rotation.y = e[1]
		v.model.rotation.y = e[2]
		v.model.position.y = e[3]
		if str(e[4]) != "" and v.ap.has_animation(str(e[4])):
			if str(v.ap.current_animation) != str(e[4]):
				v.ap.play(str(e[4]), 0.0)
			v.ap.seek(float(e[5]), true)
	if game.ball.mesh != null:
		game.ball.mesh.global_position = f["ball"]
		game.ball.shadow.global_position = Vector3(f["ball"].x, 0.012, f["ball"].z)

func _place_cam(snap := false) -> void:
	if _cam == null:
		return
	var rim: Vector3 = Court.rim()
	var fp: Vector3 = focus.position if focus != null else rim + Vector3(0, 0, 3)
	# encuadre lateral del tramo jugador-aro (máx. 6 m): los dos dentro de la imagen
	var seg := Vector3(fp.x - rim.x, 0, fp.z - rim.z).limit_length(6.0)
	var want := Vector3(rim.x + seg.x * 0.5, lerpf(rim.y, 1.3, 0.5), rim.z + seg.z * 0.5)
	_target = want if snap or _target == Vector3.ZERO else _target.lerp(want, 0.06)
	var dir := seg.normalized() if seg.length() > 0.3 else Vector3(0, 0, 1)
	var side := Vector3(dir.z, 0, -dir.x)
	if side.x < 0.0:
		side = -side                 # siempre del mismo lado (no salta de un lado a otro)
	# un poco por delante (hacia el jugador) y girando despacio
	var a := _angle * 0.6
	var v := (side * cos(a) + dir * (0.12 + sin(a) * 0.25)).normalized()
	var dist := 4.8 + seg.length() * 0.55
	var pos := _target + v * dist + Vector3(0, -0.4, 0)
	pos.y = maxf(pos.y, 1.1)
	# dentro de la valla de la cancha (si no, la tela metálica tapa la imagen)
	var b: Dictionary = Db.court.get("bounds", {"x": [-9.1, 9.1], "z": [-4.1, 14.0]})
	pos.x = clampf(pos.x, float(b["x"][0]) + 0.8, float(b["x"][1]) - 0.8)
	pos.z = clampf(pos.z, float(b["z"][0]) + 0.8, float(b["z"][1]) - 0.8)
	_cam.global_position = pos
	_cam.look_at(_target, Vector3.UP)

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 20
	game.add_child(_ui)
	var bars := ColorRect.new()
	bars.color = Color(0, 0, 0, 0)
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(bars)
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color(0, 0, 0, 0.85)
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		b.custom_minimum_size = Vector2(0, 46)
		if not top:
			b.position.y = -46
			b.grow_vertical = Control.GROW_DIRECTION_BEGIN
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(b)
	var l := Label.new()
	l.text = "▣ REPETICIÓN  ·  toca para saltar"
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color("#ff6a1a"))
	l.position = Vector2(24, 8)
	_ui.add_child(l)
	var skip := Button.new()
	skip.name = "ReplaySkip"
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.set_anchors_preset(Control.PRESET_FULL_RECT)
	skip.pressed.connect(stop)
	_ui.add_child(skip)

func stop() -> void:
	if not playing:
		return
	playing = false
	# vuelve a dibujar el partido donde estaba (el último fotograma grabado es el de ahora)
	_apply(frames.size() - 1)
	for p in game.players:
		if p.visual != null:
			p.visual.cur = ""          # la animación del estado actual se vuelve a poner sola
	for layer in _hidden:
		if is_instance_valid(layer):
			layer.visible = true
	_hidden.clear()
	if _ui != null:
		_ui.queue_free()
		_ui = null
	if _cam != null:
		_cam.queue_free()
		_cam = null
	if game.cam != null:
		game.cam.current = true
		game.cam.cut()
	game.paused = _was_paused
	frames.clear()
	VInput.clear()
