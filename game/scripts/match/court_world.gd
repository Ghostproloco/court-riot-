## Escenario de la cancha: decorado (modelo de Blender) + cielo, sol y relleno según data/courts.json.
## (v0.15) Hay varias canchas (Block 7, Pier 9, Skyline) con las MISMAS medidas y colisiones (data/court.json):
## solo cambian el decorado y la luz.
class_name CourtWorld
extends Node3D

var crowd_mat: ShaderMaterial
var hype := 0.0
var sun: DirectionalLight3D
var court_id := "block7"

func _init(id := "") -> void:
	court_id = id if id != "" else str(Save.setting("court"))
	if not Db.court_ids().has(court_id):
		court_id = "block7"

static func _dir_light(d: Dictionary) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.light_color = Color(str(d.get("color", "#ffffff")))
	l.light_energy = float(d.get("energy", 1.0))
	var r: Array = d.get("rot", [-30, 0])
	l.rotation_degrees = Vector3(float(r[0]), float(r[1]), 0)
	return l

func _ready() -> void:
	var q: String = Save.setting("quality")
	var C: Dictionary = Db.court_def(court_id)
	var S: Dictionary = C.get("sky", {})
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(str(S.get("top", "#2b2f5c")))
	sm.sky_horizon_color = Color(str(S.get("horizon", "#ff9a5a")))
	sm.ground_horizon_color = Color(str(S.get("ground_horizon", "#a0603c")))
	sm.ground_bottom_color = Color(str(S.get("ground_bottom", "#1d1f24")))
	sm.sun_angle_max = 20.0
	sm.sky_curve = float(S.get("curve", 0.12))
	sky.sky_material = sm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = float(C.get("ambient", 0.95))
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = float(C.get("exposure", 1.05))
	if q != "low":
		env.glow_enabled = true
		env.glow_intensity = float(C.get("glow", 0.45))
		env.glow_bloom = 0.05
		env.glow_hdr_threshold = 1.1
	var F: Dictionary = C.get("fog", {})
	env.fog_enabled = q == "high"
	env.fog_light_color = Color(str(F.get("color", "#d08060")))
	env.fog_density = float(F.get("density", 0.004))
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = _dir_light(C.get("sun", {}))
	sun.shadow_enabled = q != "low"
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	# la sombra solo hace falta en la cancha: menos distancia = más resolución y menos objetos en el mapa
	sun.directional_shadow_max_distance = 26.0
	sun.shadow_blur = 1.5
	add_child(sun)
	add_child(_dir_light(C.get("fill", {})))
	# luz de los jugadores (solo capa 2): llega desde el lado de la cámara y algo a la derecha, sin sombra.
	# Con el sol a la izquierda y detrás, la cara que vemos de los jugadores quedaba solo con luz ambiente
	# y las pieles oscuras (ROCCO) se veían negras. Así conservan volumen (luz lateral + sombra del sol).
	# (v0.15) focos sobre la pista (cancha de noche): sin sombra y solo en calidad media/alta.
	var SP: Dictionary = C.get("spots", {})
	if not SP.is_empty():
		if q == "low":
			sun.light_energy = float(SP.get("low_sun", sun.light_energy))
		else:
			var tg: Array = SP.get("target", [0, 0, 5])
			for at in SP.get("at", []):
				var sp := SpotLight3D.new()
				sp.light_color = Color(str(SP.get("color", "#ffffff")))
				sp.light_energy = float(SP.get("energy", 2.0))
				sp.spot_range = float(SP.get("range", 20.0))
				sp.spot_angle = float(SP.get("angle", 45.0))
				sp.spot_attenuation = 0.6
				sp.shadow_enabled = false
				add_child(sp)
				sp.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
				sp.look_at(Vector3(float(tg[0]), float(tg[1]), float(tg[2])), Vector3.UP)
	var key := _dir_light(C.get("key", {}))
	key.light_cull_mask = PlayerVisual.CHAR_LAYER
	key.shadow_enabled = false
	add_child(key)
	# detalle de malla por distancia (LOD generado al importar): umbral de error en píxeles de pantalla.
	# Medido en tools/bench.gd: con 2 px los triángulos dibujados bajan ~35 % sin cambio visible a la
	# distancia del partido (ver docs/PERFORMANCE.md).
	get_viewport().mesh_lod_threshold = {"low": 3.0, "medium": 2.0, "high": 1.0}.get(q, 2.0)
	var court: Node3D = load(str(C.get("glb", "res://assets/court/court_block7.glb"))).instantiate()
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
					sm3.emission_energy_multiplier = float(C.get("emission", 1.6))
				if n.begins_with("water"):
					sm3.emission_energy_multiplier = 0.5
				# (v0.15) fachadas de edificios (siempre se ven desde fuera): solo la cara de fuera. Blender
				# las exporta de doble cara y en la azotea (torres enormes) eso dibujaba el doble de píxeles.
				if n.begins_with("glass_") or n.begins_with("windows"):
					sm3.cull_mode = BaseMaterial3D.CULL_BACK

func crowd_hype(k: float) -> void:
	hype = maxf(hype, k)

func _process(dt: float) -> void:
	hype = maxf(0.0, hype - dt * 0.4)
	if crowd_mat != null:
		crowd_mat.set_shader_parameter("excitement", 0.15 + hype)
