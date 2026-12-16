## Cámara de tres cuartos desde medio campo: sigue sobre todo a TU personaje (modo «mi personaje») y un poco
## al balón, siempre con la canasta y los defensores a la vista. Sacudidas breves y desactivables en Ajustes.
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
			# en modo «mi personaje» pesa más mi jugador que el balón (sin perder el balón de vista)
			var w := 0.55 if game.is_single() else 0.3
			want = want.lerp(game.controlled.flat_pos(), w)
	want.x = clampf(want.x, -3.6, 3.6)
	want.z = clampf(want.z, 1.2, 9.6)
	focus = focus.lerp(want, 1.0 - exp(-3.5 * dt))
	# en pantallas más anchas (móviles de 19,5:9) se ve más cancha a los lados: acercamos un poco
	var vs := get_viewport().get_visible_rect().size
	var k := clampf((vs.x / maxf(vs.y, 1.0) - 1.78) / 0.4, 0.0, 1.0)
	var pos := Vector3(focus.x * 0.55, lerpf(8.0, 7.0, k), focus.z + lerpf(10.2, 9.0, k))
	var look := Vector3(focus.x * 0.8, 1.3, focus.z - 2.0)
	if shake_amt > 0.001:
		pos += Vector3(sin(_t * 71.0), sin(_t * 53.0 + 1.3), 0) * shake_amt * 0.12
		shake_amt = maxf(0.0, shake_amt - dt * 2.5)
	global_position = pos
	look_at(look, Vector3.UP)
