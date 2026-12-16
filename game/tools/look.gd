## Revisión visual de cámara e iluminación (no es parte del juego). Uso:
##   xvfb-run godot --path game --resolution 1280x592 res://tools/look.tscn -- --out=/ruta [--tag=antes]
## 1) Coloca a los seis jugadores (los cinco personajes) en varias zonas de la cancha, de frente y de
##    espaldas a la cámara, y hace capturas con la cámara del partido.
## 2) Juega 40 s de partido real (la IA lleva también a mi personaje) y mide, fotograma a fotograma, si
##    mi personaje, el balón y el aro quedan dentro de la imagen, y cuánto cambia el encuadre.
extends Node

var out := "/tmp"
var tag := "x"
var quick := false     # --rapido: solo filas y primeros planos (para ajustar la luz)
var lod := -1.0        # --lod=N: fuerza el umbral de detalle de malla (comparar a la misma distancia)
var only_frame := false   # --solo-encuadre: sin capturas fijas, solo la medición del partido
var secs := 40.0          # --segundos=N
var seed := 5             # --semilla=N
var app
var ball_out := {}
var ball_out_ex := []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--tag="):
			tag = a.substr(6)
		elif a == "--rapido":
			quick = true
		elif a.begins_with("--lod="):
			lod = float(a.substr(6))
		elif a == "--solo-encuadre":
			only_frame = true
		elif a.begins_with("--segundos="):
			secs = float(a.substr(11))
		elif a.begins_with("--semilla="):
			seed = int(a.substr(10))
	app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(30)
	app.start_match({"mode": "match", "seed": seed, "human": "ghost", "lineup_seed": 1, "format": 3})
	await _frames(30)
	var m = app.current
	if lod > 0.0:
		get_viewport().mesh_lod_threshold = lod
	print("umbral de detalle: ", get_viewport().mesh_lod_threshold)
	var names := []
	for p in m.players:
		names.append("%s(%d)" % [p.cid, p.team])
	print("jugadores: ", names)
	m.paused = true
	if only_frame:
		await _measure(m)
		return
	# zonas: izquierda, derecha, bajo el aro, arriba
	var spots := {"izquierda": Vector3(-5.2, 0, 4.0), "derecha": Vector3(5.2, 0, 4.0), "aro": Vector3(0.6, 0, 1.6), "arriba": Vector3(0, 0, 8.8)}
	for k in spots:
		if quick and k != "derecha":
			continue
		_place(m, spots[k])
		await _frames(45)
		_snap("%s_zona_%s" % [tag, k])
		var vs := get_viewport().get_visible_rect().size
		print("  cam ", m.cam.global_position, " foco ", m.cam.focus, " pull ", m.cam.get("pull"), " yo ", m.controlled.position,
			" en pantalla ", m.cam.unproject_position(m.controlled.position) / vs)
	# fila de frente y de espaldas (todos los personajes, misma luz)
	for facing in [0.0, PI]:
		var i := 0
		for p in m.players:
			p.position = Vector3(-3.75 + 1.5 * i, 0, 5.2)
			p.yaw = facing
			p.vel = Vector3.ZERO
			p.cancel_to_free()
			i += 1
		m.ball.give(m.controlled)
		m.ball.position = m.controlled.position + Vector3.UP * 1.0
		await _frames(45)
		_snap("%s_fila_%s" % [tag, "frente" if facing == 0.0 else "espaldas"])
		# primer plano de la fila (misma luz que en el partido) para revisar volumen y caras
		var close := Camera3D.new()
		m.add_child(close)
		close.fov = 34.0
		close.global_position = Vector3(0, 1.7, 11.0) if facing == 0.0 else Vector3(0, 2.2, 11.5)
		close.look_at(Vector3(0, 1.0, 5.2), Vector3.UP)
		close.current = true
		m.hud.visible = false
		m.touch.visible = false
		await _frames(20)
		_snap("%s_cerca_%s" % [tag, "frente" if facing == 0.0 else "espaldas"])
		close.current = false
		m.cam.current = true
		m.hud.visible = true
		m.touch.visible = true
		close.queue_free()
	# movimientos propios (v0.3) congelados a mitad: pantalla, espaldas, giro y gancho
	var mv := [[Player.SCREEN, 0.5, {}], [Player.POST, 0.3, {"push": 0.0}], [Player.SPIN, 0.22, {"dir": Vector3(0, 0, -1), "side": Vector3(-1, 0, 0), "yaw0": PI, "beat": false, "right_turn": true}],
		[Player.LAYUP, 0.47, {"hook": true, "released": false, "from": Vector3.ZERO, "dir": Vector3(0, 0, -1)}]]
	var j := 0
	for p in m.players:
		p.position = Vector3(20, 0, 20)
	for e in mv:
		var p = m.players[j]
		p.position = Vector3(-3.3 + 2.2 * j, 0, 5.2)
		p.yaw = PI if e[0] in [Player.SPIN, Player.LAYUP] else 0.0
		p._set_state(e[0], e[2])
		p.t = e[1]
		p.air = 0.45 if e[0] == Player.LAYUP else 0.0
		j += 1
	m.ball.give(m.players[1])
	var close2 := Camera3D.new()
	m.add_child(close2)
	close2.fov = 36.0
	close2.global_position = Vector3(0.6, 2.0, 11.0)
	close2.look_at(Vector3(0, 1.2, 5.2), Vector3.UP)
	close2.current = true
	m.hud.visible = false
	m.touch.visible = false
	for k in 3:
		await _frames(12)
		for p in m.players:
			p.t = p.t   # congelado
	_snap("%s_movimientos" % tag)
	close2.current = false
	m.cam.current = true
	m.hud.visible = true
	m.touch.visible = true
	close2.queue_free()
	for p in m.players:
		p.cancel_to_free()
		p.air = 0.0
	if quick:
		get_tree().quit()
		return
	await _measure(m)

## Partido real: mide el encuadre fotograma a fotograma. Cada fotograma con el balón fuera se clasifica:
## juego activo (fase live) o transición (canasta, saque, balón muerto), estado del balón y por dónde sale.
func _measure(m) -> void:
	m.controlled.human = false
	m.paused = false
	var cam: Camera3D = m.cam
	var vp := get_viewport().get_visible_rect().size
	var n := 0
	var miss := {"yo": 0, "balon": 0, "aro": 0, "tapado": 0}
	var prev_d := -1.0
	var max_jump := 0.0
	var pull_min := 9.0
	var pull_max := 0.0
	var shot_i := 0
	var t0: float = m.sim_time
	var next_shot := 8.0
	while m.sim_time - t0 < secs:
		# se mide lo que se ha DIBUJADO (después de que la cámara se actualice en el fotograma), no antes
		await RenderingServer.frame_post_draw
		if m.phase == "over":
			break
		n += 1
		var me: Vector3 = m.controlled.position + Vector3.UP * 1.0
		var pts := {"yo": me, "balon": m.ball.position, "aro": Court.rim()}
		for k in pts:
			if not _inside(cam, pts[k], vp, 0.02):
				miss[k] += 1
				if k == "balon":
					var sp2 := Vector2(-1, -1) if cam.is_position_behind(m.ball.position) else cam.unproject_position(m.ball.position) / vp
					var side := "arriba" if sp2.y < 0.02 else ("abajo" if sp2.y > 0.98 else ("izquierda" if sp2.x < 0.02 else "derecha"))
					var bst: String = Ball.S.keys()[m.ball.state]
					var key := "%s|%s|%s" % ["JUEGO" if m.phase == "live" else "transición(" + m.phase + ")", bst, side]
					ball_out[key] = ball_out.get(key, 0) + 1
					if ball_out_ex.size() < 60:
						ball_out_ex.append("%.2f %s h=%.1f pos=(%.1f,%.1f) pull=%.2f" % [m.sim_time, key, m.ball.position.y, m.ball.position.x, m.ball.position.z, cam.get("pull")])
		# mi jugador tapado por los controles táctiles (joystick abajo a la izquierda, botones abajo a la derecha)
		if not cam.is_position_behind(me):
			var sp := cam.unproject_position(me) / vp
			if (sp.x > 0.76 and sp.y > 0.45) or (sp.x < 0.2 and sp.y > 0.55):
				miss["tapado"] += 1
		# «zoom» = distancia de la cámara a su punto de interés: medimos el mayor salto entre fotogramas
		var d: float = cam.get("pull") if cam.get("pull") != null else 1.0
		if prev_d >= 0.0:
			max_jump = maxf(max_jump, absf(d - prev_d) / maxf(get_process_delta_time(), 0.001))
		prev_d = d
		pull_min = minf(pull_min, d)
		pull_max = maxf(pull_max, d)
		if m.sim_time - t0 >= next_shot:
			next_shot += 8.0
			shot_i += 1
			_snap("%s_juego_%d" % [tag, shot_i])
	print("BALÓN FUERA por tipo: ", ball_out)
	for e in ball_out_ex:
		print("   ", e)
	print("ENCUADRE %s: %d fotogramas; fuera de imagen -> yo %d, balón %d, aro %d; yo bajo los controles %d; distancia relativa %.2f..%.2f, cambio máximo %.2f por segundo" % [
		tag, n, miss["yo"], miss["balon"], miss["aro"], miss["tapado"], pull_min, pull_max, max_jump])
	get_tree().quit()


func _place(m, c: Vector3) -> void:
	var offs := [Vector3(0, 0, 0), Vector3(1.6, 0, -1.2), Vector3(-1.4, 0, 1.6), Vector3(0.2, 0, -0.9), Vector3(1.3, 0, -2.0), Vector3(-1.0, 0, 0.6)]
	var i := 0
	for p in m.players:
		var pos: Vector3 = c + offs[i]
		pos.x = clampf(pos.x, -7.0, 7.0)
		pos.z = clampf(pos.z, 0.6, 10.5)
		p.position = pos
		# atacantes miran al aro (de espaldas a la cámara); defensores, a su marca (de frente)
		var tgt: Vector3 = Court.rim() if p.team == 0 else m.controlled.position
		var dir := tgt - pos
		p.yaw = atan2(dir.x, dir.z) if dir.length() > 0.1 else 0.0
		p.vel = Vector3.ZERO
		p.cancel_to_free()
		i += 1
	m.ball.give(m.controlled)
	m.ball.position = m.controlled.position + Vector3.UP * 1.0   # (en pausa el balón no se mueve solo)

func _inside(cam: Camera3D, p: Vector3, vp: Vector2, margin: float) -> bool:
	if cam.is_position_behind(p):
		return false
	var s := cam.unproject_position(p)
	return s.x >= vp.x * margin and s.x <= vp.x * (1.0 - margin) and s.y >= vp.y * margin and s.y <= vp.y * (1.0 - margin)

func _frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func _snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	print("captura ", name)
