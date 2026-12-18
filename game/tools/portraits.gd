## Genera los retratos de los botones de modo del menú (assets/ui/mode_*.png) con los modelos del juego,
## fondo transparente. No es parte del juego: se ejecuta a mano tras cambiar personajes o animaciones.
##   xvfb-run godot --path game res://tools/portraits.tscn -- [--out=res://assets/ui] [--probe=cid:anim:t,...] [--only=a,b]
extends Node

# nombre, personaje, equipo, animación, tiempo (s), giro, encuadre (altura sobre el pecho, distancia)
const SHOTS := [
	["mode_match", "rocco", 0, "dunk", 0.62, 0.55, 0.35, 2.0],
	["mode_career", "nova", 1, "shoot", 0.3, -0.35, 0.2, 1.8],
	["mode_train", "kai", 0, "crossover", 0.22, 0.3, 0.1, 1.9],
	# (v0.9) caras para la lista de PERSONAJES
	["face_kai", "kai", 0, "idle", 0.3, 0.3, 0.42, 1.25],
	["face_nova", "nova", 0, "idle", 0.3, 0.3, 0.42, 1.25],
	["face_ghost", "ghost", 0, "idle", 0.3, 0.3, 0.42, 1.25],
	["face_brick", "brick", 0, "idle", 0.3, 0.3, 0.42, 1.25],
	["face_rocco", "rocco", 0, "idle", 0.3, 0.3, 0.42, 1.25],
	# (v0.17) personajes nuevos
	["face_vex", "vex", 0, "idle", 0.3, 0.3, 0.42, 1.25],
	["face_mira", "mira", 0, "idle", 0.3, 0.3, 0.42, 1.25],
	# (v0.24) ICON y SECRET
	["face_zuri", "zuri", 0, "idle", 0.3, 0.3, 0.42, 1.25],
	["face_omen", "omen", 0, "idle", 0.3, 0.3, 0.42, 1.25],
]
var out := "res://assets/ui"
var only: PackedStringArray = []      # (v0.17) --only=face_vex,face_mira: solo esos retratos
var vp: SubViewport

func _ready() -> void:
	var probe := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--probe="):
			probe = a.substr(8)
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	vp = SubViewport.new()
	vp.size = Vector2i(520, 520)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9aa4c8")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l in [[Color(1.0, 0.72, 0.5), 1.3, Vector3(-28, -55, 0)], [Color(0.5, 0.65, 1.0), 0.6, Vector3(-40, 140, 0)],
			[Color(1.0, 0.93, 0.86), 0.9, Vector3(-25, 20, 0)]]:
		var d := DirectionalLight3D.new()
		d.light_color = l[0]
		d.light_energy = l[1]
		d.rotation_degrees = l[2]
		vp.add_child(d)
	var list := SHOTS
	if probe != "":
		list = []
		for s in probe.split(","):
			var q := s.split(":")
			var dy := float(q[4]) if q.size() > 4 else 0.0
			var dist := float(q[5]) if q.size() > 5 else 3.4
			list.append(["probe_%s_%s_%s_%s_%s" % [q[0], q[1], q[2], q[3], dist], q[0], 0, q[1], float(q[2]), float(q[3]), dy, dist])
	for s in list:
		if only.is_empty() or str(s[0]) in only:
			await _shot(s)
	get_tree().quit()

func _shot(s: Array) -> void:
	var root := Node3D.new()
	vp.add_child(root)
	var p := Player.new()
	p.setup(null, s[2], 0, s[1])
	p.outfit = Save.outfit(s[1])
	p.has_ball = true
	p.yaw = s[5]
	root.add_child(p)
	var v := PlayerVisual.new()
	p.add_child(v)
	v.setup(p)
	p.visual = v
	p.rotation.y = p.yaw
	var ball := Ball.new()
	root.add_child(ball)
	ball.build_visual()
	ball.state = Ball.S.HELD
	ball.use_visual_override = true
	var cam := Camera3D.new()
	cam.fov = 32.0
	root.add_child(cam)
	cam.current = true
	for i in 8:
		p.state = s[3]
		p.st = {"released": true, "delay": 0.0, "from": "R", "an": s[3]}
		p.t = s[4]
		p.air = 0.0
		v.update(1.0 / 60.0)
		ball.visual_pos = v.ball_visual()
		ball.update_visual(1.0 / 60.0)
		# encuadre: centrado en el pecho del personaje (las animaciones desplazan la raíz)
		var c: Vector3 = v.skel.global_transform * v.skel.get_bone_global_pose(v.skel.find_bone("UpperChest")).origin
		var tgt := Vector3(c.x, c.y + float(s[6]), c.z)
		cam.position = tgt + Vector3(0.0, 0.12, float(s[7]))
		cam.look_at(tgt, Vector3.UP)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	# recorte a la parte con contenido (más un margen): el botón escala el retrato a su altura
	var ur := img.get_used_rect().grow(6).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if ur.size.x > 8 and ur.size.y > 8:
		img = img.get_region(ur)
	var path: String = out + "/" + str(s[0]) + ".png"
	img.save_png(ProjectSettings.globalize_path(path) if path.begins_with("res://") else path)
	print("retrato ", path)
	root.queue_free()
	await get_tree().process_frame
