## Controlador del partido. Orden de cada paso físico (60 Hz):
##   entradas (humano / IA) -> jugadores -> separación -> balón -> recogidas -> reglas.
## Todas las tiradas usan `rng` (semilla conocida) para poder reproducir un partido.
class_name Match
extends Node3D

signal finished(result: Dictionary)

const TEAM_NAMES := ["RIOT", "BLOCK 7"]

var fx: PlayFx = null              # (v0.15) efectos de jugada (no existen en partidos sin pantalla)
var cfg := {}
var headless := false
var training := false
var quests: QuestTracker = null     # (v0.11) contadores de misiones y logros de este partido
var lab := false              # laboratorio de controles: compañero que guarda el balón hasta que lo pidas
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
var replay: Replay = null      # (v0.22) repetición de los mates
var log_events: Array = []   # para pruebas y depuración
var log_listener := Callable()  # opcional: recibe cada evento (pruebas y herramientas de medida)
var invariant_errors: Array = []
var match_id := ""            # clave única de este partido (recompensas sin duplicados)
var scenario = null           # desafío de carrera o ejercicio guiado (Scenario / Drill)
var drill_miss = null         # ejercicio de rebote: el tiro de este jugador falla siempre
var power := RiotPower.new()   # (v0.28) RIOT POWER (se activa en el primer paso; ver _init_power)
var _power_init := false
var echo_log := false        # web con ?debug=1: copia los eventos a la consola del navegador (pruebas)

func configure(c: Dictionary) -> void:
	cfg = c

func _ready() -> void:
	headless = cfg.get("headless", false)
	if OS.has_feature("web"):
		echo_log = bool(JavaScriptBridge.eval("location.search.indexOf('debug=1') >= 0", true))
	lab = cfg.get("mode", "match") == "lab"
	var mode: String = cfg.get("mode", "match")
	training = mode in ["training", "lab", "drill", "contest", "dunk", "streetlab"]   # (v0.19) concursos: sin rival ni posesiones; (v0.20) STREET LAB
	rng.reseed(int(cfg.get("seed", Time.get_ticks_usec() & 0x7fffffff)))
	match_id = "match:%d:%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	var diff: String = cfg.get("difficulty", "normal")
	rules.setup({"target": cfg.get("target", Db.rules["target_score"]), "time_limit": float(cfg.get("minutes", 3)) * 60.0,
		"shot_clock": float(cfg.get("shot_clock", Db.rules["shot_clock"])), "training": training, "first": int(cfg.get("first", 0)),
		"no_overtime": (mode == "career" and Db.challenge(str(cfg.get("challenge", ""))).get("end", "") != "match") or bool(cfg.get("no_overtime", false)),
		"score": cfg.get("score", [0, 0])})
	rules.event.connect(_on_rule)
	if not headless:
		world = CourtWorld.new(str(cfg.get("court", "")))
		add_child(world)
		fx = PlayFx.new()
		add_child(fx)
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
	if not cfg.has("control"):
		cfg["control"] = "single"
	var lu := build_lineups(mine, int(cfg.get("format", 3)), int(cfg.get("lineup_seed", int(rng.f() * 1048576.0))))
	var roster0: Array = lu[0]
	var roster1: Array = lu[1]
	if training:
		roster0 = [mine]
		roster1 = []
	if mode == "drill":
		var dr: Array = Drill.roster(str(cfg.get("drill", "finta")), mine)
		roster0 = dr[0]
		roster1 = dr[1]
	if cfg.has("roster0"):
		roster0 = cfg["roster0"]
	if cfg.has("roster1"):
		roster1 = cfg["roster1"]
	if lab:
		roster0 = [mine, "kai" if mine != "kai" else "nova"]
		if cfg.get("lab_defender", false):
			roster1 = [_cid_for(Db.position_of(mine), [])]
	for i in roster0.size():
		_spawn(0, i, roster0[i])
	for i in roster1.size():
		_spawn(1, i, roster1[i])
	_equip_skills(diff)
	# (v0.20) CUSTOM MATCH: energía máxima de todos
	if cfg.has("energy_cap_all"):
		for p in players:
			p.energy_cap = clampf(float(cfg["energy_cap_all"]), 0.3, 1.0)
			p.energy = p.energy_cap
	# (v0.19) SURVIVAL COURT: el cansancio de la serie baja la energía máxima de tus jugadores
	if cfg.has("energy_cap"):
		for p in teams[0]:
			if (cfg["energy_cap"] as Dictionary).has(p.cid):
				p.energy_cap = clampf(float(cfg["energy_cap"][p.cid]), 0.3, 1.0)
				p.energy = p.energy_cap
	if not headless:
		for p in players:
			p.visual.apply_outfit(p.outfit)
	ai = [TeamAI.new(self, 0, diff), TeamAI.new(self, 1, diff)]
	# (v0.18) modos: nivel continuo y estilo del rival (tus compañeros juegan con la dificultad elegida)
	if cfg.has("ai_level"):
		ai[1].set_level(float(cfg["ai_level"]))
	if str(cfg.get("rival_style", "")) != "":
		ai[1].set_style(str(cfg["rival_style"]))
	human_input = HumanInput.new()
	VInput.ctx_provider = func() -> String: return HumanInput.context(self, controlled)
	if not cfg.get("ai_only", false):
		controlled = teams[0][0]
		controlled.human = true
	if not headless:
		cam = GameCamera.new()
		add_child(cam)
		cam.game = self
		cam.current = true
		replay = Replay.new()
		add_child(replay)
		replay.setup(self)
		hud = Hud.new()
		add_child(hud)
		hud.setup(self)
		touch = TouchControls.new()
		add_child(touch)
		touch.setup(self)
		Sfx.crowd_on(true)
	_start_check(int(cfg.get("first", 0)), true)
	if mode == "career":
		scenario = Scenario.new()
		scenario.setup(self, Db.challenge(str(cfg.get("challenge", ""))))
	elif mode in ["lastshot", "event"]:
		# (v0.18) LAST SHOT y eventos semanales: mismo sistema de desafíos con marcador y tiempo de partida
		scenario = Scenario.new()
		scenario.kind = mode
		scenario.setup(self, cfg.get("scenario_def", {}))
	elif mode == "contest":
		scenario = Contest.new()       # (v0.19) TRIPLE CONTEST
		scenario.setup(self, cfg)
	elif mode == "dunk":
		scenario = DunkBattle.new()    # (v0.19) DUNK BATTLE
		scenario.setup(self, cfg)
	elif mode == "streetlab":
		scenario = StreetLab.new()     # (v0.20) STREET LAB
		scenario.setup(self, cfg)
	elif mode == "drill":
		scenario = Drill.new()
		scenario.setup(self, Db.drill_def(str(cfg.get("drill", "finta"))))
	if scenario != null:
		scenario.ended.connect(_on_scenario_ended)
		if hud != null:
			hud.scenario_start(scenario)
	# (v0.11) misiones y logros: partidos, carrera y ejercicios (no el tiro libre ni el laboratorio)
	if (not headless or cfg.get("quests", false)) and not mode in ["training", "lab", "streetlab"]:
		quests = QuestTracker.new(self)

## (v0.11) suma lo hecho a misiones y logros al terminar y avisa de las misiones cumplidas
func _quests_done() -> void:
	if quests == null or quests.committed:
		return
	var newly: Array = quests.commit()
	if not newly.is_empty():
		Sfx.play("reward", -4.0)
	for m in newly:
		_toast("MISIÓN CUMPLIDA: " + str(m["text"]).to_upper(), Color("#ffb21a"), 2.2)

## (v0.11) al salir del partido (terminado o abandonado) se suma lo hecho a misiones y logros
func _exit_tree() -> void:
	if quests != null:
		quests.commit()

## (v0.19) Los concursos no suman al contador del TIRO LIBRE.
func _counts_training() -> bool:
	return not str(cfg.get("mode", "")) in ["contest", "dunk", "streetlab"]

func _on_scenario_ended(_won: bool) -> void:
	phase = "over"
	rules.running = false
	_log("scenario_end", {"won": scenario.won, "why": scenario.why})
	_quests_done()
	if hud != null:
		hud.show_scenario_result(scenario)

## Alineaciones por posición. Mis compañeros completan lo que me falta (si soy base: pívot y alero;
## si soy interior: base y alero...). El rival rota entre varias combinaciones según la semilla.
const BY_POS := {"PG": "kai", "SG": "nova", "SF": "ghost", "PF": "brick", "C": "rocco"}
static func build_lineups(human_cid: String, format: int, seed: int) -> Array:
	format = clampi(format, 1, 3)
	var my_pos: String = Db.position_of(human_cid)
	var mates: Array = []
	if format == 3:
		match my_pos:
			"PG", "SG": mates = ["C", "SF"]
			"SF": mates = ["PG", "C"]
			_: mates = ["PG", "SF"]
	elif format == 2:
		mates = ["C"] if my_pos in ["PG", "SG"] else ["PG"]
	var r0: Array = [human_cid]
	for m in mates:
		r0.append(_cid_for(m, r0))
	var rival_sets: Array
	match format:
		3: rival_sets = [["PG", "SF", "C"], ["SG", "PF", "C"], ["PG", "SG", "PF"]]
		2: rival_sets = [["PG", "C"], ["SG", "PF"]]
		_: rival_sets = [[my_pos]]
	var rs: Array = rival_sets[absi(seed) % rival_sets.size()]
	var r1: Array = []
	# (v0.17) el rival a veces trae a los fichajes ELITE de su posición (VEX de base, MIRA de alera)
	var alt := (absi(seed) / 3) % 2 == 1
	for m in rs:
		var a: String = ALT_POS.get(m, "")
		if alt and a != "" and Db.chars.has(a) and Db.chars[a].get("ready", false) and not a in r1:
			r1.append(a)
		else:
			r1.append(_cid_for(m, r1))
	return [r0, r1]

const ALT_POS := {"PG": "vex", "SF": "mira", "SG": "omen"}   # (v0.24) OMEN: el rival secreto

const NEAR_POS := {"PG": ["SG", "SF"], "SG": ["PG", "SF"], "SF": ["SG", "PF"], "PF": ["C", "SF"], "C": ["PF", "SF"]}
static func _cid_for(pos: String, taken: Array) -> String:
	# el personaje de esa posición; si ya está en el equipo, el de la posición más parecida
	for p in [pos] + NEAR_POS.get(pos, []) + ["PG", "SG", "SF", "PF", "C"]:
		var c: String = BY_POS.get(p, "kai")
		if Db.chars.has(c) and Db.chars[c].get("ready", true) and not c in taken:
			return c
	return "kai"

## Habilidades: el humano lleva su equipación guardada; la IA, las gratuitas de su posición
## (nivel 1; nivel 2 en difícil) para que nadie tenga ventaja ilimitada.
func _equip_skills(diff: String) -> void:
	var lvl_ai := 2 if diff == "hard" or float(cfg.get("ai_level", 0.0)) >= 0.8 else 1
	var human_cid: String = cfg.get("human", "kai")
	var slots := int(Db.skills_doc.get("slots", 2))
	for p in players:
		p.skills = {}
		if p.team == 0 and p.slot == 0 and not cfg.get("ai_only", false) and not cfg.get("no_skills", false):
			# (v0.11) un desafío puede prestar habilidades; si no, tu equipación guardada
			for id in (cfg["skills"] if cfg.has("skills") else Save.loadout(human_cid)):
				if Db.skills.has(id):
					p.skills[id] = clampi(int(cfg["skill_lv"]), 1, int(Db.skills_doc.get("max_level", 3))) if cfg.has("skill_lv") else maxi(1, Save.skill_level(id))
		elif not cfg.get("no_skills", false) and not cfg.get("no_ai_skills", false):
			for id in Db.skill_ids_for(p.position_id):
				if p.skills.size() >= slots:
					break
				if int(Db.skills[id].get("unlock", 0)) == 0 and Db.skills[id]["positions"][0] == p.position_id:
					p.skills[id] = lvl_ai
	# talentos y vestuario: solo los del humano salen del guardado; la IA juega sin talentos
	for p in players:
		if p.team == 0 and p.slot == 0 and not cfg.get("ai_only", false):
			if not cfg.get("no_talents", false):
				p.attr_bonus = Save.attr_bonus(human_cid)   # (v0.13) talentos + grado
			p.outfit = Save.outfit(human_cid)
		if cfg.has("outfits") and cfg["outfits"].has(p.name):
			p.outfit = cfg["outfits"][p.name]
	# (v0.9) habilidad de firma de la IA (una por posición) y celebración estética del humano
	var extra: Dictionary = Db.skills_doc.get("ai_extra", {})
	for p in players:
		var human_slot: bool = p.team == 0 and p.slot == 0 and not cfg.get("ai_only", false)
		if human_slot:
			p.cosmetic = Save.cosmetic(human_cid)
			# (Reborn) forma de tiro: la del guardado, o la que fije la configuración (STREET LAB «PROBAR»)
			p.shot_form = str(cfg.get("shot_form", Save.shot_form(human_cid)))
		elif not cfg.get("no_skills", false) and not cfg.get("no_ai_skills", false) and not cfg.get("no_ai_extra", false):
			var xid := str(extra.get(p.position_id, ""))
			if Db.skills.has(xid) and p.position_id in Db.skills[xid]["positions"]:
				p.skills[xid] = lvl_ai
			# (v0.28) la IA tira con su forma: exteriores RÁPIDO, interiores ALTO (en fácil, todos la de serie)
			if str(cfg.get("difficulty", "normal")) != "easy":
				p.shot_form = str({"PG": "quick", "SG": "quick", "PF": "high", "C": "high"}.get(p.position_id, "base"))
	if cfg.has("force_skills"):   # pruebas
		for p in players:
			if p.team == 0 and p.slot == 0:
				p.skills = cfg["force_skills"].duplicate()

func is_single() -> bool:
	return cfg.get("control", "single") == "single"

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
	if power.freeze > 0.0:
		power.freeze -= dt      # (v0.28) pausa dramática al lanzar un poder: el partido se congela un instante
		return
	step(dt)

## (v0.28) Poderes: en partidos y modos de partido; no en entrenamientos, concursos ni desafíos con reglas propias
## (salvo que el desafío los pida con cfg.powers). STREET LAB sí, y con la barra rápida.
func _init_power() -> void:
	_power_init = true
	var mode := str(cfg.get("mode", "match"))
	var dflt: bool = mode == "streetlab" or (not training and scenario == null)
	power.setup(self)
	power.enabled = bool(cfg.get("powers", dflt))
	if cfg.has("power_start"):
		for p in players:
			p.power = float(cfg["power_start"])
	# pruebas de la web (?debug=1&pow=1): todos empiezan con la barra llena
	if echo_log and power.enabled and bool(JavaScriptBridge.eval("location.search.indexOf('pow=1') >= 0", true)):
		for p in players:
			p.power = 1.0

func step(dt: float) -> void:
	if not _power_init:
		_init_power()
	sim_time += dt
	phase_t += dt
	for p in players:
		p.intent.clear()
	if controlled != null and (not headless or cfg.get("drive_input", false)):
		human_input.fill(controlled.intent, self)
		if controlled.intent.switch_down and not is_single():
			switch_player()
	if phase in ["live", "check"]:
		ai[0].think(dt)
		ai[1].think(dt)
	if phase == "check":
		for p in players:
			if not p.human:
				p.intent.clear()
		if phase_t > Db.pace("check_auto", 0.9) or (controlled != null and controlled.has_ball and (controlled.intent.move.length() > 0.2 or controlled.intent.shoot_down or controlled.intent.pass_down)):
			phase = "live"
			phase_t = 0.0
			rules.running = true
			_toast("¡A JUGAR!", Color("#f2ede4"), 0.6)
	if phase == "dead" or phase == "pre":
		for p in players:
			if p.state != Player.CELEBRATE:
				p.intent.clear()
	power.tick(dt)
	for p in players:
		var e0: float = p.energy
		p.step(dt)
		if p.energy < e0:
			p.energy_used += e0 - p.energy     # (v0.19) cansancio de SURVIVAL COURT
	_separate()
	_box_out(dt)
	ball.step(dt)
	if phase == "live":
		_auto_pickup()
		_check_clear()
		rules.tick(dt)
	elif phase == "dead" and phase_t >= Db.pace("dead_ball_pause", float(Db.rules.get("dead_ball_pause", 1.6))):
		_start_check(next_team, false)
	if scenario != null and phase in ["live", "dead", "check"]:
		scenario.tick(dt)
	_check_invariants()

func _process(dt: float) -> void:
	if headless:
		return
	if replay != null and replay.playing:
		replay.tick(dt)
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
	_update_arc()
	if replay != null:
		replay.record(dt)

# ------------------------------------------------------------------ arco de defensa (v0.7)

var arc_node: MeshInstance3D
var arc_mat: StandardMaterial3D
var arc_green := false            # con histéresis, para que no parpadee en el borde
var arc_target = null             # atacante alrededor del que se dibuja
var arc_q := 0.0
const ARC_GREEN := Color(0.24, 0.86, 0.47, 0.85)
const ARC_RED := Color(1.0, 0.3, 0.27, 0.85)

## A quién se marca para el arco: el que tiene el balón si está a menos de 3,5 m; si no, tu marca.
func arc_for(d):
	if d == null or not d.defending:
		return null
	var h = ball.holder if ball.state == Ball.S.HELD else null
	if h != null and h.team != d.team and d.dist_to(h) < 3.5:
		return h
	if d.mark != null and d.mark.team != d.team:
		return d.mark
	return null

func _build_arc() -> void:
	arc_node = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r0 := 1.08
	var r1 := 1.24
	var n := 24
	var span := deg_to_rad(120.0)
	for i in n:
		var a0 := -span / 2.0 + span * float(i) / n
		var a1 := -span / 2.0 + span * float(i + 1) / n
		var p00 := Vector3(sin(a0) * r0, 0, cos(a0) * r0)
		var p01 := Vector3(sin(a0) * r1, 0, cos(a0) * r1)
		var p10 := Vector3(sin(a1) * r0, 0, cos(a1) * r0)
		var p11 := Vector3(sin(a1) * r1, 0, cos(a1) * r1)
		for q in [p00, p01, p11, p00, p11, p10]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	arc_node.mesh = st.commit()
	arc_mat = StandardMaterial3D.new()
	arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	arc_mat.no_depth_test = false
	arc_node.material_override = arc_mat
	arc_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arc_node.visible = false
	add_child(arc_node)

## Arco delante del rival que marcas, orientado hacia el aro: verde si estás bien colocado, rojo si no.
func _update_arc() -> void:
	if arc_node == null:
		_build_arc()
	var me = controlled
	var att = arc_for(me) if phase in ["live", "check"] and me != null and not me.has_ball else null
	if att == null or not bool(Save.setting("guard_arc")):
		arc_node.visible = false
		arc_target = null
		return
	arc_q = guard_q(me, att)
	var g: float = float(Db.rules["guard_arc"]["green"])
	if att != arc_target:
		arc_green = arc_q >= g
	elif arc_green and arc_q < g - 0.1:
		arc_green = false
	elif not arc_green and arc_q >= g:
		arc_green = true
	arc_target = att
	var r: Vector3 = Court.rim() - att.position
	r.y = 0
	var yaw := atan2(r.x, r.z) if r.length() > 0.3 else atan2(me.position.x - att.position.x, me.position.z - att.position.z)
	arc_node.position = Vector3(att.position.x, 0.025, att.position.z)
	arc_node.rotation = Vector3(0, yaw, 0)
	arc_mat.albedo_color = ARC_GREEN if arc_green else ARC_RED
	arc_node.visible = true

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
	var best_h := -1e9
	for p in off:
		var hv: float = p.a("handling") + float(p.prof.get("ai", {}).get("handler", 0.0))
		if hv > best_h:
			best_h = hv
			handler = p
	if team == 0 and controlled != null and controlled.team == 0 and training:
		handler = controlled
	if lab and off.size() > 1:
		handler = off[1]
	var order := [handler]
	for p in off:
		if p != handler:
			order.append(p)
	for i in order.size():
		var p = order[i]
		var s: Vector3 = spots[i]
		if p.position_id in ["C", "PF"] and i > 0:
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
	if controlled != null and not is_single():
		if team == 0:
			_control(handler)
		else:
			_control(_nearest(teams[0], handler.position))
	if cam != null:
		cam.cut()
	if hud != null:
		var first_t: String = {"contest": "TRIPLE CONTEST", "dunk": "DUNK BATTLE"}.get(str(cfg.get("mode", "")), "COURT RIOT · BLOCK 7")
		if first or not str(cfg.get("mode", "")) in ["contest", "dunk"]:     # (v0.19) en los concursos no hay saque
			hud.banner("CHECK BALL" if not first else first_t, 0.9)
	if not headless and not first and not str(cfg.get("mode", "")) in ["contest", "dunk"]:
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
	if rules.await_buzzer:
		rules.shot_over()     # el manejador de la regla decide (fin o prórroga)
		return
	rules.shot_air = false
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
				_screen_contact(a, b)
				_screen_contact(b, a)
				a.position -= Vector3(n.x, 0, n.y) * push * wa
				b.position += Vector3(n.x, 0, n.y) * push * (1.0 - wa)
				var va: Vector2 = Vector2(a.vel.x, a.vel.z)
				var vb: Vector2 = Vector2(b.vel.x, b.vel.z)
				var rel := (vb - va).dot(n)
				if rel < 0.0:
					a.vel += Vector3(n.x, 0, n.y) * rel * wa
					b.vel -= Vector3(n.x, 0, n.y) * rel * (1.0 - wa)

## (v0.16) Rival al que bloquear el rebote: el más cercano a menos de `pick` metros (con preferencia por el que
## está más lejos del aro que tú, que es al que puedes sacar del sitio). null si no hay nadie.
func box_pick(p):
	var cfg: Dictionary = Db.rules.get("box_out", {})
	var best = null
	var bd := float(cfg.get("pick", 2.5))
	for q in teams[1 - p.team]:
		var d: float = p.dist_to(q)
		if q.dist_rim() < p.dist_rim() - 0.3:
			d += 0.8      # ya te ha ganado la posición: peor candidato
		if d < bd:
			bd = d
			best = q
	return best

## (v0.16) Bloqueo de rebote: quien bloquea (box_on) y está en contacto con su rival, más cerca del aro que él,
## lo empuja hacia atrás (lejos del aro) y le quita la velocidad que llevaba hacia el aro. La fuerza decide
## cuánto. El empujado acelera menos un momento y tiene menos alcance de rebote (rebound_factor).
func _box_out(dt: float) -> void:
	var cfg: Dictionary = Db.rules.get("box_out", {})
	var contact := float(cfg.get("contact", 0.95))
	for p in players:
		if not p.box_on or p.box_target == null or p.airborne():
			continue
		var q = p.box_target
		if q.airborne() or q.has_ball or not (q.state in [Player.FREE, Player.CATCH, Player.SCREEN]):
			continue
		var d := Vector3(q.position.x - p.position.x, 0, q.position.z - p.position.z)
		var l := d.length()
		if l > contact or p.dist_rim() >= q.dist_rim():
			continue
		var n := d / maxf(l, 0.001)
		var k := clampf(1.0 + (p.a("strength") - q.a("strength")) * float(cfg.get("strength_k", 0.9)) \
				+ 0.25 * (p.pv("box_out") - 1.0), 0.35, 1.7)
		q.position += n * float(cfg.get("push", 1.3)) * k * dt
		var into: float = -q.vel.dot(n)
		if into > 0.0:
			q.vel += n * into * minf(1.0, 0.6 * k)
		q.boxed_t = maxf(q.boxed_t, float(cfg.get("boxed_time", 0.35)))
		var sh: float = float(ball.shot.get("t", -1.0)) if not ball.shot.is_empty() else float(last_shot.get("t", -1.0))
		if p.box_shot != sh:
			p.box_shot = sh
			_log("box", {"p": p.name, "q": q.name, "k": snappedf(k, 0.01)})

## Un defensor choca con un atacante que pone pantalla (v0.4). El choque en sí lo resuelve _separate:
## los cuerpos no se atraviesan y el defensor pierde la velocidad que llevaba contra el pantallista.
## Aquí solo se añade el desequilibrio del golpe: durante un instante el defensor acelera menos.
## No se le resta velocidad máxima ni se le mueve: cuánto dura depende de la velocidad del choque y de la
## fuerza de los dos. Una pantalla en movimiento (pantallista a más de 1,2 m/s) no desequilibra.
func _screen_contact(s, d) -> void:
	if s.state != Player.SCREEN or s.team == d.team or d.airborne() or s.st.get("hit", false):
		return
	if d.has_ball:
		return
	var n := Vector3(s.position.x - d.position.x, 0, s.position.z - d.position.z)
	n = n.normalized() if n.length() > 0.001 else Vector3(0, 0, -1)
	var closing: float = maxf(0.0, (d.vel - s.vel).dot(n))
	s.st["hit"] = true
	s.st["hit_t"] = s.t
	var moving: bool = Vector2(s.vel.x, s.vel.z).length() > 1.2
	var k: float = s.pv("screen_power") * (0.6 + 0.4 * s.a("strength")) / (0.6 + 0.4 * d.a("strength"))
	var dur := 0.0 if moving else clampf(0.06 + 0.04 * closing * k, 0.06, 0.35)
	d.screened_t = maxf(d.screened_t, dur)
	if dur > 0.0:
		s.stats["scr"] += 1
	_log("screen", {"s": s.name, "d": d.name, "dur": snappedf(dur, 0.01), "closing": snappedf(closing, 0.01), "moving": moving})
	if s.team == 0 or d.team == 0:
		_toast("¡PANTALLA!" if not moving else "PANTALLA EN MOVIMIENTO", Color("#f2ede4"), 0.6)

# ------------------------------------------------------------------ tiro

func on_shot_start(p) -> void:
	var ld: Dictionary = p.last_drib
	var after := str(ld.get("move", "")) if not ld.is_empty() and sim_time - float(ld.get("t", -9.0)) < 0.6 else ""
	_log("shot_start", {"p": p.name, "kind": p.state, "from_drib": str(p.st.get("mods", {}).get("from_drib", "")), "after": after})

## Arco de defensa (v0.7): lo bien colocado que está el defensor d frente al atacante att, de 0 a 1.
## Bien = entre el atacante y el aro, a una distancia de 0,8 a 1,7 m. Desequilibrado o en el aire = 0.
## Datos en rules.json («guard_arc»); diseño en docs/GAMEPLAY.md.
func guard_q(d, att) -> float:
	var g: Dictionary = Db.rules["guard_arc"]
	if d == null or att == null or d.airborne() or (d.state == Player.STUN and d.st.get("stumble", false)):
		return 0.0
	var v := Vector3(d.position.x - att.position.x, 0, d.position.z - att.position.z)
	var dist := v.length()
	if dist < 0.01:
		return 0.0
	var ds := 1.0
	var mg: float = d.skv("df_pegajoso", "margin") if d.sk("df_pegajoso") > 0 else 0.0   # (v0.9) Defensa pegajosa
	var imin := float(g["ideal_min"]) - mg
	var imax := float(g["ideal_max"]) + mg
	if dist < imin:
		ds = clampf((dist - float(g["zero_near"])) / maxf(imin - float(g["zero_near"]), 0.05), 0.0, 1.0)
	elif dist > imax:
		ds = clampf((float(g["zero_far"]) + mg - dist) / maxf(float(g["zero_far"]) + mg - imax, 0.05), 0.0, 1.0)
	var r: Vector3 = Court.rim() - att.position
	r.y = 0
	var ls := 1.0
	if r.length() > float(g["near_rim"]):
		var line := v.normalized().dot(r.normalized())
		ls = clampf((line - float(g["line_min"])) / (float(g["line_full"]) - float(g["line_min"])), 0.0, 1.0)
	return ds * ls

func guard_green(q: float) -> bool:
	return q >= float(Db.rules["guard_arc"]["green"])

## El mejor arco de los rivales de att (el defensor mejor colocado y su calidad).
func best_guard(att) -> Array:
	var best = null
	var bq := 0.0
	for d in teams[1 - att.team]:
		var q := guard_q(d, att)
		if q > bq:
			bq = q
			best = d
	return [best, bq]

## Penetración contra un defensor con el arco verde en tu camino: corres más despacio (choque de cuerpos).
func drive_wall(att) -> bool:
	var g: Dictionary = Db.rules["guard_arc"]
	var hv := Vector3(att.vel.x, 0, att.vel.z)
	if hv.length() < 2.0:
		return false
	var r: Vector3 = Court.rim() - att.position
	r.y = 0
	if hv.normalized().dot(r.normalized()) < 0.5:
		return false
	for d in teams[1 - att.team]:
		var v := Vector3(d.position.x - att.position.x, 0, d.position.z - att.position.z)
		if v.length() <= float(g["drive_dist"]) and v.length() > 0.01 and v.normalized().dot(hv.normalized()) > 0.6 and guard_green(guard_q(d, att)):
			return true
	return false

## Presión defensiva sobre un tirador: 0 (solo) .. 1 (encima con la mano arriba).
func contest(shooter) -> float:
	var c := _raw_contest(shooter)
	var mods: Dictionary = shooter.st.get("mods", {}) if shooter.state == Player.SHOOT else {}
	c *= float(mods.get("contest_mult", 1.0))
	if shooter.state == Player.LAYUP and shooter.st.get("reverse", false):
		c *= shooter.skv("sf_reversa", "contest_mult")
	if shooter.state == Player.LAYUP and str(shooter.st.get("an", "")) == "euro":
		c *= shooter.skv("lay_euro", "contest_mult")
	if shooter.state == Player.LAYUP and str(shooter.st.get("an", "")) == "floater":
		c *= shooter.skv("lay_bombita", "contest_mult")
	if shooter.state == Player.LAYUP and shooter.sk("lay_contacto") > 0 and nearest_rival_dist(shooter) < 1.2:
		c *= shooter.skv("lay_contacto", "contest_mult")
	if shooter.state == Player.LAYUP and shooter.st.get("hook", false):
		c *= 0.6   # gancho: el cuerpo de lado y el brazo libre alejan el balón del defensor
		if shooter.st.get("run_hook", false):
			c *= shooter.skv("lay_gancho", "contest_mult")
	elif shooter.state == Player.POST:
		c *= 0.6
	return c

func _raw_contest(shooter) -> float:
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
		var ck: float = float(Db.rules["guard_arc"]["contest_k"])
		k *= 1.0 - ck * 0.6 + ck * guard_q(d, shooter)    # arco (v0.7): mal colocado, la mano llega tarde (con contest_k 0,2: bien ×1,08; mal ×0,88)
		if d.active_on("act_muro"):
			k *= 1.0 + d.skv("act_muro", "contest")
		c = maxf(c, clampf(k, 0.0, 1.0))
	return c

## (v0.24) Reloj quemando: últimos 20 s del partido o posesión por debajo de 4 s.
func clutch_time() -> bool:
	if training or rules == null:
		return false
	return (rules.time_limit > 0.0 and rules.time_left > 0.0 and rules.time_left < 20.0 and not rules.overtime) or (rules.shot_clock_on and rules.shot_clock < 4.0)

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
		# (v0.14) fuera de rango: lejos de la línea cae mucho más rápido
		var r3: float = float(Db.rules["shot_timing"]["range_three"]) + (p.skv("ex_mira", "range") if p.sk("ex_mira") > 0 else 0.0)
		base -= float(Db.rules["shot_timing"]["range_penalty"]) * maxf(0.0, d - r3)
	else:
		base = 0.27 + 0.43 * p.a("mid") - 0.018 * (d - 2.2)
	var c := contest(p)
	# (v0.24) ZURI: con el reloj quemando, la presión le pesa menos
	var zuri_on: bool = p.sk("ex_zuri") > 0 and clutch_time()
	if zuri_on:
		c *= 1.0 - p.skv("ex_zuri", "calm")
	# El acierto depende sobre todo de atributos, distancia y defensa. El momento de soltar
	# suma o resta un poco (perfecto x1,12; bien x1; fallo leve x0,85; fallo grande x0,6).
	var stt: Dictionary = Db.rules["shot_timing"]
	var perfect_w := perfect_window(p)
	var tq := "late" if timing > 0 else "early"
	var tm := float(stt["mult"]["off"])
	var at := absf(timing)
	var mods: Dictionary = p.st.get("mods", {}) if p.state == Player.SHOOT else {}
	if kind != "jump":
		tq = "auto"
		tm = 1.0
		if kind == "hook":
			base -= 0.15 + 0.07 * maxf(0.0, d - 1.6)    # (v0.14) antes 0,05 + 0,06: el gancho entraba el 66 %; (v0.23) 0,1 → 0,15 (seguía en el 65 %)
			if p.st.get("run_hook", false):
				base += p.skv("lay_gancho", "bonus")
		elif kind == "floater":
			# bombita: más difícil que una bandeja, cae con la distancia; la habilidad suma
			base = 0.42 + 0.3 * p.a("finish") - 0.05 * maxf(0.0, d - 2.4) + p.skv("lay_bombita", "bonus")
	elif at <= perfect_w:
		tq = "perfect"
		tm = float(stt["mult"]["perfect"])
	elif at <= float(stt["good"]):
		tq = "good"
		tm = float(stt["mult"]["good"])
	elif at > float(stt["off"]):
		tq = "very_" + tq
		tm = float(stt["mult"]["very"])
	var fatigue : float = 0.85 + 0.15 * p.energy
	var balance := 0.85 if speed0 > 3.0 and kind == "jump" and not mods.get("no_balance", false) else 1.0
	if balance < 1.0 and mods.get("half_balance", false):
		balance = 0.925
	base += float(mods.get("bonus", 0.0))
	# (v0.9) habilidades pasivas y activas de tiro
	if p.active_on("act_racha"):
		base += p.skv("act_racha", "bonus")
	if kind == "jump" and three and p.sk("ps_franco") > 0 and openness(p) > 2.5:
		base += p.skv("ps_franco", "bonus")
	if kind == "jump" and not three and d >= 2.2 and p.sk("ps_media") > 0:
		base += p.skv("ps_media", "bonus")
	# (v0.17) habilidades exclusivas: VEX (bandeja tras su regate) y MIRA (triples)
	if kind != "jump" and p.sk("ex_vex") > 0 and sim_time - p.drib_exit_t <= p.skv("ex_vex", "window"):
		base += p.skv("ex_vex", "bonus")
	if kind == "jump" and three and p.sk("ex_mira") > 0:
		base += p.skv("ex_mira", "bonus")
	if zuri_on:
		base += p.skv("ex_zuri", "bonus")
	var spec := 1.0
	if p.cid == "nova" and three and c < 0.3:
		spec = 1.08
	if p.cid == "rocco" and d < 2.4:
		spec = 1.06
	var prob : float = base * tm * (1.0 - 0.55 * c) * fatigue * balance * spec * float(mods.get("prob_mult", 1.0))
	# Con mucha presión (>= 0,85) un tiro entra como mucho el 35 %. Ningún tiro es seguro (máx. 95 %).
	if c >= 0.85:
		prob = minf(prob, 0.35)
	prob = clampf(prob, 0.02, 0.95)
	prob = power.shot_prob(p, prob, kind, d)      # (v0.28) tiro con RIOT POWER
	return {"p": prob, "base": base, "timing": tq, "contest": c, "fatigue": fatigue, "balance": balance, "three": three, "dist": d,
		"kind": kind}

## (v0.14) Ventana de tiro perfecto de un jugador (NOVA la tiene más ancha). La usan el tiro y el medidor.
static func perfect_window(p) -> float:
	var stt: Dictionary = Db.rules["shot_timing"]
	return float(stt["perfect"]) + (float(stt["nova_bonus"]) if p.cid == "nova" else 0.0)

## (v0.14) Qué decirle al jugador tras soltar: el momento (PERFECTO, BUEN TIRO, TEMPRANO...) y, si lo hay, por qué
## era difícil (FUERA DE RANGO, TIRO FORZADO, BIEN DEFENDIDO, DESEQUILIBRADO). Así se entiende por qué entra o no.
static func shot_verdict(info: Dictionary) -> Dictionary:
	var names := {"perfect": "PERFECTO", "good": "BUEN TIRO", "early": "TEMPRANO", "late": "TARDE",
		"very_early": "MUY TEMPRANO", "very_late": "MUY TARDE", "auto": "", "tip": "PALMEO"}
	var cols := {"perfect": Color("#4be37a"), "good": Color("#f2ede4"), "early": Color("#ffb21a"), "late": Color("#ffb21a"),
		"very_early": Color("#ff3b3b"), "very_late": Color("#ff3b3b")}
	var tq := str(info.get("timing", ""))
	var stt: Dictionary = Db.rules["shot_timing"]
	var c := float(info.get("contest", 0.0))
	var why := ""
	if bool(info.get("three", false)) and float(info.get("dist", 0.0)) > float(stt["range_three"]):
		why = "FUERA DE RANGO"
	elif c >= float(stt["verdict"]["forced"]):
		why = "TIRO FORZADO"
	elif c >= float(stt["verdict"]["defended"]):
		why = "BIEN DEFENDIDO"
	elif float(info.get("balance", 1.0)) < 1.0:
		why = "DESEQUILIBRADO"
	return {"label": names.get(tq, ""), "color": cols.get(tq, Color("#f2ede4")), "why": why, "p": float(info.get("p", 0.0))}

func release_shot(p, timing: float, speed0: float) -> void:
	if ball.holder != p:
		return
	var info := shot_chance(p, timing, speed0)
	var make: bool = rng.f() < float(info["p"]) and p != drill_miss
	var from: Vector3 = p.flat_pos() + p.forward() * 0.28 + Vector3.UP * (p.H * 1.2 + p.air)
	_launch(p, from, make, info, 1.1 + 0.09 * float(info["dist"]))
	if hud != null and p.team == 0:
		hud.shot_feedback(info, make)
	if not headless and info["timing"] == "perfect":
		Sfx.play("perfect", -6.0)

func release_layup(p) -> void:
	if ball.holder != p:
		return
	var kind := "hook" if p.st.get("hook", false) else ("floater" if str(p.st.get("an", "")) == "floater" else "layup")
	var info := shot_chance(p, 0.0, 0.0, kind)
	info["kind"] = kind
	info["move"] = "hook_run" if p.st.get("run_hook", false) else str(p.st.get("an", kind))
	var make: bool = rng.f() < float(info["p"]) and p != drill_miss
	var from: Vector3 = p.flat_pos() + p.forward() * 0.3 + Vector3.UP * (p.H * 1.28 + p.air)
	_launch(p, from, make, info, 1.35 if kind == "floater" else 0.45)

func _launch(p, from: Vector3, make: bool, info: Dictionary, arc: float) -> void:
	var rim := Court.rim()
	var target := rim + Vector3(0, 0.0, 0.0)
	if make:
		# (v0.14) el error de un tiro bueno va hacia el fondo o a los lados, nunca hacia el aro delantero, y el
		# arco mínimo da una caída real: antes 1 de cada 4 triples «buenos» rozaba el aro de delante y salía.
		var dir := Vector3(rim.x - from.x, 0, rim.z - from.z)
		dir = dir.normalized() if dir.length() > 0.01 else Vector3(0, 0, -1)
		var side := Vector3(-dir.z, 0, dir.x)
		target = rim + dir * rng.range_f(0.0, 0.05) + side * rng.range_f(-0.04, 0.04)
		arc = maxf(arc, _min_arc(from, rim))
	else:
		# falla: apunta al hierro (delante, detrás o a un lado) para que rebote de verdad
		var ang := rng.range_f(0, TAU)
		var off := Vector3(cos(ang), 0, sin(ang)) * (Court.rim_radius() + rng.range_f(0.02, 0.12))
		target = rim + off + Vector3(0, 0.03, 0)
	var three: bool = info["three"]
	var shot := {"shooter": p, "team": p.team, "points": 3 if three else 2, "cleared": not rules.need_clear,
		"make_planned": make, "info": info, "t": sim_time}
	if str(info.get("kind", "")) == "jump":
		power.on_release(p, shot)
	p.stats["fga"] += 1
	if training and _counts_training():
		Save.data["training"]["attempts"] += 1
	if three:
		p.stats["tpa"] += 1
	ball.launch_shot(from, target, arc, shot)
	rules.shot_released()
	last_shot = shot
	_log("shot", {"p": p.name, "make": make, "prob": info["p"], "timing": info["timing"], "contest": info["contest"],
		"three": three, "dist": snappedf(float(info.get("dist", 0.0)), 0.01),
		"kind": info.get("kind", "jump"), "move": info.get("move", p.st.get("an", "")), "tap": float(p.st.get("press_up", -1.0)) if p.state == Player.SHOOT else -1.0})
	if not headless:
		Sfx.play("whoosh", -14.0)

## (v0.14) Arco mínimo (m por encima del aro) para que el balón caiga con unos 50° y pase limpio por dentro.
func _min_arc(from: Vector3, rim: Vector3) -> float:
	var d := Vector2(rim.x - from.x, rim.z - from.z).length()
	var lo := 0.3
	var hi := 6.0
	for i in 20:
		var mid := (lo + hi) * 0.5
		var v := Ball.ballistic(from, rim, mid)
		var vh := Vector2(v.x, v.z).length()
		var peak := maxf(from.y, rim.y) + mid
		var vy_in := sqrt(2.0 * Ball.G * (peak - rim.y))
		if d < 0.01 or atan2(vy_in, maxf(vh, 0.001)) >= deg_to_rad(50.0):
			hi = mid
		else:
			lo = mid
	return hi

func dunk_slam(p) -> void:
	if ball.holder != p:
		return
	# un defensor en el aire junto al aro puede taponar el mate
	var pw_dunk: bool = power.dunk_on(p)     # (v0.28) TERREMOTO: ni tapón ni fallo
	for d in teams[1 - p.team]:
		if pw_dunk:
			break
		if d.state == Player.BLOCK and d.airborne() and d.dist_to(p) < 1.3 and d.st.get("blk_on", null) != p:
			d.st["blk_on"] = p
			var chance : float = 0.15 + 0.4 * d.a("block") - 0.25 * p.a("strength") - 0.15 * p.a("dunk")
			if p.sk("pf_potente") > 0:
				chance *= p.skv("pf_potente", "block_mult")
			if str(p.st.get("an", "")) in ["dunk_tomahawk", "alley_tomahawk"]:
				chance *= p.skv("dk_tomahawk", "block_mult")
			if rng.f() < chance:
				_blocked(d, p)
				p.st["blocked"] = true
				return
	var rim := Court.rim()
	var alley: bool = str(p.st.get("an", "")).begins_with("alley")
	# (v0.23) un mate con un defensor encima también se puede salir: antes entraba siempre que no lo taponaran y
	# el tiro de dos llegaba al 65 % (4 mates por partido). Sin nadie cerca casi nunca falla.
	if not training and not pw_dunk:
		var c := _raw_contest(p)
		if rng.f() < dunk_miss_chance(p, alley, c):
			_dunk_miss(p, alley, c)
			return
	var shot := {"shooter": p, "team": p.team, "points": 2, "cleared": not rules.need_clear, "make_planned": true,
		"info": {"timing": "alley" if alley else "dunk"}, "t": sim_time, "dunk": true, "alley": alley}
	p.stats["fga"] += 1
	p.stats["dnk"] += 1
	if training and _counts_training():
		Save.data["training"]["attempts"] += 1
	ball.launch_shot(rim + Vector3(0, 0.3, 0.02), rim + Vector3(0, -0.5, 0.02), 0.05, shot)
	ball.vel = Vector3(0, -6.0, 0)
	rules.shot_released()
	if p.sk("pf_potente") > 0:
		var stunned := false
		for d in teams[1 - p.team]:
			if d.dist_to(p) < 2.0 and not d.airborne():
				d.stun(p.skv("pf_potente", "stun"))
				stunned = true
		skill_used(p, "pf_potente")
		if stunned:
			_log("power_dunk", {"p": p.name})
	last_shot = shot
	if not headless:
		var big: bool = str(p.st.get("an", "")) in ["dunk_windmill", "dunk_tomahawk", "alley_windmill", "alley_tomahawk"]
		Sfx.play("slam_big" if big else "slam", 0.0)
		if big or alley:
			Sfx.play("crowd_ooh", -8.0)
		cam.shake(0.35)
		p.visual.flash_t = 0.25
		buzz(p, 60)
		if fx != null:
			fx.burst("dunk", Court.rim() + Vector3(0, -0.15, 0.12), team_color(p.team))
			fx.burst("land", p.flat_pos(), team_color(p.team))
	var dk := str(p.st.get("an", "dunk"))
	if dk == "dunk_windmill" or dk == "alley_windmill":
		for m in teams[p.team]:
			m.energy = minf(m.energy_cap, m.energy + p.skv("dk_molino", "energy"))
		_toast("¡MOLINO!", Color("#ffb21a"))
	elif dk == "dunk_tomahawk" or dk == "alley_tomahawk":
		_toast("¡HACHAZO!", Color("#ff6a1a"))
	_log("dunk", {"p": p.name, "alley": alley, "move": dk})
	power.on_slam(p)

## (v0.23) Probabilidad de que un mate se salga, según la defensa encima (0-1), el mate y la fuerza del jugador.
func dunk_miss_chance(p, alley: bool, contest_v: float) -> float:
	return clampf(0.03 + 0.55 * contest_v - 0.1 * p.a("dunk") - 0.06 * p.a("strength") + (0.05 if alley else 0.0), 0.01, 0.45)

## (v0.23) Mate que se sale: el balón golpea el hierro y salta hacia fuera (rebote en juego).
func _dunk_miss(p, alley: bool, contest: float) -> void:
	var rim := Court.rim()
	var out := Vector3(p.position.x - rim.x, 0, p.position.z - rim.z)
	out = out.normalized() if out.length() > 0.05 else Vector3(0, 0, 1)
	var shot := {"shooter": p, "team": p.team, "points": 2, "cleared": not rules.need_clear, "make_planned": false,
		"info": {"timing": "alley" if alley else "dunk", "three": false}, "t": sim_time, "dunk": true, "alley": alley}
	p.stats["fga"] += 1
	ball.launch_shot(rim + out * 0.3 + Vector3(0, 0.12, 0), rim + out * 1.6, 0.6, shot)
	ball.vel = out * rng.range_f(1.6, 2.6) + Vector3(rng.range_f(-0.6, 0.6), rng.range_f(2.6, 3.6), 0)
	ball.shot["touched_rim"] = true
	rules.shot_released()
	rules.rim_touched()
	last_shot = shot
	if not headless:
		Sfx.play("rim", 2.0, 0.8)
		Sfx.play("crowd_ooh", -8.0)
		cam.shake(0.25)
	if p.team == 0 or p.human:
		_toast("¡SE SALE!", Color("#f2ede4"), 0.9)
	_log("dunk_miss", {"p": p.name, "alley": alley, "contest": snappedf(contest, 0.01)})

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
		s += minf(openness(m), 3.0) * 0.6 - to.length() * 0.05   # el joystick manda: estar muy solo no le gana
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

# ------------------------------------------------------------------ alley-oop (v0.7)

## ¿Este pase puede ser un alley-oop? (receptor que machaca, corriendo al aro, a 1,6–5,2 m, delante del aro)
func alley_ok(p, target) -> bool:
	if target == null or p == null or target == p or target.has_ball or target.airborne():
		return false
	if not target.state in [Player.FREE]:
		return false
	var g: Dictionary = Db.rules["alley"]
	if target.dunk_attr() < float(g["min_dunk"]):
		return false
	var dr: float = target.dist_rim()
	var max_r: float = float(g["max_rim"]) + (p.skv("pa_globo", "range") if p.sk("pa_globo") > 0 else 0.0)
	if dr < float(g["min_rim"]) or dr > max_r or target.position.z < 0.4:
		return false
	if p.dist_to(target) < float(g["min_pass"]):
		return false
	var r: Vector3 = Court.rim() - target.position
	r.y = 0
	var run: float = Vector3(target.vel.x, 0, target.vel.z).dot(r.normalized())
	# solo si está cortando (CORTE o corte de la IA) y sigue yendo hacia el aro: un pase normal a un compañero
	# que simplemente se mueve no se convierte en alley-oop por sorpresa
	return target.cutting_t > 0.0 and (run >= float(g["min_run"]) or target.cut_t > 0.0)

## Punto donde el receptor tendrá las manos en el fotograma «catch» de la animación «alley».
func alley_catch_point(target, an := "alley") -> Vector3:
	var r: Vector3 = Court.rim() - target.position
	r.y = 0
	var dir := r.normalized()
	var u: float = (Db.ev(an, "catch") - Db.ev(an, "takeoff")) / maxf(Db.ev(an, "slam") - Db.ev(an, "takeoff"), 0.01)
	var air: float = target.dunk_height() * (1.0 - (1.0 - u) * (1.0 - u))
	var at: Vector3 = Court.rim() - dir * 0.95
	at.y = target.H * (2.38 / 1.85) + air
	return at

## Presión de los defensores sobre el punto de recepción (0 = nadie, 1 = uno encima), contando lo que
## pueden acercarse mientras vuela el balón (T s).
func alley_pressure(p, at: Vector3, T := 0.8) -> float:
	var g: Dictionary = Db.rules["alley"]
	var close: float = float(g["close_speed"]) * maxf(T - float(g["react"]), 0.0)
	var c := 0.0
	for d in teams[1 - p.team]:
		var dd := maxf(Vector2(d.position.x - at.x, d.position.z - at.z).length() - close, 0.0)
		var k := clampf((1.7 - dd) / 1.2, 0.0, 1.0)
		if d.airborne():
			k *= 1.3
		c = maxf(c, clampf(k, 0.0, 1.0))
	return c

func _launch_alley(p, target) -> void:
	var g: Dictionary = Db.rules["alley"]
	var from: Vector3 = p.flat_pos() + p.forward() * 0.4 + Vector3.UP * (p.H * 0.85)
	# (v0.10) el tipo de alley-oop se decide con la presión sobre el punto de recepción
	var at0 := alley_catch_point(target)
	var T0 := clampf(Vector2(at0.x - from.x, at0.z - from.z).length() / float(g["speed"]), float(g["t_min"]), float(g["t_max"]))
	var an: String = target.pick_alley(alley_pressure(p, at0, T0))
	var at := alley_catch_point(target, an)
	var dist := Vector2(at.x - from.x, at.z - from.z).length()
	var ev_c := Db.ev(an, "catch")
	var T := clampf(dist / float(g["speed"]), maxf(float(g["t_min"]), ev_c), float(g["t_max"]))
	var press := alley_pressure(p, at, T)
	var fumble_p: float = clampf(float(g["fumble_base"]) - float(g["k_pass"]) * p.a("passing") - float(g["k_dunk"]) * target.a("dunk")
		+ float(g["k_def"]) * press, float(g["fumble_min"]), float(g["fumble_max"])) * (p.skv("pa_globo", "fumble_mult") if p.sk("pa_globo") > 0 else 1.0)
	if bool(cfg.get("dunk_open", false)):
		fumble_p = 0.0      # (v0.19) DUNK BATTLE: sin defensores, el pase sale bien; lo que falla es el corte o el momento
	var fumble: bool = rng.f() < fumble_p
	var to := at
	if fumble:
		var side := Vector3(-(at - from).z, 0, (at - from).x).normalized()
		to += side * (0.55 if rng.f() < 0.5 else -0.55) + Vector3.UP * 0.35
	last_pass = {"passer": p, "t": sim_time, "to": target}
	p.stats["pa"] += 1
	ball.launch_pass(from, to, target, T, 1.1 + dist * 0.06, p)
	ball.pass_info["alley"] = true
	ball.pass_info["fumble"] = fumble
	target.begin_alley(sim_time + T - ev_c, an)
	_log("alley_pass", {"p": p.name, "to": target.name, "T": snappedf(T, 0.01), "fumble_p": snappedf(fumble_p, 0.01), "move": an,
		"press": snappedf(press, 0.01), "fumble": fumble})
	if not headless:
		Sfx.play("whoosh", -10.0, 0.9)

func _alley_arrived(target) -> void:
	var fumble: bool = ball.pass_info.get("fumble", false)
	var hand: Vector3 = target.position + Vector3.UP * (target.H * (2.38 / 1.85) + target.air)
	if fumble or target.state != Player.DUNK or hand.distance_to(ball.position) > 1.0:
		var v: Vector3 = ball.vel * 0.35
		v.y = absf(v.y) * 0.2 + 0.8
		ball.make_loose(ball.position, v, target.team)
		_log("alley_fail", {"p": target.name, "fumble": fumble, "state": target.state})
		_toast("SE LE ESCAPA", Color("#f2ede4"), 0.8)
		return
	var passer0 = ball.pass_info.get("passer", null)
	ball.give(target)
	target.caught_t = sim_time
	if passer0 != null and passer0 != target:
		passer0.stats["pc"] += 1
	_gain(target, "pass")
	_log("alley_catch", {"p": target.name})

func release_pass(p, target) -> void:
	if ball.holder != p or target == null:
		return
	if alley_ok(p, target):
		_launch_alley(p, target)
		return
	var pan := str(p.st.get("an", "pass")) if p.state == Player.PASS else "pass"
	var from: Vector3 = p.flat_pos() + p.forward() * 0.4 + Vector3.UP * (p.H * (0.5 if pan == "pass_bounce" else 0.7))
	if pan == "pass_behind":
		# sale por detrás de la cadera, hacia el lado del compañero
		var tdir: Vector3 = (target.flat_pos() - p.flat_pos()).normalized()
		from = p.flat_pos() - p.forward() * 0.25 + tdir * 0.3 + Vector3.UP * (p.H * 0.52)
	var dist: float = p.dist_to(target)
	var speed: float = lerpf(Db.pace("pass_min", 10.5), Db.pace("pass_max", 15.0), p.a("passing")) * p.pv("pass_speed")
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
		if d.sk("pg_lectura") > 0:
			reach += d.skv("pg_lectura", "reach_bonus")
		if pan == "pass_bounce":
			reach *= p.skv("pa_picado", "reach_mult")
		if miss < reach:
			var chance : float = (0.3 + 0.45 * d.a("steal") - 0.3 * p.a("passing")) * (1.0 - miss / reach)
			if d.sk("pg_lectura") > 0:
				chance += d.skv("pg_lectura", "chance_bonus")
			if p.cid == "kai":
				chance *= 0.75
			if pan == "pass_nolook":
				chance *= p.skv("pa_ciego", "chance_mult")
			elif pan == "pass_behind":
				chance *= p.skv("pa_espalda", "chance_mult")
			if rng.f() < chance:
				interceptor = d
				if d.sk("pg_lectura") > 0:
					skill_used(d, "pg_lectura")
				to = d.flat_pos() + Vector3.UP * (d.H * 0.68)
				T *= u
				break
	last_pass = {"passer": p, "t": sim_time, "to": target}
	p.stats["pa"] += 1
	if pan == "pass_bounce" and interceptor == null:
		T *= 1.15
	ball.launch_pass(from, to, interceptor if interceptor != null else target, T, 0.15 + dist * 0.02, p)
	if pan == "pass_bounce" and interceptor == null:
		ball.pass_info["bounce"] = true
	if not headless:
		Sfx.play("whoosh", -12.0, 1.2)
		if pan in ["pass_behind", "pass_nolook"]:
			Sfx.play("pass_snap", -6.0)
	_log("pass", {"p": p.name, "to": target.name, "intercept": interceptor != null, "move": pan})

func _on_pass_arrived(target) -> void:
	if ball.state == Ball.S.PASS and ball.pass_info.get("alley", false) and target != null:
		_alley_arrived(target)
		return
	if target != null and ball.state == Ball.S.PASS and target.dist_to_point(ball.position) < 1.4 and not target.state in [Player.DUNK, Player.STUN]:
		if phase == "live" and not training and not Court.in_court(target.position, -0.1):
			_out_by(target)
			return
		var intercepted: bool = target.team != ball.last_touch_team
		var passer0 = ball.pass_info.get("passer", null)
		ball.give(target)
		target.begin_catch()
		target.caught_t = sim_time
		if not headless:
			Sfx.play("catch", -6.0)
		var passer = passer0 if passer0 != null and passer0 != target else null
		_gain(target, "steal" if intercepted else "pass")
		if intercepted:
			target.stats["stl"] += 1
			if passer != null:
				passer.stats["tov"] += 1
		elif passer != null:
			passer.stats["pc"] += 1
			_toast("¡INTERCEPTADO!", Color("#16c6d8"))
	else:
		ball.make_loose(ball.position, ball.vel * 0.5, ball.last_touch_team)

## Riesgo de que una línea de pase sea cortada (0 = limpia, 1 = cerrada). Misma geometría que la intercepción.
func pass_lane_risk(p, target) -> float:
	var a2 := Vector2(p.position.x, p.position.z)
	var b2 := Vector2(target.position.x, target.position.z)
	var ab := b2 - a2
	var risk := 0.0
	for d in teams[1 - p.team]:
		var q := Vector2(d.position.x, d.position.z)
		var u := clampf((q - a2).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if u < 0.15 or u > 0.92:
			continue
		var reach: float = 0.55 + 0.4 * d.a("steal") + 0.25
		var miss := (a2 + ab * u).distance_to(q)
		risk = maxf(risk, clampf(1.0 - miss / reach, 0.0, 1.0) * (0.3 + 0.45 * d.a("steal")))
	return risk

## Pedir el balón: el compañero con balón (IA) lo evalúa. No es un pase forzado.
func call_for_ball(p, cut := false) -> void:
	var h = ball.holder
	if ball.state == Ball.S.PASS and ball.last_touch_team == p.team:
		# el balón va por el aire a un compañero: la petición queda pendiente para cuando lo reciba
		ai[p.team].call_for_ball(p)
		_log("call", {"p": p.name, "ok": true, "pending": true})
		call_reply(p, "PIDIENDO…", true)
		return
	if h == null or h.team != p.team or h == p or ball.state != Ball.S.HELD:
		if p.human and not cut:
			_toast("NADIE TIENE EL BALÓN", Color("#f2ede4"), 0.6)
		_log("call", {"p": p.name, "ok": false, "why": "sin_balon"})
		return
	if h.human:
		return
	_log("call_try", {"p": p.name, "cut": cut})
	var ok: bool = ai[p.team].consider_call(h, p, cut)
	_log("call", {"p": p.name, "ok": ok, "cut": cut})

func call_reply(p, text: String, good: bool) -> void:
	_log("reply", {"p": p.name, "text": text, "good": good})
	if p.human:
		_toast(text, Color("#16c6d8") if good else Color("#ff6a1a"), 0.8)

func ball_handler():
	return ball.holder if ball.state == Ball.S.HELD else null

func nearest_rival_dist(p) -> float:
	return openness(p)

## (v0.9) Defensor que espera delante (entre p y el aro, a menos de maxd), o null.
func front_defender(p, maxd: float):
	var r: Vector3 = Court.rim() - p.position
	r.y = 0
	var best = null
	var bd := maxd
	for d in teams[1 - p.team]:
		var v: Vector3 = d.position - p.position
		v.y = 0
		if v.length() < bd and v.length() > 0.05 and v.normalized().dot(r.normalized()) > 0.5:
			bd = v.length()
			best = d
	return best

## (v0.9) Distancia del rival más cercano a la línea de pase entre p y target.
func lane_rival_dist(p, target) -> float:
	var a := Vector2(p.position.x, p.position.z)
	var b := Vector2(target.position.x, target.position.z)
	var best := 9.0
	for d in teams[1 - p.team]:
		var q := Vector2(d.position.x, d.position.z)
		var ab := b - a
		var u := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if u > 0.1 and u < 0.9:
			best = minf(best, (a + ab * u).distance_to(q))
	return best

func skill_used(p, id: String) -> void:
	_log("skill", {"p": p.name, "id": id})
	if hud != null and (p.human or p.team == 1):
		hud.skill_flash(Db.skills[id]["name"], p.team == 0)

## Resultado de una pulsación humana (registro): lo usan el laboratorio de controles y las pruebas.
func input_result(pid: int, what: String) -> void:
	if pid < 0:
		return
	human_input.result(pid, what)
	_log("input", {"id": pid, "r": what})

func on_fake(p) -> void:
	_log("fake", {"p": p.name})

func on_screen(p) -> void:
	_log("screen_set", {"p": p.name})

func on_post(p) -> void:
	_log("post", {"p": p.name})

func on_spin(p, def) -> void:
	_log("spin", {"p": p.name})
	if def != null and not def.busy():
		# el defensor que estaba delante pierde un instante si no es rápido
		var chance: float = 0.25 + 0.4 * p.a("handling") - 0.35 * def.a("speed")
		if rng.f() < chance:
			def.stun(0.35)
			if p.human or def.human:
				_toast("¡GIRO!", Color("#f2ede4"), 0.7)
	if not headless:
		Sfx.play("squeak1", -9.0)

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
	if h.state == Player.DRIB:
		# regate (v0.5): cuenta lo expuesto que está el balón en ese instante del movimiento
		var ex: float = h.drib_exposure()
		chance += (ex - 0.4) * 0.4
		if str(h.st.get("move", "")) == "cross" and ex > 0.6 and to.length() < 1.0:
			chance += 0.12      # crossover pegado al defensor: el balón le pasa por delante de las manos
		_log("steal_read", {"d": d.name, "h": h.name, "move": h.st.get("move", ""), "exposure": snappedf(ex, 0.01)})
	var gq := guard_q(d, h)
	chance += float(Db.rules["guard_arc"]["steal_green" if guard_green(gq) else "steal_red"])   # arco (v0.7)
	if d.sk("df_anticipa") > 0:
		chance += d.skv("df_anticipa", "bonus")
	if d.active_on("act_muro"):
		chance += d.skv("act_muro", "steal")
	if d.sk("ex_omen") > 0:
		chance += d.skv("ex_omen", "bonus")      # (v0.24) OMEN: manos de sombra
	chance = clampf(chance, 0.03, 0.6)
	if rng.f() < chance:
		if d.sk("ex_omen") > 0:
			d.boost_t = maxf(d.boost_t, d.skv("ex_omen", "dash"))
		var dir := Vector3(-to.x, 0, -to.y).normalized()
		ball.make_loose(h.ball_anchor(), dir * 2.2 + Vector3.UP * 1.6, d.team)
		d.stats["stl"] += 1
		h.stats["tov"] += 1
		h.stun(0.25)
		_toast("¡ROBO!", Color("#16c6d8"))
		if fx != null:
			fx.burst("steal", ball.position, team_color(d.team))
		buzz(d, 30)
		buzz(h, 30)
		_log("steal", {"d": d.name, "h": h.name})
		if not headless:
			Sfx.play("catch", -4.0, 1.3)
		return 1
	return 0

func try_block(b) -> bool:
	var reach: Vector3 = b.reach_point()
	# tiro en vuelo
	var wall: bool = power.wall_on(b)       # (v0.28) MURALLA: más alcance y tapón seguro
	var wr: float = power.val(b, "block_r", 1.2) if wall else 0.0
	if ball.state == Ball.S.SHOT and ball.shot.get("live", false) and ball.last_touch_team != b.team and not ball.shot.has("power"):
		var rim := Court.rim()
		var near_rim := Vector2(ball.position.x - rim.x, ball.position.z - rim.z).length() < 1.0
		if wall and ball.air_time < 0.6 and ball.position.distance_to(reach) < wr and not (ball.vel.y < -0.3 and near_rim):
			_blocked(b, ball.shot["shooter"])
			return true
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
			# (v0.14) UNA sola tirada por salto, en el punto más cercano de la mano al balón. Antes se tiraba
			# en cada fotograma de la ventana y el tapón era casi automático (~6 por partido entre IA).
			var dd: float = ball.position.distance_to(reach)
			if ball.air_time < 0.35 and dd < 0.6 and not b.st.get("blk_rolled", false):
				var prev: float = b.st.get("blk_d", 9.0)
				if dd < prev - 0.005:
					b.st["blk_d"] = dd       # la mano aún se acerca: espera al punto más cercano
					return false
				b.st["blk_rolled"] = true
				var shooter = ball.shot["shooter"]
				var closeness: float = 1.0 - minf(prev, dd) / 0.6
				var chance : float = (0.12 + 0.38 * b.a("block") + (b.H - shooter.H) * 0.4) * (0.4 + 0.6 * closeness)
				if b.sk("c_tapon") > 0:
					chance *= b.skv("c_tapon", "chance_mult")
				if rng.f() < clampf(chance, 0.03, 0.7):
					_blocked(b, shooter)
					return true
	# bandeja o mate antes de soltar
	var h = ball.holder
	if h != null and h.team != b.team and h.state in [Player.LAYUP, Player.DUNK] and b.airborne() and b.st.get("blk_on", null) != h and not power.dunk_on(h):
		if b.dist_to(h) < (1.35 if not wall else wr + 0.6) and (wall or reach.y > ball.position.y - 0.35):
			b.st["blk_on"] = h          # (v0.14) una sola tirada por salto contra esa bandeja o ese mate
			var chance2 : float = 0.1 + 0.35 * b.a("block") - 0.25 * h.a("strength") + (b.H - h.H) * 0.4
			if wall:
				chance2 = 9.0
			if h.state == Player.LAYUP and h.st.get("reverse", false):
				chance2 *= h.skv("sf_reversa", "block_mult")
			if h.state == Player.LAYUP and h.st.get("hook", false):
				chance2 *= 0.6
			if h.state == Player.LAYUP and str(h.st.get("an", "")) == "euro":
				chance2 *= h.skv("lay_euro", "block_mult")
			if h.state == Player.LAYUP and str(h.st.get("an", "")) == "floater":
				chance2 *= 0.5    # bombita: sale antes y más alta
			if h.state == Player.DUNK and str(h.st.get("an", "")) in ["dunk_tomahawk", "alley_tomahawk"]:
				chance2 *= h.skv("dk_tomahawk", "block_mult")
			if b.sk("c_tapon") > 0:
				chance2 *= b.skv("c_tapon", "chance_mult")
			if wall or rng.f() < clampf(chance2, 0.03, 0.6):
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
	if b.sk("c_tapon") > 0 and rng.f() < b.skv("c_tapon", "keep"):
		# tapón dirigido: el balón sale suave hacia un compañero del que tapona
		var mate = null
		var md := 1e9
		for m in teams[b.team]:
			if m != b and m.dist_to(b) < md:
				md = m.dist_to(b)
				mate = m
		var goal: Vector3 = (mate.position if mate != null else b.position + Vector3(0, 0, 2.0))
		var to := goal - ball.position
		to.y = 0
		ball.make_loose(ball.position, to.normalized() * clampf(to.length() * 1.4, 1.5, 4.5) + Vector3.UP * 1.2, b.team)
		skill_used(b, "c_tapon")
	else:
		ball.make_loose(ball.position, dir * 4.0 + Vector3(rng.range_f(-1.5, 1.5), 1.0, 0), b.team)
	b.stats["blk"] += 1
	power.on_block(b)
	if fx != null:
		fx.burst("block", ball.position, Color("#f2ede4"))
	buzz(b, 45)
	buzz(shooter, 45)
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
		# (v0.14) un tiro que aún no ha tocado el aro y sigue por encima de él va camino de la canasta: cogerlo
		# sería interferencia. Antes un pívot que saltaba al rebote atrapaba 1 de cada 3 triples que entraban.
		if not ball.shot.get("touched_rim", false) and ball.position.y > rim.y - 0.15:
			return false
		if horiz < Court.rim_radius() + 0.2 and ball.position.y > rim.y - 0.3:
			return false
	var reach: Vector3 = p.reach_point()
	var r : float = 0.55 + (0.25 * p.a("rebound") if high else 0.0)
	var pw_grab: float = power.val(p, "grab_mult", 1.0) if power.wall_on(p) else 1.0   # (v0.28) MURALLA: imán de rebotes
	if high:
		r *= rebound_factor(p)
	# (v0.23) quien coge el balón pisando fuera de la pista lo saca fuera (como en la realidad)
	if phase == "live" and not training and not Court.in_court(p.position, -0.1) and (ball.position.distance_to(reach) < r or (not high and _low_reach(p))):
		_out_by(p)
		return true
	r = 0.55 + (0.25 * p.a("rebound") if high else 0.0)
	if high:
		r *= rebound_factor(p)
	r *= pw_grab
	if ball.position.distance_to(reach) < r or (not high and _low_reach(p)):
		var was_shot := not ball.shot.is_empty()
		var shooter_team: int = int(ball.shot.get("team", -1))
		# palmeo: rebote ofensivo en el aire cerca del aro -> la empuja dentro en vez de bajarla
		if high and was_shot and shooter_team == p.team and p.sk("pf_palmeo") > 0 and p.dist_rim() < p.skv("pf_palmeo", "radius") and p.airborne():
			var make: bool = rng.f() < p.skv("pf_palmeo", "chance") * (1.0 - 0.4 * _raw_contest(p))
			ball.give(p)
			p.stats["reb"] += 1
			p.stats["oreb"] += 1
			_gain(p, "rebound", shooter_team)
			var info := {"p": p.skv("pf_palmeo", "chance"), "timing": "tip", "contest": 0.0, "three": false, "dist": p.dist_rim()}
			_launch(p, ball.position if ball.holder == null else p.reach_point(), make, info, 0.25)
			skill_used(p, "pf_palmeo")
			_log("tip", {"p": p.name, "make": make})
			return true
		var shot_t: float = float(ball.shot.get("t", -1.0))
		ball.give(p)
		if was_shot:
			_box_credit(p, shot_t)
			p.stats["reb"] += 1
			p.stats["oreb" if shooter_team == p.team else "dreb"] += 1
			if not headless and high:
				Sfx.play("catch", -4.0)
		_gain(p, "rebound" if was_shot else "loose", shooter_team)
		return true
	return false

## (v0.16) Si el rebote es para un equipo que bloqueó en ese tiro, el bloqueo cuenta (estadística «bo»).
func _box_credit(p, shot_t: float) -> void:
	if shot_t < 0.0:
		return
	for m in teams[p.team]:
		if m.box_shot == shot_t:
			m.stats["bo"] += 1
			m.box_shot = -2.0
			_log("box_win", {"p": m.name})
			if m.team == 0:
				_toast("¡BLOQUEO DE REBOTE!", Color("#16c6d8"), 0.8)

## Factor de alcance en el rebote: perfil de posición (bloqueo) y habilidad «Bloqueo de rebote».
func rebound_factor(p) -> float:
	var f: float = 1.0 + 0.08 * (p.pv("box_out") - 1.0)
	if p.sk("c_bloqueo") > 0:
		f += p.skv("c_bloqueo", "self_bonus")
	if p.sk("rb_muelles") > 0:
		f += p.skv("rb_muelles", "bonus")
	var boxed := false
	for d in teams[1 - p.team]:
		if d.sk("c_bloqueo") > 0 and d.dist_to(p) < 1.4 and d.dist_rim() < p.dist_rim():
			f -= d.skv("c_bloqueo", "rival_malus")
		# (v0.14) bloqueo de rebote de cualquiera: un rival pegado y más cerca del aro te quita sitio para saltar
		if d.dist_to(p) < 1.1 and d.dist_rim() < p.dist_rim() - 0.2:
			boxed = true
	if p.boxed_t > 0.0:
		f -= float(Db.rules.get("box_out", {}).get("active_malus", 0.3))   # (v0.16) te están sacando del sitio
	elif boxed:
		f -= float(Db.rules.get("rebound", {}).get("boxed_malus", 0.18))
	return clampf(f, 0.5, 1.5)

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
	if rules.await_buzzer:
		# (v0.18) con la bocina ya sonada, el tiro está decidido: fin del tiempo (o prórroga si hay empate)
		_log("gain", {"p": p.name, "how": how, "def": shooter_team >= 0 and shooter_team != p.team})
		rules.shot_over()
		return
	rules.shot_air = false
	var prev := rules.possession
	if p.team != prev:
		rules.change_possession(p.team, true)
		if not headless and rules.need_clear and p.team == 0:
			_toast("SACA EL BALÓN DE LA LÍNEA DE 3", Color("#ff6a1a"), 1.6)
	else:
		rules.reset_shot_clock()
	ai[0].on_possession(p.team)
	ai[1].on_possession(p.team)
	# Modo «mi personaje» (por defecto): el control NO cambia nunca. Modo equipo: pasa al que tiene el balón.
	if controlled != null and not is_single():
		if p.team == controlled.team:
			_control(p)
		elif p.team != prev:
			_control(_nearest(teams[controlled.team], p.position))
	_log("gain", {"p": p.name, "how": how, "def": shooter_team >= 0 and shooter_team != p.team})

func _check_clear() -> void:
	if rules.need_clear and ball.holder != null and ball.holder.team == rules.possession:
		if Court.outside_arc(ball.holder.position):
			rules.cleared()

## Regate (v0.5): registro y sonido. Lo que hace al defensor se decide en on_drib_cut (la salida).
func on_dribble(p, mv: String) -> void:
	_log("drib", {"p": p.name, "move": mv, "combo": p.st.get("combo", false), "prev": p.st.get("prev", ""),
		"q": snappedf(float(p.st.get("q", 0.0)), 0.01), "d": snappedf(nearest_rival_dist(p), 0.01), "low": p.st.get("low", false),
		"ang": snappedf(float(p.st.get("ang", -1.0)), 1.0), "hand": p.st.get("from", p.hand)})
	if mv == "cross":
		_log("cross", {"p": p.name})     # compatibilidad con ejercicios y registros anteriores
	for t_ai in ai:
		if t_ai != null and t_ai.team != p.team:
			t_ai.on_rival_dribble(p, mv)
	if not headless:
		Sfx.play("squeak1" if rng.f() < 0.5 else "squeak2", -11.0)

## Salida de un regate: un defensor cercano que iba hacia el lado contrario puede perder el equilibrio.
## SIN AZAR: solo si su velocidad hacia el lado equivocado supera el umbral (que baja con la calidad del
## regate), está a menos de 1,7 m y no lo ha sufrido en los últimos 5 s. Si se mantiene quieto o
## acompaña la salida, no pasa nada: el regate solo gana el espacio que dan su aceleración y su lectura.
## Regate pedido sin energía suficiente (para explicarlo en los ejercicios).
func on_drib_fail(p, mv: String, cost: float, why := "energy") -> void:
	_log("drib_fail", {"p": p.name, "move": mv, "why": why, "cost": snappedf(cost, 0.01), "energy": snappedf(p.energy, 0.01)})

func on_drib_cut(p, mv: String, exit_dir: Vector3) -> void:
	if power.on_drib_cut(p, exit_dir):
		return      # (v0.28) RELÁMPAGO: el defensor cae seguro
	var br: Dictionary = Db.dribbles_doc["break"]
	var q: float = float(p.st.get("q", 0.5))
	var need: float = float(br["min_wrong"]) - float(br["quality_k"]) * q
	for d in teams[1 - p.team]:
		var dist: float = d.dist_to(p)
		if dist > float(br["max_dist"]) or d.airborne():
			continue
		var wrong: float = -Vector3(d.vel.x, 0, d.vel.z).dot(exit_dir)
		var cool: bool = sim_time - d.broke_t < float(br["cooldown"])
		var gq := guard_q(d, p)
		var need_d: float = need + float(Db.rules["guard_arc"]["break_k"]) * (gq - 0.5)   # arco (v0.7)
		var broke: bool = mv != "retreat" and wrong > need_d and not cool and not d.busy()
		_log("drib_read", {"p": p.name, "d": d.name, "move": mv, "wrong": snappedf(wrong, 0.01), "need": snappedf(need_d, 0.01), "arc": snappedf(gq, 0.01),
			"dist": snappedf(dist, 0.01), "broke": broke})
		if broke:
			# (v0.23) por grados, según cuánto se pasó del umbral: 1 ligero (se recompone rápido), 2 medio,
			# 3 «tobillos rotos» (se le va el peso del todo, resbala y tarda en volver)
			var margin: float = wrong - need_d
			var grade := 1 if margin < 0.7 else (2 if margin < 1.6 else 3)
			d.lose_balance(float(br["dur"]) * [0.7, 1.0, 1.65][grade - 1], -exit_dir, grade)
			_log("ankle", {"p": p.name, "d": d.name, "move": mv, "grade": grade})
			if p.human or d.human or p.team == 0:
				_toast(["¡LO DEJA ATRÁS!", "¡DESEQUILIBRADO!", "¡TOBILLOS ROTOS!"][grade - 1], Color("#ffb21a") if grade == 3 else Color("#f2ede4"), 0.8 + 0.2 * grade)
				if grade == 3 and not headless:
					Sfx.play("crowd_ooh", -6.0)

func on_crossover(p) -> void:
	_log("cross", {"p": p.name})
	# un defensor justo delante puede perder el paso ("tobillos rotos")
	for d in teams[1 - p.team]:
		if d.dist_to(p) < 1.6 and not d.busy():
			var chance : float = 0.1 + 0.35 * p.a("handling") - 0.3 * d.a("steal") + float(p.st.get("break_bonus", 0.0))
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
	var is_three: bool = pts == 3
	# (v0.18) reglas especiales de modos y eventos: el triple o el mate pueden valer otra cosa
	if shot.get("dunk", false) and cfg.has("pts_dunk"):
		pts = int(cfg["pts_dunk"])
	elif is_three and cfg.has("pts_three"):
		pts = int(cfg["pts_three"])
	elif not is_three and cfg.has("pts_two"):
		pts = int(cfg["pts_two"])     # (v0.20) CUSTOM MATCH: «1 y 2» de la calle
	shot["points"] = pts
	var res := rules.basket(team, pts, shot.get("cleared", true))
	if scenario != null:
		scenario.on_score(shot, res["counted"])
	if ball.state != Ball.S.DEAD and not training:
		ball.state = Ball.S.DEAD
	if res["counted"]:
		power.on_scored(shot)
		p.stats["pts"] += pts
		p.stats["fgm"] += 1
		if is_three:
			p.stats["tpm"] += 1
		if not last_pass.is_empty() and last_pass["passer"].team == team and last_pass["passer"] != p and sim_time - last_pass["t"] < 5.0:
			last_pass["passer"].stats["ast"] += 1
			power.add(last_pass["passer"], "assist")
		last_pass = {}
		# (v0.16) el aviso dice qué EQUIPO anota, no qué personaje (el nombre sale en las estadísticas)
		var what := "CANASTA"
		if shot.get("alley", false):
			what = "ALLEY-OOP"
		elif shot.get("dunk", false):
			what = "MATE"
		elif is_three:
			what = "TRIPLE"
		var txt := "¡%s DE %s! +%d" % [what, TEAM_NAMES[team], pts]
		if str(cfg.get("mode", "")) != "dunk":     # (v0.19) en DUNK BATTLE la nota la dan los jueces
			_toast(txt, Color("#ff6a1a") if team == 0 else Color("#16c6d8"), 1.2)
		if not headless:
			Sfx.play("swish", -2.0)
			Sfx.play("cheer", -6.0 if team == 0 else -12.0)
			# (v0.22) repetición a cámara lenta de los mates (en el laboratorio y el entrenamiento, no)
			if replay != null and shot.get("dunk", false) and (not training or str(cfg.get("mode", "")) == "dunk"):
				replay.trigger(p)
			if world != null:
				world.crowd_hype(1.0)
			if fx != null and not shot.get("dunk", false):
				var tq := str(shot.get("info", {}).get("timing", ""))
				if is_three:
					fx.burst("three", Court.rim() + Vector3(0, -0.25, 0), team_color(team))
				elif tq == "perfect":
					fx.burst("perfect", Court.rim() + Vector3(0, -0.2, 0), Color("#ffd27a"))
		if training and not str(cfg.get("mode", "")) in ["contest", "dunk"]:
			if _counts_training():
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

## (v0.23) Un jugador toca el balón pisando fuera: saque para el otro equipo.
func _out_by(p) -> void:
	ball.last_touch_team = p.team
	ball.last_toucher = p
	ball.kill()
	_on_out(p.team)

func _on_out(last_team: int) -> void:
	if phase != "live":
		return
	if training:
		_log("out_drill", {})
		ball.make_loose(Vector3(0, 1, 6), Vector3.ZERO, -1)
		ball.state = Ball.S.LOOSE
		return
	var next := 1 - last_team if last_team >= 0 else 1 - rules.possession
	if ball.last_toucher != null and ball.last_toucher.team == last_team and last_team == rules.possession:
		ball.last_toucher.stats["tov"] += 1
	_toast("FUERA", Color("#f2ede4"), 0.9)
	if not headless:
		Sfx.play("whistle", -6.0)
	_log("out", {"last": last_team})
	_dead(next)

func _on_rule(kind: String, info: Dictionary) -> void:
	match kind:
		"shot_clock":
			if ball.holder != null:
				ball.holder.stats["tov"] += 1
			elif ball.last_toucher != null and ball.last_toucher.team == int(info["team"]):
				ball.last_toucher.stats["tov"] += 1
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
		result["players"].append({"cid": p.cid, "team": p.team, "stats": p.stats.duplicate(), "human": p == controlled, "pos": p.position_id,
			"energy_used": snappedf(p.energy_used, 0.001)})
	result["awards"] = Rating.awards(result)      # (v0.14) valoración por posición, MVP y premios
	_log("finish", result)
	_quests_done()
	finished.emit(result)
	if scenario != null:
		# desafío: el resultado y la recompensa los da el desafío (no se suma un partido normal)
		scenario.on_match_over(result)
		return
	if hud != null:
		hud.show_results(result)

## (v0.14) Vibración breve si el jugador la quiere y el sistema la ofrece (en iPhone/Safari no hace nada).
## (v0.15) Color de equipo para los efectos (el tuyo naranja, el rival cian).
static func team_color(team: int) -> Color:
	return Color("#ff6a1a") if team == 0 else Color("#16c6d8")

func buzz(p, ms: int) -> void:
	if headless or p == null or p != controlled or not bool(Save.setting("vibration")):
		return
	if OS.has_feature("mobile") or OS.has_feature("web"):
		Input.vibrate_handheld(ms)

func _toast(text: String, color := Color.WHITE, dur := 1.0) -> void:
	if hud != null:
		hud.toast(text, color, dur)

func _log(kind: String, info: Dictionary) -> void:
	log_events.append([snappedf(sim_time, 0.01), kind, info])
	if log_listener.is_valid():
		log_listener.call(kind, info)
	if scenario != null and kind != "scenario_end":
		scenario.on_event(kind, info)
	if quests != null:
		quests.on_event(kind, info)
	power.on_event(kind, info)
	if echo_log:
		print("CR %s %s ctl=%s" % [kind, str(info), controlled.cid if controlled != null else "-"])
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
