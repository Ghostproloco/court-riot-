## Controlador del partido. Orden de cada paso físico (60 Hz):
##   entradas (humano / IA) -> jugadores -> separación -> balón -> recogidas -> reglas.
## Todas las tiradas usan `rng` (semilla conocida) para poder reproducir un partido.
class_name Match
extends Node3D

signal finished(result: Dictionary)

const TEAM_NAMES := ["RIOT", "BLOCK 7"]

var cfg := {}
var headless := false
var training := false
var rng := Rng.new(1)
var rules := MatchRules.new()
var ball: Ball
var players: Array = []
var teams := [[], []]
var controlled = null
var human_input: HumanInput
var ai := []
var cam: GameCamera
var hud: Hud
var touch: TouchControls
var world: Node3D

var phase := "pre"           # pre | check | live | dead | over
var phase_t := 0.0
var next_team := 0
var last_pass := {}          # {passer, time} para asistencias
var last_shot := {}
var sim_time := 0.0
var paused := false
var log_events: Array = []   # para pruebas y depuración
var invariant_errors: Array = []

func configure(c: Dictionary) -> void:
	cfg = c

func _ready() -> void:
	headless = cfg.get("headless", false)
	training = cfg.get("mode", "match") == "training"
	rng.reseed(int(cfg.get("seed", Time.get_ticks_usec() & 0x7fffffff)))
	var diff: String = cfg.get("difficulty", "normal")
	rules.setup({"target": cfg.get("target", Db.rules["target_score"]), "time_limit": float(cfg.get("minutes", 3)) * 60.0,
		"shot_clock": Db.rules["shot_clock"], "training": training, "first": 0})
	rules.event.connect(_on_rule)
	if not headless:
		world = CourtWorld.new()
		add_child(world)
	ball = Ball.new()
	ball.name = "Ball"
	add_child(ball)
	if not headless:
		ball.build_visual()
	ball.scored.connect(_on_scored)
	ball.out_of_bounds.connect(_on_out)
	ball.pass_arrived.connect(_on_pass_arrived)
	ball.rim_hit.connect(func(s): rules.rim_touched(); if not headless: Sfx.play("rim", -4.0 + minf(s, 6.0), 0.9 + rng.f() * 0.2))
	ball.board_hit.connect(func(s): if not headless: Sfx.play("board", -6.0 + minf(s, 6.0)))
	ball.floor_bounce.connect(func(s): if not headless: Sfx.play("bounce", -12.0 + minf(s * 2.0, 10.0)))
	var mine: String = cfg.get("human", "kai")
	var roster0: Array = [mine]
	for c in ["kai", "nova", "rocco"]:
		if c != mine:
			roster0.append(c)
	var roster1: Array = ["kai", "nova", "rocco"]
	if training:
		roster0 = [mine]
		roster1 = []
	for i in roster0.size():
		_spawn(0, i, roster0[i])
	for i in roster1.size():
		_spawn(1, i, roster1[i])
	ai = [TeamAI.new(self, 0, diff), TeamAI.new(self, 1, diff)]
	human_input = HumanInput.new()
	if not cfg.get("ai_only", false):
		controlled = teams[0][0]
		controlled.human = true
	if not headless:
		cam = GameCamera.new()
		add_child(cam)
		cam.game = self
		cam.current = true
		hud = Hud.new()
		add_child(hud)
		hud.setup(self)
		touch = TouchControls.new()
		add_child(touch)
		touch.setup(self)
		Sfx.crowd_on(true)
	_start_check(0, true)

func _spawn(team: int, slot: int, cid: String) -> void:
	var p := Player.new()
	p.setup(self, team, slot, cid)
	add_child(p)
	players.append(p)
	teams[team].append(p)
	if not headless:
		var v := PlayerVisual.new()
		p.add_child(v)
		v.setup(p)
		p.visual = v

# ------------------------------------------------------------------ bucle

func _physics_process(dt: float) -> void:
	if paused or phase == "over":
		return
	step(dt)

func step(dt: float) -> void:
	sim_time += dt
	phase_t += dt
	for p in players:
		p.intent.clear()
	if controlled != null and not headless:
		human_input.fill(controlled.intent, self)
		if controlled.intent.switch_down:
			switch_player()
	if phase in ["live", "check"]:
		ai[0].think(dt)
		ai[1].think(dt)
	if phase == "check":
		for p in players:
			if not p.human:
				p.intent.clear()
		if phase_t > 0.9 or (controlled != null and controlled.has_ball and (controlled.intent.move.length() > 0.2 or controlled.intent.shoot_down or controlled.intent.pass_down)):
			phase = "live"
			phase_t = 0.0
			rules.running = true
			_toast("¡A JUGAR!", Color("#f2ede4"), 0.6)
	if phase == "dead" or phase == "pre":
		for p in players:
			if p.state != Player.CELEBRATE:
				p.intent.clear()
	for p in players:
		p.step(dt)
	_separate()
	ball.step(dt)
	if phase == "live":
		_auto_pickup()
		_check_clear()
		rules.tick(dt)
	elif phase == "dead" and phase_t >= float(Db.rules.get("dead_ball_pause", 1.6)):
		_start_check(next_team, false)
	_check_invariants()

func _process(dt: float) -> void:
	if headless:
		return
	for p in players:
		p.visual.update(dt)
		p.visual.set_controlled(p == controlled)
	if ball.state == Ball.S.HELD and ball.holder != null and ball.holder.visual != null:
		ball.visual_pos = ball.holder.visual.ball_visual()
		ball.use_visual_override = true
	else:
		ball.use_visual_override = false
	ball.update_visual(dt)

# ------------------------------------------------------------------ saques y fases

func _start_check(team: int, first: bool) -> void:
	phase = "check"
	phase_t = 0.0
	rules.running = false
	rules.change_possession(team, false)
	rules.need_clear = false
	rules.reset_shot_clock()
	var off: Array = teams[team]
	var dfn: Array = teams[1 - team]
	if off.is_empty():
		return
	var spots := [Vector3(0, 0, Court.check_spot().z), Vector3(-5.3, 0, 4.0), Vector3(5.3, 0, 4.0)]
	var handler = off[0]
	for p in off:
		if p.cid == "kai":
			handler = p
	if team == 0 and controlled != null and controlled.team == 0 and training:
		handler = controlled
	var order := [handler]
	for p in off:
		if p != handler:
			order.append(p)
	for i in order.size():
		var p = order[i]
		var s: Vector3 = spots[i]
		if p.cid == "rocco" and i > 0:
			s = Vector3(signf(s.x) * 2.9, 0, 1.4)
		_place(p, s)
	for d in dfn:
		var m = ai[1 - team].pick_mark_for(d, off)
		var mp: Vector3 = m.position if m != null else Vector3(0, 0, 6)
		var to_rim := (Court.rim() - mp)
		to_rim.y = 0
		_place(d, mp + to_rim.normalized() * 1.5)
	ai[0].on_possession(team)
	ai[1].on_possession(team)
	ball.give(handler)
	handler.hand = "R"
	if team == 0 and controlled != null:
		_control(handler)
	elif controlled != null:
		_control(_nearest(teams[0], handler.position))
	if hud != null:
		hud.banner("CHECK BALL" if not first else "COURT RIOT · BLOCK 7", 0.9)
	if not headless and not first:
		Sfx.play("whistle", -8.0)

func _place(p, pos: Vector3) -> void:
	p.position = pos
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	p.air = 0.0
	var to_rim := Court.rim() - pos
	p.yaw = atan2(to_rim.x, to_rim.z)
	if p.team != rules.possession:
		p.yaw += PI

func _dead(next: int) -> void:
	phase = "dead"
	phase_t = 0.0
	next_team = next
	rules.running = false

# ------------------------------------------------------------------ control humano

func _control(p) -> void:
	if controlled != null:
		controlled.human = false
	controlled = p
	if p != null:
		p.human = true

func switch_player() -> void:
	if controlled == null:
		return
	var team: Array = teams[controlled.team]
	if controlled.has_ball:
		return
	var target: Vector3 = ball.position
	var best = null
	var bd := 1e9
	for p in team:
		if p == controlled:
			continue
		var d := Vector2(p.position.x - target.x, p.position.z - target.z).length()
		if d < bd:
			bd = d
			best = p
	if best != null:
		_control(best)
		if not headless:
			Sfx.play("ui_click", -10.0)

func _nearest(list: Array, pos: Vector3):
	var best = null
	var bd := 1e9
	for p in list:
		var d := Vector2(p.position.x - pos.x, p.position.z - pos.z).length()
		if d < bd:
			bd = d
			best = p
	return best

# ------------------------------------------------------------------ colisiones entre jugadores

func _separate() -> void:
	for i in players.size():
		for j in range(i + 1, players.size()):
			var a = players[i]
			var b = players[j]
			var d := Vector2(b.position.x - a.position.x, b.position.z - a.position.z)
			var min_d := Player.RADIUS * 2.0
			var l := d.length()
			if l < min_d:
				var n := d / l if l > 0.001 else Vector2(1, 0)
				var push := (min_d - l)
				# el más fuerte desplaza más (sin lanzar a nadie por los aires)
				var sa: float = a.a("strength") + (0.3 if a.airborne() else 0.0)
				var sb: float = b.a("strength") + (0.3 if b.airborne() else 0.0)
				var wa := sb / (sa + sb)
				a.position -= Vector3(n.x, 0, n.y) * push * wa
				b.position += Vector3(n.x, 0, n.y) * push * (1.0 - wa)
				var va: Vector2 = Vector2(a.vel.x, a.vel.z)
				var vb: Vector2 = Vector2(b.vel.x, b.vel.z)
				var rel := (vb - va).dot(n)
				if rel < 0.0:
					a.vel += Vector3(n.x, 0, n.y) * rel * wa
					b.vel -= Vector3(n.x, 0, n.y) * rel * (1.0 - wa)

# ------------------------------------------------------------------ tiro

func on_shot_start(p) -> void:
	_log("shot_start", {"p": p.name})

## Presión defensiva sobre un tirador: 0 (solo) .. 1 (encima con la mano arriba).
func contest(shooter) -> float:
	var c := 0.0
	for d in teams[1 - shooter.team]:
		var dist: float = shooter.dist_to(d)
		var to_d: Vector3 = (d.position - shooter.position)
		to_d.y = 0
		var to_rim : Vector3 = (Court.rim() - shooter.position)
		to_rim.y = 0
		var front := to_d.normalized().dot(to_rim.normalized()) if to_d.length() > 0.01 else 1.0
		var k := clampf((1.9 - dist) / 1.3, 0.0, 1.0) * clampf(0.45 + 0.55 * front, 0.0, 1.0)
		if d.state in [Player.BLOCK, Player.REBOUND] and d.airborne():
			k *= 1.35
		k *= 0.85 + 0.3 * (d.H - shooter.H + 0.1) / 0.3 if d.H > shooter.H else 0.85
		c = maxf(c, clampf(k, 0.0, 1.0))
	return c

## Modelo de tiro (docs/GAMEPLAY.md). Devuelve la probabilidad y el desglose para depurar.
func shot_chance(p, timing: float, speed0: float, kind := "jump") -> Dictionary:
	var d: float = p.dist_rim()
	var three := Court.is_three(p.position)
	var base := 0.0
	if kind != "jump":
		base = 0.58 + 0.34 * p.a("finish")
	elif d < 2.2:
		base = 0.52 + 0.36 * p.a("finish")
	elif three:
		base = 0.16 + 0.42 * p.a("three") - 0.06 * maxf(0.0, d - 7.4)
	else:
		base = 0.27 + 0.43 * p.a("mid") - 0.018 * (d - 2.2)
	var c := contest(p)
	var perfect_w := 0.035 + (0.015 if p.cid == "nova" else 0.0)
	var tq := "late" if timing > 0 else "early"
	var tm := 0.6
	var at := absf(timing)
	if kind != "jump":
		tq = "auto"
		tm = 1.0
	elif at <= perfect_w:
		tq = "perfect"
		tm = 1.35
	elif at <= 0.09:
		tq = "good"
		tm = 1.0
	elif at > 0.18:
		tm = 0.3
	var fatigue : float = 0.85 + 0.15 * p.energy
	var balance := 0.85 if speed0 > 3.0 and kind == "jump" else 1.0
	var spec := 1.0
	if p.cid == "nova" and three and c < 0.3:
		spec = 1.08
	if p.cid == "rocco" and d < 2.4:
		spec = 1.06
	var prob : float = base * tm * (1.0 - 0.55 * c) * fatigue * balance * spec
	# Reglas explícitas del tiro perfecto:
	#  - perfecto y presión < 0,35: entra siempre ("verde").
	#  - perfecto con mucha presión (>= 0,85): como mucho 35 %.
	var auto := false
	if tq == "perfect" and c < 0.35:
		prob = 1.0
		auto = true
	elif c >= 0.85:
		prob = minf(prob, 0.35)
	prob = clampf(prob, 0.02, 1.0 if auto else 0.97)
	return {"p": prob, "base": base, "timing": tq, "contest": c, "fatigue": fatigue, "balance": balance, "three": three, "dist": d}

func release_shot(p, timing: float, speed0: float) -> void:
	if ball.holder != p:
		return
	var info := shot_chance(p, timing, speed0)
	var make := rng.f() < float(info["p"])
	var from: Vector3 = p.flat_pos() + p.forward() * 0.28 + Vector3.UP * (p.H * 1.2 + p.air)
	_launch(p, from, make, info, 1.1 + 0.09 * float(info["dist"]))
	if hud != null and p.team == 0:
		hud.shot_feedback(info["timing"], make)
	if not headless and info["timing"] == "perfect":
		Sfx.play("perfect", -6.0)

func release_layup(p) -> void:
	if ball.holder != p:
		return
	var info := shot_chance(p, 0.0, 0.0, "layup")
	var make := rng.f() < float(info["p"])
	var from: Vector3 = p.flat_pos() + p.forward() * 0.3 + Vector3.UP * (p.H * 1.28 + p.air)
	_launch(p, from, make, info, 0.45)

func _launch(p, from: Vector3, make: bool, info: Dictionary, arc: float) -> void:
	var rim := Court.rim()
	var target := rim + Vector3(0, 0.0, 0.0)
	if make:
		var jitter := Vector3(rng.range_f(-0.04, 0.04), 0, rng.range_f(-0.04, 0.06))
		target = rim + jitter
	else:
		# falla: apunta al hierro (delante, detrás o a un lado) para que rebote de verdad
		var ang := rng.range_f(0, TAU)
		var off := Vector3(cos(ang), 0, sin(ang)) * (Court.rim_radius() + rng.range_f(0.02, 0.12))
		target = rim + off + Vector3(0, 0.03, 0)
	var three: bool = info["three"]
	var shot := {"shooter": p, "team": p.team, "points": 3 if three else 2, "cleared": not rules.need_clear,
		"make_planned": make, "info": info, "t": sim_time}
	p.stats["fga"] += 1
	if training:
		Save.data["training"]["attempts"] += 1
	if three:
		p.stats["tpa"] += 1
	ball.launch_shot(from, target, arc, shot)
	rules.shot_released()
	last_shot = shot
	_log("shot", {"p": p.name, "make": make, "prob": info["p"], "timing": info["timing"], "contest": info["contest"]})
	if not headless:
		Sfx.play("whoosh", -14.0)

func dunk_slam(p) -> void:
	if ball.holder != p:
		return
	# un defensor en el aire junto al aro puede taponar el mate
	for d in teams[1 - p.team]:
		if d.state == Player.BLOCK and d.airborne() and d.dist_to(p) < 1.3:
			var chance : float = 0.15 + 0.4 * d.a("block") - 0.25 * p.a("strength") - 0.15 * p.a("dunk")
			if rng.f() < chance:
				_blocked(d, p)
				p.st["blocked"] = true
				return
	var rim := Court.rim()
	var shot := {"shooter": p, "team": p.team, "points": 2, "cleared": not rules.need_clear, "make_planned": true,
		"info": {"timing": "dunk"}, "t": sim_time, "dunk": true}
	p.stats["fga"] += 1
	if training:
		Save.data["training"]["attempts"] += 1
	ball.launch_shot(rim + Vector3(0, 0.3, 0.02), rim + Vector3(0, -0.5, 0.02), 0.05, shot)
	ball.vel = Vector3(0, -6.0, 0)
	rules.shot_released()
	last_shot = shot
	if not headless:
		Sfx.play("slam", 0.0)
		cam.shake(0.35)
		p.visual.flash_t = 0.25
	_log("dunk", {"p": p.name})

func lane_open(p, width: float) -> bool:
	var a := Vector2(p.position.x, p.position.z)
	var b := Vector2(0, 0)
	for d in teams[1 - p.team]:
		var q := Vector2(d.position.x, d.position.z)
		var ab := b - a
		var u := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if (a + ab * u).distance_to(q) < width and u > 0.05:
			return false
	return true

# ------------------------------------------------------------------ pase

func request_pass(p, target = null) -> void:
	if target == null:
		target = choose_pass_target(p, p.intent.pass_dir if p.intent.pass_dir.length() > 0.3 else p.intent.move)
	if target == null:
		return
	p.begin_pass(target)

func choose_pass_target(p, dir: Vector2):
	var best = null
	var best_s := -1e9
	for m in teams[p.team]:
		if m == p:
			continue
		var to := Vector2(m.position.x - p.position.x, m.position.z - p.position.z)
		var s := 0.0
		if dir.length() > 0.3:
			s = to.normalized().dot(dir.normalized()) * 3.0
		s += openness(m) * 0.6 - to.length() * 0.05
		if s > best_s:
			best_s = s
			best = m
	return best

## Distancia al defensor más cercano (cuánto de solo está).
func openness(p) -> float:
	var best := 9.0
	for d in teams[1 - p.team]:
		best = minf(best, p.dist_to(d))
	return best

func release_pass(p, target) -> void:
	if ball.holder != p or target == null:
		return
	var from: Vector3 = p.flat_pos() + p.forward() * 0.4 + Vector3.UP * (p.H * 0.7)
	var dist: float = p.dist_to(target)
	var speed := lerpf(10.5, 15.0, p.a("passing"))
	var T := clampf(dist / speed, 0.18, 1.1)
	var to: Vector3 = target.flat_pos() + target.vel * T * 0.7 + Vector3.UP * (target.H * 0.68)
	# intercepción: se decide al lanzar, con la RNG del partido
	var interceptor = null
	for d in teams[1 - p.team]:
		if d.busy() and d.state != Player.STEAL:
			continue
		var a2 := Vector2(from.x, from.z)
		var b2 := Vector2(to.x, to.z)
		var q := Vector2(d.position.x, d.position.z)
		var ab := b2 - a2
		var u := clampf((q - a2).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if u < 0.15 or u > 0.92:
			continue
		var miss := (a2 + ab * u).distance_to(q)
		var reach : float = 0.55 + 0.4 * d.a("steal")
		if miss < reach:
			var chance : float = (0.3 + 0.45 * d.a("steal") - 0.3 * p.a("passing")) * (1.0 - miss / reach)
			if p.cid == "kai":
				chance *= 0.75
			if rng.f() < chance:
				interceptor = d
				to = d.flat_pos() + Vector3.UP * (d.H * 0.68)
				T *= u
				break
	last_pass = {"passer": p, "t": sim_time, "to": target}
	ball.launch_pass(from, to, interceptor if interceptor != null else target, T, 0.15 + dist * 0.02, p)
	if not headless:
		Sfx.play("whoosh", -12.0, 1.2)
	_log("pass", {"p": p.name, "to": target.name, "intercept": interceptor != null})

func _on_pass_arrived(target) -> void:
	if target != null and ball.state == Ball.S.PASS and target.dist_to_point(ball.position) < 1.4 and not target.state in [Player.DUNK, Player.STUN]:
		var intercepted: bool = target.team != ball.last_touch_team
		ball.give(target)
		target.begin_catch()
		if not headless:
			Sfx.play("catch", -6.0)
		_gain(target, "steal" if intercepted else "pass")
		if intercepted:
			target.stats["stl"] += 1
			_toast("¡INTERCEPTADO!", Color("#16c6d8"))
	else:
		ball.make_loose(ball.position, ball.vel * 0.5, ball.last_touch_team)

func call_for_ball(p) -> void:
	ai[p.team].call_for_ball(p)

# ------------------------------------------------------------------ defensa

## -1: no hay a quién robar todavía; 0: falla; 1: roba.
func try_steal(d) -> int:
	var h = ball.holder
	if h == null or h.team == d.team or ball.state != Ball.S.HELD:
		return -1
	var to := Vector2(h.position.x - d.position.x, h.position.z - d.position.z)
	if to.length() > 1.45:
		return -1
	var fwd := Vector2(sin(d.yaw), cos(d.yaw))
	if to.normalized().dot(fwd) < 0.3:
		return -1
	# lado del bote: si la mano del balón está hacia el defensor es más fácil
	var hand_side: Vector3 = h.right() * (1.0 if h.hand == "R" else -1.0)
	var exposed := Vector2(hand_side.x, hand_side.z).dot(-to.normalized()) > 0.2
	var chance : float = 0.16 + 0.32 * d.a("steal") - 0.24 * h.a("handling") + (0.12 if exposed else -0.05)
	if h.state in [Player.SHOOT, Player.PASS]:
		chance += 0.1
	if h.state == Player.CROSS:
		chance -= 0.1
	chance = clampf(chance, 0.03, 0.6)
	if rng.f() < chance:
		var dir := Vector3(-to.x, 0, -to.y).normalized()
		ball.make_loose(h.ball_anchor(), dir * 2.2 + Vector3.UP * 1.6, d.team)
		d.stats["stl"] += 1
		h.stun(0.25)
		_toast("¡ROBO!", Color("#16c6d8"))
		_log("steal", {"d": d.name, "h": h.name})
		if not headless:
			Sfx.play("catch", -4.0, 1.3)
		return 1
	return 0

func try_block(b) -> bool:
	var reach: Vector3 = b.reach_point()
	# tiro en vuelo
	if ball.state == Ball.S.SHOT and ball.shot.get("live", false) and ball.last_touch_team != b.team:
		var rim := Court.rim()
		var near_rim := Vector2(ball.position.x - rim.x, ball.position.z - rim.z).length() < 1.0
		if ball.position.distance_to(reach) < 0.75:
			if ball.vel.y < -0.3 and near_rim and ball.position.y > rim.y:
				# interferencia: el balón ya bajaba hacia el aro -> canasta concedida
				var s: Dictionary = ball.shot
				ball.kill()
				_toast("INTERFERENCIA", Color("#ff6a1a"))
				_on_scored(s)
				return true
			# Tapón limpio: solo justo después de soltar (0,35 s) y con la mano cerca del balón.
			# La probabilidad baja con la distancia mano-balón; el salto mal medido casi nunca tapona.
			if ball.air_time < 0.35 and ball.position.distance_to(reach) < 0.6:
				var shooter = ball.shot["shooter"]
				var closeness: float = 1.0 - ball.position.distance_to(reach) / 0.6
				var chance : float = (0.12 + 0.38 * b.a("block") + (b.H - shooter.H) * 0.4) * (0.4 + 0.6 * closeness)
				if rng.f() < clampf(chance, 0.03, 0.65):
					_blocked(b, shooter)
					return true
	# bandeja o mate antes de soltar
	var h = ball.holder
	if h != null and h.team != b.team and h.state in [Player.LAYUP, Player.DUNK] and b.airborne():
		if b.dist_to(h) < 1.35 and reach.y > ball.position.y - 0.35:
			var chance2 : float = 0.1 + 0.35 * b.a("block") - 0.25 * h.a("strength") + (b.H - h.H) * 0.4
			if rng.f() < clampf(chance2, 0.03, 0.6):
				if h.state == Player.DUNK:
					h.st["blocked"] = true
				else:
					h.st["released"] = true
				_blocked(b, h)
				return true
	return false

func _blocked(b, shooter) -> void:
	var away := (ball.position - Court.rim())
	away.y = 0
	var dir := away.normalized() if away.length() > 0.1 else Vector3(0, 0, 1)
	ball.make_loose(ball.position, dir * 4.0 + Vector3(rng.range_f(-1.5, 1.5), 1.0, 0), b.team)
	b.stats["blk"] += 1
	_toast("¡TAPÓN!", Color("#16c6d8"))
	_log("block", {"b": b.name, "s": shooter.name})
	if not headless:
		Sfx.play("board", 0.0, 1.4)
		cam.shake(0.2)

## Recoger el balón libre. `high`: salto de rebote (más alcance).
func try_grab(p, high: bool) -> bool:
	if not ball.is_free():
		return false
	if ball.state == Ball.S.SHOT and ball.shot.get("live", false):
		var rim := Court.rim()
		var horiz := Vector2(ball.position.x - rim.x, ball.position.z - rim.z).length()
		if not ball.shot.get("touched_rim", false) and ball.vel.y > -0.5:
			return false
		if horiz < Court.rim_radius() + 0.2 and ball.position.y > rim.y - 0.3:
			return false
	var reach: Vector3 = p.reach_point()
	var r : float = 0.55 + (0.25 * p.a("rebound") if high else 0.0)
	if ball.position.distance_to(reach) < r or (not high and _low_reach(p)):
		var was_shot := not ball.shot.is_empty()
		var shooter_team: int = int(ball.shot.get("team", -1))
		ball.give(p)
		if was_shot:
			p.stats["reb"] += 1
			if not headless and high:
				Sfx.play("catch", -4.0)
		_gain(p, "rebound" if was_shot else "loose", shooter_team)
		return true
	return false

func _low_reach(p) -> bool:
	var horiz := Vector2(ball.position.x - p.position.x, ball.position.z - p.position.z).length()
	return horiz < 0.62 and ball.position.y < p.H * 0.8 + p.air

func _auto_pickup() -> void:
	if not ball.is_free():
		return
	var best = null
	var bd := 1e9
	for p in players:
		if p.state in [Player.STUN, Player.DUNK, Player.CELEBRATE]:
			continue
		if _low_reach(p):
			var d : float = Vector2(ball.position.x - p.position.x, ball.position.z - p.position.z).length() - p.a("rebound") * 0.2
			if d < bd:
				bd = d
				best = p
	if best != null:
		try_grab(best, false)

## Alguien gana el balón: posesión, regla de sacar el balón y control del humano.
func _gain(p, how: String, shooter_team := -1) -> void:
	var prev := rules.possession
	if p.team != prev:
		rules.change_possession(p.team, true)
		if not headless and rules.need_clear and p.team == 0:
			_toast("SACA EL BALÓN DE LA LÍNEA DE 3", Color("#ff6a1a"), 1.6)
	else:
		rules.reset_shot_clock()
	ai[0].on_possession(p.team)
	ai[1].on_possession(p.team)
	if controlled != null:
		if p.team == controlled.team:
			_control(p)
		elif p.team != prev:
			_control(_nearest(teams[controlled.team], p.position))
	_log("gain", {"p": p.name, "how": how})

func _check_clear() -> void:
	if rules.need_clear and ball.holder != null and ball.holder.team == rules.possession:
		if Court.outside_arc(ball.holder.position):
			rules.cleared()

func on_crossover(p) -> void:
	# un defensor justo delante puede perder el paso ("tobillos rotos")
	for d in teams[1 - p.team]:
		if d.dist_to(p) < 1.6 and not d.busy():
			var chance : float = 0.1 + 0.35 * p.a("handling") - 0.3 * d.a("steal")
			if rng.f() < chance:
				d.stun(0.45)
				_toast("¡CAMBIO DE MANO!", Color("#f2ede4"), 0.8)
	if not headless:
		Sfx.play("squeak1" if rng.f() < 0.5 else "squeak2", -10.0)

# ------------------------------------------------------------------ eventos de reglas y balón

func _on_scored(shot: Dictionary) -> void:
	var p = shot["shooter"]
	var team: int = shot["team"]
	var pts: int = shot["points"]
	var res := rules.basket(team, pts, shot.get("cleared", true))
	if ball.state != Ball.S.DEAD and not training:
		ball.state = Ball.S.DEAD
	if res["counted"]:
		p.stats["pts"] += pts
		p.stats["fgm"] += 1
		if pts == 3:
			p.stats["tpm"] += 1
		if not last_pass.is_empty() and last_pass["passer"].team == team and last_pass["passer"] != p and sim_time - last_pass["t"] < 5.0:
			last_pass["passer"].stats["ast"] += 1
		last_pass = {}
		var txt := "+%d %s" % [pts, Db.chars[p.cid]["name"]]
		if shot.get("dunk", false):
			txt = "¡MATE! " + txt
		_toast(txt, Color("#ff6a1a") if team == 0 else Color("#16c6d8"), 1.2)
		if not headless:
			Sfx.play("swish", -2.0)
			Sfx.play("cheer", -6.0 if team == 0 else -12.0)
			if world != null:
				world.crowd_hype(1.0)
		if training:
			Save.data["training"]["makes"] += 1
			ball.state = Ball.S.LOOSE
			return
		if p.state == Player.FREE:
			p.celebrate()
	else:
		_toast("NO VALE: HABÍA QUE SACAR EL BALÓN", Color("#ff6a1a"), 1.6)
	_log("score", {"p": p.name, "pts": pts, "counted": res["counted"], "score": rules.score.duplicate()})
	if not rules.over:
		_dead(rules.possession)

func _on_out(last_team: int) -> void:
	if phase != "live":
		return
	if training:
		ball.make_loose(Vector3(0, 1, 6), Vector3.ZERO, -1)
		ball.state = Ball.S.LOOSE
		return
	var next := 1 - last_team if last_team >= 0 else 1 - rules.possession
	_toast("FUERA", Color("#f2ede4"), 0.9)
	if not headless:
		Sfx.play("whistle", -6.0)
	_log("out", {"last": last_team})
	_dead(next)

func _on_rule(kind: String, info: Dictionary) -> void:
	match kind:
		"shot_clock":
			_toast("¡POSESIÓN AGOTADA!", Color("#ff6a1a"), 1.2)
			if not headless:
				Sfx.play("buzzer", -4.0)
			ball.kill()
			_dead(1 - info["team"])
		"overtime":
			_toast("PRÓRROGA: GANA LA SIGUIENTE CANASTA", Color("#16c6d8"), 2.0)
			if not headless:
				Sfx.play("buzzer", -4.0)
			ball.kill()
			_dead(1 - rules.possession)
		"game_over":
			phase = "over"
			if not headless:
				Sfx.play("buzzer", -2.0)
			_finish()
		"cleared":
			if info["team"] == 0 and not headless:
				_toast("¡LISTO! YA PUEDES ANOTAR", Color("#16c6d8"), 0.9)
	_log("rule", {"kind": kind})

func _finish() -> void:
	var result := {"score": rules.score.duplicate(), "winner": rules.winner, "players": []}
	for p in players:
		result["players"].append({"cid": p.cid, "team": p.team, "stats": p.stats.duplicate(), "human": p == controlled})
	_log("finish", result)
	finished.emit(result)
	if hud != null:
		hud.show_results(result)

func _toast(text: String, color := Color.WHITE, dur := 1.0) -> void:
	if hud != null:
		hud.toast(text, color, dur)

func _log(kind: String, info: Dictionary) -> void:
	log_events.append([snappedf(sim_time, 0.01), kind, info])
	if log_events.size() > 4000:
		log_events.pop_front()

# ------------------------------------------------------------------ invariantes (pruebas)

func _check_invariants() -> void:
	var holders := 0
	for p in players:
		if p.has_ball:
			holders += 1
			if ball.holder != p:
				invariant_errors.append("%0.2f %s cree tener el balón" % [sim_time, p.name])
	if holders > 1:
		invariant_errors.append("%0.2f dos poseedores" % sim_time)
	if ball.state == Ball.S.HELD and ball.holder == null:
		invariant_errors.append("%0.2f HELD sin poseedor" % sim_time)
	if not is_finite(ball.position.x) or not is_finite(ball.position.y) or ball.position.y < -0.5 or ball.position.length() > 80.0:
		invariant_errors.append("%0.2f balón fuera del mundo %s" % [sim_time, ball.position])
		ball.make_loose(Vector3(0, 2, 5), Vector3.ZERO, -1)
