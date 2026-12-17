## Revisión de cerca (no es parte del juego): el jugador botando parado, botando en carrera y haciendo regates,
## con una cámara cercana de lado. Guarda una hoja por escena: fotogramas seguidos (1 de cada N).
## Guarda y restaura la partida guardada.
##   xvfb-run godot --path game --resolution 960x540 res://tools/closeup.tscn -- --out=DIR [--cid=kai] [--only=x] [--every=2]
extends Node
var out := "/tmp"
var app
var cid := "kai"
var only := ""
var every := 2
var frames_dir := ""         # --frames=DIR: guarda cada fotograma (para hacer vídeo)

const SCENES := [
	["bote_parado", "", 48],
	["bote_carrera", "", 48],
	["cruce", "cross", 40],
	["piernas", "legs", 40],
	["espalda", "behind", 40],
	["giro", "spin", 44],
	["amago", "hesi", 40],
	["recarga", "cross", 120],   # (v0.12) con la interfaz: el botón REGATE recargando tras un crossover
]

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--cid="): cid = a.substr(6)
		if a.begins_with("--only="): only = a.substr(7)
		if a.begins_with("--every="): every = int(a.substr(8))
		if a.begins_with("--frames="): frames_dir = a.substr(9)
	Engine.max_physics_steps_per_frame = 1
	var backup := FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {}))
	Save.save_game()
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(20)
	for sc in SCENES:
		if only == "" or sc[0] in only.split(","):
			await _scene(sc)
	if backup != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	get_tree().quit()

func _scene(sc: Array) -> void:
	app.start_match({"mode": "match", "human": cid, "format": 1, "seed": 4, "no_ai_skills": true, "minutes": 5.0})
	await _frames(100)
	var m = app.current
	m.phase = "live"
	m.rules.need_clear = false
	var me = m.controlled
	for p in m.players:
		p.frozen = p != me
	for d in m.teams[1]:
		d.position = Vector3(-7, 0, 11)
	me.position = Vector3(0, 0, 7.5)
	me.vel = Vector3.ZERO
	me.cancel_to_free()
	me.yaw = PI   # mirando al aro (z negativo)
	m.ball.give(me)
	var ui: bool = sc[0] == "recarga"
	m.set_physics_process(false)
	if ui:
		VInput.active = true
	else:
		m.cam.set_process(false)
		m.hud.visible = false
		for c in m.hud.get_children():
			if c is CanvasItem: c.visible = false
	if m.touch != null and not ui:
		m.touch.visible = false
		for c in m.touch.get_children():
			if c is CanvasItem: c.visible = false
	var imgs := []
	for i in 26:
		_drive(me, sc, i)
		m.step(1.0 / 60.0)
		_cam(m, me)
		await get_tree().process_frame   # el balón dibujado se actualiza cada fotograma, como en el juego
	if str(sc[1]) != "":
		me.begin_dribble(str(sc[1]))
	for i in int(sc[2]):
		_drive(me, sc, i + 26)
		m.step(1.0 / 60.0)
		if not ui:
			_cam(m, me)
		await get_tree().process_frame
		if frames_dir != "":
			get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [frames_dir, sc[0], i])
		if ui:
			if i in [20, 45, 75, 110]:
				var imu: Image = get_viewport().get_texture().get_image()
				imu.save_png("%s/recarga_%d.png" % [out, i])
				imgs.append(imu)
		elif i % every == 0:
			var im: Image = get_viewport().get_texture().get_image()
			imgs.append(im)
	VInput.stick = Vector2.ZERO
	VInput.active = false
	_sheet(imgs, "closeup_%s_%s" % [cid, sc[0]])
	m.set_physics_process(true)
	m.cam.set_process(true)

func _drive(me, sc: Array, i: int) -> void:
	VInput.stick = Vector2(0.75, 0) if sc[0] == "bote_carrera" else Vector2.ZERO

func _cam(m, me) -> void:
	var tgt: Vector3 = me.position
	var side := Vector3(1, 0, 0.35).normalized()
	m.cam.global_position = tgt + side * 2.3 + Vector3(0, 0.9, 0)
	m.cam.look_at(tgt + Vector3(0, 0.8, 0), Vector3.UP)
	m.cam.fov = 50.0

func _sheet(imgs: Array, name: String) -> void:
	if imgs.is_empty():
		return
	var cols := 6
	var w: int = imgs[0].get_width() / 2
	var h: int = imgs[0].get_height() / 2
	var rows := int(ceil(imgs.size() / float(cols)))
	var sheet := Image.create(w * cols, h * rows, false, Image.FORMAT_RGBA8)
	for k in imgs.size():
		var im: Image = imgs[k]
		im.convert(Image.FORMAT_RGBA8)
		im.resize(w, h)
		sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((k % cols) * w, (k / cols) * h))
	sheet.save_png(out + "/" + name + ".png")
	print("hoja ", name, " (", imgs.size(), " fotogramas)")

func _frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame
