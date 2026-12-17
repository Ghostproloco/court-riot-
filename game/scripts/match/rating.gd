## (v0.14) Valoración de rendimiento, MVP y premios del partido. Pesos en data/rating.json.
## Solo usa lo que el partido registra (Player.stats); no inventa jugadas.
class_name Rating
extends RefCounted

static func doc() -> Dictionary:
	return Db.rating

## Valoración de un jugador con sus estadísticas y su posición (PG, SG, SF, PF, C).
static func value(stats: Dictionary, pos: String) -> float:
	var w: Dictionary = doc().get("weights", {})
	var pm: Dictionary = doc().get("position_mult", {}).get(pos, {})
	var k := func(key: String) -> float: return float(w.get(key, 0.0)) * float(pm.get(key, 1.0))
	var v := 0.0
	for key in ["pts", "ast", "oreb", "dreb", "stl", "blk", "scr", "pc", "dnk", "bo"]:
		v += k.call(key) * float(stats.get(key, 0))
	var miss := maxi(0, int(stats.get("fga", 0)) - int(stats.get("fgm", 0)))
	v -= k.call("miss") * miss
	v -= k.call("tov") * float(stats.get("tov", 0))
	return snappedf(v, 0.1)

## Rellena result["players"][i]["rating"] y devuelve {mvp, scorer, assister, rebounder, defender} (índices o -1).
static func awards(result: Dictionary) -> Dictionary:
	var ps: Array = result.get("players", [])
	for p in ps:
		p["rating"] = value(p["stats"], str(p.get("pos", "SF")))
	var winner := int(result.get("winner", -1))
	var only_w: bool = doc().get("mvp_winner_only", true) and winner >= 0
	var out := {"mvp": _best(ps, func(p): return float(p["rating"]), winner if only_w else -1),
		"scorer": _best(ps, func(p): return float(p["stats"].get("pts", 0)), -1),
		"assister": _best(ps, func(p): return float(p["stats"].get("ast", 0)), -1),
		"rebounder": _best(ps, func(p): return float(p["stats"].get("reb", 0)), -1),
		"defender": _best(ps, func(p): return _def(p["stats"]), -1)}
	return out

static func _def(s: Dictionary) -> float:
	var w: Dictionary = doc().get("defender", {})
	var v := 0.0
	for key in w.keys():
		v += float(w[key]) * float(s.get(key, 0))
	return v

## Índice del mejor (desempate: la valoración). Con team >= 0 solo cuenta ese equipo y siempre hay uno (MVP);
## sin equipo, -1 si nadie suma nada (no se premia a nadie con 0 rebotes).
static func _best(ps: Array, f: Callable, team: int) -> int:
	var bi := -1
	var bv := 0.0
	for i in ps.size():
		if team >= 0 and int(ps[i]["team"]) != team:
			continue
		var v: float = f.call(ps[i])
		if team < 0 and v <= 0.0:
			continue
		if bi < 0 or v > bv or (v == bv and float(ps[i].get("rating", 0)) > float(ps[bi].get("rating", 0))):
			bi = i
			bv = v
	return bi
