## Contadores de misiones y logros de UN partido, desafío o ejercicio (v0.11). Escucha los eventos del
## partido (Match._log) y, al salir, lo suma todo de una vez a la partida guardada (Quests.add).
## Solo cuenta lo de tu jugador (con control de equipo, lo de todo tu equipo).
## En los ejercicios solo cuentan las repeticiones acertadas (para no inflar puntos tirando solo).
class_name QuestTracker
extends RefCounted

const SKILL_MOVES := ["euro", "floater", "fadeaway", "hook_run",
	"dunk_one", "dunk_tomahawk", "dunk_windmill", "alley_one", "alley_windmill", "alley_tomahawk",
	"pass_bounce", "pass_nolook", "pass_behind"]

var game
var counters := {}
var committed := false
var drill_only := false
var alley_from := ""          # quién lanzó el último alley-oop
var result: Array = []        # misiones completadas al sumar (para avisar)

func _init(g) -> void:
	game = g
	drill_only = str(g.cfg.get("mode", "match")) == "drill"

func _mine(pname) -> bool:
	if game == null or str(pname) == "":
		return false
	var p = game.get_node_or_null(NodePath(str(pname)))
	if p == null:
		return false
	return _is_me(p)

## Tu jugador (o, con control de equipo, cualquiera de tu equipo). Sin jugador controlado (pruebas IA contra
## IA) cuenta el personaje elegido.
func _is_me(p) -> bool:
	if p.team != 0:
		return false
	if str(game.cfg.get("control", "single")) == "team":
		return true
	return p == game.controlled if game.controlled != null else p.cid == str(game.cfg.get("human", ""))

func _inc(k: String, n := 1) -> void:
	counters[k] = int(counters.get(k, 0)) + n

func on_event(kind: String, info: Dictionary) -> void:
	if committed:
		return
	if kind == "drill_rep":
		if bool(info.get("ok", false)):
			_inc("drill_ok")
		return
	if drill_only:
		return
	match kind:
		"shot":
			if _mine(info.get("p", "")):
				if str(info.get("move", "")) in SKILL_MOVES:
					_inc("moves")
				if str(info.get("timing", "")) == "perfect":
					_inc("perfects")
		"dunk":
			if _mine(info.get("p", "")):
				_inc("dunks")
				if str(info.get("move", "")) in SKILL_MOVES:
					_inc("moves")
			if bool(info.get("alley", false)) and (_mine(info.get("p", "")) or _mine(alley_from)):
				_inc("alleys")
		"alley_pass":
			alley_from = str(info.get("p", ""))
		"pass":
			if _mine(info.get("p", "")) and str(info.get("move", "")) in SKILL_MOVES and not bool(info.get("intercept", false)):
				_inc("moves")
		"ankle":
			if _mine(info.get("p", "")):
				_inc("ankles")
				if int(info.get("grade", 0)) >= 3:
					_inc("ankles3")      # (v0.24) para los retos de OMEN
		"skill":
			if _mine(info.get("p", "")) and str(info.get("id", "")).begins_with("act_"):
				_inc("actives")
		"scenario_end":
			# desafío de la carrera terminado: cuenta como partido jugado (y ganado si lo superas)
			if str(game.cfg.get("mode", "")) == "career":
				_inc("games")
				if bool(info.get("won", false)):
					_inc("wins")
			# (v0.20) LAST SHOT y eventos: partido de modo; LAST SHOT superado
			if str(game.cfg.get("mode", "")) in ["lastshot", "event"]:
				_inc("mode_games")
				if bool(info.get("won", false)):
					_inc("mode_wins")
					if str(game.cfg.get("mode", "")) == "lastshot":
						_inc("clutch_wins")
		# (v0.20) concursos
		"contest_end":
			_inc("contest_pts", int(info.get("score", 0)))
			_inc("mode_games")
			if bool(info.get("won", false)):
				_inc("contest_wins")
				_inc("mode_wins")
		"dunk_judged":
			_inc("dunk_pts", int(info.get("total", 0)))
		"dunk_end":
			_inc("mode_games")
			if bool(info.get("won", false)):
				_inc("contest_wins")
				_inc("mode_wins")
		"finish":
			if str(game.cfg.get("mode", "")) == "career" and game.scenario != null:
				return    # lo cuenta «scenario_end»
			# partido terminado (por puntos o por tiempo): jugado y, si ganó tu equipo, ganado
			_inc("games")
			if int(info.get("winner", -1)) == 0:
				_inc("wins")
			# (v0.20) partido de una serie de MODOS (liga, copa, rey de la pista, rival, survival, draft)
			if str(game.cfg.get("series", "")) != "":
				_inc("mode_games")
				if int(info.get("winner", -1)) == 0:
					_inc("mode_wins")

## Suma a la partida guardada (una sola vez). Las estadísticas del partido (puntos, asistencias, rebotes,
## robos, tapones, triples) salen de las del jugador.
func commit() -> Array:
	if committed:
		return result
	committed = true
	if not drill_only and game != null:
		for p in game.teams[0]:
			if _is_me(p):
				for k in ["pts", "ast", "reb", "stl", "blk"]:
					_inc(k, int(p.stats[k]))
				_inc("threes", int(p.stats["tpm"]))
	result = Quests.add(counters)
	return result
