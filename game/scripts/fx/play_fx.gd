## (v0.15) Efectos de jugada: chispas, anillo expansivo y destello en mates, canastas perfectas, triples,
## tapones y robos. Baratos a propósito (partículas por CPU, pocas, unos 0,6-1 s) y con intensidad
## configurable en Ajustes → EFECTOS (BAJOS / NORMALES / ALTOS). En BAJOS no hay anillo y las chispas son
## menos de la mitad. Todo se borra solo.
class_name PlayFx
extends Node3D

const KINDS := {
	"dunk":    {"n": 60, "v": 4.6, "up": 2.0, "ring": 2.8, "life": 0.75, "size": 0.15, "floor": false},
	"perfect": {"n": 34, "v": 1.8, "up": 1.2, "ring": 1.1, "life": 0.65, "size": 0.1, "floor": false},
	"three":   {"n": 50, "v": 2.8, "up": 2.4, "ring": 1.6, "life": 0.9, "size": 0.12, "floor": false},
	"block":   {"n": 34, "v": 3.6, "up": 0.6, "ring": 1.3, "life": 0.5, "size": 0.12, "floor": false},
	"steal":   {"n": 24, "v": 2.8, "up": 0.8, "ring": 0.0, "life": 0.45, "size": 0.1, "floor": false},
	"land":    {"n": 0, "v": 0.0, "up": 0.0, "ring": 2.0, "life": 0.55, "size": 0.0, "floor": true},
	# (v0.28) RIOT POWER
	"power_on":    {"n": 90, "v": 5.2, "up": 3.0, "ring": 3.4, "life": 0.9, "size": 0.16, "floor": false},
	"power_score": {"n": 110, "v": 6.0, "up": 2.6, "ring": 4.2, "life": 1.1, "size": 0.18, "floor": false},
	"quake":       {"n": 70, "v": 5.0, "up": 1.0, "ring": 6.5, "life": 0.9, "size": 0.2, "floor": true},
	"blink":       {"n": 46, "v": 3.0, "up": 0.4, "ring": 1.4, "life": 0.5, "size": 0.14, "floor": false},
}

static func level() -> float:
	return {"low": 0.4, "normal": 1.0, "high": 1.6}.get(str(Save.setting("fx")), 1.0)

var _mat_cache := {}
var live := 0          # efectos vivos (para pruebas y para no acumular)

func _spark_mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	m.no_depth_test = false
	_mat_cache[key] = m
	return m

## Lanza un efecto en `pos`. Devuelve false si no se lanzó (tipo desconocido o demasiados a la vez).
func burst(kind: String, pos: Vector3, color := Color("#ff6a1a")) -> bool:
	if not KINDS.has(kind) or live > (10 if kind in ["power_on", "power_score", "quake", "blink"] else 6):
		return false
	var k: Dictionary = KINDS[kind]
	var lv := level()
	live += 1
	var life := float(k["life"])
	var nodes: Array = []
	var n := int(round(float(k["n"]) * lv))
	if n > 0:
		var ps := CPUParticles3D.new()
		ps.one_shot = true
		ps.emitting = false
		ps.amount = n
		ps.lifetime = life
		ps.explosiveness = 0.92
		ps.direction = Vector3.UP
		ps.spread = 180.0
		ps.initial_velocity_min = float(k["v"]) * 0.5
		ps.initial_velocity_max = float(k["v"])
		ps.gravity = Vector3(0, -6.0, 0)
		ps.damping_min = 1.0
		ps.damping_max = 3.0
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE * float(k["size"])
		qm.material = _spark_mat(color)
		ps.mesh = qm
		var g := Gradient.new()
		g.set_color(0, Color(1.6, 1.6, 1.6))
		g.set_color(1, Color(0, 0, 0))
		ps.color_ramp = g
		var sc := Curve.new()
		sc.add_point(Vector2(0, 1.0))
		sc.add_point(Vector2(1, 0.2))
		ps.scale_amount_curve = sc
		add_child(ps)
		ps.global_position = pos
		ps.initial_velocity_min += float(k["up"]) * 0.2
		ps.emitting = true
		nodes.append(ps)
	var rr := float(k["ring"])
	if rr > 0.0 and lv >= 0.6:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.92
		tm.outer_radius = 1.0
		tm.rings = 24
		tm.ring_segments = 4
		ring.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rm.albedo_color = Color(color.r * 1.4, color.g * 1.4, color.b * 1.4)
		rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		ring.material_override = rm
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		ring.global_position = Vector3(pos.x, 0.04, pos.z) if bool(k["floor"]) else pos
		ring.scale = Vector3.ONE * 0.15
		nodes.append(ring)
		var tw := create_tween()
		tw.set_parallel(true)
		var r_end := rr * (0.8 + 0.25 * lv)
		tw.tween_property(ring, "scale", Vector3(r_end, 1.0, r_end), life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(rm, "albedo_color", Color(0, 0, 0), life)
	get_tree().create_timer(life + 0.3).timeout.connect(func():
		live = maxi(0, live - 1)
		for nd in nodes:
			if is_instance_valid(nd):
				nd.queue_free())
	return true
