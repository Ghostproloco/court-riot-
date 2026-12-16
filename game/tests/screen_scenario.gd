## Jugada de pantalla reproducible (pruebas y revisión visual). 2 contra 2:
##   KAI (base, con balón) arriba; su defensor (IA) delante, entre él y el aro.
##   ROCCO (pívot) se planta pegado al costado derecho de ese defensor y pone la pantalla.
##   KAI arranca hacia su derecha rozando la espalda de ROCCO, rumbo al codo derecho.
##   El defensor lo sigue con la lógica normal de la IA (incluida la de esquivar cuerpos).
## Sin pantalla: el mismo arranque con ROCCO lejos, en la otra esquina.
## Se registran las posiciones de los cuatro cada fotograma para medir y dibujar la trayectoria.
class_name ScreenScenario
extends RefCounted

const DT := 1.0 / 60.0

static func run(m: Match, with_screen: bool, secs := 1.6, on_frame := Callable()) -> Dictionary:
	var kai = _find(m, 0, "kai")
	var rocco = _find(m, 0, "rocco")
	var d1 = m.teams[1][0]
	var d2 = m.teams[1][1] if m.teams[1].size() > 1 else null
	m.phase = "live"
	m.rules.running = false
	m.ball.give(kai)
	kai.position = Vector3(-0.3, 0, 8.3)
	d1.position = Vector3(-0.3, 0, 7.05)
	rocco.position = Vector3(0.33, 0, 6.68) if with_screen else Vector3(-5.6, 0, 1.6)
	if d2 != null:
		d2.position = rocco.position + Vector3(-0.9, 0, -1.1) if with_screen else Vector3(-4.8, 0, 0.9)
	for p in m.players:
		p.vel = Vector3.ZERO
		p.cancel_to_free()
		p.energy = 1.0
		var to_rim: Vector3 = Court.rim() - p.position
		p.yaw = atan2(to_rim.x, to_rim.z) + (PI if p.team == 1 else 0.0)
	var ai1 = m.ai[1]
	ai1.marks.clear()
	ai1.marks[d1] = kai
	d1.mark = kai
	d1.defending = true
	if d2 != null:
		ai1.marks[d2] = rocco
		d2.mark = rocco
		d2.defending = true
	kai.human = true
	rocco.human = true
	if with_screen:
		rocco.begin_screen()
	var frames := []
	var contact_t := -1.0
	var max_d1_speed := 0.0
	var max_d1_jump := 0.0
	# KAI pasa por encima de la pantalla (por detrás de ROCCO, rozándolo) y baja hacia el codo
	var waypoints := [Vector3(0.95, 0, 7.55), Vector3(2.6, 0, 4.3)]
	ai1.steal_rate = 0.0   # sin intentos de robo: un robo fallido deja al defensor parado y tapa el efecto
	var t := 0.0
	var prev_d1: Vector3 = d1.position
	while t < secs:
		m.sim_time += DT       # el reloj del partido avanza (la lectura del defensor usa el tiempo)
		for p in m.players:
			p.intent.clear()
		ai1.think(DT)
		if t >= 0.2:
			var to: Vector3 = waypoints[0] - kai.position
			to.y = 0
			if waypoints.size() > 1 and to.length() < 0.45:
				waypoints.pop_front()
				to = waypoints[0] - kai.position
				to.y = 0
			kai.intent.move = Vector2(to.x, to.z).normalized() if to.length() > 0.3 else Vector2.ZERO
		for p in m.players:
			p.step(DT)
		m._separate()
		m.ball.step(DT)
		t += DT
		var hit_now: bool = with_screen and rocco.st.get("hit", false)
		if hit_now and contact_t < 0.0:
			contact_t = t
		max_d1_speed = maxf(max_d1_speed, Vector2(d1.vel.x, d1.vel.z).length())
		max_d1_jump = maxf(max_d1_jump, (d1.position - prev_d1).length() / DT)
		prev_d1 = d1.position
		var f := {"t": snappedf(t, 0.001), "kai": _xz(kai), "d1": _xz(d1), "rocco": _xz(rocco),
			"contest": snappedf(m._raw_contest(kai), 0.001)}
		if d2 != null:
			f["d2"] = _xz(d2)
		frames.append(f)
		if on_frame.is_valid():
			await on_frame.call(t)
	# lo que importa: cuánto espacio tiene KAI respecto a su defensor y cuánto le cuesta al defensor recuperar
	var ideal: Vector3 = kai.position + (Court.rim() - kai.position).normalized() * 1.25
	ideal.y = 0
	var sep_at := {}
	for f in frames:
		for k in [0.8, 1.0, 1.2]:
			if not sep_at.has(k) and f["t"] >= k:
				sep_at[k] = Vector2(f["kai"][0] - f["d1"][0], f["kai"][1] - f["d1"][1]).length()
	var hit := {}
	for e in m.log_events:
		if e[1] == "screen":
			hit = e[2]
	return {"sep": kai.dist_to(d1), "sep_at": sep_at, "hit": hit, "lag": Vector2(d1.position.x - ideal.x, d1.position.z - ideal.z).length(),
		"contact_t": contact_t, "max_speed": max_d1_speed, "max_jump": max_d1_jump, "d1_max_speed_allowed": d1._max_speed() * 1.0,
		"path_d1": _path_len(frames, "d1"), "frames": frames, "screened_t": d1.screened_t}

static func _xz(p) -> Array:
	return [snappedf(p.position.x, 0.001), snappedf(p.position.z, 0.001)]

static func _path_len(frames: Array, k: String) -> float:
	var l := 0.0
	for i in range(1, frames.size()):
		l += Vector2(frames[i][k][0] - frames[i - 1][k][0], frames[i][k][1] - frames[i - 1][k][1]).length()
	return l

static func _find(m: Match, team: int, cid: String):
	for p in m.teams[team]:
		if p.cid == cid:
			return p
	return null
