## Cámara de tres cuartos desde medio campo: sigue sobre todo a TU personaje (modo «mi personaje») y un poco
## al balón. Comprueba cada fotograma que mi jugador, el balón y el aro quedan dentro de la imagen (mi
## jugador, además, lejos del joystick y los botones) y se aleja o inclina poco a poco si no.
## Sacudidas breves y desactivables en Ajustes.
class_name GameCamera
extends Camera3D

var game
var focus := Vector3(0, 0, 4.5)
var shake_amt := 0.0
var _t := 0.0
var tilt := 0.0                 # mirada hacia arriba cuando el balón va alto
var pull := 1.0                 # distancia relativa (1 = normal); sube si algo importante se sale
var pull_want := 1.0
var pull_vel := 0.0
var ball_bias := 0.0            # 0..1: cuánto se desplaza el foco hacia el balón (sube si el balón se sale)
const PULL_MAX := 1.35
## (v0.15) Ajustes → CÁMARA: distancia base. El encuadre seguro (alejarse si algo se sale) funciona igual encima.
const DIST := {"near": 0.86, "normal": 1.0, "far": 1.15}
var dist_k := 1.0

func _ready() -> void:
	dist_k = float(DIST.get(str(Save.setting("camera")), 1.0))
	fov = 46.0
	near = 0.1
	far = 220.0
	_apply(1.0)

## Corte de cámara: tras recolocar a los jugadores para el saque, el foco salta a su sitio en vez de
## barrer la cancha (como un corte de realización). Sin esto el balón quedaba fuera de imagen al empezar.
var _cut := false
func cut() -> void:
	_cut = true

func shake(a: float) -> void:
	if Save.setting("shake"):
		shake_amt = maxf(shake_amt, a)

func _process(dt: float) -> void:
	_t += dt
	_apply(dt)

func _apply(dt: float) -> void:
	var want := Vector3(0, 0, 4.5)
	var ball_h := 0.0
	if game != null:
		var b: Vector3 = game.ball.position
		ball_h = b.y
		want = Vector3(b.x, 0, b.z)
		if game.controlled != null:
			# en modo «mi personaje» pesa más mi jugador que el balón (sin perder el balón de vista)
			var w := 0.6 if game.is_single() else 0.3
			# saque (check): el balón está arriba, junto a la cámara; si mi jugador está lejos (bajo el aro)
			# el balón quedaba por debajo de la imagen. En el saque y cuando el balón se sale, pesa más el balón.
			var bias_min := 0.6 if game.phase == "check" else 0.0
			ball_bias = maxf(ball_bias, bias_min)
			want = want.lerp(game.controlled.flat_pos(), w * (1.0 - ball_bias))
	want.x = clampf(want.x, -5.0, 5.0)
	want.z = clampf(want.z, 1.0, 10.0)
	var was_cut := _cut
	focus = want if _cut else focus.lerp(want, 1.0 - exp(-3.5 * dt))
	_cut = false
	# balón alto (tiro, rebote): inclina la mirada hacia arriba en vez de alejar la cámara
	var tilt_want := clampf((ball_h - 2.6) * 0.55, 0.0, 1.6)
	tilt = lerpf(tilt, tilt_want, 1.0 - exp(-2.5 * dt))
	_place()
	# encuadre: si mi jugador, el balón o el aro se salen de la zona segura (lejos de los botones),
	# la cámara se aleja poco a poco; cuando vuelven a caber, se acerca aún más despacio.
	if game != null and is_inside_tree():
		var vs := get_viewport().get_visible_rect().size
		var out := false
		var roomy := true
		var pts := [Court.rim() + Vector3.UP * 0.3, game.ball.position]
		if game.controlled != null:
			pts.append(game.controlled.position + Vector3.UP * 2.0)
			pts.append(game.controlled.position)
		for i in pts.size():
			var sp := _screen(pts[i], vs)
			var mine := i >= 2
			var mx := 0.2 if mine else 0.04      # mi jugador, fuera de la columna de botones y del joystick
			var my := 0.14 if mine else 0.05
			if sp.x < mx or sp.x > 1.0 - mx or sp.y < my or sp.y > 0.97:
				out = true
			if sp.x < mx + 0.06 or sp.x > 1.0 - mx - 0.06 or sp.y < my + 0.06 or sp.y > 0.9:
				roomy = false
		var bsp := _screen(game.ball.position, vs)
		var ball_out := bsp.x < 0.04 or bsp.x > 0.96 or bsp.y < 0.05 or bsp.y > 0.95
		ball_bias = clampf(ball_bias + (dt * 1.6 if ball_out else -dt * 0.35), 0.0, 1.0)
		if out:
			pull_want = minf(pull_want + dt * 0.9, PULL_MAX)
		elif roomy:
			pull_want = maxf(pull_want - dt * 0.2, 1.0)
		# velocidad de zoom limitada y suavizada: nunca un salto brusco
		pull_vel = lerpf(pull_vel, clampf((pull_want - pull) * 1.5, -0.22, 0.3), 1.0 - exp(-4.0 * dt))
		pull += pull_vel * dt
		_place()
		if was_cut:
			# en un corte el encuadre también salta: se aleja lo justo para que balón y jugador quepan ya
			for k in 12:
				var bs := _screen(game.ball.position, vs)
				var ms := _screen(game.controlled.position, vs) if game.controlled != null else Vector2(0.5, 0.5)
				if bs.y < 0.93 and bs.y > 0.06 and ms.y < 0.95 and pull < PULL_MAX:
					break
				if pull >= PULL_MAX:
					break
				pull = minf(pull + 0.04, PULL_MAX)
				pull_want = maxf(pull_want, pull)
				_place()
	if shake_amt > 0.001:
		global_position += Vector3(sin(_t * 71.0), sin(_t * 53.0 + 1.3), 0) * shake_amt * 0.12
		shake_amt = maxf(0.0, shake_amt - dt * 2.5)

func _place() -> void:
	# en pantallas más anchas (móviles de 19,5:9) se ve más cancha a los lados: acercamos un poco
	var vs := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	var k := clampf((vs.x / maxf(vs.y, 1.0) - 1.78) / 0.4, 0.0, 1.0)
	var d := pull * dist_k
	var pos := Vector3(focus.x * 0.7, lerpf(8.0, 7.0, k) * d, focus.z + lerpf(10.2, 9.0, k) * d)
	var look := Vector3(focus.x * 0.9, 1.2 + tilt, focus.z - 1.6)
	global_position = pos
	look_at(look, Vector3.UP)

## Posición en pantalla normalizada (0..1); detrás de la cámara cuenta como fuera.
func _screen(p: Vector3, vs: Vector2) -> Vector2:
	if is_position_behind(p):
		return Vector2(-1, -1)
	var s := unproject_position(p)
	return Vector2(s.x / maxf(vs.x, 1.0), s.y / maxf(vs.y, 1.0))
