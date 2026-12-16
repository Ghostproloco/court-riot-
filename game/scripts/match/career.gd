## Ayudas de la carrera (capítulo 1): orden, desbloqueo y de dónde sale cada prenda.
class_name Career
extends RefCounted

static func challenges() -> Array:
	return Db.career_doc.get("challenges", [])

static func state(id: String) -> Dictionary:
	var e = Save.data["career"].get(id, {})
	return e if e is Dictionary else {}

static func is_done(id: String) -> bool:
	return bool(state(id).get("done", false))

## El desafío n se abre al superar el n-1.
static func unlocked(i: int) -> bool:
	var cs := challenges()
	return i == 0 or (i < cs.size() and is_done(cs[i - 1]["id"]))

## Texto «desafío N» si una prenda es recompensa de la carrera (para el vestuario).
static func item_source(item: String) -> String:
	if not Db.items.has(item):
		return ""
	var it: Dictionary = Db.items[item]
	if it["var"] != "alt":
		return ""
	var i := 0
	for c in challenges():
		i += 1
		if str(c.get("reward", {}).get("item_slot", "")) == it["slot"]:
			var fixed: String = str(c.get("setup", {}).get("human", "selected"))
			if fixed != "selected" and fixed != it["cid"]:
				continue
			if Save.was_granted("career:" + c["id"]):
				continue
			return "desafío %d, %s (superándolo con %s)" % [i, str(c["title"]).to_lower(), Db.chars[it["cid"]]["name"]]
	return ""

## Configuración de partido de un desafío.
static func match_cfg(id: String) -> Dictionary:
	var c := Db.challenge(id)
	var su: Dictionary = c.get("setup", {})
	var human: String = Save.data["selected"] if str(su.get("human", "selected")) == "selected" else str(su["human"])
	var cfg := {"mode": "career", "challenge": id, "human": human, "format": int(su.get("format", 3)),
		"difficulty": str(su.get("difficulty", "normal")), "minutes": float(su.get("time", 120)) / 60.0,
		"target": int(su.get("target", 99)), "control": "single", "first": int(su.get("first", 0))}
	var r0: Array = [human]
	var mates = su.get("mates", [])
	if mates is String:
		cfg["roster1"] = _ids(su.get("rivals", []), [])
	else:
		for m in mates:
			r0.append(Match._cid_for(m, r0))
		cfg["roster0"] = r0
		cfg["roster1"] = _ids(su.get("rivals", []), [])
	return cfg

static func _ids(poss: Array, taken: Array) -> Array:
	var out := []
	for p in poss:
		out.append(Match._cid_for(p, taken + out))
	return out
