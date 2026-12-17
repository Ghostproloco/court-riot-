## Coste de dibujo por pieza de una cancha (no es parte del juego). Esconde cada malla del decorado por turno
## y mide el tiempo de fotograma. Render por software: sirve para comparar piezas entre sí, no para el móvil.
##   xvfb-run godot --path game --resolution 1280x592 res://tools/court_cost.tscn -- --court=skyline
extends Node
var court_id := "skyline"
var app

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--court="): court_id = a.substr(8)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(10)
	app.start_match({"mode": "match", "seed": 11, "human": "ghost", "lineup_seed": 1, "format": 3, "court": court_id})
	await _frames(5)
	var m = app.current
	m.paused = true
	for i in 300:
		m.step(1.0 / 60.0)
	await _frames(20)
	var base := await _measure()
	print("BASE %.1f ms" % base)
	var rows := []
	for mi in m.world.find_children("*", "MeshInstance3D", true, false):
		mi.visible = false
		var t := await _measure()
		mi.visible = true
		var mats := []
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var mt = mesh.surface_get_material(s)
			mats.append(mt.resource_name if mt != null else "-")
		rows.append([base - t, String(mi.name), ",".join(mats)])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows.slice(0, 15):
		print("%6.1f ms  %-28s %s" % r)
	get_tree().quit()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _measure() -> float:
	await _frames(4)
	var t0 := Time.get_ticks_usec()
	for i in 24:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t0) / 24000.0
