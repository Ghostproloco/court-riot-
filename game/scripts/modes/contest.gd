## (v0.19) TRIPLE CONTEST: 5 posiciones con 5 balones cada una, contra el reloj.
## - Balones: normal (1 punto), RIOT (2: el último de cada posición y todos los de la posición RIOT que eliges)
##   y ESTRELLA (3: el del centro de la posición frontal).
## - Medidor de racha: 3 aciertos seguidos encienden EN LLAMAS (los 3 balones siguientes valen +1 si entran).
## - El tiro sale con el medidor de tiro normal (soltar en verde). Si te alejas más de 0,7 m de la posición con
##   el balón, vuelves a ella: solo se tira desde las posiciones.
## - En cuanto sueltas, el balón vuela solo (copia visual) y coges el siguiente del carro: así cuenta el tiempo.
##   El acierto se decide al soltar (igual que en el partido) y se suma cuando el balón llega al aro.
##   Un tiro soltado antes de la bocina vale aunque entre después.
## - Gana quien supere a los 3 tiradores de la IA (puntuaciones simuladas con semilla, según la dificultad).
## Récord por dificultad y premios en Save.data["modes"]["contest"]; el premio de ganar se da una vez por dificultad.
class_name Contest
extends Scenario

const PICK_DELAY := 0.22     # coger el balón del carro
const KEEP_R := 0.7          # radio alrededor de la posición

var C: Dictionary = {}
var diff := "normal"
var money := 4               # posición RIOT (todos los balones valen 2)
var spots: Array = []        # Vector3 de cada posición
var rack := 0
var ball_i := 0
var score := 0
var made := 0
var shots := 0
var heat := 0
var fire_left := 0
var best_heat := 0
var time_total := 60.0
var clock_over := false
var pick_t := 0.0
var pending := {}            # tiro recién soltado: se procesa en el siguiente paso
var flying: Array = []       # balones en el aire (visuales): {node, pos, vel, make, pts, resolved, life}
var queued_pts: Array = []   # sin pantalla: puntos de los tiros en el aire (se suman al instante)
var results: Array = []      # por balón: [rack, i, tipo, acierto, puntos]
var rivals: Array = []       # [{cid, name, score}]
var record_before := 0
var new_record := false
var me
var racks: Array = []        # mallas de los balones del carro (con pantalla)
var marker: MeshInstance3D = null
var result_lines: Array = []

func setup(g, cfg: Dictionary) -> void:
	game = g
	kind = "contest"
	C = Db.modes.get("contest", {})
	diff = str(cfg.get("contest_diff", "normal"))
	if not (C.get("diffs", {}) as Dictionary).has(diff):
		diff = "normal"
	money = clampi(int(cfg.get("money_rack", 4)), 0, 4)
	time_total = float(C["diffs"][diff].get("time", 60))
	def = {"id": "contest_" + diff, "title": "TRIPLE CONTEST · " + str(C["diffs"][diff]["name"])}
	story = cfg.get("story", {})
	if not story.is_empty():
		def["title"] = "HISTORIA · " + str(Db.challenge(str(story["id"])).get("title", "")) + " · " + str(C["diffs"][diff]["name"])
	for sp in C.get("spots", []):
		spots.append(Vector3(float(sp[0]), 0, float(sp[1])))
	me = game.controlled
	var st := Modes.state("contest")
	record_before = int((st["best"] as Dictionary).get(diff, 0))
	rivals = simulate_rivals(int(cfg.get("seed", 1)), diff, str(cfg.get("human", "")))
	if not game.headless:
		_build_racks()
	_place_at(0)
	game.ball.give(me)
	game.rules.possession = me.team

## Tipo de un balón: «star», «riot» o «normal».
func ball_type(r: int, i: int) -> String:
	return Contest.type_of(r, i, money)

static func type_of(r: int, i: int, money_rack: int) -> String:
	if r == 2 and i == 2:
		return "star"
	if r == money_rack or i == 4:
		return "riot"
	return "normal"

static func ball_points(typ: String) -> int:
	return int(Db.modes.get("contest", {}).get("pts", {}).get(typ, 1))

## Puntuación máxima posible (sin las llamas).
static func max_points(money_rack: int) -> int:
	var n := 0
	for r in 5:
		for i in 5:
			n += ball_points(type_of(r, i, money_rack))
	return n

## Puntuaciones de los 3 tiradores de la IA: cada balón entra con la probabilidad de la dificultad
## ajustada por su atributo de triple, con las mismas reglas (balones especiales y llamas).
static func simulate_rivals(seed: int, dif: String, exclude: String) -> Array:
	var c: Dictionary = Db.modes.get("contest", {})
	var rng := Rng.new(seed * 7 + 13)
	var pool := []
	for cid in c.get("rivals", []):
		if cid != exclude and Db.chars.has(cid) and Db.chars[cid].get("ready", false):
			pool.append(cid)
	var out := []
	var base := float(c["diffs"][dif].get("rival_p", 0.45))
	var fire: Dictionary = c.get("fire", {})
	while out.size() < 3 and not pool.is_empty():
		var k := int(rng.f() * pool.size()) % pool.size()
		var cid: String = pool[k]
		pool.remove_at(k)
		var p := clampf(base * (0.7 + 0.35 * Db.attr(cid, "three")), 0.05, 0.9)
		var mr := int(rng.f() * 5.0) % 5
		var sc := 0
		var h := 0
		var fl := 0
		for r in 5:
			for i in 5:
				var pts := ball_points(type_of(r, i, mr))
				if rng.f() < p:
					sc += pts + (int(fire.get("bonus", 1)) if fl > 0 else 0)
					h += 1
				else:
					h = 0
				if fl > 0:
					fl -= 1
				elif h >= int(fire.get("streak", 3)):
					fl = int(fire.get("balls", 3))
					h = 0
		out.append({"cid": cid, "name": str(Db.chars[cid]["name"]), "score": sc})
	return out

func best_rival() -> int:
	var b := 0
	for r in rivals:
		b = maxi(b, int(r["score"]))
	return b

func time_left() -> float:
	return maxf(0.0, time_total - t)

# ------------------------------------------------------------------ bucle

func _place_at(r: int) -> void:
	var sp: Vector3 = spots[r]
	me.position = sp
	me.vel = Vector3.ZERO
	var d := Court.rim() - sp
	me.yaw = atan2(d.x, d.z)
	_update_marker()

func on_event(k: String, info: Dictionary) -> void:
	if done or k != "shot" or str(info.get("p", "")) != me.name:
		return
	pending = {"make": bool(info.get("make", false)), "timing": str(info.get("timing", ""))}

func on_score(_shot: Dictionary, _counted: bool) -> void:
	pass

func on_match_over(_result: Dictionary) -> void:
	pass

func tick(dt: float) -> void:
	if done:
		return
	if not clock_over:
		t += dt
	_step_flying(dt)
	if not pending.is_empty():
		_released()
	if not clock_over and t >= time_total:
		clock_over = true
		game._toast("¡TIEMPO!", Color("#ff6a1a"), 1.2)
		if game.ball.holder == me:
			game.ball.kill()
			game.ball.visible = false
	if clock_over or rack >= 5:
		# los tiros que vuelan antes de la bocina cuentan
		if flying.is_empty() and pending.is_empty():
			_finish()
		return
	var sp: Vector3 = spots[rack]
	var off: Vector3 = me.flat_pos() - sp
	off.y = 0
	if game.ball.holder == me:
		# con el balón no te alejas de la posición
		if off.length() > KEEP_R and not me.airborne():
			me.position = sp + off.normalized() * KEEP_R
		if not Court.is_three(me.position) and not me.airborne():
			me.position = sp      # un paso dentro del arco: de vuelta a la posición (siempre triple)
		return
	if game.ball.state in [Ball.S.SHOT, Ball.S.PASS]:
		return
	# coger el siguiente balón: en la posición y libre (no en mitad de un tiro)
	if off.length() <= 1.0 and me.state == Player.FREE:
		pick_t += dt
		if pick_t >= PICK_DELAY:
			pick_t = 0.0
			game.ball.visible = true
			game.ball.give(me)
			_tint_ball()
	else:
		pick_t = 0.0

## Un tiro recién soltado: la copia visual sigue volando y el balón de verdad vuelve al carro.
func _released() -> void:
	var make: bool = pending["make"]
	pending = {}
	var typ := ball_type(rack, ball_i)
	var pts := 0
	shots += 1
	if make:
		made += 1
		pts = ball_points(typ) + (int(C.get("fire", {}).get("bonus", 1)) if fire_left > 0 else 0)
		heat += 1
		best_heat = maxi(best_heat, heat)
	else:
		heat = 0
	if fire_left > 0:
		fire_left -= 1
		if fire_left == 0:
			heat = 0
	elif heat >= int(C.get("fire", {}).get("streak", 3)):
		fire_left = int(C.get("fire", {}).get("balls", 3))
		heat = 0
		if game.hud != null:
			game.hud.skill_flash("+1 EN LOS 3 SIGUIENTES", true, "¡EN LLAMAS! ")   # a un lado: no tapa el veredicto del tiro
	results.append([rack, ball_i, typ, make, pts])
	_hide_rack_ball(rack, ball_i)
	if game.headless:
		score += pts
	else:
		var node := _ball_mesh(typ)
		game.add_child(node)
		node.position = game.ball.position
		flying.append({"node": node, "pos": game.ball.position, "vel": game.ball.vel, "make": make, "pts": pts, "resolved": false, "life": 0.0})
	game.ball.kill()
	game.ball.visible = false
	ball_i += 1
	if ball_i >= int(C.get("balls", 5)):
		ball_i = 0
		rack += 1
		if rack < 5:
			game._toast("CORRE A: " + str(C.get("spot_names", [])[rack]), Color("#16c6d8"), 1.2)
		_update_marker()

func _step_flying(dt: float) -> void:
	var rim := Court.rim()
	for f in flying.duplicate():
		f["life"] = float(f["life"]) + dt
		var v: Vector3 = f["vel"]
		var p: Vector3 = f["pos"]
		v.y -= Ball.G * dt
		p += v * dt
		if not f["resolved"] and v.y < 0.0 and p.y <= rim.y + 0.05 and Vector2(p.x - rim.x, p.z - rim.z).length() < 1.2:
			f["resolved"] = true
			score += int(f["pts"])
			if f["make"]:
				p = Vector3(rim.x, rim.y - 0.05, rim.z)
				v = Vector3(0, -2.2, 0)
				Sfx.play("swish", -4.0)
				if int(f["pts"]) >= 2:
					game._toast("+%d" % int(f["pts"]), Color("#ffb21a"), 0.7)
			else:
				var away := Vector3(p.x - rim.x, 0, p.z - rim.z)
				away = away.normalized() if away.length() > 0.01 else Vector3(0, 0, 1)
				v = away * 2.4 + Vector3(0, 2.2, 0)
				Sfx.play("rim", -6.0)
		if p.y < Ball.R:
			p.y = Ball.R
			v = Vector3(v.x * 0.6, absf(v.y) * 0.45, v.z * 0.6)
		f["vel"] = v
		f["pos"] = p
		if f["node"] != null:
			f["node"].position = p
		if float(f["life"]) > 3.2 or (f["resolved"] and float(f["life"]) > 2.2):
			if not f["resolved"]:
				f["resolved"] = true
				score += int(f["pts"])
			if f["node"] != null:
				f["node"].queue_free()
			flying.erase(f)

func _finish() -> void:
	var st := Modes.state("contest")
	var best: Dictionary = st["best"]
	new_record = score > int(best.get(diff, 0))
	best[diff] = maxi(score, int(best.get(diff, 0)))
	st["runs"] = int(st["runs"]) + 1
	var br := best_rival()
	won = score > br
	var lines := []
	lines.append("%d PUNTOS · %d de %d triples%s" % [score, made, shots, "  ·  ¡NUEVO RÉCORD!" if new_record else "  ·  récord %d" % int(best.get(diff, 0))])
	var ranking := rivals.duplicate()
	ranking.append({"cid": me.cid, "name": "TÚ (%s)" % str(Db.chars[me.cid]["name"]), "score": score, "me": true})
	ranking.sort_custom(func(a, b): return int(a["score"]) > int(b["score"]) or (int(a["score"]) == int(b["score"]) and not a.get("me", false)))
	var tx := []
	for i in ranking.size():
		tx.append("%d. %s %d" % [i + 1, str(ranking[i]["name"]), int(ranking[i]["score"])])
	lines.append("   ".join(tx))
	# premio: monedas por punto (cada concurso) y premio de campeón una sola vez por dificultad
	var reward := {"coins": score * int(C.get("per_point", 4)), "xp": 60 + score * 3, "char": me.cid, "char_xp": 30, "items": []}
	var g := Save.grant("contest:run:%d" % int(st["runs"]), reward)
	var parts := []
	if g.get("granted", false):
		parts.append("+%d monedas por los puntos" % int(reward["coins"]))
	if won and story.is_empty():
		var trophies: Array = st["trophies"]
		if not diff in trophies:
			trophies.append(diff)
		var w := Modes._give("contest:win:" + diff, C["diffs"][diff].get("win", {}))
		if w != "":
			parts.append("CAMPEÓN por primera vez: " + w)
	if not parts.is_empty():
		lines.append("  ·  ".join(parts))
	reward_out = {"granted": false}
	done = true
	why = ("¡Ganas el concurso! %d contra %d del mejor rival." if won else "Te quedas en %d: el mejor rival hizo %d.") % [score, br]
	# (v0.21) STORY MODE: lo que cuenta es la meta de puntos del desafío
	if not story.is_empty():
		var goal := int(story["goal"])
		won = score >= goal
		reward_out = Career.story_finish(str(story["id"]), me.cid, won)
		why = ("Meta cumplida: %d puntos (hacían falta %d)." if won else "Te quedas en %d puntos: hacían falta %d.") % [score, goal]
		if won:
			lines.append(Career.reward_line(reward_out))
	result_lines = lines
	Save.save_game()
	game._log("contest_end", {"score": score, "made": made, "shots": shots, "won": won, "best_rival": br})
	ended.emit(won)

# ------------------------------------------------------------------ textos

func hud_text() -> String:
	var tl := time_left()
	var secs := ceili(tl)     # cuenta atrás: 0:00 solo cuando de verdad se acabó
	var out := "[b]%s[/b]\n" % str(def["title"])
	out += "[color=%s]TIEMPO %d:%02d[/color]  ·  PUNTOS [b]%d[/b]  ·  récord %d\n" % ["#ff5a3c" if tl < 10.0 else "#f2ede4", secs / 60, secs % 60, score, record_before]
	if rack < 5:
		var bl := ""
		for i in int(C.get("balls", 5)):
			var typ := ball_type(rack, i)
			if i < ball_i:
				var res = _res_of(rack, i)
				bl += "✓" if res != null and res[3] else "✗"
			else:
				bl += {"normal": "○", "riot": "◎", "star": "★"}[typ]
		out += "%d/5 %s  %s\n" % [rack + 1, str(C.get("spot_names", [])[rack]), bl]
		var off: Vector3 = me.flat_pos() - spots[rack]
		off.y = 0
		if game.ball.holder != me and off.length() > 1.0 and not clock_over:
			out += "[color=#16c6d8]→ CORRE A LA POSICIÓN MARCADA[/color]\n"
	var streak := int(C.get("fire", {}).get("streak", 3))
	if fire_left > 0:
		out += "[color=#ff6a1a]EN LLAMAS: %d balones +1[/color]\n" % fire_left
	else:
		out += "RACHA %s\n" % ("▣".repeat(heat) + "○".repeat(maxi(0, streak - heat)))
	if not story.is_empty():
		out += "[color=#16c6d8]META DEL DESAFÍO: %d puntos[/color]" % int(story["goal"])
	else:
		out += "[color=#9aa6b8]A batir: %s %d[/color]" % [_best_rival_name(), best_rival()]
	return out

func _best_rival_name() -> String:
	var b := -1
	var n := ""
	for r in rivals:
		if int(r["score"]) > b:
			b = int(r["score"])
			n = str(r["name"])
	return n

func _res_of(r: int, i: int):
	for x in results:
		if int(x[0]) == r and int(x[1]) == i:
			return x
	return null

func result_head() -> String:
	if not story.is_empty():
		return "SUPERADO" if won else "NO SUPERADO"
	return "¡CAMPEÓN!" if won else "FIN DEL CONCURSO"

func intro() -> Dictionary:
	var dd: Dictionary = C["diffs"][diff]
	return {"title": "TRIPLE CONTEST", "body": str(C.get("text", "")),
		"small": "%s · %d s · posición RIOT: %s · máximo %d puntos (sin llamas)\n○ normal 1 punto · ◎ RIOT 2 · ★ ESTRELLA 3 · 3 aciertos seguidos: EN LLAMAS (+1 en los 3 siguientes)" % [
			str(dd["name"]), int(time_total), str(C.get("spot_names", [])[money]), max_points(money)],
		"goals": ("DESAFÍO: haz %d puntos o más. Mantén TIRAR y suelta en la franja verde." % int(story["goal"])) if not story.is_empty() else
			"Supera a %s (%d). Mantén TIRAR y suelta en la franja verde." % [_best_rival_name(), best_rival()]}

# ------------------------------------------------------------------ visual (solo con pantalla)

const TYPE_COL := {"normal": Color(1, 1, 1), "riot": Color("#ff9a4a"), "star": Color("#ffe04a")}

func _ball_mesh(typ: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = Ball.R
	sm.height = Ball.R * 2
	sm.radial_segments = 16
	sm.rings = 8
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/ball/ball.png")
	mat.albedo_color = TYPE_COL.get(typ, Color.WHITE)
	if typ != "normal":
		mat.emission_enabled = true
		mat.emission = TYPE_COL[typ] * 0.35
	mat.roughness = 0.65
	m.material_override = mat
	return m

func _build_racks() -> void:
	for r in 5:
		var row := []
		var sp: Vector3 = spots[r]
		var to_rim := (Court.rim() - sp)
		to_rim.y = 0
		var side := Vector3(-to_rim.z, 0, to_rim.x).normalized()
		var back := -to_rim.normalized()
		# carro: una barra baja detrás de la posición
		var bar := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(1.3, 0.05, 0.3)
		bar.mesh = bx
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color("#2a2d33")
		bar.material_override = bm
		game.add_child(bar)
		bar.position = sp + back * 0.9 + Vector3(0, 0.45, 0)
		bar.rotation.y = atan2(side.x, side.z) - PI * 0.5
		for i in 5:
			var b := _ball_mesh(ball_type(r, i))
			game.add_child(b)
			b.position = sp + back * 0.9 + side * (float(i) - 2.0) * 0.26 + Vector3(0, 0.47 + Ball.R, 0)
			row.append(b)
		racks.append(row)
	marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.48
	tm.outer_radius = 0.58
	marker.mesh = tm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color("#16c6d8")
	mm.emission_enabled = true
	mm.emission = Color("#16c6d8")
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = mm
	game.add_child(marker)

func _update_marker() -> void:
	if marker == null:
		return
	marker.visible = rack < 5
	if rack < 5:
		marker.position = spots[rack] + Vector3(0, 0.03, 0)

func _hide_rack_ball(r: int, i: int) -> void:
	if r < racks.size() and i < racks[r].size():
		racks[r][i].visible = false

func _tint_ball() -> void:
	if game.ball.mesh == null:
		return
	var m: StandardMaterial3D = game.ball.mesh.material_override
	var typ := ball_type(rack, ball_i)
	m.albedo_color = TYPE_COL.get(typ, Color.WHITE)
	m.emission_enabled = typ != "normal"
	if typ != "normal":
		m.emission = TYPE_COL[typ] * 0.35
