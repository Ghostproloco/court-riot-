## Lee teclado, mando y controles táctiles y rellena el Intent del jugador controlado.
## Los cuatro botones no cambian de sitio; su FUNCIÓN depende de la situación (context()):
##   con balón:            TIRAR (toque = finta) · PASAR · REGATE/GIRO/ESPALDAS · SPRINT
##   sin balón en ataque:  PEDIR · PANTALLA · CORTE · SPRINT
##   en defensa:           TAPÓN · DEFENSA (mantener) · ROBAR · SPRINT
##   balón en el aire:     REBOTE · BLOQUEAR (mantener: box out) · — · SPRINT   (v0.16)
## La cámara mira hacia la canasta (-Z), así que "arriba" en el stick es ir hacia el aro.
class_name HumanInput
extends RefCounted

var last_device := "touch"
var bind := {}          # botón -> {id, sem, ctx}: qué significa la pulsación en curso (fijado al empezar)
var presses: Array = []     # registro de pulsaciones: {id, btn, ctx, sem, ms, result, t} (laboratorio y pruebas)
signal logged(entry: Dictionary)

## Situación del jugador controlado: "ball", "offense", "air" (tiro/balón suelto), "defense".
static func context(game, p) -> String:
	if p == null:
		return ""
	if p.has_ball:
		return "ball"
	var b: Ball = game.ball
	if str(game.cfg.get("mode", "")) == "contest":
		return "ball"      # (v0.19) TRIPLE CONTEST: el botón TIRAR siempre a mano (el siguiente balón llega solo)
	if b.is_free() or b.state == Ball.S.SHOT:
		return "air"
	if b.state in [Ball.S.HELD, Ball.S.PASS] and b.last_touch_team == p.team:
		return "offense"
	return "defense"

## (v0.5) Regate que saldría si se pulsa REGATE ahora con este joystick: {move, icon, name, ok} o {} si no aplica.
static func drib_preview(game, p, stick: Vector2) -> Dictionary:
	if p == null or not p.has_ball or context(game, p) != "ball":
		return {}
	if p.can_post() and stick.length() < 0.35:
		return {}
	var mv: String = p.pick_dribble(stick)
	var d: Dictionary = Db.drib(mv)
	var cd: float = p.drib_cd_left(mv)
	return {"move": mv, "icon": d["icon"], "name": d["name"], "ok": p.energy >= p.drib_cost(mv) and cd <= 0.0,
		"energy_ok": p.energy >= p.drib_cost(mv), "cd": cd, "cd_max": p.drib_cd_max(mv)}

## Ángulos de pantalla (dirección del joystick) del centro de cada sector de regate, para la rueda.
static func drib_wheel(p) -> Array:
	var out := []
	var basis: Array = p.drib_basis()
	var f: Vector3 = basis[0]
	var fs: Vector3 = -p.ball_side()
	var allowed: Array = p.drib_allowed()
	for sc in Db.dribbles_doc["sectors"]:
		var a := deg_to_rad((float(sc["from"]) + float(sc["to"])) * 0.5)
		var v: Vector3 = f * cos(a) + fs * sin(a)
		var mv: String = p.drib_variant(sc["move"])      # (v0.24) con la habilidad, el icono del regate variante
		out.append({"move": mv, "dir": Vector2(v.x, v.z).normalized(), "icon": Db.drib(mv)["icon"],
			"allowed": sc["move"] in allowed, "cd": p.drib_cd_left(mv)})
	return out

## Texto de cada botón en la situación actual (lo dibujan los controles táctiles).
static func labels(game, p) -> Dictionary:
	var team_mode: bool = game.cfg.get("control", "single") == "team"
	match context(game, p):
		"ball":
			var shoot := "TIRAR"
			var d: float = p.dist_rim()
			if d < 3.4 or p.can_dunk(d):
				shoot = "MATE" if p.can_dunk(d) and p.approaching_rim() else ("BANDEJA" if d < 3.4 else "TIRAR")
			if p.state == Player.POST:
				shoot = "GANCHO"
			var act := "REGATE"
			if p.can_post():
				act = "ESPALDAS" if p.state != Player.POST else "ENCARAR"
			return {"shoot": shoot, "pass": "PASAR", "action": act, "sprint": "SPRINT"}
		"offense":
			return {"shoot": "PEDIR", "pass": "PANTALLA", "action": "CORTE", "sprint": "SPRINT"}
		"air":
			return {"shoot": "REBOTE", "pass": "BLOQUEAR", "action": "", "sprint": "SPRINT"}
		"defense":
			return {"shoot": "TAPÓN", "pass": "CAMBIO" if team_mode else "DEFENSA", "action": "ROBAR", "sprint": "SPRINT"}
	return {}

## Qué significa un botón en una situación (se decide UNA vez, al empezar la pulsación).
static func semantic(btn: String, ctx: String, team_mode: bool) -> String:
	match btn:
		"sprint":
			return "sprint"
		"shoot":
			return {"ball": "shoot", "offense": "call", "air": "jump", "defense": "jump"}.get(ctx, "")
		"pass":
			return {"ball": "pass", "offense": "screen", "air": "box", "defense": "switch" if team_mode else "guard"}.get(ctx, "")
		"action":
			return {"ball": "move", "offense": "cut", "defense": "steal"}.get(ctx, "")
	return ""

## ¿Sigue teniendo sentido esa acción en la situación de ahora? (si no, se ignora; nunca se cambia por otra)
static func valid_now(sem: String, ctx: String) -> bool:
	match sem:
		"shoot", "pass", "move":
			return ctx == "ball"
		"call", "screen", "cut":
			return ctx == "offense"
		"jump":
			return ctx != "ball"
		"guard", "steal", "switch":
			return ctx == "defense"
		"box":
			return ctx == "air"
	return true

func _entry(pr: Dictionary, sem: String, result: String, game) -> Dictionary:
	var e := {"id": pr["id"], "btn": pr["btn"], "ctx": pr["ctx"], "sem": sem, "ms": -1, "result": result, "t": game.sim_time}
	presses.append(e)
	if presses.size() > 200:
		presses.pop_front()
	return e

func find(id: int) -> Dictionary:
	for k in range(presses.size() - 1, -1, -1):
		if presses[k]["id"] == id:
			return presses[k]
	return {}

func fill(i: Intent, game) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length() > 0.05:
		last_device = "keys"
	if VInput.stick.length() > v.length():
		v = VInput.stick
	i.move = v.limit_length(1.0)
	i.pass_dir = i.move
	var p = game.controlled
	var team_mode: bool = game.cfg.get("control", "single") == "team"
	var now := context(game, p)
	if InputMap.has_action("power") and Input.is_action_just_pressed("power"):
		i.power_down = true       # (v0.28) RIOT POWER con teclado (E / F) o mando (Y)
	for ev in VInput.events:
		var pr: Dictionary = ev["press"]
		var btn: String = pr["btn"]
		if ev["type"] == "down":
			var sem := semantic(btn, pr["ctx"], team_mode)
			bind[btn] = {"id": pr["id"], "sem": sem}
			if sem == "" or sem == "sprint":
				continue
			if not valid_now(sem, now):
				_entry(pr, sem, "ignorada: cambió la situación", game)
				game._log("press", {"id": pr["id"], "btn": btn, "ctx": pr["ctx"], "sem": sem, "ok": false})
				continue
			_entry(pr, sem, "bloqueo (mantener)" if sem == "box" else "", game)
			game._log("press", {"id": pr["id"], "btn": btn, "ctx": pr["ctx"], "sem": sem, "ok": true})
			i.press_id = pr["id"]
			match sem:
				"shoot", "jump":
					i.shoot_down = true
				"pass":
					i.pass_down = true
				"move", "steal":
					i.action_down = true
					i.drib_dir = i.move     # el joystick al pulsar elige el regate
				"call":
					i.call_down = true
				"screen":
					i.screen_down = true
				"cut":
					i.cut_down = true
				"switch":
					i.switch_down = true
		else:
			var b: Dictionary = bind.get(btn, {})
			if b.get("id", -1) == pr["id"]:
				var e := find(pr["id"])
				if not e.is_empty():
					e["ms"] = int((pr["t1"] - pr["t0"]) / 1000)
				game._log("release", {"id": pr["id"], "ms": int((pr["t1"] - pr["t0"]) / 1000), "src": pr.get("src", ""), "ms_motor": pr.get("ms_engine", -1)})
				if b["sem"] == "shoot":
					i.shoot_up = true
					i.tap_dur = float(pr["t1"] - pr["t0"]) / 1e6   # duración REAL del toque (no depende de los FPS)
				bind.erase(btn)
	# mantenidos: solo cuentan si la pulsación en curso empezó con ese significado
	i.shoot_held = VInput.is_held("shoot") and bind.get("shoot", {}).get("sem", "") == "shoot"
	i.guard_held = VInput.is_held("pass") and bind.get("pass", {}).get("sem", "") == "guard"
	i.box_held = VInput.is_held("pass") and bind.get("pass", {}).get("sem", "") == "box"
	i.sprint = VInput.is_held("sprint")
	if team_mode and Input.is_action_just_pressed("switch"):
		i.switch_down = true

## Resultado de una pulsación (lo llama el partido: «finta», «tiro», «pase»...).
func result(id: int, what: String) -> void:
	var e := find(id)
	if e.is_empty():
		return
	if e["result"] == "":
		e["result"] = what
	else:
		e["result"] += " + " + what      # más de un resultado = duplicado (el laboratorio lo marca)
	logged.emit(e)
