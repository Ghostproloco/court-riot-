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
var orders_open := false     # (v0.23) menú de ÓRDENES abierto
var orders_t := 0.0
const ORDERS := [["screen", "PANTALLA"], ["cut", "CORTE"], ["spread", "ABRIR"]]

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
		"power": [br + Vector2(-412, -296) * s, 50.0 * s],     # (v0.28) RIOT POWER (solo si el partido tiene poderes)
		"stick": [Vector2(r.position.x, r.end.y) + Vector2(175, -170) * s, 100.0 * s],
		"order": [Vector2(r.position.x, r.end.y) + Vector2(62, -372) * s, 34.0 * s],   # (v0.23) ÓRDENES
	}
	if lefty():
		# (v0.14) zurdo: todo en espejo dentro de la zona segura (joystick a la derecha, botones a la izquierda)
		for k in L.keys():
			var c: Vector2 = L[k][0]
			L[k][0] = Vector2(r.position.x + r.end.x - c.x, c.y)
	return L

## (v0.23) Botones del menú de ÓRDENES, a la derecha del botón (a la izquierda con los controles de zurdo).
func order_buttons() -> Array:
	var L := layout()
	var c: Vector2 = L["order"][0]
	var s := _scale()
	var out := []
	for i in ORDERS.size():
		var dx := (88.0 * (i + 1)) * s * (-1.0 if lefty() else 1.0)
		out.append([ORDERS[i][0], ORDERS[i][1], c + Vector2(dx, 0), 38.0 * s])
	return out

func orders_ok() -> bool:
	if game == null or game.controlled == null or game.training or game.lab:
		return false
	var t: int = game.controlled.team
	return (game.teams[t] as Array).size() > 1 and game.rules.possession == t and game.phase in ["live", "check"]

func give_order(kind: String) -> void:
	orders_open = false
	if not orders_ok():
		return
	var ai = game.ai[game.controlled.team]
	if ai != null and ai.give_order(kind):
		var o: Dictionary = ai.order
		var who = o.get("who")
		game._toast("%s%s" % [ai.ORDER_NAMES[kind], (": " + str(Db.chars[who.cid]["name"]).to_upper()) if who != null and Db.chars.has(who.cid) else ""], Color("#3ad17a"), 0.9)
		_flash["order"] = 0.35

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
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc in [KEY_1, KEY_2, KEY_3]:
			give_order(ORDERS[int(kc - KEY_1)][0])     # (v0.23) teclado: 1 pantalla, 2 corte, 3 abrir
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
	if orders_ok():
		if orders_open:
			for ob in order_buttons():
				if pos.distance_to(ob[2]) < float(ob[3]) * 1.15:
					touches[idx] = "order_btn"
					give_order(ob[0])
					return
		if pos.distance_to(L["order"][0]) < L["order"][1] * 1.3:
			touches[idx] = "order_btn"
			orders_open = not orders_open
			orders_t = 3.0
			return
	if _power_on() and pos.distance_to(L["power"][0]) < L["power"][1] * 1.2:
		touches[idx] = "skill_btn"
		if game.power.activate(game.controlled):
			_flash["power"] = 0.5
		elif not game.power.ready(game.controlled):
			_flash["power_no"] = 0.3
		return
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
	elif what == "skill_btn" or what == "order_btn":
		pass
	elif what != "":
		VInput.release(what, real_ms)

## (v0.28) ¿Se dibuja el botón PODER? (el partido tiene poderes y tu personaje tiene uno)
func _power_on() -> bool:
	return game != null and game.controlled != null and game.power.enabled and not game.paused and game.phase != "over" \
		and not RiotPower.def(game.controlled.cid).is_empty()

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
	if orders_open:
		orders_t -= dt
		if orders_t <= 0.0 or not orders_ok():
			orders_open = false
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
	# (v0.28) RIOT POWER: la barra es el propio botón (se llena en arco); listo = color del poder y pulso
	if _power_on():
		var pc: Vector2 = L["power"][0]
		var prr: float = L["power"][1]
		var me = game.controlled
		var pd: Dictionary = RiotPower.def(me.cid)
		var pcol := Color(str(pd.get("color", "#ffffff")))
		var act: bool = me.power_on > 0.0
		var rdy: bool = game.power.ready(me)
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		pad.draw_circle(pc, prr, Color(pcol if (rdy or act) else Color(0.13, 0.13, 0.16), (0.55 + 0.3 * pulse if rdy else 0.7) * op))
		pad.draw_arc(pc, prr, 0, TAU, 44, Color(c0, 0.6 * op), 3.0)
		if act:
			pad.draw_arc(pc, prr + 5.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(me.power_on / maxf(float(pd.get("dur", 6.0)), 0.1), 0.0, 1.0), 48, Color(c0, 0.95 * op), 6.0)
		elif rdy:
			pad.draw_arc(pc, prr + 6.0 + 5.0 * pulse, 0, TAU, 48, Color(pcol, (0.9 - 0.5 * pulse) * op), 4.0)
		else:
			pad.draw_arc(pc, prr + 5.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(me.power, 0.0, 1.0), 48, Color(pcol, 0.95 * op), 6.0)
		var ptx2 := "PODER" if rdy else ("%.0f" % ceil(me.power_on) if act else "%d %%" % int(me.power * 100.0))
		var pfs2 := int(prr * (0.4 if rdy else 0.36))
		var pw2 := font.get_string_size(ptx2, HORIZONTAL_ALIGNMENT_CENTER, -1, pfs2).x
		pad.draw_string(font, pc + Vector2(-pw2 / 2.0, pfs2 * 0.36), ptx2, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs2, Color(c0 if (rdy or act) else Color(c0, 0.75), op))
		var pfl: float = _flash.get("power", 0.0)
		if pfl > 0.0:
			pad.draw_arc(pc, prr + 8.0 + (0.5 - pfl) * 60.0, 0, TAU, 48, Color(pcol, pfl * 2.0 * op), 5.0)
	# (v0.23) ÓRDENES: botón pequeño sobre el joystick; al tocarlo salen PANTALLA, CORTE y ABRIR
	if orders_ok():
		var oc: Vector2 = L["order"][0]
		var orr: float = L["order"][1]
		pad.draw_circle(oc, orr, Color(Color("#3ad17a") if orders_open else Color("#2a2d33"), 0.7 * op))
		pad.draw_arc(oc, orr, 0, TAU, 36, Color(c0, 0.6 * op), 3.0)
		var ofs := int(orr * 0.34)
		var otx := "ÓRDENES"
		var ow := font.get_string_size(otx, HORIZONTAL_ALIGNMENT_CENTER, -1, ofs).x
		pad.draw_string(font, oc + Vector2(-ow / 2.0, ofs * 0.36), otx, HORIZONTAL_ALIGNMENT_LEFT, -1, ofs, Color(c0, op))
		var ofl: float = _flash.get("order", 0.0)
		if ofl > 0.0:
			pad.draw_arc(oc, orr + 6.0 + (0.35 - ofl) * 30.0, 0, TAU, 36, Color(c0, ofl * 2.0 * op), 3.0)
		if orders_open:
			for ob in order_buttons():
				var bc: Vector2 = ob[2]
				var brr: float = ob[3]
				pad.draw_circle(bc, brr, Color(Color("#1d1f24"), 0.85 * op))
				pad.draw_arc(bc, brr, 0, TAU, 36, Color(Color("#3ad17a"), 0.9 * op), 3.0)
				var bfs := int(brr * 0.3)
				var bw := font.get_string_size(ob[1], HORIZONTAL_ALIGNMENT_CENTER, -1, bfs).x
				pad.draw_string(font, bc + Vector2(-bw / 2.0, bfs * 0.36), ob[1], HORIZONTAL_ALIGNMENT_LEFT, -1, bfs, Color(c0, op))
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
