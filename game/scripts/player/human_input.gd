## Lee teclado, mando y controles táctiles y rellena el Intent del jugador controlado.
## Los cuatro botones no cambian de sitio; su FUNCIÓN depende de la situación (context()):
##   con balón:            TIRAR (toque = finta) · PASAR · REGATE/GIRO/ESPALDAS · SPRINT
##   sin balón en ataque:  PEDIR · PANTALLA · CORTE · SPRINT   (con el balón en el aire: REBOTE)
##   en defensa:           TAPÓN · DEFENSA (mantener) · ROBAR · SPRINT   (balón suelto: REBOTE)
## La cámara mira hacia la canasta (-Z), así que "arriba" en el stick es ir hacia el aro.
class_name HumanInput
extends RefCounted

var last_device := "touch"
var _ctx := ""
var _ctx_t := 0.0
const GRACE := 0.2   # tras pasar de PEDIR a TIRAR (te llega el balón), un toque inmediato se ignora

## Situación del jugador controlado: "ball", "offense", "air" (tiro/balón suelto), "defense".
static func context(game, p) -> String:
	if p == null:
		return ""
	if p.has_ball:
		return "ball"
	var b: Ball = game.ball
	if b.is_free() or b.state == Ball.S.SHOT:
		return "air"
	if b.state in [Ball.S.HELD, Ball.S.PASS] and b.last_touch_team == p.team:
		return "offense"
	return "defense"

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
			elif p.can_spin():
				act = "GIRO"
			return {"shoot": shoot, "pass": "PASAR", "action": act, "sprint": "SPRINT"}
		"offense":
			return {"shoot": "PEDIR", "pass": "PANTALLA", "action": "CORTE", "sprint": "SPRINT"}
		"air":
			return {"shoot": "REBOTE", "pass": "", "action": "", "sprint": "SPRINT"}
		"defense":
			return {"shoot": "TAPÓN", "pass": "CAMBIO" if team_mode else "DEFENSA", "action": "ROBAR", "sprint": "SPRINT"}
	return {}

func fill(i: Intent, game) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length() > 0.05:
		last_device = "keys"
	if VInput.stick.length() > v.length():
		v = VInput.stick
	i.move = v.limit_length(1.0)
	i.pass_dir = i.move
	var shoot_btn := Input.is_action_just_pressed("shoot") or VInput.just_pressed("shoot")
	var pass_btn := Input.is_action_just_pressed("pass") or VInput.just_pressed("pass")
	var pass_held := Input.is_action_pressed("pass") or VInput.is_held("pass")
	var act_btn := Input.is_action_just_pressed("action") or VInput.just_pressed("action")
	i.shoot_held = Input.is_action_pressed("shoot") or VInput.is_held("shoot")
	i.shoot_up = Input.is_action_just_released("shoot") or VInput.just_released("shoot")
	i.sprint = Input.is_action_pressed("sprint") or VInput.is_held("sprint")
	var p = game.controlled
	var team_mode: bool = game.cfg.get("control", "single") == "team"
	var ctx := context(game, p)
	if ctx != _ctx:
		if _ctx == "offense" and ctx == "ball":
			_ctx_t = game.sim_time
		_ctx = ctx
	match ctx:
		"ball":
			# el botón grande acaba de cambiar de PEDIR a TIRAR: un toque en ese instante era para pedir
			i.shoot_down = shoot_btn and game.sim_time - _ctx_t > GRACE
			i.pass_down = pass_btn
			i.action_down = act_btn
		"offense":
			i.call_down = shoot_btn
			i.screen_down = pass_btn
			i.cut_down = act_btn
		"air":
			i.shoot_down = shoot_btn
		"defense":
			i.shoot_down = shoot_btn
			i.action_down = act_btn
			if team_mode:
				i.switch_down = pass_btn
			else:
				i.guard_held = pass_held
	if team_mode and Input.is_action_just_pressed("switch"):
		i.switch_down = true
