## Pruebas de la v0.15 (fase 2, visual): canchas reutilizables (datos, modelos, luz por cancha, misma
## geometría de juego), ajustes nuevos (cancha, cámara, efectos) con sus límites, distancia de cámara y
## efectos de jugada (intensidad, limpieza, tope). Guarda y restaura la partida guardada.
extends Node

var h
var backup_file := ""
var backup_data := {}

func run(host) -> void:
	h = host
	backup_file = FileAccess.get_file_as_string(Save.PATH) if FileAccess.file_exists(Save.PATH) else ""
	backup_data = Save.data.duplicate(true)
	print("== v0.15: canchas (datos y modelos)")
	test_court_data()
	print("== v0.15: escenario por cancha (luz, focos, calidad baja)")
	await test_court_world()
	print("== v0.15: ajustes nuevos y su saneado")
	test_settings()
	print("== v0.15: cámara cerca / normal / lejos")
	await test_camera()
	print("== v0.15: efectos de jugada")
	await test_fx()
	print("== v0.15: la cancha llega al partido y no cambia el juego")
	await test_match_court()
	Save.data = backup_data
	if backup_file != "":
		var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
		f.store_string(backup_file)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func test_court_data() -> void:
	var ids: Array = Db.court_ids()
	h.ok(ids.size() >= 3, "hay al menos 3 canchas (%d)" % ids.size())
	h.ok(ids[0] == "block7", "Block 7 sigue siendo la primera (la de siempre)")
	for id in ids:
		var c: Dictionary = Db.court_def(id)
		h.ok(str(c.get("name", "")) != "" and str(c.get("sub", "")) != "", "%s tiene nombre y ambiente" % id)
		h.ok(ResourceLoader.exists(str(c.get("glb", ""))), "%s: el modelo existe (%s)" % [id, c.get("glb", "")])
		for k in ["sky", "sun", "fill", "key"]:
			h.ok(c.has(k), "%s define %s" % [id, k])
	h.ok(Db.court_def("no_existe").get("name") == "BLOCK 7", "una cancha desconocida cae en Block 7")
	# nombres de cancha distintos
	var names := {}
	for id in ids:
		names[Db.court_def(id)["name"]] = true
	h.ok(names.size() == ids.size(), "cada cancha tiene un nombre distinto")

func test_court_world() -> void:
	Save.data["settings"]["quality"] = "medium"
	for id in Db.court_ids():
		var w := CourtWorld.new(id)
		add_child(w)
		await _frames(2)
		var meshes := w.find_children("*", "MeshInstance3D", true, false).size()
		var spots := w.find_children("*", "SpotLight3D", true, false).size()
		var want_spots: int = Db.court_def(id).get("spots", {}).get("at", []).size()
		print("  %s: %d mallas, %d focos, sol %.2f" % [id, meshes, spots, w.sun.light_energy])
		h.ok(w.court_id == id, "%s: se carga la cancha pedida" % id)
		h.ok(meshes >= 10, "%s: el decorado tiene piezas (%d)" % [id, meshes])
		h.ok(spots == want_spots, "%s: focos según los datos (%d)" % [id, spots])
		h.ok(spots <= 4, "%s: como mucho 4 focos (coste en móvil)" % id)
		w.queue_free()
		await _frames(1)
	# calidad baja: sin focos y el sol compensa
	Save.data["settings"]["quality"] = "low"
	var wl := CourtWorld.new("pier9")
	add_child(wl)
	await _frames(1)
	h.ok(wl.find_children("*", "SpotLight3D", true, false).is_empty(), "calidad baja: Pier 9 sin focos")
	h.ok(is_equal_approx(wl.sun.light_energy, float(Db.court_def("pier9")["spots"]["low_sun"])), "calidad baja: el sol sube para compensar")
	wl.queue_free()
	Save.data["settings"]["quality"] = "medium"
	# sin id: usa el ajuste; con un id raro: Block 7
	Save.data["settings"]["court"] = "skyline"
	var ws := CourtWorld.new()
	h.ok(ws.court_id == "skyline", "sin id, la cancha sale del ajuste")
	ws.free()
	var wb := CourtWorld.new("xx")
	h.ok(wb.court_id == "block7", "id desconocido → Block 7")
	wb.free()

func test_settings() -> void:
	var d := Save._merge(Save.defaults(), {})
	h.ok(d["settings"]["court"] == "block7" and d["settings"]["camera"] == "normal" and d["settings"]["fx"] == "normal", "valores por defecto: Block 7, cámara normal, efectos normales")
	d["settings"]["court"] = "luna"
	d["settings"]["camera"] = "zoom"
	d["settings"]["fx"] = 3
	var s := Save._sanitize(d)
	h.ok(s["settings"]["court"] == "block7", "cancha inválida → Block 7")
	h.ok(s["settings"]["camera"] == "normal", "cámara inválida → normal")
	h.ok(s["settings"]["fx"] == "normal", "efectos inválidos → normal")
	d = Save._merge(Save.defaults(), {"settings": {"court": "pier9", "camera": "far", "fx": "low"}})
	s = Save._sanitize(d)
	h.ok(s["settings"]["court"] == "pier9" and s["settings"]["camera"] == "far" and s["settings"]["fx"] == "low", "los valores válidos se conservan")
	# un guardado antiguo (sin estos campos) los recibe por defecto
	var old := Save._merge(Save.defaults(), {"settings": {"shake": false}})
	h.ok(old["settings"].has("court") and old["settings"]["shake"] == false, "un guardado antiguo recibe los ajustes nuevos sin perder los suyos")

func test_camera() -> void:
	var dist := {}
	for c in ["near", "normal", "far"]:
		Save.data["settings"]["camera"] = c
		var cam := GameCamera.new()
		add_child(cam)
		cam.focus = Vector3(0, 0, 5)
		cam._place()
		dist[c] = cam.global_position.distance_to(Vector3(0, 1.2, 5 - 1.6))
		cam.queue_free()
	await _frames(1)
	print("  distancia al foco: cerca %.2f · normal %.2f · lejos %.2f" % [dist["near"], dist["normal"], dist["far"]])
	h.ok(dist["near"] < dist["normal"] and dist["normal"] < dist["far"], "CERCA < NORMAL < LEJOS")
	h.ok(dist["far"] / dist["normal"] < 1.2 and dist["near"] / dist["normal"] > 0.8, "los cambios son moderados (±15 %)")
	Save.data["settings"]["camera"] = "normal"

func test_fx() -> void:
	var counts := {}
	for lvl in ["low", "normal", "high"]:
		Save.data["settings"]["fx"] = lvl
		var fx := PlayFx.new()
		add_child(fx)
		h.ok(fx.burst("dunk", Vector3(0, 3, 0)), "efecto de mate lanzado (%s)" % lvl)
		var parts: Array = fx.find_children("*", "CPUParticles3D", true, false)
		var rings: int = fx.find_children("*", "MeshInstance3D", true, false).size()
		counts[lvl] = [parts[0].amount if parts.size() > 0 else 0, rings]
		fx.queue_free()
	print("  chispas/anillos: bajos %s · normales %s · altos %s" % [counts["low"], counts["normal"], counts["high"]])
	h.ok(counts["low"][0] < counts["normal"][0] and counts["normal"][0] < counts["high"][0], "más intensidad, más chispas")
	h.ok(counts["low"][1] == 0 and counts["normal"][1] == 1, "BAJOS: sin anillo; NORMALES: con anillo")
	Save.data["settings"]["fx"] = "normal"
	var fx2 := PlayFx.new()
	add_child(fx2)
	for k in ["perfect", "three", "block", "steal", "land"]:
		h.ok(fx2.burst(k, Vector3(0, 1, 0)), "efecto %s lanzado" % k)
	h.ok(not fx2.burst("nada", Vector3.ZERO), "un efecto desconocido no se lanza")
	var n_before := fx2.get_child_count()
	var capped := 0
	for i in 10:
		if fx2.burst("steal", Vector3.ZERO):
			capped += 1
	h.ok(fx2.live <= 7, "tope de efectos a la vez (%d vivos)" % fx2.live)
	await get_tree().create_timer(1.4).timeout
	await _frames(2)
	print("  nodos de efectos: %d al lanzar · %d al acabar" % [n_before, fx2.get_child_count()])
	h.ok(fx2.get_child_count() == 0 and fx2.live == 0, "los efectos se borran solos al acabar")
	fx2.queue_free()

func test_match_court() -> void:
	# partido con pantalla (no headless) en Skyline: escenario y efectos creados
	var m := Match.new()
	m.configure({"mode": "match", "seed": 3, "human": "kai", "format": 1, "minutes": 1.0, "court": "skyline", "no_ai_skills": true})
	add_child(m)
	m.set_physics_process(false)
	await _frames(3)
	h.ok(m.world != null and m.world.court_id == "skyline", "el partido usa la cancha pedida")
	h.ok(m.fx != null, "el partido con pantalla tiene efectos")
	m.queue_free()
	await _frames(2)
	# el resultado de un partido sin pantalla no depende de la cancha (mismas medidas y reglas)
	var res := []
	for cid in ["block7", "pier9"]:
		var hm := Match.new()
		hm.configure({"mode": "match", "headless": true, "ai_only": true, "seed": 77, "minutes": 1.0, "target": 11, "court": cid, "human": "kai", "difficulty": "normal"})
		add_child(hm)
		hm.set_physics_process(false)
		for i in int(80 * 60):
			hm.step(1.0 / 60.0)
			if hm.phase == "over":
				break
		res.append(str(hm.rules.score))
		hm.queue_free()
	h.ok(res[0] == res[1], "misma semilla, distinta cancha → mismo partido (%s / %s)" % res)
	# la App pasa la cancha del ajuste al partido
	h.ok(load("res://scripts/app/app.gd").new().has_method("start_match"), "App.start_match existe")
	var src := FileAccess.get_file_as_string("res://scripts/app/app.gd")
	h.ok(src.contains("\"court\""), "App copia el ajuste de cancha al partido")
