## Lee teclado, mando y controles táctiles y rellena el Intent del jugador controlado.
## La cámara mira hacia la canasta (-Z), así que "arriba" en el stick es ir hacia el aro.
class_name HumanInput
extends RefCounted

var last_device := "touch"

func fill(i: Intent, game) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length() > 0.05:
		last_device = "keys"
	if VInput.stick.length() > v.length():
		v = VInput.stick
	i.move = v.limit_length(1.0)
	i.pass_dir = i.move
	var shoot_held := Input.is_action_pressed("shoot") or VInput.is_held("shoot")
	i.shoot_held = shoot_held
	i.shoot_down = Input.is_action_just_pressed("shoot") or VInput.just_pressed("shoot")
	i.shoot_up = Input.is_action_just_released("shoot") or VInput.just_released("shoot")
	i.sprint = Input.is_action_pressed("sprint") or VInput.is_held("sprint")
	i.action_down = Input.is_action_just_pressed("action") or VInput.just_pressed("action")
	var pass_btn := Input.is_action_just_pressed("pass") or VInput.just_pressed("pass")
	var p = game.controlled
	var on_offense: bool = p != null and (p.has_ball or (game.ball.state in [Ball.S.HELD, Ball.S.PASS] and game.ball.last_touch_team == p.team))
	if on_offense:
		i.pass_down = pass_btn
	else:
		i.switch_down = pass_btn
	if Input.is_action_just_pressed("switch"):
		i.switch_down = true
