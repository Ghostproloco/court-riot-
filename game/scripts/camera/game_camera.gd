## Cámara de tres cuartos desde medio campo: sigue al balón con suavidad, siempre con la canasta y los
## defensores a la vista. Sacudidas muy breves y desactivables en Ajustes.
class_name GameCamera
extends Camera3D

var game
var focus := Vector3(0, 0, 4.5)
var shake_amt := 0.0
var _t := 0.0

func _ready() -> void:
	fov = 46.0
	near = 0.1
	far = 220.0
	_apply(1.0)

func shake(a: float) -> void:
	if Save.setting("shake"):
		shake_amt = maxf(shake_amt, a)

func _process(dt: float) -> void:
	_t += dt
	_apply(dt)

func _apply(dt: float) -> void:
	var want := Vector3(0, 0, 4.5)
	if game != null:
		var b: Vector3 = game.ball.position
		want = Vector3(b.x, 0, b.z)
		if game.controlled != null:
			want = want.lerp(game.controlled.flat_pos(), 0.3)
	want.x = clampf(want.x, -3.6, 3.6)
	want.z = clampf(want.z, 1.2, 8.5)
	focus = focus.lerp(want, 1.0 - exp(-3.5 * dt))
	var pos := Vector3(focus.x * 0.55, 8.4, focus.z + 10.8)
	var look := Vector3(focus.x * 0.8, 1.3, focus.z - 2.0)
	if shake_amt > 0.001:
		pos += Vector3(sin(_t * 71.0), sin(_t * 53.0 + 1.3), 0) * shake_amt * 0.12
		shake_amt = maxf(0.0, shake_amt - dt * 2.5)
	global_position = pos
	look_at(look, Vector3.UP)
