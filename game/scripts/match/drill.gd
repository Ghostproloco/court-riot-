## Ejercicio guiado de entrenamiento (v0.4): finta, pase, pantalla, corte, rebote y movimiento de la posición.
## (v0.5) «regates»: cada uno de los regates de tu posición por turno, con la dirección del joystick explicada;
## «enlaces»: regate + lo que sigue (hesitación → salida, crossover → penetración, entre piernas → paso atrás,
## giro → bandeja, retroceso → pase, regate → parada y tiro).
## Cada repetición coloca a los jugadores, dice qué hacer, detecta la ejecución con los eventos del partido
## y, si falla, explica el motivo con números (distancia, velocidad, duración del toque...).
## Se completa con `goal` aciertos; la recompensa se entrega una sola vez (clave drill:<id>).
class_name Drill
extends Scenario

const PAUSE := 2.4            # segundos que se ve el resultado de una repetición antes de la siguiente
const TIMEOUT := 11.0

var id := ""
var title := ""
var what := ""
var goal := 3
var ok_count := 0
var tries := 0
var rep_t := 0.0
var active := false
var pause_t := 0.0
var feedback := ""
var feedback_ok := false
var s := {}                   # estado de la repetición
var me
var mate                      # compañero con papel (pasador, tirador, base con balón)
var mate2
var rival
var rep_i := 0
var steps: Array = []         # (v0.5) regates o enlaces del ejercicio, en orden; se avanza al acertar

## Enlaces que enseña el ejercicio «enlaces»: [regate de entrada ("" = cualquiera), lo que sigue].
const CHAINS := [["hesi", "drive"], ["cross", "drive"], ["inout", "drive"], ["legs", "stepback"], ["spin", "layup"], ["retreat", "pass"], ["", "pullup"]]

static func roster(drill_id: String, cid: String) -> Array:
	var pos := Db.position_of(cid)
	var other := "kai" if cid != "kai" else "nova"
	match drill_id:
		"finta": return [[cid], ["nova" if cid != "nova" else "ghost"]]
		"pase": return [[cid, "ghost" if cid != "ghost" else "kai", "rocco" if cid != "rocco" else "brick"], ["kai" if cid != "kai" else "nova"]]
		"pantalla": return [[cid, other], ["nova" if other != "nova" else "ghost"]]
		"corte": return [[cid, other], ["ghost" if cid != "ghost" else "nova"]]
		"rebote": return [[cid, other], ["brick" if cid != "brick" else "rocco"]]
		"regates": return [[cid], ["nova" if cid != "nova" else "ghost"]]
		"defensa": return [[cid], ["kai" if cid != "kai" else "nova"]]
		"alley": return [[cid, "brick" if cid != "brick" else "rocco"], ["nova" if cid != "nova" else "kai"]]
		"enlaces": return [[cid, other], ["nova" if cid != "nova" else "ghost"]]
		"movimientos": return [[cid, other], ["nova" if cid != "nova" else "ghost"]]
		"posicion":
			if pos == "SG":
				return [[cid, other], ["ghost"]]
			return [[cid], ["kai" if pos in ["PG", "SG"] else ("ghost" if pos == "SF" else "rocco")]]
	return [[cid], []]

func setup(g, d: Dictionary) -> void:
	game = g
	def = d
	kind = "drill"
	id = d["id"]
	goal = int(d.get("goal", 3))
	title = d["title"]
	what = d["what"]
	if id == "posicion":
		var pp: Dictionary = Db.drills_doc.get("posicion", {}).get(Db.position_of(game.controlled.cid), {})
		title = "POSICIÓN · " + str(pp.get("title", ""))
		what = str(pp.get("what", ""))
	me = game.controlled
	if id == "regates":
		for mv in Db.dribbles_doc["moves"]:
			if mv in me.drib_allowed():
				steps.append(mv)
		goal = steps.size()
	elif id == "movimientos":
		# (v0.10) los movimientos de habilidad: quien machaca practica molino y hachazo; quien no, europeo y bombita
		var dunker: bool = me.can_dunk(2.0)
		steps = (["molino", "hachazo"] if dunker else ["euro", "bombita"]) + ["fade", "picado", "espalda"]
		goal = steps.size()
	elif id == "enlaces":
		for c in CHAINS:
			if c[0] == "" or c[0] in me.drib_allowed():
				steps.append(c)
		goal = steps.size()
	# en los ejercicios no se roba: el defensor está para leer el movimiento, no para cortar la repetición
	game.ai[1].steal_rate = 0.0
	var t0: Array = game.teams[0]
	mate = t0[1] if t0.size() > 1 else null
	mate2 = t0[2] if t0.size() > 2 else null
	rival = game.teams[1][0] if not game.teams[1].is_empty() else null
	_reset()

func objectives_status() -> Array:
	return [{"text": what, "cur": ok_count, "goal": goal, "ok": ok_count >= goal, "fail": false}]

func reward_for() -> Dictionary:
	var r: Dictionary = Db.drills_doc.get("reward", {})
	return {"coins": int(r.get("coins", 40)), "xp": int(r.get("xp", 60)), "char": me.cid, "char_xp": int(r.get("char_xp", 40)), "items": []}

# ------------------------------------------------------------------ repeticiones

func _put(p, pos: Vector3, look_at := Court.rim()) -> void:
	p.position = pos
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	p.air = 0.0
	p.energy = 1.0
	p.frozen = false
	p.role = ""
	p.home = pos
	var d := look_at - pos
	p.yaw = atan2(d.x, d.z)

func _reset() -> void:
	rep_i += 1
	s = {}
	rep_t = 0.0
	active = true
	game.ball.kill()
	game.drill_miss = null
	for p in game.players:
		p.position = Vector3(30, 0, 30)
		p.stats["ast"] = p.stats["ast"]
	var side := 1.0 if rep_i % 2 == 0 else -1.0
	match id:
		"finta":
			_put(me, Vector3(side * 4.2, 0, 5.8))
			_put(rival, me.position + (Court.rim() - me.position).normalized() * Vector3(1, 0, 1) * 1.15, me.position)
			game.ball.give(me)
			_mark(rival, me)
		"pase":
			_put(me, Vector3(0, 0, 8.0))
			_put(mate, Vector3(-5.2, 0, 4.6), me.position)
			_put(mate2, Vector3(5.2, 0, 4.6), me.position)
			var covered = mate if side < 0 else mate2
			s["open"] = mate2 if side < 0 else mate
			s["covered"] = covered
			_put(rival, covered.position + (me.position - covered.position).normalized() * 0.85, me.position)
			rival.frozen = true
			mate.role = "stay"
			mate2.role = "stay"
			game.ball.give(me)
			for p in [mate, mate2]:
				p.visual_hint(p == s["open"])
		"pantalla":
			_put(mate, Vector3(side * 0.4, 0, 8.3))
			_put(rival, Vector3(side * 0.4, 0, 7.05), mate.position)
			_put(me, Vector3(side * 3.4, 0, 5.6))
			mate.role = "hold"
			game.ball.give(mate)
			_mark(rival, mate)
		"corte":
			_put(mate, Vector3(0, 0, 8.3))
			_put(me, Vector3(side * 5.2, 0, 4.8))
			_put(rival, me.position + (mate.position - me.position).normalized() * 1.0, mate.position)
			mate.role = "hold"
			rival.frozen = true      # mira al balón hasta que cortas (reacciona tarde)
			game.ball.give(mate)
			_mark(rival, me)
		"rebote":
			_put(mate, Vector3(side * 2.6, 0, 5.6))
			_put(me, Vector3(-side * 1.5, 0, 2.6))
			_put(rival, Vector3(-side * 1.9, 0, 3.4))
			mate.role = "shoot"
			game.drill_miss = mate
			game.ball.give(mate)
			rival.frozen = true     # (v0.16) espera a que salga el tiro: luego pelea el rebote (y te bloquea si puede)
		"regates", "enlaces":
			_reset_dribble(side)
		"movimientos":
			_reset_moves(side)
		"alley":
			# (v0.7) tú con balón en lo alto; tu compañero (machaca) espera en el ala y corta al aro
			_put(me, Vector3(side * 1.2, 0, 8.4))
			_put(mate, Vector3(-side * 5.0, 0, 5.0), me.position)
			_put(rival, me.position + Vector3(0, 0, -1.4), me.position)
			rival.frozen = true
			mate.role = "wait"
			game.ball.give(me)
		"defensa":
			# (v0.7) un rival con balón ataca el aro; tú empiezas delante de él, algo ladeado
			_put(rival, Vector3(side * 1.6, 0, 8.6))
			_put(me, rival.position + Vector3(-side * 0.6, 0, -1.2), rival.position)
			game.ball.give(rival)
			_mark(me, rival)
			game.ai[1].steal_rate = 0.0
			s["green_t"] = 0.0
			s["seen_t"] = 0.0
			s["near"] = 0.0
			s["far"] = 0.0
			s["side"] = 0.0
		"posicion":
			_reset_position(side)
	game.phase = "live"
	game.rules.need_clear = false
	game.rules.possession = me.team if game.ball.holder == null or game.ball.holder.team == me.team else 1 - me.team
	game.ai[0].plan.clear()
	game.ai[1].plan.clear()
	game.ai[0].timers.clear()
	game.ai[1].timers.clear()
	if game.cam != null:
		game.cam.cut()

## Regates y enlaces: tú con balón de cara al aro y el defensor marcándote a 1,5 m.
func _reset_dribble(side: float) -> void:
	var at := Vector3(side * 1.4, 0, 8.4)
	var nxt := ""
	if id == "enlaces":
		nxt = str(steps[ok_count % steps.size()][1])
		at = {"stepback": Vector3(side * 2.2, 0, 6.6), "pullup": Vector3(side * 2.2, 0, 7.2),
			"layup": Vector3(side * 0.9, 0, 4.4)}.get(nxt, at)
	_put(me, at)
	_put(rival, me.position + (Court.rim() - me.position).normalized() * Vector3(1, 0, 1) * 1.5, me.position)
	game.ball.give(me)
	me.hand = "R" if side > 0 else "L"
	_mark(rival, me)
	if mate != null:
		if nxt == "pass":
			_put(mate, Vector3(-side * 5.4, 0, 3.0), me.position)
			mate.role = "stay"
		else:
			mate.position = Vector3(30, 0, 30)
			mate.role = "stay"
	if id == "regates":
		var mv: String = steps[ok_count % steps.size()]
		title = "REGATES · %s %s" % [Db.drib(mv)["icon"], str(Db.drib(mv)["name"]).to_upper()]
		what = "%s: pulsa REGATE con el joystick %s. %s" % [Db.drib(mv)["name"], _sector_txt(mv), Db.drib(mv)["tip"]]
	else:
		var c: Array = steps[ok_count % steps.size()]
		title = "ENLACES · " + _chain_name(c)
		what = _chain_what(c)

## Dirección de un regate en palabras, con la mano libre de ahora (izquierda o derecha).
func _sector_txt(mv: String) -> String:
	for sc in Db.dribbles_doc["sectors"]:
		if sc["move"] == mv:
			var free := "izquierda" if me.hand == "R" else "derecha"
			return "%s (de %d° a %d°; tu mano libre ahora es la %s)" % [sc["dir_txt"], int(sc["from"]), int(sc["to"]), free]
	return ""

func _move_at(ang: float) -> String:
	var a := ang - 360.0 if ang >= 330.0 else ang
	for sc in Db.dribbles_doc["sectors"]:
		if a >= float(sc["from"]) and a < float(sc["to"]):
			return sc["move"]
	return ""

func _chain_name(c: Array) -> String:
	var first: String = "REGATE" if c[0] == "" else str(Db.drib(c[0])["name"]).to_upper()
	return first + " → " + {"drive": "PENETRACIÓN", "stepback": "PASO ATRÁS", "layup": "BANDEJA", "pass": "PASE", "pullup": "PARADA Y TIRO"}[c[1]]

func _chain_what(c: Array) -> String:
	var first: String = "cualquier regate" if c[0] == "" else "%s (joystick %s)" % [Db.drib(c[0])["name"], _sector_txt(c[0])]
	match str(c[1]):
		"drive":
			return "Haz %s y, al salir, corre hacia el aro con SPRINT: 2 m en 1,5 s." % first
		"stepback":
			return "Haz %s y pulsa TIRAR con el joystick hacia atrás en cuanto acabe (menos de 0,4 s): paso atrás." % first
		"layup":
			return "Haz %s y pulsa TIRAR al salir del giro, ya cerca del aro: bandeja." % first
		"pass":
			return "Haz %s y pulsa PASAR hacia tu compañero en cuanto acabe (menos de 0,6 s)." % first
		"pullup":
			return "Haz %s y pulsa TIRAR en cuanto acabe (menos de 0,4 s): parada y tiro sin perder el equilibrio." % first
	return ""

# ------------------------------------------------------------------ movimientos de habilidad (v0.10)

## [habilidad que se presta, título, qué hacer]
const MOVES := {
	"euro": ["lay_euro", "PASO EUROPEO", "Corre hacia el aro y pulsa TIRAR con el defensor delante, a menos de 2,2 m: dos pasos en zigzag y bandeja."],
	"bombita": ["lay_bombita", "BOMBITA", "Corre hacia el aro y pulsa TIRAR entre 2,4 y 4,8 m del aro, con el defensor a menos de 2 m: tiro alto por encima."],
	"molino": ["dk_molino", "MOLINO", "Corre hacia el aro sin nadie cerca (más de 2,5 m) y pulsa TIRAR para machacar: vuelta entera al brazo."],
	"hachazo": ["dk_tomahawk", "HACHAZO", "Corre hacia el aro y machaca (TIRAR) con el defensor cerca, a menos de 2,5 m: el balón armado detrás de la cabeza."],
	"fade": ["sh_fade", "TIRO EN FADE", "Con el defensor pegado (menos de 1,5 m), mantén TIRAR y suelta en el punto alto: te echas hacia atrás al tirar."],
	"picado": ["pa_picado", "PASE PICADO", "Pasa a tu compañero (PASAR con el joystick hacia él): con el defensor cerca de la línea, el balón bota por debajo de sus manos."],
	"espalda": ["pa_espalda", "PASE POR LA ESPALDA", "Corre en horizontal (SPRINT) y, sin frenar, pasa a tu compañero que se queda atrás a tu lado: el balón va por detrás de la espalda."],
}

func _reset_moves(side: float) -> void:
	var mv: String = steps[ok_count % steps.size()]
	var info: Array = MOVES[mv]
	me.skills = {info[0]: 1}
	me.skill_cd.clear()
	title = "MOVIMIENTOS · " + str(info[1])
	what = str(info[2])
	s["mv"] = mv
	var R: Vector3 = Court.rim() * Vector3(1, 0, 1)
	mate.position = Vector3(30, 0, 30)
	mate.role = "stay"
	match mv:
		"euro", "hachazo":
			_put(me, R + Vector3(side * 0.4, 0, 6.2))
			_put(rival, R + Vector3(side * 0.2, 0, 2.7), me.position)
			rival.frozen = true
		"bombita":
			_put(me, R + Vector3(side * 0.6, 0, 7.4))
			_put(rival, R + Vector3(side * 0.4, 0, 2.6), me.position)
			rival.frozen = true
		"molino":
			_put(me, R + Vector3(side * 1.0, 0, 7.0))
			_put(rival, R + Vector3(-side * 6.0, 0, 7.5), me.position)
			rival.frozen = true
		"fade":
			_put(me, R + Vector3(side * 3.0, 0, 4.4))
			_put(rival, me.position + (R - me.position).normalized() * 1.0, me.position)
			rival.frozen = true
		"picado":
			_put(me, R + Vector3(0, 0, 8.0))
			_put(mate, R + Vector3(side * 4.8, 0, 4.2), me.position)
			var mid: Vector3 = (me.position + mate.position) * 0.5
			_put(rival, mid + Vector3(0, 0, 0.5), me.position)
			rival.frozen = true
		"espalda":
			_put(me, R + Vector3(-side * 4.5, 0, 6.4), R + Vector3(side * 6.0, 0, 6.4))
			_put(mate, R + Vector3(-side * 5.4, 0, 3.0), me.position)
			_put(rival, R + Vector3(side * 5.0, 0, 9.5), me.position)
			rival.frozen = true
	game.ball.give(me)

func _tick_moves() -> void:
	# lo que pasaba justo antes de la acción, para explicar un fallo
	if me.state == Player.FREE:
		s["v"] = Vector2(me.vel.x, me.vel.z).length()
		s["rd"] = me.dist_to(rival)
		s["d"] = me.dist_rim()
	elif not s.has("act"):
		s["act"] = true
		s["rd_act"] = float(s.get("rd", me.dist_to(rival)))
		s["d_act"] = float(s.get("d", me.dist_rim()))
		s["v_act"] = float(s.get("v", 0.0))

func _moves_event(k: String, info: Dictionary, mine: bool) -> void:
	if not mine or not k in ["shot", "dunk", "pass"]:
		return
	var mv: String = s["mv"]
	var got := str(info.get("move", ""))
	var rd := float(s.get("rd_act", me.dist_to(rival)))
	var d := float(s.get("d_act", me.dist_rim()))
	var v := float(s.get("v_act", 0.0))
	match mv:
		"euro":
			if got == "euro":
				_ok("Paso europeo: zigzag con el defensor a %.1f m y bandeja." % rd)
			elif k == "dunk":
				_fail("Machacaste: en este paso hay que hacer bandeja.")
			elif got == "layup":
				_fail("Bandeja normal: el defensor estaba a %.1f m; tiene que estar delante y a menos de 2,2 m." % rd)
			else:
				_fail("Tiraste desde %.1f m: la bandeja sale a menos de 3,4 m del aro, yendo hacia él." % d)
		"bombita":
			if got == "floater":
				_ok("Bombita desde %.1f m, por encima del defensor (a %.1f m)." % [d, rd])
			elif d < 2.4:
				_fail("Llegaste demasiado cerca (%.1f m): la bombita sale entre 2,4 y 4,8 m del aro." % d)
			elif d > 4.8:
				_fail("Tiraste desde %.1f m: la bombita sale entre 2,4 y 4,8 m del aro." % d)
			elif rd >= 2.0:
				_fail("El defensor estaba a %.1f m: la bombita sale con él a menos de 2 m." % rd)
			else:
				_fail("Ibas a %.1f m/s: tienes que estar yendo hacia el aro (más de 1,2 m/s)." % v)
		"molino":
			if got == "dunk_windmill":
				_ok("¡Molino! Sin nadie a %.1f m: tu equipo recupera energía." % rd)
			elif k == "dunk":
				_fail("Mate normal: había un rival a %.1f m (el molino sale con nadie a menos de 2,5 m)." % rd)
			else:
				_fail("No llegaste a machacar desde %.1f m: acércate más corriendo hacia el aro." % d)
		"hachazo":
			if got == "dunk_tomahawk":
				_ok("¡Hachazo! Con el defensor a %.1f m: cuesta mucho taponarlo." % rd)
			elif k == "dunk":
				_fail("Mate normal: el defensor estaba a %.1f m (el hachazo sale con él cerca o machacando desde lejos)." % rd)
			else:
				_fail("No llegaste a machacar desde %.1f m: acércate más corriendo hacia el aro." % d)
		"fade":
			if got == "fadeaway":
				_ok("Tiro en fade con el defensor a %.1f m: te alejaste al tirar." % rd)
			elif rd >= 1.5:
				_fail("El defensor estaba a %.1f m: el fade sale con él a menos de 1,5 m." % rd)
			else:
				_fail("Tiro normal: no hagas paso atrás (joystick hacia atrás) y tira a más de 2,2 m del aro.")
		"picado":
			if info.get("intercept", false):
				_fail("Te lo cortaron: pasa con el joystick hacia tu compañero.")
			elif got == "pass_bounce":
				_ok("Pase picado: botó por debajo de las manos del defensor.")
			else:
				_fail("Pase normal: el defensor tiene que estar a menos de 1,2 m de la línea de pase.")
		"espalda":
			if info.get("intercept", false):
				_fail("Te lo cortaron: pasa con el joystick hacia tu compañero.")
			elif got == "pass_behind":
				_ok("Pase por la espalda a %.1f m/s, sin frenar." % v)
			elif v < 2.2:
				_fail("Ibas a %.1f m/s: hace falta correr (más de 2,2 m/s) al pasar." % v)
			else:
				_fail("Tu compañero estaba delante: el pase por la espalda sale con él a un lado o detrás (más de 70°).")

func _reset_position(side: float) -> void:
	match Db.position_of(me.cid):
		"PG":
			_put(me, Vector3(side * 0.6, 0, 8.8))
			_put(rival, Vector3(side * 0.6, 0, 7.5), me.position)
			game.ball.give(me)
			_mark(rival, me)
		"SG":
			_put(mate, Vector3(0, 0, 8.3))
			_put(me, Vector3(side * 5.4, 0, 4.6), mate.position)
			_put(rival, Vector3(side * 3.6, 0, 3.0), me.position)
			rival.frozen = true
			mate.role = "hold"
			game.ball.give(mate)
		"SF":
			_put(me, Vector3(side * 3.0, 0, 8.4))
			_put(rival, me.position + (Court.rim() - me.position).normalized() * Vector3(1, 0, 1) * 2.4, me.position)
			game.ball.give(me)
			_mark(rival, me)
		"PF":
			_put(me, Vector3(side * 2.2, 0, 7.6))
			_put(rival, Vector3(-side * 4.5, 0, 2.0), me.position)
			rival.frozen = true
			game.ball.give(me)
		"C":
			_put(me, Vector3(side * 2.6, 0, 3.4))
			_put(rival, me.position + (Court.rim() - me.position).normalized() * Vector3(1, 0, 1) * 0.95, me.position)
			game.ball.give(me)
			_mark(rival, me)

func _mark(d, man) -> void:
	game.ai[d.team].marks.clear()
	game.ai[d.team].marks[d] = man
	d.mark = man
	d.defending = true
	for p in game.teams[1 - d.team]:
		p.defending = false
		p.mark = null

# ------------------------------------------------------------------ bucle y eventos

func tick(dt: float) -> void:
	if done:
		return
	t += dt
	if pause_t > 0.0:
		pause_t -= dt
		if pause_t <= 0.0:
			_reset()
		return
	if not active:
		return
	rep_t += dt
	# (v0.14) balón suelto que nadie recoge (los ejercicios congelan a algunos jugadores): la repetición se reinicia
	if game.ball.is_free() and game.ball.position.y < 0.4:
		s["loose_t"] = float(s.get("loose_t", 0.0)) + dt
		if float(s["loose_t"]) > 5.0:
			s["loose_t"] = 0.0
			_fail("El balón se quedó suelto: si se te escapa, ve a por él. Repetimos.")
			return
	else:
		s["loose_t"] = 0.0
	match id:
		"finta":
			if s.has("fake_t"):
				if rival.airborne():
					s["bit"] = true
				if me.dist_rim() < float(s["fake_d"]) - 1.2:
					_ok("Finta y penetración: ganaste %.1f m hacia el aro%s." % [float(s["fake_d"]) - me.dist_rim(), _bit_txt()])
				elif game.sim_time - float(s["fake_t"]) > 1.6:
					_fail("Fintaste pero no aprovechaste: tira o penetra en el segundo y medio siguiente.")
		"pantalla":
			if s.has("set_t") and active:
				var hd = rival
				if float(s["dist"]) > 1.4:
					_fail("Pusiste la pantalla a %.1f m del defensor: tiene que estar a menos de 1,4 m, pegado a su costado." % float(s["dist"]))
				elif mate.dist_to(hd) > 1.8 and game.sim_time - float(s["set_t"]) < 2.0 and me.state == Player.SCREEN:
					_ok("Pantalla buena: tu compañero sacó %.1f m a su defensor." % mate.dist_to(hd))
				elif me.state != Player.SCREEN:
					var held: float = game.sim_time - float(s["set_t"])
					if float(s["dist"]) > 1.4:
						_fail("Pusiste la pantalla a %.1f m del defensor: tiene que estar a menos de 1,4 m, pegado a su costado." % float(s["dist"]))
					elif held < 0.6:
						_fail("Te moviste a los %.1f s: mover el joystick deshace la pantalla. Quédate quieto hasta el choque." % held)
					else:
						_fail("El defensor te rodeó sin tocarte: ponte en su camino, del lado por el que saldrá tu compañero.")
		"rebote":
			if rival.frozen and game.ball.state == Ball.S.SHOT:
				rival.frozen = false
		"corte":
			if s.has("cut_t") and rival.frozen and game.sim_time - float(s["cut_t"]) > 0.35:
				rival.frozen = false   # reacciona tarde
			if s.has("cut_t") and game.sim_time - float(s["cut_t"]) > 3.2:
				_fail("Cortaste, pero el pase no llegó a tiempo: corta en línea recta hacia el aro, con SPRINT.")
		"posicion":
			_tick_position()
		"defensa":
			_tick_defense(dt)
		"alley":
			_tick_alley()
		"movimientos":
			_tick_moves()
		"enlaces":
			if s.has("d_t"):
				var c: Array = steps[ok_count % steps.size()]
				var since: float = game.sim_time - float(s["d_t"])
				if c[1] == "drive":
					var gained: float = float(s["d_rim"]) - me.dist_rim()
					if gained >= 2.0:
						_ok("%s → penetración: %.1f m hacia el aro en %.1f s%s." % [Db.drib(s["d_mv"])["name"], gained, since, _beat_txt()])
					elif since > 1.5:
						_fail("Hiciste el regate pero solo avanzaste %.1f m en 1,5 s: al salir, joystick hacia el aro y SPRINT." % maxf(gained, 0.0))
				elif since > {"pass": 0.6}.get(c[1], 1.0) + float(s["d_len"]) and not s.has("shot"):
					var verb: String = {"stepback": "tirar con el joystick hacia atrás", "layup": "tirar", "pass": "pasar", "pullup": "tirar"}[c[1]]
					_fail("El regate acabó y tardaste demasiado en %s: púlsalo durante el final del regate (se guarda) o justo al acabar." % verb)
	if active and rep_t > TIMEOUT:
		_fail("Se acabó el tiempo (%d s) sin hacerlo. %s" % [int(TIMEOUT), what])

func _beat_txt() -> String:
	if rival.state == Player.STUN:
		return " (el defensor perdió el equilibrio)"
	return " (superaste al defensor)" if me.dist_rim() < rival.dist_rim() - 0.3 else " (el defensor te acompañó)"

func _bit_txt() -> String:
	return " (el defensor picó y saltó)" if s.get("bit", false) else " (el defensor no picó)"

## Alley-oop (v0.7): el compañero corta al segundo; el aro blanco marca cuándo el pase sería alley-oop.
func _tick_alley() -> void:
	if rep_t >= 1.0 and mate.role == "wait":
		mate.role = "alley_cut"
		s["cut_t"] = game.sim_time
	var window: bool = game.ball.holder == me and game.alley_ok(me, mate)
	mate.visual_hint(window)
	if window and not s.has("win_t"):
		s["win_t"] = game.sim_time
		game._log("alley_window", {"d": snappedf(mate.dist_rim(), 0.1)})   # se enciende el aro blanco
	if s.has("cut_t") and not s.has("passed") and game.sim_time - float(s["cut_t"]) > 2.8:
		_fail("No pasaste: pulsa PASAR (joystick hacia él) mientras corta hacia el aro y lleva el aro blanco.")

func _alley_event(k: String, info: Dictionary) -> void:
	if k == "alley_pass" and str(info.get("p", "")) == str(me.name):
		s["passed"] = true
		s["press"] = float(info.get("press", 0.0))
	elif k == "pass" and str(info.get("p", "")) == str(me.name):
		s["passed"] = true
		mate.visual_hint(false)
		if not s.has("cut_t"):
			_fail("Pasaste antes de que cortara: fue un pase normal. Espera a que salga corriendo hacia el aro.")
		elif mate.dist_rim() > float(Db.rules["alley"]["max_rim"]):
			_fail("Pasaste pronto: estaba a %.1f m del aro (el alley-oop sale a menos de %.1f m)." % [mate.dist_rim(), float(Db.rules["alley"]["max_rim"])])
		else:
			_fail("Pasaste tarde: estaba a %.1f m del aro, ya sin sitio para saltar (hace falta más de %.1f m)." % [mate.dist_rim(), float(Db.rules["alley"]["min_rim"])])
	elif k == "dunk" and info.get("alley", false):
		_ok("¡Alley-oop! Pase alto y mate en el aire.")
	elif k == "alley_fail":
		_fail("Se le escapó el balón en el aire%s." % (": había un defensor cerca de la recepción" if float(s.get("press", 0.0)) > 0.2 else " (pasa con el aro blanco recién encendido para darle más margen)"))

## Defensa (v0.7): cuenta el tiempo con el arco verde y por qué no lo estaba (lejos, pegado o fuera de línea).
const DEF_TIME := 5.0
const DEF_GREEN := 0.6
func _tick_defense(dt: float) -> void:
	if rep_t < 0.4:
		return
	var q: float = game.guard_q(me, rival)
	s["seen_t"] = float(s["seen_t"]) + dt
	if game.guard_green(q):
		s["green_t"] = float(s["green_t"]) + dt
	else:
		var g: Dictionary = Db.rules["guard_arc"]
		var d: float = me.dist_to(rival)
		var why := "side"
		if d > float(g["ideal_max"]) + 0.3:
			why = "far"
		elif d < float(g["ideal_min"]) - 0.15:
			why = "near"
		s[why] = float(s[why]) + dt
	if rival.dist_rim() < 1.8 and rival.has_ball:
		_fail("Te ganó la penetración: llegó a %.1f m del aro. %s" % [rival.dist_rim(), _def_txt()])
	elif rep_t >= DEF_TIME + 0.4:
		if _green_frac() >= DEF_GREEN:
			_ok("Defensa aguantada %d s con el arco verde el %d %% del tiempo." % [int(DEF_TIME), roundi(_green_frac() * 100.0)])
		else:
			_fail("Aguantaste, pero con el arco verde solo el %d %% del tiempo (hace falta el %d %%). %s" % [roundi(_green_frac() * 100.0), roundi(DEF_GREEN * 100.0), _def_txt()])

func _green_frac() -> float:
	return float(s["green_t"]) / maxf(float(s["seen_t"]), 0.01)

func _def_txt() -> String:
	var w := "side"
	for k in ["far", "near"]:
		if float(s[k]) > float(s[w]):
			w = k
	if float(s[w]) < 0.2:
		return "Arco verde el %d %% del tiempo." % roundi(_green_frac() * 100.0)
	return {"far": "Casi siempre estabas demasiado lejos (más de 1,7 m): acércate.",
		"near": "Casi siempre estabas pegado (menos de 0,8 m): con un paso te supera; deja algo de espacio.",
		"side": "Casi siempre estabas de lado: ponte entre él y el aro."}[w]

func _tick_position() -> void:
	match Db.position_of(me.cid):
		"PG":
			if s.has("cross_t"):
				if rival.state == Player.STUN:
					s["broke"] = true
				var gained: float = float(s["cross_rim"]) - me.dist_rim()
				if gained >= 2.0 or (gained >= 1.0 and me.dist_rim() < rival.dist_rim() - 0.4):
					_ok("%s a %.1f m del defensor y atacaste: %.1f m hacia el aro%s." % [Db.drib(s["cross_mv"])["name"], float(s["cross_d"]), gained,
						" (perdió el equilibrio)" if s.get("broke", false) else ""])
				elif game.sim_time - float(s["cross_t"]) > 1.6:
					_fail("Hiciste el regate, pero solo avanzaste %.1f m: justo después corre hacia el aro (2 m o más en 1,5 s)." % maxf(gained, 0.0))
		"SG":
			if s.has("catch_t") and not s.has("shot") and game.sim_time - float(s["catch_t"]) > 1.0 and me.has_ball and me.state == Player.FREE:
				_fail("Pasó más de 1 s desde que recibiste y no tiraste: pulsa TIRAR nada más coger el balón.")

func on_event(k: String, info: Dictionary) -> void:
	if done or not active or pause_t > 0.0:
		return
	var who := str(info.get("p", ""))
	var mine := who == str(me.name)
	# perder el balón contra el rival termina la repetición (salvo en el rebote, que se analiza aparte)
	if id == "defensa":
		_defense_event(k, info, mine)
		return
	if id == "alley":
		_alley_event(k, info)
		return
	if id == "movimientos":
		_moves_event(k, info, mine)
		return
	if k == "gain" and id != "rebote":
		var gp = game.get_node_or_null(NodePath(who))
		if gp != null and gp.team != me.team:
			_fail("El rival se quedó el balón (%s). Protégelo o pásalo antes." % ("intercepción" if info.get("how", "") == "steal" else "robo o balón suelto"))
			return
	match id:
		"finta":
			if k == "fake" and mine:
				s["fake_t"] = game.sim_time
				s["fake_d"] = me.dist_rim()
			elif k == "shot" and mine:
				if s.has("fake_t"):
					_ok("Finta y tiro%s." % _bit_txt())
				else:
					var tap := float(info.get("tap", -1.0))
					if tap >= 0.0:
						_fail("Mantuviste TIRAR %.2f s: eso es un tiro. Para fintar suelta antes de 0,17 s." % tap)
					else:
						_fail("Mantuviste TIRAR hasta el punto alto: eso es un tiro. Para fintar suelta antes de 0,17 s.")
		"pase":
			if k == "pass" and mine:
				var to := str(info.get("to", ""))
				if info.get("intercept", false):
					_fail("Te lo cortaron: la línea de pase pasaba por el defensor.")
				elif to == str(s["open"].name):
					_ok("Pase al libre: %s no tenía defensor a menos de %.1f m." % [Db.chars[s["open"].cid]["name"], game.openness(s["open"])])
				else:
					_fail("Pasaste a %s, con el defensor a %.1f m. El libre era %s: mueve el joystick hacia él al pulsar PASAR." % [
						Db.chars[s["covered"].cid]["name"], game.openness(s["covered"]), Db.chars[s["open"].cid]["name"]])
		"pantalla":
			if k == "screen_set" and mine:
				s["set_t"] = game.sim_time
				s["dist"] = me.dist_to(rival)
			elif k == "screen" and str(info.get("s", "")) == str(me.name):
				if bool(info.get("moving", false)):
					_fail("Pantalla en movimiento: ibas a más de 1,2 m/s al chocar. Párate antes.")
				else:
					_ok("Pantalla con choque: el defensor chocó contigo a %.1f m/s y perdió el paso." % float(info.get("closing", 0.0)))
		"corte":
			if k == "call_try" and mine:
				if info.get("cut", false):
					s["cut_t"] = game.sim_time
				else:
					s["asked"] = true
			elif k == "reply" and mine and not bool(info.get("good", true)):
				if s.has("cut_t"):
					_fail("Cortaste pero contestó «%s»: tu defensor seguía en la línea de pase. Corta cuando se despiste o por el otro lado." % str(info.get("text", "")))
				else:
					_fail("Pediste el balón sin cortar y tu defensor estaba en medio. En este ejercicio usa CORTE.")
			elif k == "gain" and mine and info.get("how", "") == "pass":
				if s.has("cut_t") and me.dist_rim() < 4.0:
					_ok("Corte bueno: recibiste a %.1f m del aro, %.1f s después de cortar." % [me.dist_rim(), game.sim_time - float(s["cut_t"])])
				elif s.has("cut_t"):
					_fail("Recibiste a %.1f m del aro: corta hasta la zona (menos de 4 m)." % me.dist_rim())
				else:
					_fail("Recibiste sin cortar. En este ejercicio pulsa CORTE y corre hacia el aro.")
		"rebote":
			if k == "box" and mine:
				s["boxed"] = true     # (v0.16) bloqueó al rival con contacto en esta repetición
			if k == "jump" and mine:
				var b: Ball = game.ball
				s["jump_h"] = b.position.y - Court.rim().y
				s["jump_up"] = b.vel.y > 0.3
				s["jump_dist"] = me.dist_to_point(b.position)
			elif k == "gain":
				var gp = game.get_node_or_null(NodePath(who))
				if mine:
					_ok("%s: saltaste con el balón %s y a %.1f m." % ["Bloqueo y rebote" if s.has("boxed") else "Rebote", "bajando" if not s.get("jump_up", false) else "aún subiendo", float(s.get("jump_dist", me.dist_to_point(game.ball.position)))])
				elif gp != null:
					_fail(_rebound_why(gp))
		"posicion":
			_position_event(k, info, mine)
		"regates":
			if k == "drib" and mine:
				var want: String = steps[ok_count % steps.size()]
				var mv := str(info.get("move", ""))
				if mv == want:
					var a := float(info.get("ang", -1.0))
					_ok("%s %s: %s, con el defensor a %.1f m." % [Db.drib(mv)["icon"], Db.drib(mv)["name"],
						"joystick a %d°" % int(a) if a >= 0.0 else "sin joystick (tu regate firma)", float(info.get("d", 0.0))])
				else:
					_fail(_wrong_dir_txt(info, want))
			elif k == "drib_fail" and mine:
				_fail(_energy_txt(info))
		"enlaces":
			_chain_event(k, info, mine)
	if k == "out_drill":
		_fail("El balón salió fuera.")

## Explica por qué salió otro regate: ángulo usado y el que hacía falta.
func _defense_event(k: String, info: Dictionary, mine: bool) -> void:
	if k == "steal" and str(info.get("d", "")) == str(me.name):
		_ok("¡Robo! Con el arco %s." % ("verde" if game.guard_green(game.guard_q(me, rival)) else "rojo (has tenido suerte)"))
	elif k == "gain" and mine:
		_ok("Balón recuperado.")
	elif k == "block" and str(info.get("b", "")) == str(me.name):
		_ok("¡Tapón!")
	elif k == "shot_start" and str(info.get("p", "")) == str(rival.name):
		var q: float = game.guard_q(me, rival)
		if game.guard_green(q):
			_ok("Tiro defendido: tiró con tu arco verde (presión %d %%)." % roundi(game.contest(rival) * 100.0))
		else:
			_fail("Le dejaste tirar con el arco rojo (presión %d %%). %s" % [roundi(game.contest(rival) * 100.0), _def_txt()])

func _wrong_dir_txt(info: Dictionary, want: String) -> String:
	var mv := str(info.get("move", ""))
	var a := float(info.get("ang", -1.0))
	var got: String = Db.drib(mv)["name"]
	var how := ""
	if a < 0.0:
		how = "Sin joystick sale tu regate firma (%s)." % got
	else:
		var asked := _move_at(a)
		how = "Moviste el joystick a %d° y salió %s" % [int(a), got]
		if asked != "" and asked != mv:
			how += " (%s no es de tu posición: sale el más parecido)" % Db.drib(asked)["name"]
		how += "."
	return "%s Para %s: joystick %s." % [how, Db.drib(want)["name"], _sector_txt(want)]

func _energy_txt(info: Dictionary) -> String:
	if str(info.get("why", "energy")) == "cooldown":
		var mv := str(info.get("move", "cross"))
		return "%s aún se está recargando (%.1f s entre uno y otro). Haz otro regate distinto mientras tanto: así se encadenan." % [
			Db.drib(mv)["name"], float(Db.drib(mv).get("cd", 0.0))]
	return "Sin energía: %s cuesta un %d %% y te quedaba un %d %%. Cada regate en menos de 2,5 s cuesta un 50 %% más: espera un poco." % [
		Db.drib(str(info.get("move", "cross")))["name"], roundi(float(info.get("cost", 0.0)) * 100.0), roundi(float(info.get("energy", 0.0)) * 100.0)]

func _chain_event(k: String, info: Dictionary, mine: bool) -> void:
	if not mine:
		return
	var c: Array = steps[ok_count % steps.size()]
	match k:
		"drib":
			var mv := str(info.get("move", ""))
			if s.has("d_t"):
				if c[1] == "drive":
					return                       # otro regate durante la salida: no cuenta ni falla
				_fail("Hiciste otro regate (%s): después de %s toca %s." % [Db.drib(mv)["name"], Db.drib(s["d_mv"])["name"],
					{"stepback": "TIRAR con el joystick hacia atrás", "layup": "TIRAR", "pass": "PASAR", "pullup": "TIRAR"}.get(c[1], "")])
			elif c[0] != "" and mv != c[0]:
				_fail(_wrong_dir_txt(info, c[0]))
			else:
				s["d_t"] = game.sim_time
				s["d_mv"] = mv
				s["d_rim"] = me.dist_rim()
				s["d_len"] = float(me.st.get("len", 0.5))
		"drib_fail":
			_fail(_energy_txt(info))
		"shot_start":
			s["shot"] = true
			if not s.has("d_t"):
				_fail("Tiraste sin regatear antes: primero el regate, luego el tiro.")
				return
			var fd := str(info.get("from_drib", ""))
			var kind := str(info.get("kind", ""))
			match str(c[1]):
				"stepback":
					if fd == "stepback":
						_ok("%s → paso atrás: te separaste 0,6 m y la presión baja un 20 %%." % Db.drib(s["d_mv"])["name"])
					elif fd == "pullup":
						_fail("Fue parada y tiro, no paso atrás: el joystick tiene que ir hacia atrás (alejándote del aro) al pulsar TIRAR.")
					else:
						_fail("Tiraste tarde: el paso atrás sale si pulsas TIRAR en los 0,4 s tras el regate (o durante su final).")
				"pullup":
					if fd in ["pullup", "stepback"]:
						_ok("%s → parada y tiro: tiraste sin perder el equilibrio." % Db.drib(s["d_mv"])["name"])
					else:
						_fail("Tiraste tarde: la parada y tiro sale si pulsas TIRAR en los 0,4 s tras el regate (o durante su final).")
				"layup":
					if kind in [Player.LAYUP, Player.DUNK]:
						_ok("Giro → %s a %.1f m del aro." % ["mate" if kind == Player.DUNK else "bandeja", me.dist_rim()])
					else:
						_fail("Fue un tiro en suspensión a %.1f m: sal del giro hacia el aro (joystick arriba) y tira ya cerca." % me.dist_rim())
				_:
					_fail("Tiraste: en este enlace toca %s." % {"drive": "correr hacia el aro", "pass": "PASAR"}.get(c[1], ""))
		"pass":
			if c[1] == "pass" and s.has("d_t"):
				_ok("Retroceso → pase a %s, %.2f s después del regate." % [Db.chars[mate.cid]["name"], game.sim_time - float(s["d_t"])])
			elif c[1] == "pass":
				_fail("Pasaste sin el retroceso antes: joystick hacia atrás + REGATE, y luego PASAR.")

func _rebound_why(gp) -> String:
	var who := "el rival" if gp.team != me.team else "tu compañero"
	if not s.has("jump_h"):
		return "Lo cogió %s y tú no saltaste: pulsa REBOTE cuando el balón baje del aro." % who
	if s.get("jump_up", false) and float(s["jump_h"]) > 0.6:
		return "Lo cogió %s. Saltaste pronto: el balón aún subía, %.1f m por encima del aro." % [who, float(s["jump_h"])]
	if float(s["jump_dist"]) > 1.6:
		return "Lo cogió %s. Saltaste a %.1f m del balón: colócate bajo el aro, en el lado contrario al tiro." % [who, float(s["jump_dist"])]
	if not s.has("boxed"):
		return "Lo cogió %s, que estaba mejor colocado: mantén BLOQUEAR con el balón en el aire para sacarlo del sitio antes de saltar." % who
	return "Lo cogió %s, que estaba mejor colocado: ponte entre el rival y el aro antes de saltar." % who

func _position_event(k: String, info: Dictionary, mine: bool) -> void:
	match Db.position_of(me.cid):
		"PG":
			if k == "drib" and mine and not s.has("cross_t"):
				var dd: float = me.dist_to(rival)
				if dd > 1.6:
					_fail("Regateaste a %.1f m del defensor: acércate a menos de 1,6 m antes de pulsar REGATE." % dd)
				elif str(info.get("move", "")) == "retreat":
					_fail("Salió un retroceso (joystick hacia atrás): para superarlo usa un regate que avance (crossover, hesitación, por detrás).")
				else:
					s["cross_t"] = game.sim_time
					s["cross_d"] = dd
					s["cross_rim"] = me.dist_rim()
					s["cross_mv"] = str(info.get("move", "cross"))
		"SG":
			if k == "gain" and mine and info.get("how", "") == "pass":
				s["catch_t"] = game.sim_time
			elif k == "shot_start" and mine:
				s["shot"] = true
				if s.has("catch_t"):
					var dt: float = game.sim_time - float(s["catch_t"])
					if dt <= 1.0:
						_ok("Recibir y tirar: tiraste %.2f s después de recibir." % dt)
					else:
						_fail("Tiraste %.1f s después de recibir: la ventana es de 1 s." % dt)
				else:
					_fail("Tiraste sin recibir un pase: pulsa PEDIR primero.")
		"SF":
			if k == "drib" and mine:
				var mv := str(info.get("move", ""))
				var dd := float(info.get("d", 9.0))
				if mv == "spin" and dd <= 1.9:
					_ok("¡Giro con el defensor a %.1f m%s!" % [dd, "" if float(info.get("ang", -1.0)) >= 0.0 else " (sin joystick: tu regate firma)"])
				elif mv == "spin":
					_fail("Giraste con el defensor a %.1f m: acércate a menos de 1,9 m para que el giro lo deje atrás." % dd)
				else:
					_fail(_wrong_dir_txt(info, "spin"))
			elif k == "shot_start" and mine:
				_fail("Tiraste en vez de girar. Pulsa REGATE con el joystick en diagonal hacia atrás, del lado del balón.")
		"PF":
			if k == "dunk" and mine:
				_ok("¡Mate!")
			elif k == "shot_start" and mine:
				var d: float = me.dist_rim()
				if me.state == Player.LAYUP:
					_fail("Fue bandeja: a %.1f m del aro. Corre hacia el aro y pulsa cuando el botón diga MATE (hasta %.1f m)." % [d, 3.3 + me.dunk_range_bonus()])
				elif me.state == Player.SHOOT:
					_fail("Fue un tiro en suspensión: estabas a %.1f m del aro o no ibas hacia él." % d)
		"C":
			if k == "post" and mine:
				s["post"] = true
			elif k == "shot" and mine:
				if str(info.get("kind", "")) == "hook":
					_ok("Espaldas y gancho: presión del defensor %.2f." % float(info.get("contest", 0.0)))
				else:
					_fail("Tiraste sin ponerte de espaldas: primero ESPALDAS (REGATE) cerca de la zona y luego GANCHO.")
			elif k == "drib" and mine:
				_fail("Salió un regate: estabas a %.1f m del aro o moviste el joystick. ESPALDAS funciona entre 1,2 y 5,6 m, con el joystick suelto." % me.dist_rim())

func _ok(text: String) -> void:
	tries += 1
	ok_count += 1
	feedback = "✓ " + text
	feedback_ok = true
	_after()

func _fail(text: String) -> void:
	tries += 1
	feedback = "✗ " + text
	feedback_ok = false
	_after()

func _after() -> void:
	active = false
	game._log("drill_rep", {"ok": feedback_ok, "text": feedback})
	for p in game.players:
		p.visual_hint(false)
	if ok_count >= goal:
		_end(true, "Ejercicio completado: %d aciertos en %d intentos." % [ok_count, tries])
	else:
		pause_t = PAUSE

func on_score(_shot: Dictionary, _counted: bool) -> void:
	pass

func on_match_over(_result: Dictionary) -> void:
	pass
