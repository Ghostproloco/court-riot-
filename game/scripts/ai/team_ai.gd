## IA de un equipo. Decisiones tácticas legibles, con el mismo Intent que usa el humano
## (sin teletransportes, sin leer botones, sin ventajas físicas). La dificultad cambia el tiempo de
## reacción, la precisión al soltar el tiro, la frecuencia de robos y si hay ayudas defensivas.
class_name TeamAI
extends RefCounted

const SPOTS := {
	"top": Vector3(0, 0, 7.7), "wing_l": Vector3(-5.4, 0, 4.6), "wing_r": Vector3(5.4, 0, 4.6),
	"corner_l": Vector3(-6.85, 0, 0.6), "corner_r": Vector3(6.85, 0, 0.6),
	"post_l": Vector3(-2.7, 0, 1.3), "post_r": Vector3(2.7, 0, 1.3), "elbow_l": Vector3(-2.4, 0, 5.4), "elbow_r": Vector3(2.4, 0, 5.4),
}
var fake_bite := 0.3       # probabilidad de picar en una finta

var game
var team := 0
var react := 0.28
var timing_sd := 0.07
var steal_rate := 0.35
var help := true
var box_rate := 0.8
var box_plan := {}           # jugador -> [tiro, ¿bloquea?]          # (v0.14) con qué frecuencia un defensor se coloca entre su par y el aro tras un tiro
var block_rate := 0.55     # probabilidad de saltar a taponar un tiro cercano
var marks := {}           # defensor -> atacante
var plan := {}            # jugador -> {kind, t, ...}
var timers := {}
var called = null
var called_t := -9.0
var cut_t := {}
var cut_read := {}         # corte humano en curso: {caller, h, until} (el pasador lo lee mientras corre)
var look_ahead := 1.3      # a qué distancia ve el defensor un cuerpo en su camino (pantallas) y lo rodea
# Lectura de regates (v0.5). El defensor NO conoce los botones: ve al atacante con un retraso (read_delay) y
# extrapola su movimiento. Un amago le hace ir hacia el lado equivocado durante ese retraso.
var read_delay := 0.17     # segundos de retraso con que ve al atacante con balón
var drib_rate := 1.0       # cuánto regatea la IA con balón (×perfil de la posición)
var hesi_bite := {}        # regate de hesitación -> si este defensor se ha acercado al verlo frenar
var recover_n := 0          # (v0.23) fotogramas de esprint para recuperar en defensa (pruebas y equilibrio)
var pnr_n := 0             # (v0.23) bloqueos y continuación (pruebas y equilibrio)
var order := {}            # (v0.23) orden del jugador a sus compañeros: {kind, who, until, poss}
var moves_seen := {}       # atacante -> [[tiempo, regate]]: si repites el mismo, te lee antes

func _init(g, t: int, difficulty: String) -> void:
	game = g
	team = t
	match difficulty:
		"easy":
			react = 0.45; timing_sd = 0.1; steal_rate = 0.15; help = false; block_rate = 0.35; fake_bite = 0.45; look_ahead = 0.9
			read_delay = 0.24; drib_rate = 0.6; box_rate = 0.45
		"hard":
			react = 0.17; timing_sd = 0.045; steal_rate = 0.5; help = true; block_rate = 0.7; fake_bite = 0.18; look_ahead = 1.7
			read_delay = 0.11; drib_rate = 1.2; box_rate = 0.95

## (v0.18) Nivel continuo de la IA (0 = fácil, 0,5 = normal, 1 = difícil; hasta 1,15 para las divisiones
## más altas). Interpola los mismos parámetros que la dificultad por nombre: no hay trampas, solo
## reacciona antes, suelta mejor, roba y tapona más y lee antes los regates.
const LEVEL_KEYS := {
	"react": [0.45, 0.28, 0.17], "timing_sd": [0.1, 0.07, 0.045], "steal_rate": [0.15, 0.35, 0.5],
	"block_rate": [0.35, 0.55, 0.7], "fake_bite": [0.45, 0.3, 0.18], "look_ahead": [0.9, 1.3, 1.7],
	"read_delay": [0.24, 0.17, 0.11], "drib_rate": [0.6, 1.0, 1.2], "box_rate": [0.45, 0.8, 0.95],
}
const LEVEL_LIMITS := {"react": [0.13, 0.6], "timing_sd": [0.035, 0.14], "steal_rate": [0.08, 0.58], "block_rate": [0.25, 0.78],
	"fake_bite": [0.12, 0.6], "look_ahead": [0.7, 1.9], "read_delay": [0.09, 0.3], "drib_rate": [0.5, 1.3], "box_rate": [0.35, 0.98]}
var level := 0.5
var style := ""              # (v0.18) estilo del equipo: shooters, giants, dribblers, defenders, speed, dunkers, passers
var st := {}                 # modificadores del estilo (data/modes.json → styles)

func set_level(lv: float) -> void:
	level = clampf(lv, 0.0, 1.15)
	for k in LEVEL_KEYS:
		var v: Array = LEVEL_KEYS[k]
		var x: float
		if level <= 0.5:
			x = lerpf(float(v[0]), float(v[1]), level / 0.5)
		else:
			x = lerpf(float(v[1]), float(v[2]), (level - 0.5) / 0.5)
		set(k, clampf(x, float(LEVEL_LIMITS[k][0]), float(LEVEL_LIMITS[k][1])))
	help = level >= 0.3

## Estilo de juego del equipo (Rival Night, liga y copa). Solo cambia decisiones, nunca las físicas.
func set_style(id: String) -> void:
	style = id
	st = Db.modes.get("styles", {}).get(id, {}).get("ai", {})
	steal_rate = clampf(steal_rate * float(st.get("steal", 1.0)), 0.05, 0.62)
	box_rate = clampf(box_rate * float(st.get("box", 1.0)), 0.3, 0.98)
	block_rate = clampf(block_rate * float(st.get("block", 1.0)), 0.2, 0.8)
	drib_rate = drib_rate * float(st.get("dribble", 1.0))

func _sty(k: String, fallback := 1.0) -> float:
	return float(st.get(k, fallback))

func mine() -> Array:
	return game.teams[team]

func rivals() -> Array:
	return game.teams[1 - team]

func call_for_ball(p) -> void:
	called = p
	called_t = game.sim_time

func _aip(p, key: String) -> float:
	return float(p.prof.get("ai", {}).get(key, 0.0))

## Un compañero pide el balón: el que lo lleva lo evalúa (hueco del receptor y riesgo de la línea).
## Devuelve si pasa. Si no, contesta por qué.
func consider_call(h, caller, cut := false) -> bool:
	if h.role == "shoot":
		# (v0.12) ejercicio de rebote: el tirador no pasa (antes decía «¡AHÍ VA!» y se quedaba quieto con el balón)
		game.call_reply(caller, "VA A TIRAR", false)
		return false
	if h.busy() and h.state != Player.CATCH:
		game.call_reply(caller, "ESPERA…", false)
		return false
	var open: float = game.openness(caller)
	var risk: float = game.pass_lane_risk(h, caller)
	var need: float = 0.85 if cut else 1.0
	if cut and (risk >= 0.25 or open < need):
		# un corte es una carrera: el pasador lo sigue leyendo 0,8 s y pasa si se abre la línea
		cut_read = {"caller": caller, "h": h, "until": game.sim_time + 0.8}
		game.call_reply(caller, "CORTANDO…", true)
		return false
	if risk >= 0.25:
		game.call_reply(caller, "LÍNEA CERRADA", false)
		return false
	if open < need:
		game.call_reply(caller, "TE CUBREN", false)
		return false
	plan[h] = {"kind": "pass", "to": caller}
	timers[h] = 0.05 + react * 0.4     # reacciona rápido, pero no al instante
	game.call_reply(caller, "¡AHÍ VA!", true)
	return true

func _read_cut(b: Ball) -> void:
	var c = cut_read["caller"]
	var hh = cut_read["h"]
	if b.holder != hh or hh.human or (hh.busy() and hh.state != Player.CATCH):
		cut_read = {}
		return
	var open: float = game.openness(c)
	var risk: float = game.pass_lane_risk(hh, c)
	if risk < 0.25 and open >= 0.85:
		cut_read = {}
		plan[hh] = {"kind": "pass", "to": c}
		timers[hh] = 0.05 + react * 0.3
		game.call_reply(c, "¡AHÍ VA!", true)
	elif game.sim_time > float(cut_read["until"]):
		cut_read = {}
		game.call_reply(c, "LÍNEA CERRADA" if risk >= 0.25 else "TE CUBREN", false)

func on_possession(team_with_ball: int) -> void:
	if team_with_ball == team:
		for p in mine():
			p.defending = false
			p.mark = null
	else:
		_assign_marks()

## Asignación de marcas: la permutación con menor distancia total (y preferencia por el mismo rol).
func _assign_marks() -> void:
	var us := mine()
	var them := rivals()
	marks.clear()
	if us.is_empty() or them.is_empty():
		return
	var best: Array = []
	var best_cost := 1e9
	for perm in _perms(range(them.size())):
		var cost := 0.0
		for i in mini(us.size(), them.size()):
			var a = us[i]
			var b = them[perm[i]]
			cost += a.dist_to(b) + (0.0 if a.position_id == b.position_id else 2.5)
		if cost < best_cost:
			best_cost = cost
			best = perm
	for i in mini(us.size(), them.size()):
		marks[us[i]] = them[best[i]]
		us[i].mark = them[best[i]]
		us[i].defending = true

func _perms(arr: Array) -> Array:
	if arr.size() <= 1:
		return [arr]
	var out := []
	for i in arr.size():
		var rest := arr.duplicate()
		var x = rest.pop_at(i)
		for p in _perms(rest):
			out.append([x] + p)
	return out

func pick_mark_for(d, off: Array):
	if marks.has(d):
		return marks[d]
	for o in off:
		if o.position_id == d.position_id:
			return o
	return off[0] if not off.is_empty() else null

# ------------------------------------------------------------------ bucle

func think(dt: float) -> void:
	var b: Ball = game.ball
	var we_have : bool = b.state == Ball.S.HELD and b.holder != null and b.holder.team == team
	if not cut_read.is_empty():
		_read_cut(b)
	var passing_to_us := b.state == Ball.S.PASS and b.last_touch_team == team
	var they_have : bool = b.state == Ball.S.HELD and b.holder != null and b.holder.team != team
	for p in mine():
		if p.human:
			continue
		timers[p] = timers.get(p, 0.0) - dt
		if p.frozen:
			# ejercicios: quieto, mirando al balón (reacciona cuando el ejercicio lo suelta)
			p.intent.face = Vector2(b.position.x - p.position.x, b.position.z - p.position.z)
			continue
		if p.role == "alley_cut" and not p.has_ball:
			# ejercicio ALLEY-OOP (v0.7): corta al aro a toda velocidad
			if not p.busy():
				_go(p, Vector3(signf(p.position.x) * 0.6, 0, 1.0), 0.4, 99.0)
				p.intent.sprint = true
				p.cutting_t = 0.3
			continue
		if p.role != "" and not p.has_ball:
			# ejercicios: sin balón se queda en su sitio mirando al balón
			if b.is_free() and p.role == "hold":
				_loose(p, b)
				continue
			_go(p, p.home, 0.6, 99.0)
			p.intent.face = Vector2(b.position.x - p.position.x, b.position.z - p.position.z)
			continue
		if b.is_free():
			_loose(p, b)
		elif we_have or passing_to_us:
			if p.has_ball:
				_handler(p)
			else:
				_off_ball(p)
		elif they_have or b.state == Ball.S.PASS:
			_defend(p, b)

## (v0.23) ÓRDENES del jugador a sus compañeros (solo en ataque):
##  - "screen": el compañero más adecuado (los interiores antes) viene a ponerte una pantalla y luego rueda al aro
##    o se abre al triple (bloqueo y continuación);
##  - "cut": el mejor finalizador corta al aro ya (puedes pasársela o lanzarle el alley-oop);
##  - "spread": todos se abren a la línea de triple (esquinas y alas) para dejarte el centro.
## Dura hasta que se pierde el balón o pasan 8 s (abrir: 14 s).
const ORDER_NAMES := {"screen": "PANTALLA", "cut": "CORTE", "spread": "ABRIR"}
func give_order(kind: String) -> bool:
	var h = game.controlled
	if h == null or h.team != team or not ORDER_NAMES.has(kind) or game.rules.possession != team:
		return false
	var mates := []
	for m in mine():
		if m != h and not m.human:
			mates.append(m)
	if mates.is_empty():
		return false
	var who = null
	var bv := 1e9
	for m in mates:
		var v := 0.0
		if kind == "screen":
			v = m.dist_to(h) - (1.6 if m.position_id in ["C", "PF"] else 0.0)
		elif kind == "cut":
			v = -(m.a("finish") + m.a("dunk")) * 3.0 + m.dist_rim() * 0.15
		if v < bv:
			bv = v
			who = m
	if kind == "spread":
		who = null
	order = {"kind": kind, "who": who, "until": game.sim_time + (14.0 if kind == "spread" else 8.0), "poss": team}
	if who != null:
		plan[who] = {}
		if kind == "cut":
			cut_t[who] = -0.01
	game._log("order", {"kind": kind, "who": who.name if who != null else ""})
	return true

func _order_for(p) -> String:
	if order.is_empty():
		return ""
	if game.sim_time > float(order["until"]) or game.rules.possession != team:
		order = {}
		return ""
	if order["who"] != null and order["who"] != p:
		return ""
	return str(order["kind"])

func _go(p, target: Vector3, slow_radius := 1.0, sprint_far := 4.0) -> void:
	var d : Vector3 = target - p.position
	d.y = 0
	var l : float = d.length()
	if l < 0.15:
		p.intent.move = Vector2.ZERO
		return
	var k := clampf(l / slow_radius, 0.0, 1.0)
	var dir := Vector2(d.x, d.z).normalized()
	if p.defending:
		dir = _avoid(p, dir, l)
	p.intent.move = dir * k
	p.intent.sprint = l > sprint_far and p.energy > reserve(p)

## (v0.23) Gestión de la energía. La IA guarda una reserva (más si aguanta poco) para defender y para el final;
## en los momentos decisivos (últimos 20 s o posesión a punto de agotarse) la gasta casi toda.
func clutch() -> bool:
	var r = game.rules
	return float(r.time_left) < 20.0 or (r.shot_clock_on and float(r.shot_clock) < 4.0)

func reserve(p) -> float:
	if clutch():
		return 0.08
	# proporcional a la energía máxima (con el 50 % de SURVIVAL o de un desafío, la reserva también baja)
	return (0.32 + 0.12 * (1.0 - p.a("stamina"))) * clampf(float(p.energy_cap), 0.3, 1.0)

## Cansado: por debajo de la reserva (fuera de los momentos decisivos). Pasa más, regatea menos y descansa sin balón.
func tired(p) -> bool:
	return not clutch() and p.energy < reserve(p) + 0.08 * clampf(float(p.energy_cap), 0.3, 1.0)

## Rodear cuerpos (sobre todo pantallas): si un jugador quieto o lento está en la línea hacia el destino,
## a menos de `look_ahead`, el defensor se abre por el lado más corto. Lo hace con el mismo joystick
## que un humano: no atraviesa a nadie ni se desplaza solo.
func _avoid(p, dir: Vector2, dist: float) -> Vector2:
	var me := Vector2(p.position.x, p.position.z)
	var best_along := 1e9
	var steer := Vector2.ZERO
	for q in game.players:
		if q == p or q == p.mark:
			continue
		var rel := Vector2(q.position.x, q.position.z) - me
		var along := rel.dot(dir)
		if along <= 0.0 or along > minf(look_ahead, dist + 0.4):
			continue
		var lateral := dir.x * rel.y - dir.y * rel.x   # >0: el obstáculo queda a la izquierda del camino
		var clear := Player.RADIUS * 2.0 + 0.12
		if absf(lateral) >= clear or along >= best_along:
			continue
		best_along = along
		var perp := Vector2(-dir.y, dir.x)   # izquierda del camino
		var side := -1.0 if lateral > 0.0 else 1.0
		if absf(lateral) < 0.05:
			side = 1.0 if perp.dot(-me) >= 0.0 else -1.0   # de frente: hacia el centro de la pista
		var w := (clear - absf(lateral)) / clear * 1.6
		steer = (dir + perp * side * w).normalized()
	return steer if best_along < 1e8 else dir

# ------------------------------------------------------------------ ataque

func _handler(p) -> void:
	var rules = game.rules
	if p.state == Player.SHOOT:
		var bias: float = plan.get(p, {}).get("bias", 0.0)
		p.intent.shoot_held = p.t < Db.ev("shoot", "release") + bias and not plan.get(p, {}).get("fake", false)
		return
	if p.state == Player.POST:
		_post_play(p)
		return
	if p.busy():
		return
	var pl: Dictionary = plan.get(p, {})
	if p.role == "stay":
		p.intent.face = Vector2(-p.position.x, -p.position.z)
		return
	if p.role == "shoot":
		# ejercicio de rebote: tira tras un instante. (v0.12) Cualquier otro plan (p. ej. «pasar» porque el
		# jugador pulsó PEDIR) se ignora: antes se quedaba con el balón para siempre y el ejercicio se paraba
		if not str(pl.get("kind", "")) in ["role_wait", "role_shot"]:
			plan[p] = {"kind": "role_wait"}
			timers[p] = 0.9
		elif pl["kind"] == "role_wait" and timers.get(p, 0.0) <= 0.0:
			p.intent.shoot_down = true
			p.intent.shoot_held = true
			plan[p] = {"kind": "role_shot"}
			timers[p] = 1.5
		elif pl["kind"] == "role_shot" and timers.get(p, 0.0) <= 0.0 and p.has_ball and p.state == Player.FREE:
			# (v0.12) el tiro no salió (p. ej. lo pulsó en mitad de otra acción): lo vuelve a intentar en vez de
			# quedarse con el balón para siempre (el ejercicio de rebote se atascaba)
			plan[p] = {"kind": "role_wait"}
			timers[p] = 0.3
		p.intent.face = Vector2(-p.position.x, -p.position.z)
		return
	if p.role == "hold":
		# ejercicios: guarda el balón; usa la pantalla si se la ponen; pasa si se lo piden
		if pl.get("kind", "") == "pass" and timers.get(p, 0.0) <= 0.0 and pl.get("to") != null:
			game.request_pass(p, pl["to"])
			plan[p] = {"kind": "hold"}
			return
		if pl.get("kind", "") != "use_screen":
			var su := _screen_to_use(p)
			if not su.is_empty():
				plan[p] = su
				pl = su
		if pl.get("kind", "") == "use_screen":
			if game.sim_time - float(pl["t0"]) > 1.4:
				plan[p] = {"kind": "hold"}
			else:
				_go(p, pl["to"], 0.3, 99.0)
				p.intent.sprint = true
				return
		if game.controlled != null:
			p.intent.face = Vector2(game.controlled.position.x - p.position.x, game.controlled.position.z - p.position.z)
		return
	if game.lab:
		# laboratorio: guarda el balón quieto, de cara a ti, hasta que se lo pidas
		if pl.get("kind", "") == "pass" and timers.get(p, 0.0) <= 0.0 and pl.get("to") != null:
			game.request_pass(p, pl["to"])
			plan[p] = {"kind": "hold"}
		elif game.controlled != null:
			p.intent.face = Vector2(game.controlled.position.x - p.position.x, game.controlled.position.z - p.position.z)
		return
	if pl.get("kind", "") == "pass" and timers.get(p, 0.0) <= 0.0 and pl.get("to") != null:
		game.request_pass(p, pl["to"])
		plan[p] = {"kind": "hold"}
		return
	# usar la pantalla de un compañero: pasar pegado a él, por el lado contrario a mi defensor
	if pl.get("kind", "") != "use_screen":
		var su := _screen_to_use(p)
		if not su.is_empty():
			pl = su
			plan[p] = pl
			timers[p] = 1.0
	elif game.sim_time - float(pl["t0"]) > 0.9 or p.position.distance_to(pl["to"]) < 0.4:
		timers[p] = 0.0   # ya ha salido de la pantalla: decide al momento (tiro o penetración con ventaja)
		plan[p] = {}
		pl = {}
	if timers.get(p, 0.0) <= 0.0:
		timers[p] = react + game.rng.range_f(0.0, react)
		pl = _decide(p)
		plan[p] = pl
	match pl.get("kind", "hold"):
		"use_screen":
			_go(p, pl["to"], 0.3, 99.0)
		"clear":
			var out : Vector3 = p.position
			out.y = 0
			var dir := Vector3(out.x, 0, out.z).normalized() if Vector3(out.x, 0, out.z).length() > 0.5 else Vector3(0, 0, 1)
			_go(p, dir * 7.8, 1.0, 99.0)
		"drive":
			_go(p, Vector3(0, 0, 0.6), 0.5, 99.0)
			p.intent.sprint = p.energy > reserve(p) * 0.6
			if p.dist_rim() < 2.7:
				p.intent.shoot_down = true
				plan[p] = {"kind": "hold"}
		"shoot":
			p.intent.shoot_down = true
			p.intent.shoot_held = true
			# (v0.14) la IA también puede soltar pronto o tarde (más en fácil, menos en difícil)
			plan[p] = {"kind": "hold", "bias": game.rng.range_f(-1.0, 1.0) * timing_sd * float(Db.rules["shot_timing"]["ai_spread"])}
		"pass":
			game.request_pass(p, pl["to"])
			plan[p] = {"kind": "hold"}
		"cross":
			p.intent.action_down = true
			plan[p] = {"kind": "hold"}
		"drib":
			p.intent.action_down = true
			p.intent.drib_dir = pl["dir"]
			plan[p] = {"kind": "hold"}
			timers[p] = 0.0          # al acabar el regate decide al momento (penetrar, tirar o pasar)
		"post":
			if p.can_post():
				p.intent.action_down = true
				plan[p] = {"kind": "hold", "post_t": game.rng.range_f(0.8, 2.2)}
			else:
				_go(p, Vector3(signf(p.position.x + 0.01) * 2.2, 0, 1.6), 0.6, 99.0)
		"fake":
			p.intent.shoot_down = true
			plan[p] = {"kind": "hold", "fake": true}
		"jab":
			_go(p, pl["to"], 0.8, 99.0)
		_:
			p.intent.move = Vector2.ZERO
			p.intent.face = Vector2(-p.position.x, -p.position.z)

## ¿Hay un compañero poniéndome una pantalla junto a mi defensor? Devuelve el plan para pasar pegado a él.
func _screen_to_use(p) -> Dictionary:
	var hd = _defender_of(p)
	for m in mine():
		if m != p and m.state == Player.SCREEN and m.t < 0.8 and m.dist_to(p) < 2.8 and hd != null and hd.dist_to(m) < 1.4:
			var away: Vector3 = m.position - hd.position
			away.y = 0
			return {"kind": "use_screen", "to": m.position + away.normalized() * 0.85, "t0": game.sim_time}
	return {}

func _decide(p) -> Dictionary:
	var rules = game.rules
	if rules.need_clear and not Court.outside_arc(p.position, 0.6):
		return {"kind": "clear"}
	var clock: float = rules.shot_clock
	var info: Dictionary = game.shot_chance(p, 0.0, Vector2(p.vel.x, p.vel.z).length())
	var my_p: float = info["p"]
	var d: float = p.dist_rim()
	var open: float = game.openness(p)
	var pts := 3.0 if info["three"] else 2.0
	# compañero que pidió el balón
	if called != null and called != p and called.team == team and game.sim_time - called_t < 2.0:
		var c = called
		called = null
		if c.human:
			if consider_call(p, c):
				return plan[p]
		elif game.openness(c) > 1.3:
			return {"kind": "pass", "to": c}
	if clock < 2.2:
		return {"kind": "drive"} if d < 4.0 and game.lane_open(p, 1.0) else {"kind": "shoot"}
	# (v0.23) bloqueo y continuación: el que rueda o se abre tras la pantalla, si está solo, recibe
	for q in mine():
		if q != p and str(plan.get(q, {}).get("kind", "")) in ["roll", "pop"] and game.sim_time - float(plan[q]["t"]) > 0.35:
			if game.openness(q) > 1.15 and game.rng.f() < 0.55 + 0.3 * p.a("passing"):
				game._log("pnr_pass", {"p": p.name, "to": q.name})
				return {"kind": "pass", "to": q}
	# (v0.7) alley-oop: un compañero que machaca corre hacia el aro y la recepción está libre. Lo ve más
	# quien pasa mejor; con un defensor junto a la recepción casi nunca se arriesga.
	for q in game.teams[team]:
		if q != p and game.alley_ok(p, q):
			var press: float = game.alley_pressure(p, game.alley_catch_point(q))
			if press < 0.4 and game.rng.f() < (0.2 + 0.3 * p.a("passing")) * (1.0 - press):
				return {"kind": "pass", "to": q}
	# pívot: con un defensor pegado cerca de la zona, juego de espaldas y gancho (antes que penetrar:
	# un pívot lento encarando de frente pierde contra su marca)
	if p.can_post() and d > 1.8 and game.nearest_rival_dist(p) < 2.3 and game.rng.f() < _aip(p, "post") * 1.3 * _sty("post"):
		return {"kind": "post"}
	if d < 3.2:
		return {"kind": "drive"}
	if _aip(p, "post") > 0.0 and d < 5.4 and game.rng.f() < _aip(p, "post") * _sty("post"):
		return {"kind": "post"}
	# (v0.18) estilo: los equipos de mates y velocistas atacan el aro desde más lejos y con menos hueco
	var drive_d := 9.0 * _sty("drive")
	if game.lane_open(p, 1.1 / maxf(0.7, _sty("drive"))) and p.a("finish") + p.a("dunk") > 1.2 / maxf(0.8, _sty("drive")) and d < drive_d:
		return {"kind": "drive"}
	# tiro si el valor esperado es bueno y hay espacio (el modelo ya no tiene «verde» seguro)
	var want_ev := 0.86 + 0.12 * float(p.prof.get("ai", {}).get("three", 0.3) < 0.2 and info["three"])
	if info["three"]:
		want_ev /= _sty("three")      # los tiradores aceptan triples algo peores
	if my_p * pts >= want_ev and open > 1.45:
		return {"kind": "shoot"}
	if clock < 5.0 and my_p * pts >= 0.7 and open > 1.2:
		return {"kind": "shoot"}
	# defensor encima y buen tirador: finta para hacerle saltar
	if open < 1.3 and my_p * pts > 0.8 and game.rng.f() < 0.07:
		return {"kind": "fake"}
	# ¿un compañero tiene mejor tiro?
	var best = null
	var best_v := my_p * pts + 0.25 * _sty("pass_bar")    # (v0.18) los asistentes pasan antes
	if tired(p):
		best_v -= 0.2          # (v0.23) cansado: pasa antes a un compañero con aire
	for m in mine():
		if m == p or m.busy():
			continue
		var mi: Dictionary = game.shot_chance(m, 0.0, 0.0)
		var v: float = float(mi["p"]) * (3.0 if mi["three"] else 2.0) * clampf(game.openness(m) / 2.0, 0.3, 1.2)
		if m.dist_rim() < 2.5 and game.openness(m) > 1.2:
			v += 0.5
		if v > best_v:
			best_v = v
			best = m
	if best != null and game.rng.f() < 0.85:
		return {"kind": "pass", "to": best}
	var near = null
	for o in rivals():
		var to_o: Vector3 = o.position - p.position
		to_o.y = 0
		# defensor delante (entre el aro y yo) a menos de 2,2 m: hay alguien a quien regatear
		if o.dist_to(p) < 2.2 and to_o.normalized().dot((p.drib_basis()[0] as Vector3)) > 0.2:
			near = o
	# (v0.23) los regates gastan energía: cansado, regatea mucho menos
	var e_k := 0.35 if tired(p) else 1.0
	if near != null and game.rng.f() < (0.25 + 0.55 * p.a("handling")) * maxf(_aip(p, "dribble"), 0.1) * drib_rate * e_k:
		return _pick_dribble(p, near)
	if game.rng.f() < 0.35:
		var side := 1.0 if game.rng.f() < 0.5 else -1.0
		return {"kind": "jab", "to": p.position + Vector3(side * 1.8, 0, -1.2)}
	return {"kind": "hold"}

## Juego de espaldas de la IA: empuja hacia el aro y lanza el gancho.
func _post_play(p) -> void:
	var pl: Dictionary = plan.get(p, {})
	var t_lim: float = pl.get("post_t", 1.5)
	p.intent.move = Vector2(-p.position.x, -p.position.z).normalized()
	# gancho al llegar a buena distancia o al agotar el tiempo; si el defensor se va, encara
	if p.t > t_lim or p.dist_rim() < 2.2:
		p.intent.shoot_down = true
	elif p.t > 0.5 and game.nearest_rival_dist(p) > 2.6:
		p.intent.action_down = true

func _off_ball(p) -> void:
	if p.busy():
		if p.state == Player.SCREEN:
			p.intent.move = Vector2.ZERO
		return
	var b: Ball = game.ball
	var handler = b.holder
	if game.lab:
		_go(p, Vector3(5.4 if game.controlled == null or game.controlled.position.x < 0 else -5.4, 0, 4.6), 1.0, 4.0)
		return
	var ord := _order_for(p)
	# pantalla para el compañero con balón (sobre todo los interiores)
	if handler != null and handler.team == team and handler != p:
		var sc: Dictionary = plan.get(p, {})
		if ord == "screen" and not str(sc.get("kind", "")) in ["screen", "screening", "roll", "pop"]:
			sc = {"kind": "screen", "t": game.sim_time, "ordered": true}
			plan[p] = sc
		# (v0.23) bloqueo y continuación: al acabar la pantalla rueda al aro (interiores) o se abre al triple
		if sc.get("kind", "") == "screening":
			var pop: bool = not p.position_id in ["C", "PF"] and p.a("three") > 0.55
			sc = {"kind": "pop" if pop else "roll", "t": game.sim_time, "from": p.position}
			plan[p] = sc
			pnr_n += 1
			game._log("pop" if pop else "roll", {"p": p.name})
			if bool(order.get("who") == p) and ord == "screen":
				order = {}
		if sc.get("kind", "") in ["roll", "pop"]:
			if game.sim_time - float(sc["t"]) > 1.8:
				plan[p] = {}
			else:
				var to: Vector3
				if sc["kind"] == "roll":
					to = Vector3(signf(p.position.x + 0.01) * 0.9, 0, 1.3)
					p.cutting_t = 0.3          # puede recibir un alley-oop
				else:
					var f: Vector3 = sc["from"]
					var fl := Vector2(f.x, f.z)
					fl = fl.normalized() * 7.1 if fl.length() > 0.1 else Vector2(0, 7.1)
					to = Vector3(fl.x, 0, maxf(fl.y, 0.6))
				_go(p, to, 0.5, 1.5)
				p.intent.sprint = p.energy > reserve(p) * 0.5
				if game.sim_time - float(sc["t"]) > 0.5 and game.openness(p) > 1.25:
					if handler.human:
						p.wants_ball_t = game.sim_time      # el HUD lo señala: está solo
					else:
						call_for_ball(p)
				return
		if sc.get("kind", "") == "screen":
			var hd = _defender_of(handler)
			if hd == null or game.sim_time - float(sc["t"]) > 3.0:
				plan[p] = {}
			else:
				var spot: Vector3 = hd.position + _side(handler, hd) * 0.75
				_go(p, spot, 0.5, 3.0)
				if p.position.distance_to(spot) < 0.55:
					p.intent.screen_down = true
					plan[p] = {"kind": "screening", "t": game.sim_time}
				return
		elif timers.get(p, 0.0) <= 0.0:
			timers[p] = 1.0 + game.rng.range_f(0.0, 1.0)
			if game.rng.f() < _aip(p, "screen") * 0.5 and handler.dist_to(p) < 7.0 and not game.rules.need_clear:
				plan[p] = {"kind": "screen", "t": game.sim_time}
				return
	# cortes de vez en cuando
	var ct: float = cut_t.get(p, game.rng.range_f(2.0, 5.0))
	ct -= 1.0 / 60.0
	cut_t[p] = ct
	if ct < 0.0 and tired(p) and ord != "cut":
		cut_t[p] = game.rng.range_f(2.0, 4.0)     # (v0.23) cansado: no corta, recupera
		ct = cut_t[p]
	if ct < 0.0 and ct > -1.4:
		_go(p, Vector3(signf(p.position.x) * 0.8, 0, 1.0), 0.6, 2.0)
		p.intent.sprint = p.energy > reserve(p) * 0.5
		p.cutting_t = 0.3      # (v0.7) cortando: puede recibir un alley-oop
		if ct < -1.2 and game.openness(p) > 1.4 and handler != null:
			if handler.human:
				p.wants_ball_t = game.sim_time
			else:
				call_for_ball(p)
		if ord == "cut" and ct < -1.3:
			order = {}
		return
	if ct <= -1.4:
		cut_t[p] = game.rng.range_f(3.0, 7.0)
	var spot := _spot_for(p, handler)
	if _order_for(p) == "spread":
		spot = _three_spot(p)
	_go(p, spot, 1.2, 4.0)
	if tired(p):
		p.intent.sprint = false
	if p.intent.move.length() < 0.1:
		p.intent.face = Vector2(b.position.x - p.position.x, b.position.z - p.position.z)

## (v0.23) Sitio en la línea de triple para la orden ABRIR: esquinas y alas, cada compañero el suyo.
func _three_spot(p) -> Vector3:
	var spots := [Vector3(-6.75, 0, 0.6), Vector3(6.75, 0, 0.6), Vector3(-5.0, 0, 5.2), Vector3(5.0, 0, 5.2), Vector3(0, 0, 7.6)]
	var idx := 0
	var k := 0
	for m in mine():
		if m.human:
			continue
		if m == p:
			idx = k
		k += 1
	# el primero a la esquina del lado contrario al balón, el segundo a la otra
	var h = game.ball.holder
	var side := -signf(h.position.x) if h != null and absf(h.position.x) > 0.5 else 1.0
	var sp: Vector3 = spots[idx % spots.size()]
	if idx < 2:
		sp.x = absf(sp.x) * (side if idx == 0 else -side)
	return sp

func _defender_of(h):
	for q in rivals():
		if q.mark == h:
			return q
	return null

func _side(h, d) -> Vector3:
	var v: Vector3 = d.position - h.position
	v.y = 0
	var n := Vector3(-v.z, 0, v.x).normalized()
	# lado hacia el centro de la pista
	return n if n.dot(-Vector3(h.position.x, 0, 0)) >= 0.0 else -n

func _spot_for(p, handler) -> Vector3:
	var taken := []
	for m in mine():
		if m != p and m.has_ball:
			taken.append(m.position)
	var prefs: Array = p.prof.get("ai", {}).get("spots", ["wing_l", "wing_r", "corner_l", "corner_r"])
	var best: Vector3 = SPOTS[prefs[0]]
	var bs := -1e9
	for k in prefs:
		var s: Vector3 = SPOTS[k]
		var sc := 0.0
		for q in taken:
			sc += minf(s.distance_to(q), 6.0)
		for m in mine():
			if m != p and not m.has_ball and m.position.distance_to(s) < 2.0 and _owns(m, k):
				sc -= 8.0
		sc -= prefs.find(k) * 0.6
		if sc > bs:
			bs = sc
			best = s
	return best

func _owns(m, k: String) -> bool:
	return m.prof.get("ai", {}).get("spots", []).find(k) == 0

# ------------------------------------------------------------------ defensa

func _defend(p, b: Ball) -> void:
	if p.busy():
		return
	var man = marks.get(p)
	if man == null:
		_assign_marks()
		man = marks.get(p)
		if man == null:
			return
	var rim := Court.rim()
	rim.y = 0
	var handler = b.holder
	var to_rim : Vector3 = rim - man.position
	to_rim.y = 0
	var dir : Vector3 = to_rim.normalized() if to_rim.length() > 0.1 else Vector3(0, 0, -1)
	var target: Vector3
	if man == handler:
		var gap := 1.05 if p.intent.sprint else 1.25
		# lo que VE: la posición y velocidad del atacante hace read_delay segundos, extrapoladas
		var seen: Array = man.seen(_read_delay_for(man))
		var spos: Vector3 = seen[0]
		var svel: Vector3 = seen[1]
		var s_rim : Vector3 = rim - spos
		s_rim.y = 0
		var sdir : Vector3 = s_rim.normalized() if s_rim.length() > 0.1 else dir
		target = spos + Vector3(svel.x, 0, svel.z) * 0.25 + sdir * gap
		# hesitación: al verle frenar y erguirse (parece que va a tirar) puede salir a por él
		if man.state == Player.DRIB and str(man.st.get("move", "")) == "hesi" and man.t < float(man.st.get("cut", 0.3)):
			var key := "%d@%.3f" % [man.get_instance_id(), float(man.drib_log[-1]) if not man.drib_log.is_empty() else 0.0]
			if not hesi_bite.has(key):
				hesi_bite.clear()
				hesi_bite[key] = game.rng.f() < fake_bite * 1.4
			if hesi_bite[key]:
				target = man.position + dir * 0.5
				p.intent.sprint = true
		# robo
		if p.dist_to(man) < 1.35 and p.steal_cd <= 0.0 and man.role == "" and game.rng.f() < steal_rate / 60.0 * (0.5 + p.a("steal")):
			p.intent.action_down = true
		# disputar el tiro / bandeja / mate
		if man.state in [Player.SHOOT, Player.LAYUP, Player.DUNK] and p.dist_to(man) < 2.1:
			_maybe_contest_jump(p, man)
		elif man.state == Player.FAKE and p.dist_to(man) < 2.1:
			_maybe_bite(p, man)
	else:
		var sag := 1.6
		if handler != null:
			sag += clampf(man.dist_to(handler) / 4.0, 0.0, 1.4)
		target = man.position + dir * minf(sag, to_rim.length() * 0.6)
		if handler != null:
			var to_ball : Vector3 = handler.position - target
			to_ball.y = 0
			target += to_ball.normalized() * 0.6
		# ayuda: el atacante con balón ha superado a su defensor y va al aro
		if help and handler != null and handler.dist_rim() < 4.2:
			var his_def = null
			for q in mine():
				if marks.get(q) == handler:
					his_def = q
			if his_def != null and his_def.dist_rim() > handler.dist_rim() + 0.4 and _closest_helper(handler) == p:
				target = handler.position + (rim - handler.position) * 0.45
				if handler.state in [Player.LAYUP, Player.DUNK] and p.dist_to(handler) < 1.8:
					_maybe_contest_jump(p, handler)
	_go(p, target, 0.8, 3.0)
	# (v0.23) recuperar: si mi par me ha ganado la espalda camino del aro, esprinta aunque gaste la reserva
	if man.dist_rim() < p.dist_rim() - 0.6 and p.position.distance_to(target) > 1.2 and p.energy > 0.06:
		p.intent.sprint = true
		recover_n += 1
	p.intent.face = Vector2(man.position.x - p.position.x, man.position.z - p.position.z)

## Retraso de lectura sobre este atacante: menor si repite el mismo regate (lee el patrón, no el botón).
func _read_delay_for(man) -> float:
	var d := read_delay
	if man.state == Player.DRIB:
		var mv := str(man.st.get("move", ""))
		var n := 0
		for e in moves_seen.get(man, []):
			if game.sim_time - float(e[0]) < 6.0 and e[1] == mv:
				n += 1
		if n >= 3:      # este regate es el tercero igual en 6 s (contando el de ahora)
			d *= 0.55
	return d

## Un rival ha empezado un regate (lo ve todo el equipo: es visible en la cancha).
func on_rival_dribble(p, mv: String) -> void:
	var arr: Array = moves_seen.get(p, [])
	arr.append([game.sim_time, mv])
	while arr.size() > 6:
		arr.pop_front()
	moves_seen[p] = arr

## Elige un regate según el espacio y el defensor (nunca según lo que pulsará nadie).
func _pick_dribble(p, near) -> Dictionary:
	var b: Array = p.drib_basis()
	var f: Vector3 = b[0]
	var bs: Vector3 = p.ball_side()
	var fs := -bs
	var rel: Vector3 = near.position - p.position
	rel.y = 0
	var dv := Vector3(near.vel.x, 0, near.vel.z)
	var allowed: Array = []
	for mv in p.drib_allowed():
		if p.drib_cd_left(mv) <= 0.0:     # (v0.12) la IA respeta el enfriamiento de cada regate
			allowed.append(mv)
	if allowed.is_empty():
		return {"kind": "hold"}
	var d := rel.length()
	var lean := dv.dot(bs)          # el defensor se mueve hacia el lado de mi balón
	var choice := ""
	if d < 0.95 and "retreat" in allowed and game.rng.f() < 0.6:
		choice = "retreat"           # pegado: gano espacio
	elif lean > 0.5:
		choice = "behind" if d < 1.2 and "behind" in allowed else "cross"   # se ha ido a mi mano: cambio
	elif lean < -0.5:
		# se ha ido a mi mano libre: amago de crossover (rápido) o giro, y salgo por el lado del balón
		choice = "inout" if "inout" in allowed and d > 1.0 else ("spin" if "spin" in allowed else "hesi")
	elif d > 1.7:
		choice = "hesi"               # me deja sitio: cambio de ritmo y ataco
	else:
		var opts := {"cross": 3.0, "legs": 2.0, "hesi": 2.0, "inout": 1.0, "behind": 1.0, "spin": 1.0, "retreat": 1.0}
		var tot := 0.0
		for k in opts:
			if k in allowed:
				tot += opts[k]
		var r: float = game.rng.f() * tot
		for k in opts:
			if k in allowed:
				r -= opts[k]
				if r <= 0.0:
					choice = k
					break
	if not choice in allowed:
		choice = allowed[0]
	var v: Vector3 = {"hesi": f, "behind": (f + fs).normalized(), "cross": fs, "legs": (fs - f).normalized(),
		"retreat": -f, "spin": (bs - f).normalized(), "inout": bs}.get(choice, fs)
	return {"kind": "drib", "dir": Vector2(v.x, v.z), "move": choice}

## Decide una vez por tiro si el defensor salta y cuándo. No sabe si el tiro entrará: solo ve que
## el rival ha empezado a tirar. El momento lleva error según la dificultad (react, timing_sd).
var jump_plan := {}
func _maybe_contest_jump(p, shooter) -> void:
	var plan_j0 = jump_plan.get(p)
	if plan_j0 == null or plan_j0["shooter"] != shooter or shooter.t < plan_j0["last_t"]:
		var rate: float = block_rate * (0.6 + 0.6 * p.a("block"))
		var ideal: float = Db.ev("shoot", "release") - Db.ev_window("block", "window").x if shooter.state == Player.SHOOT else 0.12
		jump_plan[p] = {"shooter": shooter, "last_t": shooter.t, "jump": game.rng.f() < rate,
			"at": ideal + react * 0.35 + game.rng.range_f(-1.0, 1.0) * timing_sd * 2.5}
	var plan_j: Dictionary = jump_plan[p]
	plan_j["last_t"] = shooter.t
	if plan_j["jump"] and shooter.t >= plan_j["at"]:
		p.intent.shoot_down = true
		plan_j["jump"] = false

var bite_plan := {}
func _maybe_bite(p, shooter) -> void:
	var k: String = "%s_%d" % [shooter.name, int(game.sim_time * 2.0)]
	if bite_plan.get(p, "") == k:
		return
	bite_plan[p] = k
	if game.rng.f() < fake_bite * (1.2 - 0.4 * p.a("block")):
		p.intent.shoot_down = true      # salta: ha picado

func _closest_helper(handler):
	var best = null
	var bd := 1e9
	for q in mine():
		if marks.get(q) == handler:
			continue
		var d: float = q.dist_to(handler)
		if d < bd:
			bd = d
			best = q
	return best

# ------------------------------------------------------------------ balón libre y rebote

func _loose(p, b: Ball) -> void:
	if p.busy():
		return
	var bp := b.position
	var flat := Vector3(bp.x, 0, bp.z)
	# predicción sencilla: dónde estará el balón en 0,4 s
	var fut := flat + Vector3(b.vel.x, 0, b.vel.z) * 0.4
	var shot_live: bool = b.state == Ball.S.SHOT and b.shot.get("live", false)
	var rank := 0
	for q in mine():
		if q != p and q.dist_to_point(fut) < p.dist_to_point(fut):
			rank += 1
	var big : bool = p.a("rebound") > 0.7
	# (v0.16) el bloqueo dura mientras el balón sube y mientras sigue alto (también tras un bote en el aro):
	# los defensores sacan a su par del sitio y solo se sueltan para saltar cuando el balón baja a su alcance
	var high_ball: bool = bp.y > float(Db.rules.get("box_out", {}).get("ai_release_h", 3.3))
	if shot_live and (b.vel.y > 0.0 or high_ball):
		# tiro subiendo: bloquear el rebote o colocarse
		var man = marks.get(p)
		# (v0.14) los defensores se ponen entre su par y el aro (bloqueo de rebote) casi siempre, no solo el
		# grande: antes el ataque cogía más rebotes que la defensa. Se decide una vez por tiro.
		var defending_shot: bool = int(b.shot.get("team", -1)) != team
		if defending_shot and man != null:
			var key := "%d" % int(b.shot.get("t", 0.0) * 100.0)
			if box_plan.get(p, ["", false])[0] != key:
				box_plan[p] = [key, game.rng.f() < box_rate]
		if defending_shot and man != null and box_plan.get(p, ["", false])[1]:
			if p.dist_to(man) < float(Db.rules.get("box_out", {}).get("keep", 3.0)):
				p.box_target = man
				p.intent.box_held = true      # el jugador se coloca y empuja (Player._box_steer / Match._box_out)
			else:
				var rim0 := Court.rim()
				rim0.y = 0
				_go(p, man.position + (rim0 - man.position).normalized() * 0.8, 0.5, 3.0)
		elif man != null and (big or rank == 0):
			var rim := Court.rim()
			rim.y = 0
			var box : Vector3 = man.position + (rim - man.position).normalized() * 0.8
			_go(p, box, 0.6, 3.0)
		elif big or rank == 0:
			_go(p, Vector3(signf(p.position.x) * 1.4, 0, 1.4), 0.6, 3.0)
		else:
			_go(p, Vector3(p.position.x * 0.8, 0, 7.0), 1.0, 5.0)
		return
	# (v0.14) quien tiró de media o larga distancia vuelve a defender salvo que el balón le caiga cerca (antes el
	# tirador de tres cogía su propio rebote 1 de cada 3 veces), y en ataque solo pelea el más cercano o el grande
	var ls: Dictionary = game.last_shot
	var attacking: bool = int(b.last_touch_team) == team or (not ls.is_empty() and int(ls.get("team", -1)) == team)
	if not ls.is_empty() and ls.get("shooter") == p and game.sim_time - float(ls.get("t", -9.0)) < 3.5 \
			and float(ls.get("info", {}).get("dist", 0.0)) > 4.0 and p.dist_to_point(fut) > 1.6:
		_go(p, Vector3(p.position.x * 0.7, 0, 6.5), 1.0, 5.0)
		return
	if (rank == 0 if attacking else rank <= 1) or big:
		_go(p, fut, 0.3, 2.0)
		p.intent.sprint = true
		var horiz : float = p.dist_to_point(bp)
		if horiz < 1.3 and bp.y > p.H * 0.85 and bp.y < p.H * 1.25 + 0.9 and b.vel.y < 1.0:
			p.intent.shoot_down = true
	else:
		_go(p, Vector3(p.position.x * 0.7, 0, 6.5), 1.0, 5.0)
