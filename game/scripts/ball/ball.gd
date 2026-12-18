## El balón: única autoridad sobre su estado. Solo `give()` asigna poseedor, así nunca hay dos.
##  HELD  : en manos de `holder` (su posición la marca el jugador).
##  PASS  : en vuelo de pase por una parábola calculada (tiempo fijo), con posible intercepción decidida al lanzar.
##  SHOT  : tiro en vuelo, simulación con gravedad y choques contra aro, tablero, poste y suelo.
##  LOOSE : libre (rebote, robo, tapón): misma simulación; cualquiera puede recogerlo.
##  DEAD  : fuera de juego (tras canasta, fuera de banda o violación) hasta el siguiente saque.
class_name Ball
extends Node3D

enum S { HELD, PASS, SHOT, LOOSE, DEAD }

signal scored(shot: Dictionary)
signal rim_hit(strength: float)
signal board_hit(strength: float)
signal floor_bounce(strength: float)
signal out_of_bounds(last_team: int)
signal pass_arrived(target)

const R := 0.12
const G := 9.81
const SUBSTEPS := 4

var state: int = S.DEAD
var holder = null                 # Player o null
var vel := Vector3.ZERO
var last_touch_team := -1
var last_toucher = null       # (v0.14) último jugador que tocó el balón (para apuntar pérdidas)
var shot: Dictionary = {}         # datos del tiro en curso (live mientras puede entrar)
var pass_info: Dictionary = {}
var air_time := 0.0
var visual_offset := Vector3.ZERO # suaviza el paso de la mano a la trayectoria lógica

var _rim := Vector3(0, 3.05, 0)
var _rim_r := 0.229
var _tube := 0.011
var _board_c := Vector3.ZERO
var _board_h := Vector3.ZERO
var _pole_c := Vector3.ZERO
var _pole_h := Vector3.ZERO
var _cooldown_rim := 0.0
var _cooldown_board := 0.0

var mesh: MeshInstance3D
var shadow: MeshInstance3D
var visual_pos := Vector3.ZERO    # posición dibujada (puede venir de la mano)
var use_visual_override := false

func _ready() -> void:
	var rim: Dictionary = Db.court["rim"]
	_rim = Vector3(rim["center"][0], rim["center"][1], rim["center"][2])
	_rim_r = float(rim["radius"])
	_tube = float(rim["tube"])
	var b: Dictionary = Db.court["backboard"]
	_board_c = Vector3(b["center"][0], b["center"][1], b["center"][2])
	_board_h = Vector3(b["size"][0], b["size"][1], b["size"][2]) * 0.5
	var p: Dictionary = Db.court["pole"]
	_pole_c = Vector3(p["center"][0], p["center"][1], p["center"][2])
	_pole_h = Vector3(p["size"][0], p["size"][1], p["size"][2]) * 0.5

func build_visual() -> void:
	mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = R
	sm.height = R * 2
	sm.radial_segments = 24
	sm.rings = 12
	mesh.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/ball/ball.png")
	m.roughness = 0.65
	m.rim_enabled = true
	m.rim = 0.3
	mesh.material_override = m
	add_child(mesh)
	shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 0.42)
	q.orientation = PlaneMesh.FACE_Y
	shadow.mesh = q
	var sm2 := StandardMaterial3D.new()
	sm2.albedo_texture = _shadow_tex()
	sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm2.albedo_color = Color(0, 0, 0, 0.55)
	shadow.material_override = sm2
	add_child(shadow)

## (v0.28) Estela de un tiro con RIOT POWER: chispas del color del poder que siguen al balón hasta que deja de
## ser un tiro (canasta, aro o alguien lo coge).
var trail: CPUParticles3D
func set_power_trail(col: Color) -> void:
	if mesh == null:
		return
	if trail == null:
		trail = CPUParticles3D.new()
		trail.amount = 70
		trail.lifetime = 0.55
		trail.local_coords = false
		trail.direction = Vector3.UP
		trail.spread = 180.0
		trail.initial_velocity_min = 0.2
		trail.initial_velocity_max = 0.9
		trail.gravity = Vector3(0, 0.6, 0)
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE * 0.24
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mm.vertex_color_use_as_albedo = true
		qm.material = mm
		trail.mesh = qm
		var sc := Curve.new()
		sc.add_point(Vector2(0, 1.0))
		sc.add_point(Vector2(1, 0.0))
		trail.scale_amount_curve = sc
		mesh.add_child(trail)
	var g := Gradient.new()
	g.set_color(0, Color(col.r * 1.8 + 0.3, col.g * 1.8 + 0.3, col.b * 1.8 + 0.3))
	g.set_color(1, Color(col.r * 0.4, col.g * 0.4, col.b * 0.4, 0.0))
	trail.color_ramp = g
	trail.emitting = true

func _shadow_tex() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	return t

# ------------------------------------------------------------------ cambios de estado (únicos puntos de entrada)

func give(p) -> void:
	if holder != null and holder != p:
		holder.on_lost_ball()
	holder = p
	state = S.HELD
	vel = Vector3.ZERO
	last_touch_team = p.team
	last_toucher = p
	shot = {}
	pass_info = {}
	p.on_got_ball()
	position = p.ball_anchor()   # ya en la mano: la cámara y el dibujo no ven un fotograma con el balón en su sitio anterior

func _release_holder() -> void:
	if holder != null:
		var h = holder
		holder = null
		h.on_lost_ball()

func launch_shot(from: Vector3, target: Vector3, peak_extra: float, info: Dictionary) -> void:
	_release_holder()
	visual_offset = (visual_pos - from) if use_visual_override else Vector3.ZERO
	position = from
	vel = ballistic(from, target, peak_extra)
	state = S.SHOT
	shot = info.duplicate()
	shot["live"] = true
	shot["scored"] = false
	shot["touched_rim"] = false
	last_touch_team = int(info.get("team", -1))
	last_toucher = null          # un tiro fallado que sale fuera no es pérdida de nadie
	air_time = 0.0

func launch_pass(from: Vector3, to_point: Vector3, target, duration: float, arc: float, passer) -> void:
	_release_holder()
	visual_offset = (visual_pos - from) if use_visual_override else Vector3.ZERO
	position = from
	state = S.PASS
	pass_info = {"from": from, "to": to_point, "target": target, "T": maxf(duration, 0.12), "t": 0.0, "arc": arc, "passer": passer}
	last_touch_team = passer.team
	last_toucher = passer
	shot = {}

func make_loose(at: Vector3, velocity: Vector3, team_touch: int) -> void:
	_release_holder()
	position = at
	vel = velocity
	state = S.LOOSE
	pass_info = {}
	if team_touch >= 0:
		last_touch_team = team_touch
	if not shot.is_empty():
		shot["live"] = false

func kill() -> void:
	_release_holder()
	state = S.DEAD
	vel = Vector3.ZERO
	shot = {}
	pass_info = {}

## Velocidad para ir de `a` a `b` pasando por un vértice `peak_extra` m por encima del punto más alto.
static func ballistic(a: Vector3, b: Vector3, peak_extra: float) -> Vector3:
	var peak := maxf(a.y, b.y) + maxf(peak_extra, 0.05)
	var vy := sqrt(2.0 * G * (peak - a.y))
	var t_up := vy / G
	var t_down := sqrt(2.0 * (peak - b.y) / G)
	var T := t_up + t_down
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	return Vector3(d.x / T, vy, d.z / T)

# ------------------------------------------------------------------ simulación

func is_free() -> bool:
	return state == S.LOOSE or state == S.SHOT

func step(dt: float) -> void:
	_cooldown_rim = maxf(0.0, _cooldown_rim - dt)
	_cooldown_board = maxf(0.0, _cooldown_board - dt)
	visual_offset = visual_offset.lerp(Vector3.ZERO, clampf(dt * 14.0, 0.0, 1.0))
	match state:
		S.HELD:
			if holder != null:
				position = holder.ball_anchor()
		S.PASS:
			_step_pass(dt)
		S.SHOT, S.LOOSE:
			air_time += dt
			var h := dt / SUBSTEPS
			for i in SUBSTEPS:
				_integrate(h)
				if state != S.SHOT and state != S.LOOSE:
					break
		S.DEAD:
			if position.y > R:
				vel.y -= G * dt
				position += vel * dt
				if position.y < R:
					position.y = R
					vel = Vector3(vel.x * 0.6, -vel.y * 0.5, vel.z * 0.6)

func _step_pass(dt: float) -> void:
	var pi: Dictionary = pass_info
	pi["t"] += dt
	var u := clampf(pi["t"] / pi["T"], 0.0, 1.0)
	var a: Vector3 = pi["from"]
	var b: Vector3 = pi["to"]
	var prev := position
	if pi.get("bounce", false):
		# (v0.9) pase picado: baja hasta el suelo a un 55 % del camino y sube hasta las manos del receptor
		var ub := 0.55
		var flat := a.lerp(b, u)
		if u < ub:
			var k := u / ub
			flat.y = lerpf(a.y, R, k * k)
		else:
			var k2 := (u - ub) / (1.0 - ub)
			flat.y = lerpf(R, b.y, 1.0 - (1.0 - k2) * (1.0 - k2)) + 0.25 * sin(PI * k2)
		position = flat
		if u >= ub and not pi.get("bounced", false):
			pi["bounced"] = true
			floor_bounce.emit(0.4)
	else:
		position = a.lerp(b, u) + Vector3.UP * pi["arc"] * 4.0 * u * (1.0 - u)
	vel = (position - prev) / maxf(dt, 1e-4)
	if u >= 1.0:
		pass_arrived.emit(pi["target"])

func _integrate(h: float) -> void:
	var prev := position
	vel.y -= G * h
	position += vel * h
	# red: frena el balón dentro del aro (sensación de "swish")
	var horiz := Vector2(position.x - _rim.x, position.z - _rim.z).length()
	if horiz < _rim_r - 0.03 and position.y < _rim.y and position.y > _rim.y - 0.45:
		vel.x *= 0.985
		vel.z *= 0.985
		vel.y *= 0.993
	# canasta: cruza el plano del aro hacia abajo, por dentro (solo una vez por tiro)
	if not shot.is_empty() and shot.get("live", false) and not shot.get("scored", false):
		if prev.y >= _rim.y and position.y < _rim.y and vel.y < 0.0:
			var hc := Vector2(lerpf(prev.x, position.x, 0.5) - _rim.x, lerpf(prev.z, position.z, 0.5) - _rim.z).length()
			if hc < _rim_r - R * 0.35:
				shot["scored"] = true
				shot["live"] = false
				scored.emit(shot)
	_collide_rim()
	_collide_box(_board_c, _board_h, 0.62, true)
	_collide_box(_pole_c, _pole_h, 0.5, false)
	# suelo
	if position.y < R:
		position.y = R
		var s := -vel.y
		if s > 0.0:
			vel.y = s * 0.74
			vel.x *= 0.86
			vel.z *= 0.86
			if s > 0.6:
				floor_bounce.emit(s)
			if not shot.is_empty():
				shot["live"] = false
			if state == S.SHOT:
				state = S.LOOSE
		if absf(vel.y) < 0.35:
			vel.y = 0.0
			vel.x *= 0.985
			vel.z *= 0.985
	# fuera de banda
	if position.y < 0.6 and not Court.in_court(position):
		state = S.DEAD
		out_of_bounds.emit(last_touch_team)

func _collide_rim() -> void:
	var rel := position - _rim
	var flat := Vector2(rel.x, rel.z)
	var l := flat.length()
	if l < 0.0001:
		return
	var q := _rim + Vector3(flat.x / l * _rim_r, 0, flat.y / l * _rim_r)
	var d := position - q
	var dist := d.length()
	var min_d := R + _tube
	if dist < min_d and dist > 0.0001:
		var n := d / dist
		position = q + n * min_d
		var vn := vel.dot(n)
		if vn < 0.0:
			vel -= n * vn * 1.58   # restitución 0,58
			vel *= 0.92
			if not shot.is_empty():
				shot["touched_rim"] = true
			if _cooldown_rim <= 0.0:
				rim_hit.emit(-vn)
				_cooldown_rim = 0.08

func _collide_box(c: Vector3, he: Vector3, rest: float, is_board: bool) -> void:
	var rel := position - c
	var cl := Vector3(clampf(rel.x, -he.x, he.x), clampf(rel.y, -he.y, he.y), clampf(rel.z, -he.z, he.z))
	var d := rel - cl
	var dist := d.length()
	if dist < R:
		var n: Vector3
		if dist > 0.0001:
			n = d / dist
		else:
			n = Vector3(0, 0, 1)
		position = c + cl + n * R
		var vn := vel.dot(n)
		if vn < 0.0:
			vel -= n * vn * (1.0 + rest)
			if is_board and _cooldown_board <= 0.0:
				board_hit.emit(-vn)
				_cooldown_board = 0.1

# ------------------------------------------------------------------ dibujo

func update_visual(dt: float) -> void:
	if mesh == null:
		return
	var p := visual_pos if use_visual_override else position + visual_offset
	mesh.global_position = p
	if state != S.HELD and vel.length() > 0.3:
		var axis := Vector3.UP.cross(vel).normalized()
		if axis.length() > 0.1:
			mesh.rotate(axis, vel.length() / R * dt)
	if trail != null and trail.emitting and not (state == S.SHOT and shot.has("power")):
		trail.emitting = false
	shadow.global_position = Vector3(p.x, 0.012, p.z)
	var k := clampf(1.0 - p.y / 6.0, 0.25, 1.0)
	shadow.scale = Vector3.ONE * (0.6 + 0.5 * k)
	(shadow.material_override as StandardMaterial3D).albedo_color.a = 0.55 * k
