## Medición de rendimiento (no es parte del juego). Uso:
##   xvfb-run godot --path game --resolution 1280x592 res://tools/bench.tscn -- --out=/ruta/bench.json [--tag=antes] [--court=pier9]
## Siempre la misma escena: partido con semilla fija, 3 contra 3, los cinco personajes.
##  A) Lógica: 600 pasos de simulación (10 s de juego) cronometrados uno a uno, sin dibujar.
##  B) Dibujo de los personajes: coste de PlayerVisual.update (animación + balón en la mano).
##  C) Dibujo: una jugada congelada (mismas posiciones) medida con distintas partes apagadas, para
##     repartir el coste: sombras, personajes, animaciones, público, cancha, efectos de pantalla.
## En este contenedor el dibujo es por software (llvmpipe): los tiempos sirven para comparar
## configuraciones entre sí, NO para predecir el rendimiento en un móvil.
extends Node

var out := ""
var tag := "x"
var court_id := "block7"    # (v0.15) cancha a medir
var app
var res := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--tag="):
			tag = a.substr(6)
		elif a.begins_with("--court="):
			court_id = a.substr(8)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(10)
	app.start_match({"mode": "match", "seed": 11, "human": "ghost", "lineup_seed": 1, "format": 3, "court": court_id})
	await _frames(5)
	var m = app.current
	m.paused = true
	m.controlled.human = false
	# ---------- A) lógica
	var us := []
	for i in 600:
		var t := Time.get_ticks_usec()
		m.step(1.0 / 60.0)
		us.append(Time.get_ticks_usec() - t)
	res["logica_ms_media"] = _avg(us) / 1000.0
	res["logica_ms_p95"] = _pct(us, 0.95) / 1000.0
	# ---------- B) animación y colocación del balón (lo que hace el dibujo de cada jugador)
	var us2 := []
	for i in 300:
		var t2 := Time.get_ticks_usec()
		for p in m.players:
			p.visual.update(1.0 / 60.0)
		us2.append(Time.get_ticks_usec() - t2)
		await get_tree().process_frame
	res["visual_update_ms_media"] = _avg(us2) / 1000.0
	# ---------- C) dibujo, escena congelada
	var vp_rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var world = m.world
	var sun: DirectionalLight3D = world.sun if world != null and "sun" in world else null
	var crowd := []
	var court := []
	for mi in world.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("crowd"):
			crowd.append(mi)
		else:
			court.append(mi)
	var env: Environment = world.find_children("*", "WorldEnvironment", true, false)[0].environment
	var tris := 0
	for p in m.players:
		for mi in p.visual.model.find_children("*", "MeshInstance3D", true, false):
			tris += _tris((mi as MeshInstance3D).mesh)
	var tris_court := 0
	for mi in court:
		tris_court += _tris((mi as MeshInstance3D).mesh)
	var tris_crowd := 0
	for mi in crowd:
		tris_crowd += _tris((mi as MeshInstance3D).mesh)
	res["triangulos_personajes"] = tris
	res["triangulos_cancha"] = tris_court
	res["triangulos_publico"] = tris_crowd
	var lod0: float = get_viewport().mesh_lod_threshold
	res["lod_umbral"] = lod0
	var cases := [
		["completo", func(): pass, func(): pass],
		["sin_sombras", func(): sun.shadow_enabled = false, func(): sun.shadow_enabled = true],
		["sin_personajes", func(): _vis(m, false), func(): _vis(m, true)],
		["sin_animaciones", func(): _anim(m, false), func(): _anim(m, true)],
		["sin_publico", func(): _show(crowd, false), func(): _show(crowd, true)],
		["sin_cancha", func(): _show(court, false), func(): _show(court, true)],
		["sin_efectos", func(): env.glow_enabled = false; env.fog_enabled = false, func(): env.glow_enabled = Save.setting("quality") != "low"; env.fog_enabled = Save.setting("quality") == "high"],
		["sin_hud", func(): m.hud.visible = false; m.touch.visible = false, func(): m.hud.visible = true; m.touch.visible = true],
		["lod_umbral_2", func(): get_viewport().mesh_lod_threshold = 2.0, func(): get_viewport().mesh_lod_threshold = lod0],
		["lod_umbral_4", func(): get_viewport().mesh_lod_threshold = 4.0, func(): get_viewport().mesh_lod_threshold = lod0],
		["sombra_1024", func(): RenderingServer.directional_shadow_atlas_set_size(1024, true), func(): RenderingServer.directional_shadow_atlas_set_size(2048, true)],
	]
	var table := {}
	for c in cases:
		c[1].call()
		await _frames(15)
		var ft := []
		var dc := []
		var pr := []
		var ob := []
		var cpu := []
		var gpu := []
		var last := Time.get_ticks_usec()
		for i in 90:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			ft.append(now - last)
			last = now
			dc.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			pr.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			ob.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid))
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp_rid))
		table[c[0]] = {"frame_ms": _avg(ft) / 1000.0, "frame_ms_p95": _pct(ft, 0.95) / 1000.0, "draw_calls": _avg(dc),
			"primitivas": _avg(pr), "objetos": _avg(ob), "render_cpu_ms": _avg(cpu), "render_gpu_ms": _avg(gpu)}
		c[2].call()
		print("%-16s %7.1f ms/fotograma  %5.0f llamadas  %8.0f primitivas  %4.0f objetos" % [c[0], table[c[0]]["frame_ms"],
			table[c[0]]["draw_calls"], table[c[0]]["primitivas"], table[c[0]]["objetos"]])
	res["dibujo"] = table
	res["calidad"] = Save.setting("quality")
	res["resolucion"] = get_viewport().get_visible_rect().size
	res["tag"] = tag
	res["cancha"] = court_id
	res["renderer"] = RenderingServer.get_video_adapter_name() + " / " + RenderingServer.get_video_adapter_vendor()
	print("BENCH ", JSON.stringify(res))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(res, "  "))
		f.close()
	get_tree().quit()

func _vis(m, on: bool) -> void:
	for p in m.players:
		p.visual.visible = on
	if m.ball.mesh != null:
		m.ball.mesh.visible = on

func _anim(m, on: bool) -> void:
	for p in m.players:
		if on:
			p.visual.ap.play()
		else:
			p.visual.ap.pause()
		p.visual.set_process(on)

func _show(arr: Array, on: bool) -> void:
	for mi in arr:
		mi.visible = on

func _tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var n := 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var idx = a[Mesh.ARRAY_INDEX]
		n += (idx.size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n

func _avg(a: Array) -> float:
	var s := 0.0
	for x in a:
		s += float(x)
	return s / maxf(1.0, a.size())

func _pct(a: Array, q: float) -> float:
	var b := a.duplicate()
	b.sort()
	return float(b[clampi(int(b.size() * q), 0, b.size() - 1)])

func _frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame
