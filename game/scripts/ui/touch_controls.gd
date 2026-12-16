## Controles táctiles: joystick a la izquierda (fijo o flotante, zona muerta ajustable) y botones
## contextuales grandes a la derecha. Multitáctil: cada dedo se asigna a un control por su índice.
## Se ocultan si se usa teclado o mando y vuelven al tocar la pantalla.
class_name TouchControls
extends CanvasLayer

const BTN := ["shoot", "pass", "action", "sprint"]

var game
var pad: Control
var font: Font
var touches := {}       # índice -> "stick" | nombre de botón
var stick_base := Vector2.ZERO
var stick_pos := Vector2.ZERO
var stick_on := false
var visible_now := true

func setup(g) -> void:
	game = g
	layer = 5
	font = load("res://assets/fonts/Anton-Regular.ttf")
	pad = Control.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad)
	add_child(pad)
	VInput.active = true

func _scale() -> float:
	return float(Save.setting("ui_scale")) * float(Save.setting("button_size"))

func _safe() -> Rect2:
	var vs := pad.get_viewport_rect().size
	var r := Rect2(Vector2.ZERO, vs)
	var sa := DisplayServer.get_display_safe_area()
	var ws := DisplayServer.window_get_size()
	if sa.size.x > 0 and ws.x > 0:
		var k := vs.x / float(ws.x)
		r = Rect2(Vector2(sa.position) * k, Vector2(sa.size) * k)
	return r.grow(-12.0)

func layout() -> Dictionary:
	var r := _safe()
	var s := _scale()
	var br := r.end
	return {
		"shoot": [br + Vector2(-140, -135) * s, 84.0 * s],
		"pass": [br + Vector2(-300, -92) * s, 58.0 * s],
		"action": [br + Vector2(-268, -248) * s, 58.0 * s],
		"sprint": [br + Vector2(-112, -300) * s, 50.0 * s],
		"stick": [Vector2(r.position.x, r.end.y) + Vector2(175, -170) * s, 100.0 * s],
	}

func labels() -> Dictionary:
	var p = game.controlled
	if p == null:
		return {}
	var b: Ball = game.ball
	if p.has_ball:
		var shoot := "TIRAR"
		if p.dist_rim() < 3.4:
			shoot = "MATE" if p.can_dunk(p.dist_rim()) else "BANDEJA"
		return {"shoot": shoot, "pass": "PASAR", "action": "REGATE", "sprint": "SPRINT"}
	var offense: bool = b.state in [Ball.S.HELD, Ball.S.PASS] and b.last_touch_team == p.team
	if offense:
		return {"shoot": "SALTAR", "pass": "PEDIR", "action": "", "sprint": "SPRINT"}
	return {"shoot": "REBOTE" if b.is_free() else "TAPÓN", "pass": "CAMBIO", "action": "ROBAR", "sprint": "PRESIÓN"}

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		if visible_now:
			visible_now = false
			pad.queue_redraw()
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if not visible_now:
			visible_now = true
		if e.pressed:
			_touch_down(e.index, e.position)
		else:
			_touch_up(e.index)
		pad.queue_redraw()
	elif event is InputEventScreenDrag:
		var e2: InputEventScreenDrag = event
		if touches.get(e2.index, "") == "stick":
			stick_pos = e2.position
			_update_stick()
			pad.queue_redraw()

func _touch_down(idx: int, pos: Vector2) -> void:
	if game.paused or game.phase == "over":
		return
	var vs := pad.get_viewport_rect().size
	if pos.y < 90 and pos.x > vs.x - 140:
		return   # botón de pausa
	var L := layout()
	for b in BTN:
		var c: Vector2 = L[b][0]
		if pos.distance_to(c) < L[b][1] * 1.25:
			touches[idx] = b
			VInput.press(b)
			return
	if pos.x < vs.x * 0.48:
		touches[idx] = "stick"
		stick_on = true
		if Save.setting("joystick") == "floating":
			stick_base = pos
		else:
			stick_base = L["stick"][0]
		stick_pos = pos
		_update_stick()

func _touch_up(idx: int) -> void:
	var what: String = touches.get(idx, "")
	touches.erase(idx)
	if what == "stick":
		stick_on = false
		VInput.stick = Vector2.ZERO
	elif what != "":
		VInput.release(what)

func _update_stick() -> void:
	var R: float = layout()["stick"][1]
	var d := (stick_pos - stick_base) / R
	if d.length() > 1.0:
		d = d.normalized()
	var dz := float(Save.setting("deadzone"))
	var l := d.length()
	VInput.stick = Vector2.ZERO if l < dz else d.normalized() * ((l - dz) / (1.0 - dz))

func _process(_dt: float) -> void:
	pad.queue_redraw()

func _draw_pad() -> void:
	if not visible_now or game == null or game.phase == "over":
		return
	var op := float(Save.setting("opacity"))
	var L := layout()
	var lab := labels()
	var c0 := Color("#f2ede4")
	# joystick
	var base: Vector2 = stick_base if stick_on else L["stick"][0]
	var R: float = L["stick"][1]
	pad.draw_circle(base, R, Color(0.11, 0.12, 0.14, 0.35 * op))
	pad.draw_arc(base, R, 0, TAU, 48, Color(c0, 0.5 * op), 3.0)
	var knob := base + VInput.stick * R if stick_on else base
	pad.draw_circle(knob, R * 0.42, Color(c0, 0.55 * op))
	# botones
	for b in BTN:
		var c: Vector2 = L[b][0]
		var r: float = L[b][1]
		var txt: String = lab.get(b, "")
		var held := VInput.is_held(b)
		var col := Color("#ff6a1a") if b == "shoot" else (Color("#16c6d8") if b == "action" else Color("#2a2d33"))
		if txt == "":
			col = Color(0.2, 0.2, 0.22)
		pad.draw_circle(c, r, Color(col, (0.9 if held else 0.62) * op))
		pad.draw_arc(c, r, 0, TAU, 48, Color(c0, 0.7 * op), 3.0 if not held else 5.0)
		if txt != "":
			var fs := int(r * (0.42 if txt.length() <= 6 else 0.32))
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			pad.draw_string(font, c + Vector2(-w / 2.0, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(c0, op))
