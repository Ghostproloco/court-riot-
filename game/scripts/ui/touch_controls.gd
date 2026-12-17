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
var _last_lab := {}
var _flash := {}        # botón -> segundos de destello tras cambiar de función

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
	var L := {
		"shoot": [br + Vector2(-140, -135) * s, 84.0 * s],
		"pass": [br + Vector2(-300, -92) * s, 58.0 * s],
		"action": [br + Vector2(-268, -248) * s, 58.0 * s],
		"sprint": [br + Vector2(-112, -300) * s, 50.0 * s],
		"skill": [br + Vector2(-432, -176) * s, 42.0 * s],     # (v0.9) habilidad activa (solo si llevas una)
		"stick": [Vector2(r.position.x, r.end.y) + Vector2(175, -170) * s, 100.0 * s],
	}
	if lefty():
		# (v0.14) zurdo: todo en espejo dentro de la zona segura (joystick a la derecha, botones a la izquierda)
		for k in L.keys():
			var c: Vector2 = L[k][0]
			L[k][0] = Vector2(r.position.x + r.end.x - c.x, c.y)
	return L

static func lefty() -> bool:
	return bool(Save.setting("lefty"))

func _wheel_on() -> bool:
	var m := str(Save.setting("drib_wheel"))
	if m == "always":
		return true
	return m == "training" and str(game.cfg.get("mode", "")) in ["training", "drill", "lab"]

func labels() -> Dictionary:
	return HumanInput.labels(game, game.controlled)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_Q:
		_fire_skill()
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
			_touch_up(e.index, e.position)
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
	if _skill_id() != "" and pos.distance_to(L["skill"][0]) < L["skill"][1] * 1.2:
		touches[idx] = "skill_btn"
		_fire_skill()
		return
	for b in BTN:
		var c: Vector2 = L[b][0]
		if pos.distance_to(c) < L[b][1] * 1.25:
			touches[idx] = b
			# la pulsación queda ligada a lo que el botón significa AHORA (lo que ves al tocar)
			VInput.press(b, HumanInput.context(game, game.controlled))
			return
	if (pos.x > vs.x * 0.52) if lefty() else (pos.x < vs.x * 0.48):
		touches[idx] = "stick"
		stick_on = true
		if Save.setting("joystick") == "floating":
			stick_base = pos
		else:
			stick_base = L["stick"][0]
		stick_pos = pos
		_update_stick()

func _touch_up(idx: int, pos := Vector2(-1, -1)) -> void:
	var what: String = touches.get(idx, "")
	touches.erase(idx)
	# en la web, la duración real del toque la da el navegador (ver VInput.web_touch_ms)
	var vs := get_viewport().get_visible_rect().size
	var real_ms := VInput.web_touch_ms(idx, pos / Vector2(maxf(vs.x, 1.0), maxf(vs.y, 1.0)))
	if what == "stick":
		stick_on = false
		VInput.stick = Vector2.ZERO
	elif what == "skill_btn":
		pass
	elif what != "":
		VInput.release(what, real_ms)

## (v0.9) Habilidad activa del jugador controlado ("" si no lleva).
func _skill_id() -> String:
	if game == null or game.controlled == null:
		return ""
	return game.controlled.active_skill()

func _fire_skill() -> void:
	if game == null or game.controlled == null or game.paused or game.phase == "over":
		return
	if game.controlled.activate_skill():
		_flash["skill"] = 0.35

func _update_stick() -> void:
	var R: float = layout()["stick"][1] / clampf(float(Save.setting("stick_sens")), 0.5, 2.0)
	var d := (stick_pos - stick_base) / R
	if d.length() > 1.0:
		d = d.normalized()
	var dz := float(Save.setting("deadzone"))
	var l := d.length()
	VInput.stick = Vector2.ZERO if l < dz else d.normalized() * ((l - dz) / (1.0 - dz))

func _process(dt: float) -> void:
	for k in _flash.keys():
		_flash[k] = maxf(0.0, _flash[k] - dt)
	pad.queue_redraw()

func _draw_pad() -> void:
	if not visible_now or game == null or game.phase == "over":
		return
	var op := float(Save.setting("opacity"))
	var L := layout()
	var lab := labels()
	for k in lab.keys():
		if _last_lab.get(k, "") != lab[k]:
			_flash[k] = 0.35
	_last_lab = lab
	var c0 := Color("#f2ede4")
	# joystick
	var base: Vector2 = stick_base if stick_on else L["stick"][0]
	var R: float = L["stick"][1]
	pad.draw_circle(base, R, Color(0.11, 0.12, 0.14, 0.35 * op))
	pad.draw_arc(base, R, 0, TAU, 48, Color(c0, 0.5 * op), 3.0)
	var knob := base + VInput.stick * R if stick_on else base
	pad.draw_circle(knob, R * 0.42, Color(c0, 0.55 * op))
	# (v0.5) rueda de regates y regate que saldría ahora (bajo REGATE)
	var pv := HumanInput.drib_preview(game, game.controlled, VInput.stick)
	if not pv.is_empty():
		if _wheel_on():
			var fs_w := int(R * 0.3)
			for w in HumanInput.drib_wheel(game.controlled):
				var sel: bool = w["move"] == pv["move"] and VInput.stick.length() >= 0.35
				var at: Vector2 = base + w["dir"] * (R + fs_w * 0.95)
				var a_w := (0.95 if sel else (0.45 if w["allowed"] and float(w.get("cd", 0.0)) <= 0.0 else 0.18)) * op
				var tw := font.get_string_size(w["icon"], HORIZONTAL_ALIGNMENT_CENTER, -1, fs_w).x
				if sel:
					pad.draw_circle(at + Vector2(0, -fs_w * 0.05), fs_w * 0.72, Color(Color("#16c6d8"), 0.55 * op))
				pad.draw_string(font, at + Vector2(-tw / 2.0, fs_w * 0.36), w["icon"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs_w, Color(c0, a_w))
		var ac: Vector2 = L["action"][0]
		var ar: float = L["action"][1]
		var ptxt: String = "%s %s" % [pv["icon"], str(pv["name"]).to_upper()]
		if not pv["ok"]:
			ptxt = "SIN ENERGÍA" if not pv.get("energy_ok", false) else "RECARGA %.1f s" % float(pv["cd"])
		# (v0.12) enfriamiento del regate que saldría: arco que se llena alrededor de REGATE
		if float(pv.get("cd", 0.0)) > 0.0:
			var cfr := 1.0 - float(pv["cd"]) / maxf(float(pv["cd_max"]), 0.1)
			pad.draw_arc(ac, ar + 5.0, -PI / 2.0, -PI / 2.0 + TAU * cfr, 48, Color(Color("#16c6d8"), 0.95 * op), 5.0)
		var pfs := int(ar * 0.3)
		var pw := font.get_string_size(ptxt, HORIZONTAL_ALIGNMENT_CENTER, -1, pfs).x
		pad.draw_string(font, ac + Vector2(-pw / 2.0, ar + pfs * 1.15), ptxt, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs,
			Color(c0 if pv["ok"] else Color("#ff8a6a"), 0.8 * op))
	# (v0.9) botón de habilidad activa: nombre corto y recarga en un arco
	var sid := _skill_id()
	if sid != "":
		var sc: Vector2 = L["skill"][0]
		var sr: float = L["skill"][1]
		var pl = game.controlled
		var cd: float = float(pl.skill_cd.get(sid, 0.0))
		var cdmax: float = maxf(float(Db.skills[sid].get("cooldown", 1.0)), 0.1)
		var on: bool = pl.active_on(sid)
		var ready: bool = cd <= 0.0
		var scol := Color("#ffb21a") if on else (Color("#8a3cff") if ready else Color(0.2, 0.2, 0.22))
		pad.draw_circle(sc, sr, Color(scol, 0.75 * op))
		pad.draw_arc(sc, sr, 0, TAU, 40, Color(c0, 0.6 * op), 3.0)
		if not ready:
			pad.draw_arc(sc, sr + 4.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - cd / cdmax), 40, Color(Color("#8a3cff"), 0.9 * op), 4.0)
		var stx: String = str(Db.skills[sid].get("short", "HAB")) if ready or on else "%d" % int(ceil(cd))
		var sfs := int(sr * (0.42 if stx.length() <= 4 else 0.34))
		var sw := font.get_string_size(stx, HORIZONTAL_ALIGNMENT_CENTER, -1, sfs).x
		pad.draw_string(font, sc + Vector2(-sw / 2.0, sfs * 0.36), stx, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, Color(c0, op))
		var sfl: float = _flash.get("skill", 0.0)
		if sfl > 0.0:
			pad.draw_arc(sc, sr + 6.0 + (0.35 - sfl) * 30.0, 0, TAU, 40, Color(c0, sfl * 2.0 * op), 3.0)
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
		var fl: float = _flash.get(b, 0.0)
		if fl > 0.0:
			pad.draw_arc(c, r + 6.0 + (0.35 - fl) * 30.0, 0, TAU, 48, Color(c0, fl * 2.0 * op), 3.0)
		var cd_on: bool = b == "action" and not pv.is_empty() and float(pv.get("cd", 0.0)) > 0.0 and txt == "REGATE"
		if cd_on:
			# (v0.12) regate en recarga: botón oscurecido y segundos que faltan
			pad.draw_circle(c, r, Color(0.04, 0.04, 0.05, 0.5 * op))
			txt = "%.1f" % float(pv["cd"])
		if txt != "":
			var fs := int(r * (0.42 if txt.length() <= 6 else 0.32))
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			pad.draw_string(font, c + Vector2(-w / 2.0, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(c0, 0.7 * op if cd_on else op))
