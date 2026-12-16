## Capturas y vídeo de revisión de la v0.9 (no es parte del juego): mates, bandejas, fade y pase picado nuevos,
## con el motor del partido y una cámara de revisión más cercana que la del juego (para ver el movimiento).
## Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v09.tscn -- --out=/ruta [--video] [--only=picado --vstart=480]
extends Node
var out := "/tmp"
var app
var video := false
var vframe := 0
var only := ""

# [nombre, personaje, habilidades, dist. al aro, ángulo (grados), velocidad hacia el aro, rival (dx, dz relativo) o null, acción]
const SCENES := [
	["molino", "ghost", {"dk_molino": 1}, 2.6, 25.0, 2.6, null, "shot"],
	["hachazo", "brick", {"dk_tomahawk": 1}, 3.2, -20.0, 2.6, [0.0, -1.3], "shot"],
	["una_mano", "rocco", {}, 3.0, 10.0, 5.2, null, "shot"],
	["europeo", "kai", {"lay_euro": 1}, 3.1, 0.0, 3.4, [0.15, -1.4], "shot"],
	["bombita", "kai", {"lay_bombita": 1}, 3.9, -15.0, 3.4, [0.0, -1.3], "shot"],
	["fade", "nova", {"sh_fade": 1}, 5.2, 30.0, 0.0, [0.0, -1.0], "hold"],
	["picado", "kai", {"pa_picado": 1}, 7.5, 0.0, 0.0, null, "pass"],
]

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--only="):
			only = a.substr(7)
		if a.begins_with("--vstart="):
			vframe = int(a.substr(9))
	video = "--video" in OS.get_cmdline_user_args()
	if video:
		DirAccess.make_dir_recursive_absolute(out + "/video")
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(30)
	for sc in SCENES:
		if only == "" or only == sc[0]:
			await _scene(sc)
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
	get_tree().quit()

func _scene(sc: Array) -> void:
	var fmt := 2 if sc[7] == "pass" else 1
	app.start_match({"mode": "match", "human": sc[1], "format": fmt, "seed": 4, "force_skills": sc[2], "no_ai_skills": true, "minutes": 5.0})
	await _frames(110)     # que se vaya el rótulo de la cancha
	var m = app.current
	m.phase = "live"
	m.rules.need_clear = false
	if m.hud.has_method("banner"):
		pass
	var me = m.controlled
	for p in m.players:
		p.frozen = p != me
	var a := deg_to_rad(float(sc[4]))
	var dir := Vector3(sin(a), 0, cos(a))
	var rim0: Vector3 = Court.rim() * Vector3(1, 0, 1)
	_place(me, rim0 + dir * float(sc[3]))
	var rv = m.teams[1][0]
	if sc[6] != null:
		var side := Vector3(dir.z, 0, -dir.x)
		_place(rv, me.position + dir * float(sc[6][1]) + side * float(sc[6][0]), me.position)
	else:
		_place(rv, Vector3(-7, 0, 11))
	var mate = null
	if sc[7] == "pass":
		for q in m.teams[0]:
			if q != me:
				mate = q
		_place(mate, me.position + Vector3(4.6, 0, -2.4))
		var mid: Vector3 = (me.position + mate.position) * 0.5
		_place(rv, mid + Vector3(0, 0, 0.7), me.position)
		if m.teams[1].size() > 1:
			_place(m.teams[1][1], Vector3(-7, 0, 11))
	m.ball.give(me)
	me.vel = -dir * float(sc[5])
	m.cam.set_process(false)
	var tgt: Vector3 = me.position if mate == null else (me.position + mate.position) * 0.5
	_cam(m, me, sc, tgt)
	await _frames(6)
	me.vel = -dir * float(sc[5])     # en esos fotogramas sin joystick se frena: se repone la carrera
	match sc[7]:
		"shot":
			me.begin_shot()
		"hold":
			VInput.press("shoot")
		"pass":
			me.begin_pass(mate)
	var snaps := {}
	var mid_i := 22 if sc[0] == "molino" else 16
	for i in 80:
		if sc[7] == "hold" and i == 40:
			VInput.release("shoot")
		if mate == null:
			tgt = tgt.lerp(me.position, 0.15)
		_cam(m, me, sc, tgt)
		await _frames(1)
		if i == mid_i:
			_snap("v09_%s" % sc[0])
		if video:
			get_viewport().get_texture().get_image().save_png(out + "/video/f%04d.png" % vframe)
			vframe += 1
	VInput.clear()
	m.cam.set_process(true)

func _cam(m, me, sc: Array, tgt: Vector3) -> void:
	if sc[7] == "pass":
		# pase: de lado a la línea del pase, mirando al punto medio cerca del suelo (para ver el bote)
		m.cam.global_position = tgt + Vector3(2.4, 0, 4.6).normalized() * 7.5 + Vector3(0, 2.6, 0)
		m.cam.look_at(tgt + Vector3(0, 0.7, 0), Vector3.UP)
		return
	# cámara de revisión: de lado y algo por delante, a 5–6 m, mirando al jugador a media altura
	var side := Vector3(1, 0, 0.35).normalized() if float(sc[4]) <= 0.0 else Vector3(-1, 0, 0.35).normalized()
	var far := 6.0 if sc[7] == "pass" else 4.2
	m.cam.global_position = tgt + side * far + Vector3(0, 1.9, 1.2)
	m.cam.look_at(tgt + Vector3(0, 1.45, -0.6), Vector3.UP)

func _place(p, pos: Vector3, look := Court.rim()) -> void:
	p.position = pos
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	var d := look - pos
	d.y = 0
	p.yaw = atan2(d.x, d.z)

func _frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func _snap(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("captura ", name)
