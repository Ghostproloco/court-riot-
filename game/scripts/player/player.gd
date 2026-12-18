## Lógica de un jugador: movimiento, estados y acciones. No dibuja nada (eso es PlayerVisual) y no decide
## resultados (eso lo hace Match con la RNG del partido). Los tiempos de cada acción salen de
## assets/characters/anim_events.json para que lógica y animación coincidan.
class_name Player
extends Node3D

const FREE := "free"
const SHOOT := "shoot"
const LAYUP := "layup"
const DUNK := "dunk"
const PASS := "pass"
const CATCH := "catch"
const STEAL := "steal"
const BLOCK := "block"
const REBOUND := "rebound"
const CROSS := "crossover"
const CELEBRATE := "celebrate"
const STUN := "stun"
const FAKE := "fake"          # finta de tiro (toque breve en TIRAR)
const SCREEN := "screen"      # pantalla
const POST := "post"          # de espaldas al aro (pívot)
const SPIN := "spin"          # (v0.3) giro automático del alero; desde v0.5 el giro es un regate más (DRIB)
const ALLEY_RUN := "alley_run"  # (v0.7) corre al aro esperando el pase alto del alley-oop
const DRIB := "dribble"       # regate (v0.5): crossover, entre piernas, por detrás, hesitación, giro, retroceso

const FAKE_WINDOW := 0.17     # soltar TIRAR antes de esto = finta (antes del despegue a 0,33 s: no hay espera)
const FAKE_LEN := 0.38

const RADIUS := 0.36

var team := 0
var slot := 0
var cid := "kai"
var H := 1.85
var human := false
var intent := Intent.new()
var game                       # Match
var visual                     # PlayerVisual o null (modo sin gráficos)

var vel := Vector3.ZERO
var yaw := 0.0
var air := 0.0                 # altura del salto (la raíz del modelo sube esto)
var state := FREE
var t := 0.0
var st: Dictionary = {}
var energy := 1.0
var hand := "R"                # mano de bote
var stun_t := 0.0
var boost_t := 0.0
var drib_exit_t := -99.0       # (v0.17) momento de la última salida de regate (habilidad exclusiva de VEX)
var brake_t := 0.0
var steal_cd := 0.0
var has_ball := false
var defending := false
var mark = null                # jugador al que defiende
var stats := {"pts": 0, "ast": 0, "reb": 0, "stl": 0, "blk": 0, "fga": 0, "fgm": 0, "tpa": 0, "tpm": 0,
	# (v0.14) pases intentados/completados, pérdidas, rebotes de ataque/defensa, pantallas que frenan, mates
	"pa": 0, "pc": 0, "tov": 0, "oreb": 0, "dreb": 0, "scr": 0, "dnk": 0, "bo": 0}
var position_id := "SF"        # PG, SG, SF, PF, C
var prof: Dictionary = {}      # perfil de la posición (data/positions.json)
var skills := {}               # habilidades equipadas: id -> nivel
## (v0.28) RIOT POWER: barra 0..1, segundos activos que quedan, tiros con poder que quedan y si ya golpeó
var power := 0.0
var power_on := 0.0
var power_shots := 0
var power_hit := false
var power_prev := Vector3.ZERO
var power_go := 0.0            # IA: retardo antes de hacer la jugada del poder
var shot_form := "base"        # (Reborn) forma de tiro (data/moves.json)
var attr_bonus := {}           # talentos (solo el humano): atributo -> puntos (0..100), ya limitados
var outfit := {}               # vestuario: ranura -> "base"|"alt" (solo visual)
var frozen := false            # ejercicios: la IA no lo mueve (defensor quieto que mira al balón)
var role := ""                 # ejercicios: papel de la IA ("stay", "hold", "shoot")
var home := Vector3.ZERO       # ejercicios: dónde se queda
var skill_cd := {}             # id -> segundos de recarga
var caught_t := -99.0          # momento en que recibió el último pase (recibir y tirar)
var screened_t := 0.0          # desequilibrio tras chocar con una pantalla (acelera menos)
var cut_t := 0.0               # corte hacia el aro en curso
var wants_ball_t := -9.0       # (v0.23) momento en que pidió el balón estando solo (corte, rodar tras pantalla)
var cutting_t := 0.0           # (v0.7) está cortando (CORTE o corte de la IA) en los últimos segundos: puede recibir un alley-oop
var called_t := -99.0          # último momento en que pidió el balón
var box_on := false            # (v0.16) bloqueando el rebote en este paso (BLOQUEAR mantenido o IA)
var box_target = null          # (v0.16) rival al que se bloquea
var boxed_t := 0.0             # (v0.16) le están bloqueando: empujado hacia atrás y con menos alcance de rebote
var energy_cap := 1.0          # (v0.19) SURVIVAL COURT: el cansancio arrastrado baja la energía máxima
var energy_used := 0.0         # (v0.19) energía gastada en el partido (la suma Match.step)
var force_dunk := ""           # (v0.19) DUNK BATTLE: el mate elegido antes del intento
var box_shot := -1.0           # (v0.16) tiro (su momento) en el que este jugador hizo contacto bloqueando
var buf := {}                  # pulsación humana guardada mientras está ocupado {f, pid, age, tap, dir}
var drib_log: Array = []       # momentos de los últimos regates (fatiga por abuso)
var last_drib := {}            # último regate terminado {move, until}: permite enlazar justo al acabar
var drib_used := {}            # (v0.12) regate -> momento (sim_time) en que empezó: enfriamiento por regate
var hist: Array = []           # [tiempo, posición, velocidad] de los últimos 0,6 s: lo que ve un defensor con retraso
var broke_t := -99.0           # último desequilibrio sufrido (defensor)
var active_left := {}          # (v0.9) habilidades activas en curso: id -> segundos que quedan
var cosmetic := ""             # (v0.9) habilidad estética (celebración) elegida
const BUF_MAX := 0.6           # cuánto espera una pulsación hecha durante otra acción
const DOWN_FIELDS := ["shoot_down", "pass_down", "action_down", "call_down", "screen_down", "cut_down"]

func setup(_game, _team: int, _slot: int, _cid: String) -> void:
	game = _game
	team = _team
	slot = _slot
	cid = _cid
	H = float(Db.chars[cid]["height"])
	name = "P%d_%d_%s" % [team, slot, cid]
	position_id = Db.position_of(cid)
	prof = Db.pos_profile(cid)

func pv(key: String, fallback := 1.0) -> float:
	return float(prof.get(key, fallback))

## Nivel de una habilidad equipada (0 si no la lleva).
func sk(id: String) -> int:
	return int(skills.get(id, 0))

func skv(id: String, key: String) -> float:
	return Db.skill_value(id, key, sk(id))

func skill_ready(id: String) -> bool:
	return sk(id) > 0 and skill_cd.get(id, 0.0) <= 0.0

func use_skill(id: String) -> void:
	skill_cd[id] = float(Db.skills[id].get("cooldown", 0.0))
	if game != null:
		game.skill_used(self, id)

func a(key: String) -> float:
	return Db.attr(cid, key) + float(attr_bonus.get(key, 0)) / 100.0

func forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))

func right() -> Vector3:
	return Vector3(-cos(yaw), 0, sin(yaw))

func flat_pos() -> Vector3:
	return Vector3(position.x, 0, position.z)

func dist_to(p) -> float:
	return Vector2(position.x - p.position.x, position.z - p.position.z).length()

func dist_to_point(v: Vector3) -> float:
	return Vector2(position.x - v.x, position.z - v.z).length()

func dist_rim() -> float:
	return Court.floor_dist_to_rim(position)

func busy() -> bool:
	return state != FREE

func approaching_rim() -> bool:
	var to_rim := Court.rim() - position
	to_rim.y = 0
	return vel.dot(to_rim.normalized()) > 1.2 or dist_rim() < 2.2

## Juego de espaldas: base del pívot, cerca de la zona.
func can_post() -> bool:
	return has_ball and position_id == "C" and dist_rim() < 5.6 and dist_rim() > 1.2 and state in [FREE, POST]

## Giro: base del alero, yendo hacia el aro con un defensor delante.
func can_spin() -> bool:
	# v0.3: giro automático del alero. Se conserva como consulta (pruebas antiguas); el giro se pide con
	# REGATE + joystick hacia el lado de la mano del balón (ver pick_dribble).
	if not has_ball or position_id != "SF" or state != FREE or game == null:
		return false
	if Vector2(vel.x, vel.z).length() < 2.2 or not approaching_rim():
		return false
	return _defender_ahead(1.9) != null

func _defender_ahead(dist: float):
	for d in game.teams[1 - team]:
		var to: Vector3 = d.position - position
		to.y = 0
		if to.length() < dist and to.normalized().dot((Court.rim() - position).normalized() * Vector3(1, 0, 1)) > 0.45:
			return d
	return null

func airborne() -> bool:
	return air > 0.05

## Punto lógico del balón cuando lo lleva este jugador (la mano dibujada lo corrige visualmente).
func ball_anchor() -> Vector3:
	if state in [SHOOT, DUNK, PASS, CATCH, LAYUP]:
		return flat_pos() + forward() * 0.32 + Vector3.UP * (H * 0.66 + air)
	var side := right() * (0.3 if hand == "R" else -0.3)
	return flat_pos() + side + forward() * 0.3 + Vector3.UP * 0.85

## Punto de alcance de las manos (rebote, tapón, recoger).
func reach_point() -> Vector3:
	var lift := H * 1.24 + pv("reach", 0.0) if state in [BLOCK, REBOUND] else H * 0.75
	return flat_pos() + forward() * 0.25 + Vector3.UP * (lift + air)

func on_got_ball() -> void:
	has_ball = true

func on_lost_ball() -> void:
	has_ball = false

# ------------------------------------------------------------------ bucle

func step(dt: float) -> void:
	steal_cd = maxf(0.0, steal_cd - dt)
	boost_t = maxf(0.0, boost_t - dt)
	brake_t = maxf(0.0, brake_t - dt)
	screened_t = maxf(0.0, screened_t - dt)
	boxed_t = maxf(0.0, boxed_t - dt)
	cut_t = maxf(0.0, cut_t - dt)
	cutting_t = maxf(0.0, cutting_t - dt)
	for k in skill_cd.keys():
		skill_cd[k] = maxf(0.0, skill_cd[k] - dt)
	for k in active_left.keys():
		active_left[k] = maxf(0.0, active_left[k] - dt)
	if intent.skill_down:
		activate_skill()
	elif not human and game != null and game.phase == "live":
		ai_actives()
	if human:
		_buffer_inputs(dt)
	if game != null:
		hist.append([game.sim_time, position, vel])
		while hist.size() > 2 and game.sim_time - float(hist[0][0]) > 0.6:
			hist.pop_front()
	var stam := a("stamina")
	if intent.sprint and vel.length() > 2.0 and state == FREE:
		energy = maxf(0.0, energy - dt * (0.26 - 0.12 * stam))
	else:
		energy = minf(energy_cap, energy + dt * (0.12 + 0.1 * stam) * (skv("ps_pulmones", "regen") if sk("ps_pulmones") > 0 else 1.0))
	# algunas acciones van más rápidas o lentas según la posición o una habilidad (st["tempo"])
	t += dt * float(st.get("tempo", 1.0))
	match state:
		FREE:
			_free(dt)
		STUN:
			# (v0.23) con los tobillos rotos resbala más (frena menos)
			_move(dt, 0.0, 3.2 if int(st.get("grade", 2)) == 3 else 6.0)
			if t >= st.get("dur", 0.4):
				_set_state(FREE)
		SHOOT:
			_shoot(dt)
		LAYUP:
			_layup(dt)
		DUNK:
			_dunk(dt)
		ALLEY_RUN:
			_alley_run(dt)
		PASS:
			_pass(dt)
		CATCH:
			_move(dt, _max_speed() * 0.5, 20.0)
			if _any_down():
				_set_state(FREE)
				_free(dt)
			elif t >= Db.anim_info("catch")["length"] * 0.9:
				_set_state(FREE)
		STEAL:
			_steal(dt)
		BLOCK, REBOUND:
			_jump_action(dt)
		CROSS:
			_set_state(FREE)     # (v0.4) ya no se usa: el crossover es un regate (DRIB)
		CELEBRATE:
			_move(dt, 0.0, 10.0)
			if t >= Db.anim_info(str(st.get("an", "celebrate")))["length"]:
				_set_state(FREE)
		FAKE:
			_move(dt, 0.0, 14.0)
			face_rim(dt, 12.0)
			if t >= 0.15 and _any_down():      # de la finta se puede salir tirando, pasando o regateando
				_set_state(FREE)
				_free(dt)
			elif t >= FAKE_LEN:
				_set_state(FREE)
		SCREEN:
			_screen(dt)
		POST:
			_post(dt)
		SPIN:
			_spin(dt)
		DRIB:
			_dribble(dt)
	if has_ball:
		position = Court.clamp_in_court(position)
	position = Court.clamp_player(position)

## (v0.16) Bloqueo de rebote: mientras se mantiene BLOQUEAR (o la IA lo decide) con el balón en el aire,
## se elige al rival más cercano y el jugador se coloca entre él y el aro, de espaldas, a pasos cortos.
## El empujón en sí lo hace el partido (Match._box_out) cuando hay contacto.
func _box_steer() -> void:
	box_on = false
	if not intent.box_held or has_ball or game == null:
		return
	var b: Ball = game.ball
	if not (b.is_free() or b.state == Ball.S.SHOT):
		return
	var cfg: Dictionary = Db.rules.get("box_out", {})
	if box_target == null or box_target.team == team or dist_to(box_target) > float(cfg.get("keep", 3.0)):
		box_target = game.box_pick(self)
	if box_target == null:
		return
	box_on = true
	var rim := Court.rim()
	rim.y = 0
	var to_rim: Vector3 = rim - box_target.position
	to_rim.y = 0
	if to_rim.length() < 0.05:
		return
	var spot: Vector3 = box_target.position + to_rim.normalized() * float(cfg.get("spot", 0.78))
	var d := spot - position
	d.y = 0
	var steer := Vector2(d.x, d.z)
	# el humano puede corregir con el joystick; si no lo mueve (o es la IA), se coloca solo
	if intent.move.length() < 0.5 or not human:
		intent.move = steer.normalized() * clampf(steer.length() / 0.6, 0.0, 1.0) if steer.length() > 0.06 else Vector2.ZERO

func _any_down() -> bool:
	for f in DOWN_FIELDS:
		if intent.get(f):
			return true
	return false

## Una pulsación hecha mientras el jugador está ocupado (pase, regate, robo...) no se pierde: se guarda
## hasta BUF_MAX y se aplica en cuanto puede actuar. Si caduca, queda registrada como perdida.
func _buffer_inputs(dt: float) -> void:
	var free_now := state in [FREE, CATCH, POST, SCREEN] or (state == FAKE and t >= 0.15) or drib_can_chain()
	if not free_now:
		for f in DOWN_FIELDS:
			if intent.get(f):
				if not buf.is_empty() and game != null:
					game.input_result(buf["pid"], "sustituida por otra pulsación")
				buf = {"f": f, "pid": intent.press_id, "age": 0.0, "tap": -1.0, "dir": intent.drib_dir}
				intent.set(f, false)
		if not buf.is_empty():
			if buf["f"] == "shoot_down" and intent.shoot_up and intent.tap_dur >= 0.0:
				buf["tap"] = intent.tap_dur
			buf["age"] += dt
			if buf["age"] > BUF_MAX:
				if game != null:
					game.input_result(buf["pid"], "perdida: ocupado (%s)" % state)
				buf = {}
	elif not buf.is_empty():
		if not _any_down():
			intent.set(buf["f"], true)
			intent.press_id = buf["pid"]
			intent.drib_dir = buf.get("dir", Vector2.ZERO)
			if buf["tap"] >= 0.0:
				intent.tap_dur = buf["tap"]
				intent.shoot_up = true
		buf = {}

## Resultado de la pulsación humana que provocó una acción (registro del laboratorio de controles).
func _res(what: String, pid := -2) -> void:
	if human and game != null:
		game.input_result(intent.press_id if pid == -2 else pid, what)

func _set_state(s: String, data := {}) -> void:
	state = s
	t = 0.0
	st = data
	if s == FREE:
		air = 0.0

# ------------------------------------------------------------------ movimiento

func _max_speed() -> float:
	var v := lerpf(float(Db.pace("speed_min", 4.4)), float(Db.pace("speed_max", 6.3)), a("speed")) * pv("speed")
	if cut_t > 0.0:
		v *= 1.2
	if has_ball:
		v *= 0.86 + 0.08 * a("handling")
		if game != null and game.drive_wall(self):
			v *= float(Db.rules["guard_arc"]["drive_slow"])   # arco (v0.7): defensor bien colocado en tu camino
	if box_on:
		return v * float(Db.pace("box_speed", 0.55))   # (v0.16) bloqueando: pasos cortos, sin esprintar
	if intent.sprint and energy > 0.04:
		v *= float(Db.pace("sprint", 1.22))
	elif defending and mark != null and dist_to(mark) < 3.0:
		v *= 0.9 if not intent.guard_held else 0.97   # postura defensiva: pasos laterales
	if active_on("act_racha"):
		v *= skv("act_racha", "speed")
	if boost_t > 0.0:
		v *= 1.18
	if power_on > 0.0 and game != null:
		v *= game.power.speed_mult(self)
	return v

func _accel() -> float:
	var acc := lerpf(float(Db.pace("accel_min", 16.0)), float(Db.pace("accel_max", 34.0)), a("accel")) * pv("accel")
	if boxed_t > 0.0:
		acc *= float(Db.rules.get("box_out", {}).get("boxed_accel", 0.5))   # (v0.16) le están sacando del sitio
	if screened_t > 0.0:
		acc *= 0.35   # desequilibrado tras chocar con una pantalla: le cuesta arrancar, no corre menos
	return acc

func _move(dt: float, max_speed: float, accel: float) -> void:
	var want := Vector3(intent.move.x, 0, intent.move.y) * max_speed
	var dv := want - vel
	# (v0.16) frenar o cambiar de sentido cuesta menos que arrancar: el arranque pesa, pero los pies paran a tiempo
	if dv.dot(vel) < 0.0 and vel.length() > 0.5:
		accel *= Db.pace("brake_k", 1.0)
	var lim := accel * dt
	if dv.length() > lim:
		dv = dv.normalized() * lim
	vel += dv
	position += vel * dt

func _face(dir: Vector3, dt: float, rate := 12.0) -> void:
	if dir.length() < 0.01:
		return
	var target := atan2(dir.x, dir.z)
	yaw = rotate_toward(yaw, target, rate * pv("turn") * dt)

func face_rim(dt: float, rate := 14.0) -> void:
	_face(Court.rim() - position, dt, rate)

func _free(dt: float) -> void:
	_box_steer()
	# defensa intensa: mantener DEFENSA te coloca entre tu marca y el aro, de cara a ella
	if intent.guard_held and defending and mark != null and not has_ball:
		var to_rim: Vector3 = Court.rim() - mark.position
		to_rim.y = 0
		var spot: Vector3 = mark.position + to_rim.normalized() * 1.05
		var d := spot - position
		d.y = 0
		var steer := Vector2(d.x, d.z)
		if steer.length() > 0.12 and intent.move.length() < 0.3:
			intent.move = steer.normalized() * clampf(steer.length() / 0.8, 0.3, 1.0)
	var before := vel
	_move(dt, _max_speed(), _accel())
	if before.length() > 4.0 and Vector3(intent.move.x, 0, intent.move.y).dot(before.normalized()) < -0.3:
		brake_t = 0.25
	if box_on:
		face_rim(dt, 12.0)     # (v0.16) bloqueo: de espaldas al rival, mirando al aro
	elif intent.face.length() > 0.01 and intent.move.length() < 0.5:
		_face(Vector3(intent.face.x, 0, intent.face.y), dt, 10.0)
	elif defending and mark != null and (dist_to(mark) < 3.2 or intent.guard_held) and not intent.sprint:
		_face(mark.position - position, dt, 14.0 if intent.guard_held else 10.0)
	elif vel.length() > 0.4:
		_face(vel, dt, 13.0)
	# acciones
	if has_ball:
		if intent.shoot_down:
			begin_shot()
		elif intent.pass_down:
			game.request_pass(self)
			_res("pase" if state == PASS else "pase: sin compañero")
		elif intent.action_down:
			if can_post() and intent.drib_dir.length() < 0.35:
				begin_post()
				_res("espaldas")
			else:
				var mv := pick_dribble(intent.drib_dir)
				if begin_dribble(mv):
					_res("regate: " + mv)
				elif drib_cd_left(mv) > 0.0:
					_res("regate: recargando")
					game.on_drib_fail(self, mv, drib_cost(mv), "cooldown")
				else:
					_res("regate: sin energía")
					game.on_drib_fail(self, mv, drib_cost(mv))
	elif str(game.cfg.get("mode", "")) == "contest":
		pass       # (v0.19) TRIPLE CONTEST: sin balón no se salta (se espera el siguiente del carro)
	else:
		if intent.shoot_down:
			if game.ball.is_free() or (game.ball.state == Ball.S.SHOT):
				begin_jump(REBOUND)
				_res("rebote")
			elif defending:
				begin_jump(BLOCK)
				_res("tapón")
			else:
				begin_jump(REBOUND)
				_res("salto")
		elif intent.action_down and defending:
			begin_steal()
			_res("robo" if state == STEAL else "robo: en recarga")
		elif intent.call_down:
			called_t = game.sim_time
			game.call_for_ball(self)
			_res("pedir")
		elif intent.screen_down:
			begin_screen()
			_res("pantalla")
		elif intent.cut_down:
			begin_cut()
			_res("corte" if cut_t > 0.0 else "corte: sin energía")

# ------------------------------------------------------------------ ofensiva

## Pulsar TIRAR con balón: cerca del aro hace bandeja o mate (acción contextual), si no, tiro en suspensión.
func begin_shot() -> void:
	var d := dist_rim()
	# (v0.5) giro → bandeja: el giro acaba con el paso de recogida, la bandeja llega desde 0,5 m más lejos
	var lay_r := 3.4
	if str(last_drib.get("move", "")) == "spin" and game.sim_time - float(last_drib.get("t", -9.0)) < 0.4 \
			or state == DRIB and str(st.get("move", "")) == "spin":
		lay_r += 0.5
	# (v0.9) bombita: penetrando a media distancia con un defensor encima
	if skill_ready("lay_bombita") and d >= 2.4 and d <= 4.8 and approaching_rim() and not can_dunk(d) \
			and game.nearest_rival_dist(self) < 2.0:
		_start_layup(false, "floater")
		use_skill("lay_bombita")
		_res("bombita")
		return
	# (v0.28) TERREMOTO: con el poder de mate activo machaca desde donde esté, aunque salga parado
	if game.power.dunk_on(self) and can_dunk(d):
		_start_dunk()
		_res("mate")
		return
	if d < lay_r and approaching_rim() or can_dunk(d) and approaching_rim():
		if can_dunk(d):
			_start_dunk()
			_res("mate")
		else:
			_start_layup()
			_res("bandeja")
		return
	var speed0 := Vector2(vel.x, vel.z).length()
	var mods := {}
	var tempo := pv("shot_tempo")
	# Recibir y tirar
	if skill_ready("sg_recibe") and game.sim_time - caught_t <= skv("sg_recibe", "window"):
		tempo *= skv("sg_recibe", "tempo")
		mods["bonus"] = mods.get("bonus", 0.0) + skv("sg_recibe", "bonus")
		use_skill("sg_recibe")
	# Paso atrás: joystick alejándose del aro con un defensor cerca
	var to_rim := (Court.rim() - position)
	to_rim.y = 0
	var away := Vector3(intent.move.x, 0, intent.move.y).dot(to_rim.normalized()) < -0.5 and intent.move.length() > 0.4
	var back := Vector3.ZERO
	if skill_ready("sg_atras") and away and game.nearest_rival_dist(self) < 2.2:
		back = -to_rim.normalized() * skv("sg_atras", "distance")
		mods["contest_mult"] = skv("sg_atras", "contest_mult")
		mods["prob_mult"] = skv("sg_atras", "prob_mult")
		use_skill("sg_atras")
	# Regate → tiro (v0.5): justo al salir de un regate (o en su ventana de enlace)
	var from_drib: bool = not last_drib.is_empty() and game.sim_time - float(last_drib.get("t", -9.0)) < 0.4
	if from_drib:
		var pm := str(last_drib.get("move", ""))
		if pm in ["legs", "retreat"] and away and back == Vector3.ZERO and game.nearest_rival_dist(self) < 2.6:
			# entre piernas / retroceso → paso atrás básico (la habilidad «Paso atrás» lo hace mejor)
			back = -to_rim.normalized() * 0.6
			mods["contest_mult"] = minf(float(mods.get("contest_mult", 1.0)), 0.8)
			mods["from_drib"] = "stepback"
		else:
			# parada y tiro: frenas con el último bote; la velocidad penaliza la mitad (la habilidad
			# «Tiro tras parada» la quita del todo). La ventaja del regate es la separación, no el tiro en sí.
			mods["half_balance"] = true
			mods["from_drib"] = "pullup"
	# (v0.9) Fade: con un defensor pegado, tiras echándote hacia atrás
	var fade := Vector3.ZERO
	if skill_ready("sh_fade") and back == Vector3.ZERO and game.nearest_rival_dist(self) < 1.5 and d > 2.2:
		fade = -to_rim.normalized() * skv("sh_fade", "distance")
		mods["contest_mult"] = minf(float(mods.get("contest_mult", 1.0)), skv("sh_fade", "contest_mult"))
		mods["prob_mult"] = float(mods.get("prob_mult", 1.0)) * skv("sh_fade", "prob_mult")
		use_skill("sh_fade")
	# Tiro tras parada
	if skill_ready("sf_parada") and speed0 > 3.0:
		mods["no_balance"] = true
		mods["bonus"] = mods.get("bonus", 0.0) + skv("sf_parada", "bonus")
		use_skill("sf_parada")
	# (Reborn) forma de tiro equipada (rápido, alto…): animación propia, ritmo y presión del defensor
	var form := Db.shot_form(shot_form)
	if fade == Vector3.ZERO and str(form.get("id", "base")) != "base":
		tempo *= float(form.get("tempo", 1.0))
		mods["contest_mult"] = float(mods.get("contest_mult", 1.0)) * float(form.get("contest", 1.0))
		mods["prob_mult"] = float(mods.get("prob_mult", 1.0)) * float(form.get("prob", 1.0))
	_set_state(SHOOT, {"released": false, "rel_t": 0.0, "delay": 0.0, "press_up": -1.0, "speed0": speed0,
		"tempo": tempo, "mods": mods, "back": back, "pid": intent.press_id})
	if fade != Vector3.ZERO:
		st["fade"] = fade
		st["an"] = "fadeaway"
	elif str(form.get("anim", "shoot")) != "shoot":
		st["an"] = str(form["anim"])
		st["form"] = str(form["id"])
	vel *= 0.25
	game.on_shot_start(self)

func dunk_range_bonus() -> float:
	return pv("dunk_range", 0.0) + (skv("pf_potente", "range_bonus") if sk("pf_potente") > 0 else 0.0) \
		+ (skv("dk_tomahawk", "range_bonus") if sk("dk_tomahawk") > 0 else 0.0)

func can_dunk(d: float) -> bool:
	if game != null and game.power.dunk_on(self):
		return d < game.power.val(self, "reach", 4.5)      # (v0.28) TERREMOTO: salta desde lejos
	var dk := dunk_attr()
	var extra := dunk_range_bonus()
	if dk >= 0.6:
		# (v0.19) en DUNK BATTLE la ventana es más amplia: con el dedo y esprintando, 3,3 m se cruzan en medio segundo
		var reach := 3.9 if game != null and bool(game.cfg.get("dunk_open", false)) else 3.3
		return d < reach + extra
	if dk >= 0.45:
		return d < 2.6 + extra and intent.sprint and game != null and game.lane_open(self, 1.4)
	return false

## (v0.19) En DUNK BATTLE todos pueden machacar (cfg.dunk_open): el concurso puntúa el mate, no quién llega.
func dunk_attr() -> float:
	if game != null and bool(game.cfg.get("dunk_open", false)):
		return maxf(a("dunk"), 0.62)
	return a("dunk")

func _shoot(dt: float) -> void:
	face_rim(dt, 16.0)
	_move(dt, 0.0, 9.0)
	var ev_to := Db.ev("shoot", "takeoff")
	var ev_rel := Db.ev("shoot", "release")
	var ev_land := Db.ev("shoot", "land")
	var length: float = Db.anim_info("shoot")["length"]
	if not st["released"]:
		if st["press_up"] < 0.0:
			# Fin de la pulsación. Si se conoce la duración REAL del toque (humano), manda esa: así un toque
			# corto es finta aunque los FPS sean bajos y la suelta llegue tarde a la simulación.
			var up_real := -1.0
			if intent.shoot_up and intent.tap_dur >= 0.0:
				up_real = intent.tap_dur
			elif intent.shoot_up or not intent.shoot_held:
				up_real = t / float(st.get("tempo", 1.0))
			if up_real >= 0.0:
				st["press_up"] = up_real * float(st.get("tempo", 1.0))
				if up_real < FAKE_WINDOW:
					var pid: int = st.get("pid", -1)
					_set_state(FAKE)
					air = 0.0
					game.on_fake(self)
					_res("finta", pid)
					return
		# paso atrás: el desplazamiento ocurre antes del despegue
		var back: Vector3 = st.get("back", Vector3.ZERO)
		if back.length() > 0.0 and t < ev_to:
			position += back * (dt * float(st.get("tempo", 1.0)) / ev_to)
		# (v0.14) mantener pulsado suelta solo, pero TARDE: el buen tiro hay que soltarlo a tiempo
		var max_hold := ev_rel + float(Db.rules["shot_timing"]["auto_release"])
		var min_rel := ev_to + 0.05
		if (st["press_up"] >= 0.0 and t >= min_rel) or t >= max_hold:
			var timing: float = (st["press_up"] if st["press_up"] >= 0.0 else t) - ev_rel + intent.release_bias
			st["released"] = true
			st["rel_t"] = t
			st["delay"] = maxf(0.0, t - ev_rel)
			game.release_shot(self, timing, st["speed0"])
			_res("tiro", int(st.get("pid", -1)))
	# (v0.9) fade: se aleja del aro durante el salto
	var fade_v: Vector3 = st.get("fade", Vector3.ZERO)
	if fade_v.length() > 0.0 and t >= ev_to and t < ev_land:
		position += fade_v * (dt * float(st.get("tempo", 1.0)) / (ev_land - ev_to))
	var tt := t - float(st["delay"]) if st["released"] else minf(t, ev_rel)
	var h := lerpf(0.42, 0.72, a("jump"))
	air = _arc(tt, ev_to, ev_land, h)
	if st["released"] and t - float(st["delay"]) >= length * 0.82:
		_set_state(FREE)
	elif st["released"] and t - float(st["delay"]) >= ev_land + 0.08 and intent.move.length() > 0.3:
		_set_state(FREE)  # cancelar la recuperación para responder rápido

func _start_layup(hook := false, an := "") -> void:
	var to_rim := Court.rim() - position
	to_rim.y = 0
	_set_state(LAYUP, {"from": flat_pos(), "dir": to_rim.normalized(), "released": false, "hook": hook})
	if an == "floater":
		# bombita: medio paso y salto corto; el balón sale desde lejos
		st["an"] = "floater"
		st["goal"] = flat_pos() + to_rim.normalized() * 0.45
		game.on_shot_start(self)
		return
	# (v0.9) paso europeo: con un defensor delante, zigzag hacia el lado contrario a él
	if not hook and skill_ready("lay_euro"):
		var dd = game.front_defender(self, 2.2)
		if dd != null:
			var side := Vector3(-to_rim.z, 0, to_rim.x).normalized()
			var rel: Vector3 = dd.position - position
			var sgn := -1.0 if rel.dot(side) > 0.0 else 1.0
			st["an"] = "euro"
			st["euro_side"] = side * sgn
			use_skill("lay_euro")
			_res("paso europeo")
	# (v0.10) gancho en carrera: con un rival pegado (y sin europeo), la bandeja se convierte en gancho
	# lanzado desde algo más lejos, con el cuerpo entre el balón y el defensor
	if not hook and str(st.get("an", "")) != "euro" and skill_ready("lay_gancho") and game.nearest_rival_dist(self) < 1.6 \
			and to_rim.length() > 2.0:
		hook = true
		st["hook"] = true
		st["run_hook"] = true
		var g_hook: Vector3 = Court.rim() - to_rim.normalized() * 1.7
		g_hook.y = 0.0
		st["goal"] = g_hook
		use_skill("lay_gancho")
		_res("gancho en carrera")
	elif hook:
		# gancho: medio paso hacia el aro, sin carrera
		st["goal"] = flat_pos() + to_rim.normalized() * minf(0.6, maxf(0.0, to_rim.length() - 1.0))
	# bandeja a contramano: con un defensor cerca, protege el balón con el cuerpo
	if not hook and skill_ready("sf_reversa") and game.nearest_rival_dist(self) < 2.0:
		st["reverse"] = true
		use_skill("sf_reversa")
	game.on_shot_start(self)

func _layup(dt: float) -> void:
	var an := "hook" if st.get("hook", false) else str(st.get("an", "layup"))
	var ev_to := Db.ev(an, "takeoff")
	var ev_rel := Db.ev(an, "release")
	var ev_land := Db.ev(an, "land")
	face_rim(dt, 16.0)
	# avanza hacia un punto a 0,9 m del aro hasta soltar
	var goal: Vector3 = st["goal"] if st.has("goal") else Court.rim() - st["dir"] * 0.9
	goal.y = 0
	if an == "euro":
		# zigzag: hasta el primer paso hacia un lado (0,6 m), luego cruza hacia la línea del aro
		var s1 := Db.ev("euro", "step1")
		var es: Vector3 = st["euro_side"]
		if t < s1 + 0.12:
			goal = flat_pos() + es * 0.6 + st["dir"] * 0.35
		else:
			goal = Court.rim() - st["dir"] * 0.9 - es * 0.25
			goal.y = 0
	var rem := maxf((Db.ev("euro", "step1") + 0.12 if an == "euro" and t < Db.ev("euro", "step1") + 0.12 else ev_rel) - t, 0.05)
	var d := goal - flat_pos()
	if t < ev_rel:
		vel = d / rem if d.length() > 0.05 else Vector3.ZERO
		vel = vel.limit_length(7.5)
	else:
		vel = vel.lerp(Vector3.ZERO, clampf(dt * 6.0, 0, 1))
	position += vel * dt
	air = _arc(t, ev_to, ev_land, lerpf(0.55, 0.85, a("jump")) * (0.75 if an == "floater" else 1.0))
	if not st["released"] and t >= ev_rel:
		st["released"] = true
		game.release_layup(self)
	if t >= Db.anim_info(an)["length"] * 0.85:
		_set_state(FREE)

func _start_dunk() -> void:
	var to_rim := Court.rim() - position
	to_rim.y = 0
	var dir := to_rim.normalized()
	_set_state(DUNK, {"from": flat_pos(), "dir": dir, "slammed": false, "blocked": false, "an": pick_dunk()})
	game.on_shot_start(self)
	_spin_sfx()

## (v0.9) Qué mate sale: molino si estás solo (habilidad), hachazo con la habilidad, a una mano lanzado en
## carrera, y si no el de dos manos.
func pick_dunk() -> String:
	if force_dunk != "":
		return force_dunk
	var near: float = game.nearest_rival_dist(self) if game != null else 9.0
	if skill_ready("dk_molino") and near > 2.5:
		use_skill("dk_molino")
		return "dunk_windmill"
	if sk("dk_tomahawk") > 0 and (near < 2.5 or dist_rim() > 2.6 + pv("dunk_range", 0.0)):
		use_skill("dk_tomahawk")
		return "dunk_tomahawk"
	if Vector2(vel.x, vel.z).length() > 4.2 and near > 1.6:
		return "dunk_one"
	return "dunk"

## (v0.10) soplido del brazo en el molino
func _spin_sfx() -> void:
	if game != null and not game.headless and str(st.get("an", "")) in ["dunk_windmill", "alley_windmill"]:
		Sfx.play("spin_whoosh", -6.0)

## Altura del salto necesaria para que el balón quede sobre el aro en el fotograma del mate.
func dunk_height() -> float:
	return maxf(0.6, Court.rim().y + 0.22 - H * (2.02 / 1.85))

## Alley-oop (v0.7): corre hacia el aro sin balón; al llegar la hora salta (animación «alley») para que
## el pase le llegue a las manos en el fotograma de recepción («catch») y machaca en el del mate.
func begin_alley(jump_at: float, an := "alley") -> void:
	var to_rim := Court.rim() - position
	to_rim.y = 0
	_set_state(ALLEY_RUN, {"jump_at": jump_at, "dir": to_rim.normalized(), "an": an})

## (v0.10) Qué alley-oop sale (se decide al lanzar el pase, con la presión sobre el punto de recepción):
## molino si nadie llega (habilidad), hachazo con la habilidad, a una mano si entra desde el ala (más de
## 35° respecto al eje del aro) sin presión, y si no (de frente o con un defensor cerca) el de dos manos.
func pick_alley(press: float) -> String:
	if force_dunk != "":
		return str(Db.modes.get("dunk", {}).get("dunks", {}).get(force_dunk, {}).get("alley", "alley"))
	if skill_ready("dk_molino") and press < 0.35:
		use_skill("dk_molino")
		return "alley_windmill"
	if sk("dk_tomahawk") > 0:
		use_skill("dk_tomahawk")
		return "alley_tomahawk"
	var r := position - Court.rim()
	if press < 0.25 and absf(rad_to_deg(atan2(r.x, r.z))) > 35.0:
		return "alley_one"
	return "alley"

func _alley_run(dt: float) -> void:
	var dir: Vector3 = st["dir"]
	var spot: Vector3 = Court.rim() - dir * 1.7
	spot.y = 0
	var d := spot - flat_pos()
	var want := d.normalized() * minf(_max_speed() * 1.15, d.length() / maxf(float(st["jump_at"]) - game.sim_time, 0.1)) if d.length() > 0.1 else Vector3.ZERO
	vel = vel.lerp(want, clampf(dt * 10.0, 0.0, 1.0))
	position += vel * dt
	face_rim(dt, 14.0)
	if game.sim_time >= float(st["jump_at"]):
		_set_state(DUNK, {"from": flat_pos(), "dir": dir, "slammed": false, "blocked": false, "an": str(st.get("an", "alley"))})
		_spin_sfx()
	elif t > 2.5:
		_set_state(FREE)

func _dunk(dt: float) -> void:
	var an: String = str(st.get("an", "dunk"))
	var ev_to := Db.ev(an, "takeoff")
	var ev_slam := Db.ev(an, "slam")
	var ev_off := Db.ev(an, "release_rim")
	var ev_land := Db.ev(an, "land")
	var dir: Vector3 = st["dir"]
	face_rim(dt, 18.0)
	var spot: Vector3 = Court.rim() - dir * 0.5
	spot.y = 0
	if t < ev_slam:
		var rem := maxf(ev_slam - t, 0.05)
		var d := spot - flat_pos()
		vel = (d / rem).limit_length(8.5) if t > ev_to * 0.5 else vel * 0.9 + d.normalized() * 0.4
		position += vel * dt
	elif t < ev_off:
		vel = Vector3.ZERO
	else:
		vel = -dir * 1.2
		position += vel * dt
	var hpk := dunk_height()
	if t < ev_to:
		air = 0.0
	elif t < ev_slam:
		var u := (t - ev_to) / (ev_slam - ev_to)
		air = hpk * (1.0 - (1.0 - u) * (1.0 - u))
	elif t < ev_off:
		air = hpk - 0.12 * (t - ev_slam) / (ev_off - ev_slam)
	elif t < ev_land:
		var u2 := (t - ev_off) / (ev_land - ev_off)
		air = (hpk - 0.12) * (1.0 - u2 * u2)
	else:
		air = 0.0
	if not st["slammed"] and not st["blocked"] and t >= ev_slam:
		st["slammed"] = true
		game.dunk_slam(self)
	if t >= Db.anim_info(an)["length"]:
		_set_state(FREE)

func begin_pass(target) -> void:
	_set_state(PASS, {"target": target, "released": false, "an": "pass"})
	vel *= 0.4
	# (v0.9) pase sin mirar (con tu defensor encima) o picado (con un rival cerca de la línea)
	if game == null or target == null:
		return
	if skill_ready("pa_ciego") and game.nearest_rival_dist(self) < 2.0:
		st["an"] = "pass_nolook"
		use_skill("pa_ciego")
	elif skill_ready("pa_picado") and game.lane_rival_dist(self, target) < 1.2:
		st["an"] = "pass_bounce"
		use_skill("pa_picado")
	elif skill_ready("pa_espalda") and behind_pass_ok(target):
		# (v0.10) por la espalda: en carrera hacia un compañero que queda a un lado o detrás; no frena
		st["an"] = "pass_behind"
		vel = vel / 0.4 * p_espalda_keep()
		use_skill("pa_espalda")

## (v0.10) Pase por la espalda: vas corriendo (≥ 2,2 m/s) y el compañero queda a más de 70° de tu dirección.
func behind_pass_ok(target) -> bool:
	var v := Vector2(vel.x, vel.z) / 0.4
	if v.length() < 2.2:
		return false
	var to := Vector2(target.position.x - position.x, target.position.z - position.z)
	return to.length() > 1.0 and absf(rad_to_deg(v.angle_to(to))) > 70.0

func p_espalda_keep() -> float:
	return skv("pa_espalda", "keep_speed")

func _pass(dt: float) -> void:
	var tg = st["target"]
	if tg != null and str(st.get("an", "")) != "pass_behind":
		_face(tg.position - position, dt, 18.0)
	if str(st.get("an", "")) == "pass_behind":
		position += vel * dt        # sigue corriendo: no se gira hacia el compañero
	else:
		_move(dt, _max_speed() * 0.3, 12.0)
	if not st["released"] and t >= Db.ev(str(st.get("an", "pass")), "release"):
		st["released"] = true
		game.release_pass(self, tg)
	if t >= Db.anim_info("pass")["length"] * 0.8:
		_set_state(FREE)

func begin_catch() -> void:
	_set_state(CATCH)

## Compatibilidad (v0.2-v0.4): el antiguo «cambio de mano» es ahora el crossover del sistema de regates.
func begin_crossover() -> void:
	begin_dribble("cross")

# ------------------------------------------------------------------ regates (v0.5)
# Ver data/dribbles.json y docs/DRIBBLES.md. Un regate es: amago (lo primero que ve el defensor), salida
# explosiva en el momento «cut», cambio de mano (si lo tiene) cuando la otra mano recoge el balón, y una
# ventana de enlace («chain») desde la que se puede tirar, pasar o empezar otro regate sin esperar al final.

## Ejes de referencia de los regates: [hacia el aro, derecha del jugador mirando al aro].
func drib_basis() -> Array:
	var f := Court.rim() - position
	f.y = 0
	if f.length() < 1.2:
		f = forward()
	f = f.normalized()
	return [f, Vector3(-f.z, 0, f.x)]

## Lo que ve un defensor que reacciona con «delay» s de retraso: [posición, velocidad] de entonces.
func seen(delay: float) -> Array:
	if hist.is_empty() or game == null:
		return [position, vel]
	var when: float = game.sim_time - delay
	for i in range(hist.size() - 1, -1, -1):
		if float(hist[i][0]) <= when:
			return [hist[i][1], hist[i][2]]
	return [hist[0][1], hist[0][2]]

## Lado de la mano del balón (vector en el suelo).
func ball_side() -> Vector3:
	var r: Vector3 = drib_basis()[1]
	return r if hand == "R" else -r

## Ángulo del joystick en grados (0 = hacia el aro, 90 = lado de la mano libre, 180 = alejarse,
## 270 = lado de la mano del balón).
func drib_angle(stick: Vector2) -> float:
	var f: Vector3 = drib_basis()[0]
	var sv := Vector3(stick.x, 0, stick.y)
	return fposmod(rad_to_deg(atan2(sv.dot(-ball_side()), sv.dot(f))), 360.0)

## Regates permitidos para mi posición y mis habilidades equipadas.
func drib_allowed() -> Array:
	var doc: Dictionary = Db.dribbles_doc
	var out: Array = (doc["allowed"].get(position_id, ["cross"]) as Array).duplicate()
	for sid in doc.get("skill_unlocks", {}):
		if sk(sid) > 0:
			for m in doc["skill_unlocks"][sid]:
				if not m in out:
					out.append(m)
	return out

## Regate según el joystick en el momento de pulsar (sin joystick: el regate firma de la posición).
## Si mi posición no tiene ese regate, sale el más parecido que sí tenga (tabla «fallback»).
func pick_dribble(stick: Vector2) -> String:
	var doc: Dictionary = Db.dribbles_doc
	var mv: String = doc["signature"].get(position_id, "cross")
	if stick.length() >= 0.35:
		var ang := drib_angle(stick)
		if ang >= 330.0:
			ang -= 360.0
		for sc in doc["sectors"]:
			if ang >= float(sc["from"]) and ang < float(sc["to"]):
				mv = sc["move"]
	var allowed := drib_allowed()
	var guard := 0
	while not mv in allowed and guard < 6:
		mv = doc["fallback"].get(mv, "cross")
		guard += 1
	return drib_variant(mv)

## (v0.24) Regate variante si llevo equipada su habilidad (dribbles.json → "variants"): el crossover pasa a
## ser doble cruce, etc. Se aplica también en begin_dribble, así que la IA los usa igual.
func drib_variant(mv: String) -> String:
	var vs: Dictionary = Db.dribbles_doc.get("variants", {})
	for sid in vs.keys():
		if sid.begins_with("_") or not vs[sid] is Dictionary:
			continue
		if vs[sid].has(mv) and sk(sid) > 0:
			return str(vs[sid][mv])
	return mv

## (v0.12) Segundos que faltan para poder repetir este regate (0 = listo). Ver dribbles.json, «cd».
func drib_cd_left(mv: String) -> float:
	if game == null or not drib_used.has(mv):
		return 0.0
	return maxf(0.0, drib_cd_max(mv) - (game.sim_time - float(drib_used[mv])))

func drib_cd_max(mv: String) -> float:
	return float(Db.drib(mv).get("cd", 0.0))

## Coste real del próximo regate: base × posición × (1 + 50 % por cada regate de los últimos 2,5 s).
func drib_cost(mv: String) -> float:
	if game != null and game.power.on(self, "dribble"):
		return 0.0      # (v0.28) RELÁMPAGO: los regates no gastan
	var doc: Dictionary = Db.dribbles_doc
	var fat: Dictionary = doc["fatigue"]
	var now: float = game.sim_time if game != null else 0.0
	var recent := 0
	for x in drib_log:
		if now - float(x) < float(fat["window"]):
			recent += 1
	var posk: float = {"PG": 0.6, "SG": 0.8, "SF": 0.9, "PF": 1.0, "C": 1.1}.get(position_id, 1.0)
	var skm := skv("x_manos", "cost_mult") if sk("x_manos") > 0 else 1.0
	return float(Db.drib(mv)["cost"]) * posk * skm * (1.0 + float(fat["per_move"]) * recent)

## ¿Estoy en la ventana de enlace de un regate? (se puede tirar, pasar u otro regate ya)
func drib_can_chain() -> bool:
	return state == DRIB and t >= float(st.get("chain", 99.0))

func begin_dribble(mv: String) -> bool:
	if not has_ball or game == null:
		return false
	mv = drib_variant(mv)
	if not Db.dribbles_doc["moves"].has(mv):
		push_warning("regate desconocido: " + mv)
		return false
	var d: Dictionary = Db.drib(mv)
	var cost := drib_cost(mv)
	if energy < cost or drib_cd_left(mv) > 0.0:
		return false
	if state == DRIB:
		_end_dribble()      # encadenado: termina el anterior (completa el cambio de mano y deja last_drib)
	var doc: Dictionary = Db.dribbles_doc
	var fat: Dictionary = doc["fatigue"]
	var now: float = game.sim_time
	var combo := drib_can_chain() or (not last_drib.is_empty() and now <= float(last_drib.get("until", -1.0)))
	var prev := str(st.get("move", "")) if state == DRIB else str(last_drib.get("move", ""))
	energy -= cost
	drib_used[mv] = now
	drib_log.append(now)
	while drib_log.size() > 8:
		drib_log.pop_front()
	var low := energy < float(fat["low_energy"])
	var tempo: float = float(doc["tempo_pos"].get(position_id, 1.0))
	if low:
		tempo *= float(fat["low_tempo"])
	var data := {"move": mv, "from": hand, "switched": false, "cut_done": false, "combo": combo, "prev": prev,
		"low": low, "d_start": game.nearest_rival_dist(self),
		"ang": drib_angle(intent.drib_dir) if intent.drib_dir.length() >= 0.35 else -1.0}
	# Cambio relámpago (habilidad): el crossover es más corto y explosivo
	var kick := 1.0
	if mv == "cross" and skill_ready("pg_relampago") and game.nearest_rival_dist(self) < 2.4:
		tempo /= skv("pg_relampago", "duration_mult")
		data["break_bonus"] = skv("pg_relampago", "break_bonus")
		kick = skv("pg_relampago", "boost")
		use_skill("pg_relampago")
	data["tempo"] = tempo
	# calidad: manejo, energía y encadenar en la ventana buena
	var q := 0.3 + 0.5 * a("handling") + (0.15 if combo else 0.0) + (0.05 if energy > 0.6 else 0.0) - (0.2 if low else 0.0)
	var vsk := str(d.get("skill", ""))
	if vsk != "" and sk(vsk) > 0:
		q += skv(vsk, "q")       # (v0.24) habilidad del regate variante
	data["q"] = clampf(q + float(data.get("break_bonus", 0.0)), 0.0, 1.0)
	# direcciones (el regate se hace de cara al aro)
	var basis := drib_basis()
	var f: Vector3 = basis[0]
	var bs := ball_side()
	var fs := -bs
	var ex: Dictionary = d["exit"]
	var lat := float(ex["lateral"])
	var fw := float(ex["forward"])
	var exitv := Vector3.ZERO
	match str(ex["dir"]):
		"free", "back_free", "fwd_free":
			exitv = fs * lat + f * fw
		"ball":
			exitv = bs * lat + f * fw
		"away":
			exitv = f * fw
		"stick":
			var sv := Vector3(intent.drib_dir.x, 0, intent.drib_dir.y)
			exitv = (sv.normalized() if sv.length() > 0.35 else f) * fw
	exitv *= kick * (0.85 + 0.3 * float(data["q"]))
	data["exit"] = exitv
	var sl: Dictionary = d["sell"]
	var sellv := Vector3.ZERO
	match str(sl["dir"]):
		"ball":
			sellv = bs * float(sl["speed"]) + f * 0.4
		"forward":
			sellv = f * float(sl["speed"])
		"free":
			sellv = fs * float(sl["speed"]) + f * 0.4
	data["sell"] = sellv
	data["sell_until"] = float(sl["until"])
	data["sell_kind"] = str(sl["dir"])
	var anim: String = str(d["anim"]) + ("_L" if hand == "L" else "")
	data["anim"] = anim
	data["len"] = float(Db.anim_info(anim).get("length", 0.5))
	data["cut"] = Db.ev(anim, "cut", 0.12)
	data["chain"] = Db.ev(anim, "chain", data["len"] * 0.75)
	data["switch"] = Db.ev(anim, "switch", 99.0)
	if mv == "spin":
		data["chain"] = 0.4
		data["right_turn"] = hand == "R"
		data["side"] = bs
	_set_state(DRIB, data)
	yaw = atan2(f.x, f.z) if mv != "retreat" else yaw
	game.on_dribble(self, mv)
	return true

## Exposición del balón ahora mismo (0 protegido .. 1 delante y suelto). La usa el robo.
func drib_exposure() -> float:
	if state != DRIB:
		return 0.4
	var e := 0.4
	for row in Db.drib(str(st["move"]))["exposure"]:
		if t >= float(row[0]) and t < float(row[1]):
			e = float(row[2])
	if st.get("low", false):
		e += float(Db.dribbles_doc["fatigue"]["low_exposure"])
	return clampf(e, 0.0, 1.0)

func _dribble(dt: float) -> void:
	var mv: String = st["move"]
	var f: Vector3 = drib_basis()[0]
	if mv != "spin":
		_face(f if mv != "retreat" else f, dt, 10.0)
	if mv == "spin":
		var u := clampf(t / 0.5, 0.0, 1.0)
		var lat_dir: Vector3 = st["side"]
		var want := (lat_dir * cos(u * PI * 0.5) + f * sin(u * PI * 0.5)).normalized() * _max_speed() * (0.85 + 0.15 * float(st["q"]))
		vel = vel.lerp(want, clampf(dt * 14.0, 0, 1))
		position += vel * dt
		if not st["cut_done"] and t >= float(st["cut"]):
			st["cut_done"] = true
			game.on_drib_cut(self, mv, lat_dir)
	elif t < float(st["sell_until"]) and not st["cut_done"]:
		# amago: lo que ve primero el defensor
		var target: Vector3 = st["sell"]
		vel = vel.move_toward(target, 26.0 * dt)
		position += vel * dt
	elif not st["cut_done"] and t >= float(st["cut"]):
		st["cut_done"] = true
		var ev: Vector3 = st["exit"]
		vel = ev
		boost_t = float(Db.drib(mv)["exit"]["boost"])
		if game != null:
			drib_exit_t = game.sim_time
		if sk("ex_vex") > 0:
			boost_t *= skv("ex_vex", "boost_len")    # (v0.17) VEX: primer paso más largo
		position += vel * dt
		game.on_drib_cut(self, mv, ev.normalized() if ev.length() > 0.01 else f)
	elif not st["cut_done"]:
		# entre el amago y la salida: frenada controlada
		vel = vel.move_toward(Vector3.ZERO, 14.0 * dt)
		position += vel * dt
	elif t < float(st["chain"]):
		# la salida conserva su impulso (sin deslizar: frena poco a poco)
		vel = vel.move_toward(Vector3.ZERO, 3.5 * dt)
		position += vel * dt
	else:
		_move(dt, _max_speed(), _accel())
	if not st["switched"] and t >= float(st["switch"]):
		st["switched"] = true
		hand = "L" if st["from"] == "R" else "R"
	if drib_can_chain() and _any_down():
		_end_dribble()
		_free(dt)
		return
	if t >= float(st["len"]):
		_end_dribble()

func _end_dribble() -> void:
	if not st["switched"] and float(st.get("switch", 99.0)) < 50.0:
		hand = "L" if st["from"] == "R" else "R"
	last_drib = {"move": st["move"], "until": game.sim_time + 0.35, "t": game.sim_time}
	_set_state(FREE)

## Pierde el equilibrio (defensor que mordió un amago): sigue un instante hacia donde iba y se recompone.
func lose_balance(dur: float, toward: Vector3, grade := 2) -> void:
	broke_t = game.sim_time if game != null else 0.0
	var side := "R" if toward.dot(right()) > 0.0 else "L"
	_set_state(STUN, {"dur": dur, "stumble": true, "side": side, "grade": clampi(grade, 1, 3)})


# ------------------------------------------------------------------ sin balón y movimientos base

## Pantalla: se planta y frena al defensor que choque con él. Moverse tras 0,35 s la cancela.
func begin_screen() -> void:
	_set_state(SCREEN, {})
	vel *= 0.2
	game.on_screen(self)

func _screen(dt: float) -> void:
	_move(dt, 0.0, 22.0)
	var bh = game.ball_handler()
	if bh != null and bh.team == team:
		_face(bh.position - position, dt, 8.0)
	if _any_down():
		_set_state(FREE)
		_free(dt)
	elif t > 1.6 or (t > 0.35 and intent.move.length() > 0.5) or (has_ball):
		_set_state(FREE)

## Corte: arrancada hacia el aro y pide el balón.
func begin_cut() -> void:
	if energy < 0.05:
		return
	energy -= 0.05
	cut_t = 0.8
	cutting_t = 1.8
	boost_t = 0.5
	var to_rim := Court.rim() - position
	to_rim.y = 0
	vel += to_rim.normalized() * 2.0
	called_t = game.sim_time
	game.call_for_ball(self, true)

## Juego de espaldas (C): de espaldas al aro, gana terreno empujando; TIRAR hace un gancho, ACCIÓN sale.
func begin_post() -> void:
	_set_state(POST, {"push": 0.0})
	vel *= 0.3
	game.on_post(self)

func _post(dt: float) -> void:
	var to_rim := Court.rim() - position
	to_rim.y = 0
	var dir := to_rim.normalized()
	_face(-dir, dt, 10.0)   # de espaldas
	# empuje: avanza hacia el aro poco a poco, más si es fuerte y el defensor es débil
	var push := 0.0
	var mv := Vector3(intent.move.x, 0, intent.move.y)
	if mv.dot(dir) > 0.3:
		var def = _defender_ahead(1.6)
		var res: float = 0.0 if def == null else def.a("strength")
		push = lerpf(0.9, 1.6, a("strength")) * (1.0 - 0.45 * res)
	vel = vel.lerp(dir * push + right() * mv.dot(right()) * 1.2, clampf(dt * 8.0, 0, 1))
	position += vel * dt
	if not has_ball:
		_set_state(FREE)
	elif intent.shoot_down:
		_start_layup(true)      # gancho
		_res("gancho")
	elif intent.pass_down:
		_set_state(FREE)
		game.request_pass(self)
		_res("pase")
	elif intent.action_down or t > 3.2 or dist_rim() < 1.2:
		if intent.action_down:
			_res("encarar")
		_set_state(FREE)
		vel = dir * 2.0

## Giro (SF): rodea al defensor que tiene delante.
func begin_spin() -> void:
	if energy < 0.1:
		return
	energy -= 0.1
	var to_rim := Court.rim() - position
	to_rim.y = 0
	var dir := to_rim.normalized()
	var def = _defender_ahead(1.9)
	var side := right()
	if def != null and (def.position - position).dot(right()) > 0:
		side = -side
	_set_state(SPIN, {"dir": dir, "side": side, "yaw0": yaw, "beat": false, "right_turn": side.dot(right()) > 0.0})
	game.on_spin(self, def)

func _spin(dt: float) -> void:
	var dir: Vector3 = st["dir"]
	var side: Vector3 = st["side"]
	var u := clampf(t / 0.5, 0.0, 1.0)
	# arco: primero de lado, luego hacia el aro
	var want := (side * cos(u * PI * 0.5) + dir * sin(u * PI * 0.5)).normalized() * _max_speed() * 0.95
	vel = vel.lerp(want, clampf(dt * 14.0, 0, 1))
	position += vel * dt
	if t >= 0.5:
		_set_state(FREE)
		boost_t = 0.4

# ------------------------------------------------------------------ defensa

func begin_steal() -> void:
	if steal_cd > 0.0:
		return
	steal_cd = 0.9
	_set_state(STEAL, {"tried": false})
	if mark != null:
		_face(mark.position - position, 1.0, 100.0)
	vel += forward() * 2.0

func _steal(dt: float) -> void:
	_move(dt, 1.5, 10.0)
	var w := Db.ev_window("steal", "window")
	if not st["tried"] and t >= w.x and t <= w.y:
		var res: int = game.try_steal(self)
		if res >= 0:
			st["tried"] = true
			if res == 0:
				st["fail"] = true
	if t >= Db.anim_info("steal")["length"]:
		if st.get("fail", false):
			_set_state(STUN, {"dur": 0.32})   # recuperación si falla: el atacante puede irse
		else:
			_set_state(FREE)

func begin_jump(kind: String) -> void:
	_set_state(kind, {"done": false})
	vel *= 0.5
	if game != null:
		game._log("jump", {"p": name, "kind": kind})

func visual_hint(on: bool) -> void:
	if visual != null:
		visual.set_hint(on)

func _jump_action(dt: float) -> void:
	var anim := state
	var ev_to := Db.ev(anim, "takeoff")
	var ev_land := Db.ev(anim, "land")
	_move(dt, 1.2, 6.0)
	var h := lerpf(0.45, 0.85, a("jump"))
	air = _arc(t, ev_to, ev_land, h)
	if state == BLOCK:
		var w := Db.ev_window("block", "window")
		if t >= w.x and t <= w.y and not st["done"]:
			if game.try_block(self):
				st["done"] = true
	else:
		if t >= ev_to and t <= ev_land and not st["done"]:
			if game.try_grab(self, true):
				st["done"] = true
	if t >= Db.anim_info(anim)["length"] * 0.85:
		_set_state(FREE)

func celebrate() -> void:
	_set_state(CELEBRATE, {"an": str(Db.skills[cosmetic]["anim"]) if cosmetic != "" and Db.skills.has(cosmetic) else "celebrate"})

# ------------------------------------------------------------------ habilidades activas (v0.9)

## Habilidad activa equipada (la primera), o "".
func active_skill() -> String:
	for id in skills.keys():
		if Db.skills.has(id) and Db.skills[id]["activation"] == "activa":
			return id
	return ""

func active_on(id: String) -> bool:
	return float(active_left.get(id, 0.0)) > 0.0

## Lanza la habilidad activa (botón de habilidad o IA). Devuelve si se lanzó.
func activate_skill() -> bool:
	var id := active_skill()
	if id == "" or not skill_ready(id):
		return false
	if id == "act_aire":
		energy = minf(energy_cap, energy + skv(id, "energy"))
	else:
		active_left[id] = skv(id, "duration")
	use_skill(id)
	_res(str(Db.skills[id]["name"]).to_lower())
	if game != null and not game.headless:
		Sfx.play("skill_on", -4.0 if human else -10.0)
	return true

## La IA usa su habilidad activa cuando le conviene.
func ai_actives() -> void:
	var id := active_skill()
	if id == "" or not skill_ready(id) or game == null:
		return
	match id:
		"act_racha":
			if has_ball and dist_rim() < 8.0:
				activate_skill()
		"act_muro":
			if defending and game.ball.holder != null and game.ball.holder == mark and dist_to(mark) < 2.5:
				activate_skill()
		"act_aire":
			if energy < 0.3:
				activate_skill()

func stun(dur: float) -> void:
	_set_state(STUN, {"dur": dur})

func cancel_to_free() -> void:
	_set_state(FREE)

## Parábola de salto entre despegue y aterrizaje.
func _arc(tt: float, t0: float, t1: float, h: float) -> float:
	if tt <= t0 or tt >= t1:
		return 0.0
	var u := (tt - t0) / (t1 - t0)
	return 4.0 * h * u * (1.0 - u)
