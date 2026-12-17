## Ayudas de la carrera: orden, desbloqueo y de dónde sale cada prenda. (v0.11) Varios capítulos: los desafíos
## son una sola lista en orden y cada uno dice a qué capítulo pertenece; se abren uno tras otro.
class_name Career
extends RefCounted

static func challenges() -> Array:
	return Db.career_doc.get("challenges", [])

## Cabeceras de capítulo [{id, title, intro}] (formato viejo: una sola «chapter»).
static func chapters() -> Array:
	var cs: Array = Db.career_doc.get("chapters", [])
	if cs.is_empty() and Db.career_doc.has("chapter"):
		return [Db.career_doc["chapter"]]
	return cs

## Índices (en la lista completa) de los desafíos de un capítulo.
static func in_chapter(ch_id: String) -> Array:
	var out := []
	var all := challenges()
	var first: String = str(chapters()[0]["id"]) if not chapters().is_empty() else ""
	for i in all.size():
		if str(all[i].get("chapter", first)) == ch_id:
			out.append(i)
	return out

## Capítulo de un desafío (por índice).
static func chapter_of(i: int) -> String:
	var all := challenges()
	var first: String = str(chapters()[0]["id"]) if not chapters().is_empty() else ""
	return str(all[i].get("chapter", first)) if i >= 0 and i < all.size() else first

## Un capítulo está abierto si su primer desafío lo está.
static func chapter_open(ch_id: String) -> bool:
	var idx := in_chapter(ch_id)
	return not idx.is_empty() and unlocked(int(idx[0]))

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
	if su.has("skills"):
		cfg["skills"] = su["skills"].duplicate()   # (v0.11) habilidades prestadas en este desafío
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
