## Caza de errores (no es parte del juego): muchos partidos solo de IA con todos los formatos, dificultades y
## personajes, vigilando lo que no debería pasar nunca. Imprime cada problema con la semilla para repetirlo.
##   godot --headless --path game res://tools/soak.tscn -- [--n=60] [--minutes=3]
## Vigila: invariantes del partido, partido que no termina, jugador en un mismo estado (no libre) más de 6 s,
## fase muerta/saque atascada, jugador fuera del mundo o con posición no finita, energía fuera de 0..1,
## mismo poseedor más de 25 s en juego, balón quieto en el suelo más de 8 s, y marcador ≠ suma de puntos.
extends Node

const DT := 1.0 / 60.0
var problems := []

func _ready() -> void:
	var n := 60
	var minutes := 3.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
		if a.begins_with("--minutes="): minutes = float(a.substr(10))
	var cids := ["kai", "rocco", "nova", "ghost", "brick"]
	var t0 := Time.get_ticks_msec()
	var states := {}
	if "--monkey" in OS.get_cmdline_user_args():
		await _monkey_all(n, states)
		print("estados vistos: ", states)
		print("RESULTADO: %d problemas (%.0f s)" % [problems.size(), (Time.get_ticks_msec() - t0) / 1000.0])
		get_tree().quit(1 if problems.size() > 0 else 0)
		return
	for k in n:
		var seed := 5000 + k
		var cfg := {"mode": "match", "headless": true, "ai_only": true, "seed": seed, "minutes": minutes, "target": 21,
			"difficulty": ["easy", "normal", "hard"][k % 3], "human": cids[k % 5], "format": [3, 2, 1][(k / 3) % 3]}
		var r := _one(cfg, states)
		print("partido %2d semilla %d formato %d %-6s %-6s → %s %s  %.0f s  %s" % [k, seed, cfg["format"], cfg["difficulty"],
			cfg["human"], r["phase"], str(r["score"]), r["t"], "bien" if r["bad"] == 0 else "%d PROBLEMAS" % r["bad"]])
	print("estados vistos: ", states)
	print("RESULTADO: %d problemas en %d partidos (%.0f s)" % [problems.size(), n, (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit(1 if problems.size() > 0 else 0)

func _bad(cfg: Dictionary, m, what: String) -> void:
	problems.append([cfg["seed"], what])
	print("  PROBLEMA semilla %d t=%.2f: %s" % [cfg["seed"], m.sim_time, what])

## «Mono»: un jugador humano que pulsa botones y mueve el joystick al azar (toques cortos y largos), en
## partidos, en todos los desafíos de la carrera y en todos los entrenamientos.
func _monkey_all(n: int, states: Dictionary) -> void:
	var base := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--base="): base = int(a.substr(7))
	var bk: Dictionary = Save.data.duplicate(true)
	var cfgs := []
	var cids := ["kai", "rocco", "nova", "ghost", "brick"]
	for k in n:
		cfgs.append({"mode": "match", "headless": true, "drive_input": true, "seed": 7000 + base + k, "minutes": 2.0, "target": 21,
			"difficulty": ["easy", "normal", "hard"][k % 3], "human": cids[k % 5], "format": [3, 2, 1][(k / 3) % 3], "control": "single"})
	for c in Db.career_doc.get("challenges", []):
		var cc: Dictionary = Career.match_cfg(str(c["id"]))
		cc["headless"] = true
		cc["drive_input"] = true
		cc["seed"] = 7700 + base + cfgs.size()
		if not cc.has("minutes"):
			cc["minutes"] = 3.0     # (v0.21) concursos de la historia
		cfgs.append(cc)
	for d in Db.drills_doc.get("list", []):
		cfgs.append({"mode": "drill", "drill": str(d["id"]), "headless": true, "drive_input": true, "human": "kai",
			"seed": 7900 + base + cfgs.size(), "minutes": 3.0, "format": 3})
	# (v0.20) STREET LAB (4 situaciones con defensores distintos) y CUSTOM MATCH con reglas cambiadas
	var defs := ["none", "dummy", "normal", "hard"]
	var sits := ["top", "wing", "post", "break"]
	for k in 4:
		var lc: Dictionary = Modes.lab_cfg(cids[k % 5], [], 1 + k % 3, defs[k], sits[k], k % 2 == 0)
		lc.merge({"headless": true, "drive_input": true, "seed": 8100 + base + k, "minutes": 3.0}, true)
		cfgs.append(lc)
	for k in 3:
		var cc: Dictionary = Modes.custom_cfg({"format": [1, 2, 3][k], "court": ["block7", "pier9", "skyline"][k],
			"ai": 0.5, "style": ["", "dunkers", "shooters"][k], "scoring": ["12", "24", "23"][k], "dunk": [0, 3, 4][k],
			"target": 21, "minutes": 2, "clock": [8, 12, 24][k], "skills": k != 1, "talents": k != 2, "energy": [1.0, 0.75, 0.5][k]})
		cc.merge({"headless": true, "drive_input": true, "seed": 8200 + base + k, "human": cids[k]}, true)
		cfgs.append(cc)
	var visual := "--visual" in OS.get_cmdline_user_args()
	if visual:
		pass
	for cfg in cfgs:
		if visual:
			cfg["headless"] = false
		var r := _one(cfg, states, true)
		print("%-6s %-12s semilla %d → %s %s %.0f s  %s" % [cfg["mode"], str(cfg.get("challenge", cfg.get("drill", cfg.get("human", "")))),
			cfg["seed"], r["phase"], str(r["score"]), r["t"], "bien" if r["bad"] == 0 else "%d PROBLEMAS" % r["bad"]])
		await get_tree().process_frame
	Save.data = bk
	Save.save_game()

var _mk := {}
func _monkey(m, rng: RandomNumberGenerator) -> void:
	# (v0.21) DUNK BATTLE: el mono elige mate al azar (en el juego lo hace el panel del HUD)
	if m.scenario is DunkBattle and m.scenario.phase == "choose" and not m.scenario.done:
		var ids: Array = (m.scenario.C.get("dunks", {}) as Dictionary).keys()
		m.scenario.choose(str(ids[rng.randi() % ids.size()]), rng.randf() < 0.4)
		m.scenario.begin_attempt()
	if rng.randf() < 0.08:
		VInput.stick = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).limit_length(1.0) if rng.randf() < 0.8 else Vector2.ZERO
	for b in VInput.BUTTONS:
		if VInput.is_held(b):
			_mk[b] = float(_mk.get(b, 0.0)) - 1.0 / 60.0
			if _mk[b] <= 0.0:
				if VInput._cur.has(b):
					VInput._cur[b]["t0"] = Time.get_ticks_usec() - int(float(_mk.get(b + "_len", 0.1)) * 1e6)
				VInput.release(b)
		elif rng.randf() < 0.02:
			var ln := rng.randf_range(0.03, 0.12) if rng.randf() < 0.6 else rng.randf_range(0.2, 1.2)
			_mk[b] = ln
			_mk[b + "_len"] = ln
			VInput.press(b)
	VInput._physics_process(1.0 / 60.0)

func _one(cfg: Dictionary, states: Dictionary, monkey := false) -> Dictionary:
	VInput.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg["seed"])
	var m := Match.new()
	m.configure(cfg)
	add_child(m)
	m.set_physics_process(false)
	var before := problems.size()
	var st_t := {}
	var phase_t := 0.0
	var last_phase := ""
	var holder = null
	var hold_t := 0.0
	var still_t := 0.0
	var last_bp := Vector3.ZERO
	var reported := {}
	var limit := int((float(cfg["minutes"]) * 60.0 * 2.0 + 180.0) / DT)
	if monkey and cfg["mode"] in ["drill", "streetlab"]:
		limit = mini(limit, int(240.0 / DT))      # los entrenamientos no terminan solos
	for i in limit:
		if monkey:
			_monkey(m, rng)
		m.step(DT)
		if not cfg.get("headless", true):
			m._process(DT)                 # (con --visual) animaciones, balón dibujado, cámara y marcador
		if m.phase == "over":
			break
		# fase atascada (las fases de juego vivo pueden durar; las demás no)
		if m.phase == last_phase:
			phase_t += DT
		else:
			phase_t = 0.0
			last_phase = m.phase
		if m.phase != "live" and phase_t > 15.0 and not reported.has("phase"):
			reported["phase"] = true
			_bad(cfg, m, "fase «%s» atascada %.0f s" % [m.phase, phase_t])
		for p in m.players:
			states[p.state] = states.get(p.state, 0) + 1
			var key: String = p.name
			if p.state != Player.FREE:
				var cur: Array = st_t.get(key, ["", 0.0])
				if cur[0] == p.state:
					cur[1] += DT
				else:
					cur = [p.state, 0.0]
				st_t[key] = cur
				if cur[1] > 6.0 and not reported.has(key + p.state):
					reported[key + p.state] = true
					_bad(cfg, m, "%s lleva %.1f s en el estado «%s» (fase %s, t del estado %.2f)" % [p.name, cur[1], p.state, m.phase, p.t])
			else:
				st_t.erase(key)
			var pos: Vector3 = p.position
			if not (is_finite(pos.x) and is_finite(pos.y) and is_finite(pos.z)) or pos.length() > 45.0 or pos.y < -0.2:
				if not reported.has(key + "pos"):
					reported[key + "pos"] = true
					_bad(cfg, m, "%s fuera del mundo %s" % [p.name, pos])
			if p.energy < -0.001 or p.energy > 1.001 or not is_finite(p.energy):
				if not reported.has(key + "en"):
					reported[key + "en"] = true
					_bad(cfg, m, "%s energía %.3f" % [p.name, p.energy])
		if m.phase == "live":
			var h = m.ball.holder if m.ball.state == Ball.S.HELD else null
			if h != null and h == holder:
				hold_t += DT
				# (en DUNK BATTLE el pasador guarda el balón entre intentos de alley-oop: no cuenta)
				if hold_t > 25.0 and not reported.has("hold") and not (m.scenario is DunkBattle):
					reported["hold"] = true
					_bad(cfg, m, "%s tiene el balón %.0f s seguidos (estado %s)" % [h.name, hold_t, h.state])
			else:
				holder = h
				hold_t = 0.0
			var bp: Vector3 = m.ball.position
			if m.ball.is_free() and bp.y < 0.3 and bp.distance_to(last_bp) < 0.002:
				still_t += DT
				if still_t > 8.0 and not reported.has("still"):
					reported["still"] = true
					_bad(cfg, m, "balón quieto en el suelo %.0f s en %s y nadie lo coge" % [still_t, bp])
			else:
				still_t = 0.0
			last_bp = bp
	if m.phase != "over" and not (monkey and cfg["mode"] in ["drill", "streetlab"]):
		_bad(cfg, m, "el partido no termina (fase %s, %.0f s)" % [m.phase, m.sim_time])
	for e in m.invariant_errors.slice(0, 5):
		_bad(cfg, m, "invariante: " + str(e))
	var s0 = cfg.get("score", [0, 0])      # (v0.21) finales con marcador inicial
	var pts := [int(s0[0]), int(s0[1])]
	for p in m.players:
		pts[p.team] += p.stats["pts"]
	if pts[0] != m.rules.score[0] or pts[1] != m.rules.score[1]:
		_bad(cfg, m, "marcador %s pero los jugadores suman %s" % [m.rules.score, pts])
	var r := {"phase": m.phase, "score": m.rules.score.duplicate(), "t": m.sim_time, "bad": problems.size() - before}
	VInput.clear()
	m.queue_free()
	return r
