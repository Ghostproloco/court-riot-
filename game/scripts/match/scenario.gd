## Desafío de la carrera (v0.4). Lee los eventos del partido (Match._log) y lleva contadores
## verificables. Termina en victoria o derrota y entrega la recompensa una sola vez (Save.grant).
##   end = "objectives": gana al cumplir todos los objetivos; pierde si se acaba el tiempo o salta un fallo.
##   end = "survive":    pierde si salta un fallo; al acabar el tiempo gana si cumple los objetivos.
##   end = "match":      gana si gana el partido (a puntos o por tiempo).
class_name Scenario
extends RefCounted

signal ended(won: bool)

var game
var def: Dictionary = {}
var kind := "career"
var counters := {}
var done := false
var won := false
var why := ""                 # explicación del resultado
var reward_out := {}          # lo que se entregó (o {"granted": false})
var last_call_t := -99.0
var last_move := ""           # (v0.11) movimiento del último tiro o mate de tu jugador
var alley_from := ""          # (v0.11) quién lanzó el último alley-oop
var t := 0.0
var story := {}               # (v0.21) concurso dentro del STORY MODE: {id, goal}

func setup(g, d: Dictionary) -> void:
	game = g
	def = d
	for o in def.get("objectives", []):
		counters[o["stat"]] = 0
	for f in def.get("fails", []):
		counters[f["stat"]] = 0

func human():
	return game.controlled

func _inc(stat: String, n := 1) -> void:
	if counters.has(stat):
		counters[stat] = int(counters[stat]) + n

## Eventos del partido (mismos que el registro de depuración).
func on_event(kind_: String, info: Dictionary) -> void:
	if done or human() == null:
		return
	var me: String = human().name
	match kind_:
		"call":
			if str(info.get("p", "")) == me:
				last_call_t = game.sim_time
		"gain":
			if str(info.get("p", "")) == me:
				if info.get("how", "") == "pass" and game.sim_time - last_call_t < 3.0:
					_inc("recv_call")
				if info.get("how", "") == "rebound":
					_inc("reb")
					if not bool(info.get("def", false)):
						_inc("oreb")    # (v0.18) rebote ofensivo
				if info.get("how", "") == "steal":
					_inc("my_stops")   # (v0.11) pase interceptado por ti
			var gp = game.get_node_or_null(NodePath(str(info.get("p", ""))))
			# recuperación: intercepción de un pase o rebote defensivo de mi equipo
			if gp != null and gp.team == human().team and (info.get("how", "") == "steal" or (info.get("how", "") == "rebound" and bool(info.get("def", false)))):
				_inc("stops")
		"pass":
			if str(info.get("p", "")) == me and info.get("intercept", false):
				_inc("lost")
		"steal":
			if str(info.get("h", "")) == me:
				_inc("lost")
			if str(info.get("d", "")) == me:
				_inc("my_stops")
			var sd = game.get_node_or_null(NodePath(str(info.get("d", ""))))
			if sd != null and sd.team == human().team:
				_inc("stops")
		"block":
			if str(info.get("b", "")) == me:
				_inc("my_stops")
			var bp = game.get_node_or_null(NodePath(str(info.get("b", ""))))
			if bp != null and bp.team == human().team:
				_inc("stops")
		"shot":
			if str(info.get("p", "")) == me:
				last_move = str(info.get("move", ""))
				if float(info.get("contest", 0.0)) >= 0.7:
					_inc("forced")
		# (v0.11) capítulo 2: alley-oops, robos y tapones propios, habilidad activa
		"alley_pass":
			alley_from = str(info.get("p", ""))
		"dunk":
			if str(info.get("p", "")) == me:
				last_move = str(info.get("move", ""))
			if bool(info.get("alley", false)) and (str(info.get("p", "")) == me or alley_from == me):
				_inc("alleys")
		"skill":
			if str(info.get("p", "")) == me and str(info.get("id", "")).begins_with("act_"):
				_inc("actives")
		# (v0.21) STORY MODE: desequilibrios, bloqueos de rebote y pantallas tuyas
		"ankle":
			if str(info.get("p", "")) == me:
				_inc("ankles")
		"box_win":
			if str(info.get("p", "")) == me:
				_inc("boxouts")
		"screen":
			if str(info.get("s", "")) == me:
				_inc("screens")
	_check()

## Canasta (válida) de cualquiera.
func on_score(shot: Dictionary, counted: bool) -> void:
	if done or not counted:
		return
	var p = shot["shooter"]
	if p.team != human().team:
		_inc("opp_pts", int(shot["points"]))
		if bool(shot.get("info", {}).get("three", false)) and not shot.get("dunk", false):
			_inc("opp_threes")      # (v0.21)
	if p == human():
		_inc("makes")
		if shot.get("dunk", false):
			_inc("dunks")      # (v0.18)
		elif bool(shot.get("info", {}).get("three", false)):
			_inc("threes")
		var info: Dictionary = shot.get("info", {})
		if float(info.get("contest", 1.0)) < 0.4 and not shot.get("dunk", false):
			_inc("clean_makes")
		var dist := float(info.get("dist", 0.0))
		if shot.get("dunk", false) or info.get("kind", "jump") in ["hook", "layup"] or info.get("timing", "") == "tip" or dist < 2.0:
			_inc("inside_makes")
		if last_move in QuestTracker.SKILL_MOVES:
			_inc("skill_makes")
		last_move = ""
	# asistencia: la cuenta el propio partido en las estadísticas
	if counters.has("ast"):
		counters["ast"] = int(human().stats["ast"])
	_check()

func tick(dt: float) -> void:
	if done:
		return
	t += dt
	# (v0.11) ayuda de alley-oop: el compañero se ilumina cuando un pase tuyo sería alley-oop
	if bool(def.get("setup", {}).get("alley_hint", false)) and human() != null:
		for q in game.teams[human().team]:
			if q != human():
				q.visual_hint(game.ball.holder == human() and game.alley_ok(human(), q))
	if counters.has("ast"):
		counters["ast"] = int(human().stats["ast"])

func time_left() -> float:
	return game.rules.time_left

## El partido ha terminado por tiempo o por puntos (Match._finish).
func on_match_over(result: Dictionary) -> void:
	if done:
		return
	match def.get("end", "objectives"):
		"match":
			if result["winner"] == human().team:
				counters["win"] = 1
				_end(true, "Ganas %d a %d." % [result["score"][human().team], result["score"][1 - human().team]])
			else:
				_end(false, "Pierdes %d a %d." % [result["score"][human().team], result["score"][1 - human().team]])
		"clutch":
			# (v0.18) LAST SHOT y eventos: al acabar, hay que ir ganando y cumplir los objetivos
			var mine := int(result["score"][human().team])
			var theirs := int(result["score"][1 - human().team])
			if result["winner"] == human().team:
				counters["win"] = 1
			if result["winner"] == human().team and _all_ok():
				_end(true, "Ganas %d a %d." % [mine, theirs])
			elif result["winner"] == human().team:
				_end(false, "Ganas %d a %d, pero faltó: %s" % [mine, theirs, _missing()])
			elif mine == theirs:
				_end(false, "Empate %d a %d: aquí el empate es derrota." % [mine, theirs])
			else:
				_end(false, "Pierdes %d a %d." % [mine, theirs])
		"survive":
			if _all_ok():
				_end(true, "Has aguantado el tiempo cumpliendo el objetivo.")
			else:
				_end(false, "Se acabó el tiempo sin cumplir: " + _missing())
		_:
			_end(false, "Se acabó el tiempo. Faltó: " + _missing())

func _check() -> void:
	if done:
		return
	if counters.has("ast"):
		counters["ast"] = int(human().stats["ast"])
	for f in def.get("fails", []):
		if int(counters.get(f["stat"], 0)) >= int(f["limit"]):
			_end(false, f["text"] + ".")
			return
	if def.get("end", "objectives") == "objectives" and _all_ok():
		_end(true, "Objetivos cumplidos en %d s." % int(t))

func _all_ok() -> bool:
	for o in def.get("objectives", []):
		if int(counters.get(o["stat"], 0)) < int(o["goal"]):
			return false
	return true

func _missing() -> String:
	var out := []
	for o in def.get("objectives", []):
		var c := int(counters.get(o["stat"], 0))
		if c < int(o["goal"]):
			out.append("%s (%d de %d)" % [str(o["text"]).to_lower(), c, int(o["goal"])])
	return ", ".join(out) if not out.is_empty() else "nada"

func objectives_status() -> Array:
	var out := []
	for o in def.get("objectives", []):
		var c := int(counters.get(o["stat"], 0))
		out.append({"text": o["text"], "cur": c, "goal": int(o["goal"]), "ok": c >= int(o["goal"]), "fail": false})
	for f in def.get("fails", []):
		var c := int(counters.get(f["stat"], 0))
		out.append({"text": "Pierdes si: " + str(f["text"]).to_lower(), "cur": c, "goal": int(f["limit"]), "ok": false, "fail": true})
	return out

func _end(w: bool, text: String) -> void:
	done = true
	won = w
	why = text
	reward_out = {"granted": false}
	var prog: Dictionary = _store()
	var key: String = def["id"]
	var e: Dictionary = prog.get(key, {"done": false, "tries": 0})
	e["tries"] = int(e.get("tries", 0)) + 1
	if w:
		e["done"] = true
		reward_out = Save.grant(str(def.get("grant_key", kind + ":" + key)), reward_for())
	prog[key] = e
	Save.save_game()
	ended.emit(w)

func kind_store() -> String:
	return "career" if kind == "career" else "drills"

## Dónde se guarda el progreso (intentos y superado) de este tipo de desafío.
func _store() -> Dictionary:
	match kind:
		"lastshot":
			return Modes.state("lastshot")
		"event":
			var ev := Modes.state("events")
			if not ev.has("tries") or not ev["tries"] is Dictionary:
				ev["tries"] = {}
			return ev["tries"]
	if not Save.data.has(kind_store()) or not Save.data[kind_store()] is Dictionary:
		Save.data[kind_store()] = {}
	return Save.data[kind_store()]

## Recompensa de este desafío para el personaje con el que se juega.
func reward_for() -> Dictionary:
	var r: Dictionary = def.get("reward", {}).duplicate()
	var cid: String = human().cid
	var out := {"coins": int(r.get("coins", 0)), "xp": int(r.get("xp", 0)), "char": cid, "char_xp": int(r.get("char_xp", 0)), "items": []}
	if kind == "career":
		# (v0.13) superar un desafío por primera vez da gemas (la recompensa se entrega una sola vez)
		out["gems"] = int(r.get("gems", Db.economy.get("gems_rewards", {}).get("career_first", 0)))
	elif r.has("gems"):
		out["gems"] = int(r["gems"])
	if r.has("bag"):
		out["bag"] = (r["bag"] as Dictionary).duplicate()
	if r.has("item_slot"):
		out["items"].append(Db.item_id(cid, str(r["item_slot"]), "alt"))
	return out
