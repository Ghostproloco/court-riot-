## Ejercicio guiado de entrenamiento (v0.4): finta, pase, pantalla, corte, rebote y movimiento de la posición.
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

static func roster(drill_id: String, cid: String) -> Array:
	var pos := Db.position_of(cid)
	var other := "kai" if cid != "kai" else "nova"
	match drill_id:
		"finta": return [[cid], ["nova" if cid != "nova" else "ghost"]]
		"pase": return [[cid, "ghost" if cid != "ghost" else "kai", "rocco" if cid != "rocco" else "brick"], ["kai" if cid != "kai" else "nova"]]
		"pantalla": return [[cid, other], ["nova" if other != "nova" else "ghost"]]
		"corte": return [[cid, other], ["ghost" if cid != "ghost" else "nova"]]
		"rebote": return [[cid, other], ["brick" if cid != "brick" else "rocco"]]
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
				if mate.dist_to(hd) > 1.8 and game.sim_time - float(s["set_t"]) < 2.0 and me.state == Player.SCREEN:
					_ok("Pantalla buena: tu compañero sacó %.1f m a su defensor." % mate.dist_to(hd))
				elif me.state != Player.SCREEN:
					var held: float = game.sim_time - float(s["set_t"])
					if float(s["dist"]) > 1.4:
						_fail("Pusiste la pantalla a %.1f m del defensor: tiene que estar a menos de 1,4 m, pegado a su costado." % float(s["dist"]))
					elif held < 0.6:
						_fail("Te moviste a los %.1f s: mover el joystick deshace la pantalla. Quédate quieto hasta el choque." % held)
					else:
						_fail("El defensor te rodeó sin tocarte: ponte en su camino, del lado por el que saldrá tu compañero.")
		"corte":
			if s.has("cut_t") and not rival.frozen == false:
				pass
			if s.has("cut_t") and rival.frozen and game.sim_time - float(s["cut_t"]) > 0.35:
				rival.frozen = false   # reacciona tarde
			if s.has("cut_t") and game.sim_time - float(s["cut_t"]) > 3.2:
				_fail("Cortaste, pero el pase no llegó a tiempo: corta en línea recta hacia el aro, con SPRINT.")
		"posicion":
			_tick_position()
	if active and rep_t > TIMEOUT:
		_fail("Se acabó el tiempo (%d s) sin hacerlo. %s" % [int(TIMEOUT), what])

func _bit_txt() -> String:
	return " (el defensor picó y saltó)" if s.get("bit", false) else " (el defensor no picó)"

func _tick_position() -> void:
	match Db.position_of(me.cid):
		"PG":
			if s.has("cross_t"):
				if rival.state == Player.STUN:
					s["broke"] = true
				var gained: float = float(s["cross_rim"]) - me.dist_rim()
				if gained >= 2.0 or me.dist_rim() < rival.dist_rim() - 0.4:
					_ok("Cambio de mano a %.1f m del defensor y atacaste: %.1f m hacia el aro%s." % [float(s["cross_d"]), gained,
						" (perdió el paso)" if s.get("broke", false) else ""])
				elif game.sim_time - float(s["cross_t"]) > 1.6:
					_fail("Hiciste el cambio, pero solo avanzaste %.1f m: justo después corre hacia el aro (2 m o más en 1,5 s)." % maxf(gained, 0.0))
		"SF":
			# velocidad justo antes de pulsar (al empezar el giro o el regate ya cambia)
			if me.state == Player.FREE:
				s["v"] = Vector2(me.vel.x, me.vel.z).length()
		"SG":
			if s.has("catch_t") and not s.has("shot") and game.sim_time - float(s["catch_t"]) > 1.0 and me.has_ball and me.state == Player.FREE:
				_fail("Pasó más de 1 s desde que recibiste y no tiraste: pulsa TIRAR nada más coger el balón.")

func on_event(k: String, info: Dictionary) -> void:
	if done or not active or pause_t > 0.0:
		return
	var who := str(info.get("p", ""))
	var mine := who == str(me.name)
	# perder el balón contra el rival termina la repetición (salvo en el rebote, que se analiza aparte)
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
			if k == "jump" and mine:
				var b: Ball = game.ball
				s["jump_h"] = b.position.y - Court.rim().y
				s["jump_up"] = b.vel.y > 0.3
				s["jump_dist"] = me.dist_to_point(b.position)
			elif k == "gain":
				var gp = game.get_node_or_null(NodePath(who))
				if mine:
					_ok("Rebote: saltaste con el balón %s y a %.1f m." % ["bajando" if not s.get("jump_up", false) else "aún subiendo", float(s.get("jump_dist", me.dist_to_point(game.ball.position)))])
				elif gp != null:
					_fail(_rebound_why(gp))
		"posicion":
			_position_event(k, info, mine)
	if k == "out_drill":
		_fail("El balón salió fuera.")

func _rebound_why(gp) -> String:
	var who := "el rival" if gp.team != me.team else "tu compañero"
	if not s.has("jump_h"):
		return "Lo cogió %s y tú no saltaste: pulsa REBOTE cuando el balón baje del aro." % who
	if s.get("jump_up", false) and float(s["jump_h"]) > 0.6:
		return "Lo cogió %s. Saltaste pronto: el balón aún subía, %.1f m por encima del aro." % [who, float(s["jump_h"])]
	if float(s["jump_dist"]) > 1.6:
		return "Lo cogió %s. Saltaste a %.1f m del balón: colócate bajo el aro, en el lado contrario al tiro." % [who, float(s["jump_dist"])]
	return "Lo cogió %s, que estaba mejor colocado: ponte entre el rival y el aro antes de saltar." % who

func _position_event(k: String, info: Dictionary, mine: bool) -> void:
	match Db.position_of(me.cid):
		"PG":
			if k == "cross" and mine:
				var dd: float = me.dist_to(rival)
				if dd > 1.6:
					_fail("Regateaste a %.1f m del defensor: acércate a menos de 1,6 m antes de pulsar REGATE." % dd)
				else:
					s["cross_t"] = game.sim_time
					s["cross_d"] = dd
					s["cross_rim"] = me.dist_rim()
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
			if k == "spin" and mine:
				_ok("¡Giro! Ibas a %.1f m/s hacia el aro con el defensor delante." % float(s.get("v", 0.0)))
			elif k == "cross" and mine:
				var v: float = float(s.get("v", 0.0))
				if v < 2.2:
					_fail("Salió un cambio de mano: ibas a %.1f m/s. El giro necesita correr hacia el aro a más de 2,2 m/s." % v)
				elif me._defender_ahead(1.9) == null:
					_fail("Salió un cambio de mano: no tenías al defensor delante a menos de 1,9 m.")
				else:
					_fail("Salió un cambio de mano: tienes que ir HACIA el aro (no en paralelo) al pulsar.")
			elif k == "shot_start" and mine:
				_fail("Tiraste en vez de girar. Pulsa REGATE (el botón dice GIRO) yendo hacia el aro.")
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
			elif k == "cross" and mine:
				_fail("Salió un regate: estabas a %.1f m del aro. ESPALDAS funciona entre 1,2 y 5,6 m." % me.dist_rim())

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
