## Capturas y vídeo de revisión de la v0.10 (no es parte del juego): alley-oop por tipo, pase por la espalda,
## gancho en carrera y el ejercicio MOVIMIENTOS, con el motor del partido y una cámara de revisión.
## Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/shots_v10.tscn -- --out=/ruta [--video] [--only=nombre]
extends Node
var out := "/tmp"
var app
var video := false
var vframe := 0
var only := ""

# [nombre, personaje controlado, receptor/compañero, habilidades del receptor (alley) o del controlado, acción, captura (fotograma)]
const SCENES := [
	["alley_una_mano", "kai", "", {}, "alley", 56],
	["alley_molino", "kai", "", {"dk_molino": 1}, "alley", 64],
	["alley_hachazo", "kai", "", {"dk_tomahawk": 1}, "alley", 60],
	["espalda", "kai", "", {"pa_espalda": 1}, "behind", 9],
	["gancho", "nova", "", {"lay_gancho": 1}, "hook", 22],
	["ejercicio", "kai", "", {}, "drill", 0],
]

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--only="):
			only = a.substr(7)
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
	if sc[4] == "drill":
		app.start_match({"mode": "drill", "drill": "movimientos", "human": sc[1], "format": 2, "seed": 4})
		await _frames(150)
		_snap("v10_%s" % sc[0])
		return
	var fmt := 1 if sc[4] == "hook" else 2
	var cfg := {"mode": "match", "human": sc[1], "format": fmt, "seed": 4, "no_ai_skills": true, "minutes": 5.0}
	if sc[4] != "alley":
		cfg["force_skills"] = sc[3]
	app.start_match(cfg)
	await _frames(110)     # que se vaya el rótulo de la cancha
	var m = app.current
	m.phase = "live"
	m.rules.need_clear = false
	m.echo_log = "--echo" in OS.get_cmdline_user_args()
	var me = m.controlled
	var mate = null
	for q in m.teams[0]:
		if q != me:
			mate = q
	if mate != null and str(sc[2]) != "" and mate.cid != sc[2]:
		push_warning("compañero %s en vez de %s" % [mate.cid, sc[2]])
	for p in m.players:
		p.frozen = p != me and p != mate
	var R: Vector3 = Court.rim() * Vector3(1, 0, 1)
	for d in m.teams[1]:
		_place(d, Vector3(-7, 0, 11))
	var focus = me
	match sc[4]:
		"alley":
			_place(me, Vector3(0, 0, 8.2))
			m.ball.give(me)
			_place(mate, Vector3(3.4, 0, 3.2))
			mate.vel = (R - mate.position).normalized() * 4.5
			mate.cut_t = 1.0
			mate.cutting_t = 1.8
			mate.skills = sc[3].duplicate()
			focus = mate
		"behind":
			_place(me, R + Vector3(-2.0, 0, 6.5), R + Vector3(5, 0, 6.5))
			me.yaw = atan2(1.0, 0.0)
			m.ball.give(me)
			_place(mate, R + Vector3(-3.6, 0, 3.2))
			mate.frozen = true
			me.vel = Vector3(4.0, 0, 0)
		"hook":
			var start: Vector3 = R + Vector3(0.6, 0, 3.2)
			_place(me, start)
			_place(m.teams[1][0], start + Vector3(-1.0, 0, -0.4), me.position)
			m.ball.give(me)
			me.vel = Vector3(0, 0, -2.4)
	m.cam.set_process(false)
	var tgt: Vector3 = focus.position
	_cam(m, sc, tgt)
	await _frames(4)
	match sc[4]:
		"alley":
			mate.vel = (R - mate.position).normalized() * 4.5
			me.begin_pass(mate)
		"behind":
			me.vel = Vector3(4.0, 0, 0)
			me.begin_pass(mate)
		"hook":
			me.vel = Vector3(0, 0, -2.4)
			me._start_layup()
	for i in 90:
		tgt = tgt.lerp(focus.position, 0.12)
		_cam(m, sc, tgt)
		await _frames(1)
		if i == int(sc[5]):
			_snap("v10_%s" % sc[0])
		if video:
			get_viewport().get_texture().get_image().save_png(out + "/video/f%04d.png" % vframe)
			vframe += 1
	for e in m.log_events:
		if str(e[1]) in ["alley_pass", "alley_catch", "alley_fail", "dunk", "score", "pass", "shot"]:
			print("  ", e[1], " ", e[2])
	VInput.clear()
	m.cam.set_process(true)

func _cam(m, sc: Array, tgt: Vector3) -> void:
	# cámara de revisión de lado, algo por delante, mirando al jugador a media altura
	var far: float = {"behind": 4.4, "alley": 6.4}.get(sc[4], 5.0)
	var side := Vector3(1, 0, 0.6).normalized() if sc[4] != "behind" else Vector3(0.35, 0, 1).normalized()
	m.cam.global_position = tgt + side * far + Vector3(0, 2.6 if sc[4] == "alley" else 2.0, 0)
	m.cam.look_at(tgt + Vector3(0, 2.5 if sc[4] == "alley" else 1.1, 0), Vector3.UP)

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
