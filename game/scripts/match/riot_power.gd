## (v0.28, Reborn fase D) RIOT POWER: un poder por personaje (data/powers.json).
## La barra de cada jugador (Player.power, 0..1) se llena jugando: moverse, defender cerca y cada acción buena.
## Con la barra llena se lanza (botón PODER o la IA sola) y dura unos segundos (Player.power_on).
## Aquí vive TODA la lógica del poder; el partido solo pregunta «¿tiene activo un poder de este tipo?».
class_name RiotPower
extends RefCounted

var game
var enabled := true
var by_name := {}
var freeze := 0.0          # segundos de pausa dramática que quedan (solo con imagen)
var used: Array = []       # [tiempo, nombre del jugador, id] para pruebas y estadísticas

static func def(cid: String) -> Dictionary:
	return Db.powers.get("list", {}).get(cid, {})

static func charge_cfg() -> Dictionary:
	return Db.powers.get("charge", {})

func setup(g) -> void:
	game = g
	by_name.clear()
	for p in game.players:
		by_name[p.name] = p
		p.power = 0.0
		p.power_on = 0.0
		p.power_prev = p.position

## ¿Tiene `p` activo un poder de este tipo?
func on(p, kind: String) -> bool:
	return enabled and p.power_on > 0.0 and str(def(p.cid).get("kind", "")) == kind

func val(p, key: String, dflt := 0.0) -> float:
	return float(def(p.cid).get(key, dflt))

func ready(p) -> bool:
	return enabled and p.power >= 1.0 and p.power_on <= 0.0 and not def(p.cid).is_empty()

func add(p, key: String, amount := 1.0) -> void:
	if not enabled or p == null or p.power_on > 0.0 or def(p.cid).is_empty():
		return
	var c := charge_cfg()
	var k: float = float(c.get(key, 0.0)) * amount
	if not p.human:
		k *= float(c.get("ai_mult", 1.0))
	if str(game.cfg.get("mode", "")) == "streetlab":
		k *= float(c.get("lab_mult", 1.0))
	k *= float(game.cfg.get("power_rate", 1.0))
	var was: bool = p.power >= 1.0
	p.power = clampf(p.power + k, 0.0, 1.0)
	if p.power >= 1.0 and not was:
		game._log("power_ready", {"p": p.name, "id": p.cid})
		if p.human and not game.headless:
			game._toast("¡PODER LISTO! · %s" % str(def(p.cid).get("name", "")), Color(str(def(p.cid).get("color", "#ffffff"))), 1.4)
			Sfx.play("perfect", -5.0, 0.8)

## Acciones del partido que cargan la barra (se llama desde Match._log).
func on_event(kind: String, info: Dictionary) -> void:
	if not enabled:
		return
	match kind:
		"score":
			var p = by_name.get(info.get("p", ""))
			if p != null and info.get("counted", true):
				add(p, "three" if int(info.get("pts", 2)) >= 3 else "score")
		"dunk":
			add(by_name.get(info.get("p", "")), "dunk")
		"steal":
			add(by_name.get(info.get("d", "")), "steal")
		"block":
			add(by_name.get(info.get("b", "")), "block")
		"ankle":
			add(by_name.get(info.get("p", "")), "ankle")
		"drib":
			add(by_name.get(info.get("p", "")), "drib")
		"gain":
			if str(info.get("how", "")) == "rebound":
				add(by_name.get(info.get("p", "")), "rebound")

## Cada paso de simulación, después de que la IA piense y antes de mover a los jugadores.
func tick(dt: float) -> void:
	if not enabled:
		return
	var live: bool = game.phase == "live"
	for p in game.players:
		var moved: float = Vector2(p.position.x - p.power_prev.x, p.position.z - p.power_prev.z).length()
		p.power_prev = p.position
		if live and p.power_on <= 0.0:
			if moved < 0.5:
				add(p, "move_m", moved)
			if p.defending and p.mark != null and p.dist_to(p.mark) < 2.5:
				add(p, "guard_s", dt)
		if p.power_on > 0.0:
			p.power_on -= dt
			if live:
				_while_on(p, dt)
			if p.power_on <= 0.0:
				end(p, "tiempo")
		elif live and ready(p):
			if p.human:
				if p.intent.power_down:
					activate(p)
			else:
				_ai_try(p)
		if p.power_go > 0.0:
			p.power_go -= dt
			if p.power_go <= 0.0 and live:
				_ai_follow(p)

func activate(p) -> bool:
	if not ready(p) or game.phase != "live":
		return false
	var d := def(p.cid)
	p.power = 0.0
	p.power_on = float(d.get("dur", 6.0))
	p.power_shots = int(d.get("shots", 1))
	p.power_hit = false
	p.energy = minf(p.energy_cap, p.energy + 0.25)
	used.append([game.sim_time, p.name, p.cid])
	game._log("power", {"p": p.name, "id": p.cid, "kind": d.get("kind", "")})
	if not game.headless:
		freeze = float(Db.powers.get("freeze", 0.5))
		var col := Color(str(d.get("color", "#ffffff")))
		if game.hud != null:
			game.hud.power_cutin(p, d)
		Sfx.play("skill_on", 0.0, 0.85)
		Sfx.play("crowd_ooh", -6.0)
		game.cam.shake(0.3)
		if game.fx != null:
			game.fx.burst("power_on", p.flat_pos() + Vector3(0, 0.9, 0), col)
			game.fx.burst("land", p.flat_pos(), col)
		game.buzz(p, 80)
	return true

func end(p, why := "") -> void:
	if p.power_on > 0.0 or why == "tiempo":
		game._log("power_end", {"p": p.name, "why": why})
	p.power_on = 0.0
	p.power_shots = 0

# ------------------------------------------------------------------ efectos mientras dura

func _while_on(p, _dt: float) -> void:
	var kind := str(def(p.cid).get("kind", ""))
	if kind == "steal":
		_steal_tick(p)
	elif kind == "wall":
		_wall_tick(p)

func _steal_tick(p) -> void:
	var h = game.ball.holder
	if h == null or h.team == p.team or game.ball.state != Ball.S.HELD or p.state in [Player.STUN, Player.CELEBRATE] or p.airborne():
		return
	if h.state in [Player.DUNK, Player.LAYUP] and h.airborne():
		return
	var dist: float = p.dist_to(h)
	var radius := val(p, "radius", 2.2)
	if not p.human:
		# la IA va a por él
		var to := Vector3(h.position.x - p.position.x, 0, h.position.z - p.position.z)
		if to.length() > 0.2:
			p.intent.move = Vector2(to.x, to.z).normalized()
			p.intent.sprint = true
	if dist > radius:
		return
	var from: Vector3 = p.position
	if bool(def(p.cid).get("blink", false)) and dist > 1.3:
		# ECLIPSE: reaparece junto al que lleva el balón, por el lado de su mano
		var side: Vector3 = h.right() * (1.0 if h.hand == "R" else -1.0)
		p.position = Court.clamp_in_court(h.position + side * 0.85)
		p.vel = Vector3.ZERO
		var look: Vector3 = h.position - p.position
		p.yaw = atan2(look.x, look.z)
		game._log("power_blink", {"p": p.name, "from": from, "to": p.position})
	_power_steal(p, h, from)

func _power_steal(p, h, from: Vector3) -> void:
	var col := Color(str(def(p.cid).get("color", "#ffffff")))
	p.stats["stl"] += 1
	h.stats["tov"] += 1
	h.cancel_to_free()
	h.stun(0.7)
	p.cancel_to_free()
	game.ball.give(p)
	game._gain(p, "steal")
	p.boost_t = maxf(p.boost_t, 1.2)
	p.power_hit = true
	game._log("steal", {"d": p.name, "h": h.name, "power": p.cid})
	game._log("power_hit", {"p": p.name, "kind": "steal", "on": h.name})
	end(p, "robo")
	if not game.headless:
		game._toast("¡%s!" % str(def(p.cid).get("name", "ROBO")), col, 1.2)
		Sfx.play("catch", 0.0, 1.5)
		Sfx.play("spin_whoosh", -3.0, 1.3)
		game.cam.shake(0.3)
		if game.fx != null:
			if from.distance_to(p.position) > 1.0:
				game.fx.burst("blink", from + Vector3(0, 1.0, 0), col)
			game.fx.burst("blink", p.flat_pos() + Vector3(0, 1.0, 0), col)
			game.fx.burst("steal", game.ball.position, col)
		game.buzz(p, 70)
		game.buzz(h, 70)

## MURALLA: salta solo al tiro, la bandeja o el mate de un rival cercano.
func _wall_tick(p) -> void:
	if p.state != Player.FREE or p.airborne() or p.has_ball:
		return
	var auto_r := val(p, "auto_r", 3.5)
	for r in game.teams[1 - p.team]:
		if not r.has_ball or p.dist_to(r) > auto_r:
			continue
		var go := false
		if r.state == Player.SHOOT and not r.st.get("released", false):
			go = r.t >= Db.ev("shoot", "takeoff") - 0.06
		elif r.state in [Player.LAYUP, Player.DUNK]:
			go = r.airborne() or r.t > 0.15
		if go:
			var to: Vector3 = r.position - p.position
			p.yaw = atan2(to.x, to.z)
			if p.dist_to(r) > 1.1:
				p.position += Vector3(to.x, 0, to.z).normalized() * minf(p.dist_to(r) - 1.0, 1.4)   # zancada al tirador
			p.begin_jump(Player.BLOCK)
			return

# ------------------------------------------------------------------ ganchos del partido

## Tiro en suspensión con un poder de tiro activo: acierto mínimo y sin presión. Devuelve la probabilidad nueva.
func shot_prob(p, prob: float, kind: String, dist: float) -> float:
	if kind != "jump" or not on(p, "shot") or dist > val(p, "range", 9.0):
		return prob
	return maxf(prob, val(p, "sure", 0.9))

## Se suelta un tiro con poder: marca el balón (sin tapón, con estela) y gasta una carga.
func on_release(p, shot: Dictionary) -> void:
	if not on(p, "shot") or float(shot.get("info", {}).get("dist", 0.0)) > val(p, "range", 9.0):
		return
	shot["power"] = p.cid
	p.power_shots -= 1
	p.power_hit = true
	game._log("power_hit", {"p": p.name, "kind": "shot", "make": shot.get("make_planned", false)})
	if not game.headless:
		Sfx.play("spin_whoosh", -2.0, 0.7)
		game.ball.set_power_trail(Color(str(def(p.cid).get("color", "#ffffff"))))
	if p.power_shots <= 0:
		end(p, "tiro")

## Canasta de un tiro con poder: celebración a lo grande.
func on_scored(shot: Dictionary) -> void:
	if not shot.has("power") or game.headless:
		return
	var d := def(str(shot["power"]))
	var col := Color(str(d.get("color", "#ffffff")))
	game._toast("¡%s!" % str(d.get("name", "")), col, 1.3)
	game.cam.shake(0.45)
	Sfx.play("crowd_ooh", -3.0)
	if game.fx != null:
		game.fx.burst("power_score", Court.rim() + Vector3(0, -0.2, 0), col)

## Mate con poder: no se tapona ni se sale, y al machacar suelta una onda que tumba a los defensores cercanos.
func dunk_on(p) -> bool:
	return on(p, "dunk")

func on_slam(p) -> void:
	if not on(p, "dunk"):
		return
	var col := Color(str(def(p.cid).get("color", "#ffffff")))
	var n := 0
	for d in game.teams[1 - p.team]:
		if d.dist_to(p) < val(p, "radius", 3.0) and not d.has_ball:
			d.cancel_to_free()
			d.lose_balance(val(p, "stun", 1.0), (d.position - p.position).normalized(), 3)
			n += 1
	p.power_hit = true
	game._log("power_hit", {"p": p.name, "kind": "dunk", "down": n})
	end(p, "mate")
	if not game.headless:
		game._toast("¡%s!" % str(def(p.cid).get("name", "")), col, 1.3)
		game.cam.shake(0.8)
		Sfx.play("slam_big", 2.0, 0.8)
		if game.fx != null:
			game.fx.burst("quake", Vector3(Court.rim().x, 0, Court.rim().z), col)
			game.fx.burst("power_score", Court.rim() + Vector3(0, -0.2, 0), col)

## Salida de un regate con RELÁMPAGO: el defensor más cercano dentro del radio cae (una vez por poder).
func on_drib_cut(p, exit_dir: Vector3) -> bool:
	if not on(p, "dribble") or p.power_hit:
		return false
	var best = null
	var bd := val(p, "radius", 2.4)
	for d in game.teams[1 - p.team]:
		if d.dist_to(p) < bd and not d.airborne() and d.state != Player.STUN:
			bd = d.dist_to(p)
			best = d
	if best == null:
		return false
	best.cancel_to_free()
	best.lose_balance(val(p, "stun", 1.2), -exit_dir, 3)
	p.power_hit = true
	game._log("ankle", {"p": p.name, "d": best.name, "move": str(p.st.get("move", "")), "grade": 3, "power": p.cid})
	game._log("power_hit", {"p": p.name, "kind": "dribble", "on": best.name})
	if not game.headless:
		var col := Color(str(def(p.cid).get("color", "#ffffff")))
		game._toast("¡%s!" % str(def(p.cid).get("name", "")), col, 1.2)
		Sfx.play("crowd_ooh", -3.0)
		game.cam.shake(0.3)
		if game.fx != null:
			game.fx.burst("blink", best.flat_pos() + Vector3(0, 0.5, 0), col)
	return true

func speed_mult(p) -> float:
	if p.power_on > 0.0 and enabled:
		return float(def(p.cid).get("speed", 1.0))
	return 1.0

## Tapón con MURALLA: alcance de la mano (m) y «siempre tapona».
func wall_on(p) -> bool:
	return on(p, "wall")

func on_block(b) -> void:
	if not on(b, "wall"):
		return
	b.power_hit = true
	game._log("power_hit", {"p": b.name, "kind": "wall"})
	if not game.headless:
		var col := Color(str(def(b.cid).get("color", "#ffffff")))
		game._toast("¡%s!" % str(def(b.cid).get("name", "")), col, 1.2)
		game.cam.shake(0.5)
		if game.fx != null:
			game.fx.burst("power_score", game.ball.position, col)

# ------------------------------------------------------------------ IA

func _rival_near(p, r: float) -> bool:
	for d in game.teams[1 - p.team]:
		if d.dist_to(p) < r:
			return true
	return false

## La IA lanza su poder cuando la jugada lo pide.
func _ai_try(p) -> void:
	if p.frozen or p.state != Player.FREE or p.airborne():
		return
	var d := def(p.cid)
	var kind := str(d.get("kind", ""))
	var h = game.ball.holder
	var need_clear: bool = game.rules.need_clear
	match kind:
		"shot":
			if p.has_ball and not need_clear and p.dist_rim() > 3.0 and p.dist_rim() < float(d.get("range", 9.0)) - 1.2:
				if activate(p):
					p.power_go = 0.3
		"dunk":
			if p.has_ball and not need_clear and p.dist_rim() < float(d.get("reach", 4.5)) - 0.4 and p.dist_rim() > 1.2:
				if activate(p):
					p.power_go = 0.05
		"dribble":
			if p.has_ball and _rival_near(p, float(d.get("radius", 2.4)) - 0.4) and p.dist_rim() < 9.0:
				if activate(p):
					p.power_go = 0.1
		"steal":
			if h != null and h.team != p.team and game.ball.state == Ball.S.HELD and p.dist_to(h) < float(d.get("radius", 2.2)) + (0.0 if bool(d.get("blink", false)) else 2.0):
				activate(p)
		"wall":
			if h != null and h.team != p.team and h.dist_rim() < 6.0 and p.dist_to(h) < float(d.get("auto_r", 3.5)) + 1.0:
				activate(p)

## Un instante después de lanzarlo, la IA hace la jugada del poder (tirar, machacar, regatear).
func _ai_follow(p) -> void:
	if p.human or p.power_on <= 0.0 or not p.has_ball or p.state != Player.FREE:
		return
	match str(def(p.cid).get("kind", "")):
		"shot", "dunk":
			p.begin_shot()
		"dribble":
			p.begin_dribble(p.pick_dribble(Vector2.ZERO))
