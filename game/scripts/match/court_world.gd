## Escenario: cancha Block 7 al atardecer (modelo de Blender) + cielo, sol bajo y relleno frío.
## Las colisiones no salen de aquí (están en data/court.json).
class_name CourtWorld
extends Node3D

var crowd_mat: ShaderMaterial
var hype := 0.0
var sun: DirectionalLight3D

func _ready() -> void:
	var q: String = Save.setting("quality")
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#2b2f5c")
	sm.sky_horizon_color = Color("#ff9a5a")
	sm.ground_horizon_color = Color("#a0603c")
	sm.ground_bottom_color = Color("#1d1f24")
	sm.sun_angle_max = 20.0
	sm.sky_curve = 0.12
	sky.sky_material = sm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	if q != "low":
		env.glow_enabled = true
		env.glow_intensity = 0.45
		env.glow_bloom = 0.05
		env.glow_hdr_threshold = 1.1
	env.fog_enabled = q == "high"
	env.fog_light_color = Color("#d08060")
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.5)
	sun.light_energy = 1.45
	sun.rotation_degrees = Vector3(-28, -55, 0)
	sun.shadow_enabled = q != "low"
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	# la sombra solo hace falta en la cancha: menos distancia = más resolución y menos objetos en el mapa
	sun.directional_shadow_max_distance = 26.0
	sun.shadow_blur = 1.5
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.5, 0.65, 1.0)
	fill.light_energy = 0.5
	fill.rotation_degrees = Vector3(-40, 140, 0)
	add_child(fill)
	# luz de los jugadores (solo capa 2): llega desde el lado de la cámara y algo a la derecha, sin sombra.
	# Con el sol a la izquierda y detrás, la cara que vemos de los jugadores quedaba solo con luz ambiente
	# y las pieles oscuras (ROCCO) se veían negras. Así conservan volumen (luz lateral + sombra del sol).
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.93, 0.86)
	key.light_energy = 0.6
	key.light_cull_mask = PlayerVisual.CHAR_LAYER
	key.rotation_degrees = Vector3(-32, 24, 0)
	key.shadow_enabled = false
	add_child(key)
	# detalle de malla por distancia (LOD generado al importar): umbral de error en píxeles de pantalla.
	# Medido en tools/bench.gd: con 2 px los triángulos dibujados bajan ~35 % sin cambio visible a la
	# distancia del partido (ver docs/PERFORMANCE.md).
	get_viewport().mesh_lod_threshold = {"low": 3.0, "medium": 2.0, "high": 1.0}.get(q, 2.0)
	var court: Node3D = load("res://assets/court/court_block7.glb").instantiate()
	add_child(court)
	crowd_mat = ShaderMaterial.new()
	crowd_mat.shader = load("res://shaders/crowd.gdshader")
	for mi in court.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.name.begins_with("crowd"):
			m.material_override = crowd_mat
			m.visible = Save.setting("crowd") and q != "low"
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		# los edificios y el depósito son decorado lejano: con el sol bajo, su sombra cubría toda la
		# cancha y dejaba a los jugadores a oscuras (solo con luz ambiente). No proyectan sombra.
		if m.name.begins_with("bld_") or m.name.begins_with("tank") or m.name.begins_with("billboard") or m.name.begins_with("light_"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in m.mesh.get_surface_count():
			var mat = m.mesh.surface_get_material(s)
			if mat is StandardMaterial3D:
				var sm3: StandardMaterial3D = mat
				var n := sm3.resource_name
				if n.begins_with("chainlink") or n.begins_with("net"):
					sm3.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					sm3.alpha_scissor_threshold = 0.5
					sm3.cull_mode = BaseMaterial3D.CULL_DISABLED
				if n.begins_with("chainlink") or n.begins_with("ground") or n.begins_with("asphalt") or n.begins_with("windows"):
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if n.begins_with("windows") or n.begins_with("ad_") or n.begins_with("lamp"):
					sm3.emission_energy_multiplier = 1.6

func crowd_hype(k: float) -> void:
	hype = maxf(hype, k)

func _process(dt: float) -> void:
	hype = maxf(0.0, hype - dt * 0.4)
	if crowd_mat != null:
		crowd_mat.set_shader_parameter("excitement", 0.15 + hype)
