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
## (v0.21) STORY MODE: setup.type = "contest" (concurso de triples con una meta de puntos) o "dunk" (concurso de
## mates con una meta para tu mejor mate); los demás son partidos con reglas: court, rival_style, ai_level,
## score (marcador inicial), pts_two / pts_three / pts_dunk, no_skills, no_talents, energy_cap_all, shot_clock.
const MODS := ["court", "ai_level", "pts_two", "pts_three", "pts_dunk", "no_skills", "no_talents", "energy_cap_all", "shot_clock"]
static func match_cfg(id: String) -> Dictionary:
	var c := Db.challenge(id)
	var su: Dictionary = c.get("setup", {})
	var human: String = Save.data["selected"] if str(su.get("human", "selected")) == "selected" else str(su["human"])
	match str(su.get("type", "match")):
		"contest":
			var cc := Modes.contest_cfg(str(su.get("diff", "normal")), int(su.get("money_rack", 4)))
			cc["human"] = human
			cc["challenge"] = id
			cc["story"] = {"id": id, "goal": int(su.get("goal", 10))}
			return cc
		"dunk":
			var dc := Modes.dunk_cfg(str(su.get("diff", "normal")))
			dc["human"] = human
			dc["roster0"] = [human, "kai" if human != "kai" else "vex"]
			dc["challenge"] = id
			dc["story"] = {"id": id, "goal": int(su.get("goal", 35))}
			return dc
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
	for k in MODS:
		if su.has(k):
			cfg[k] = su[k]
	if su.has("score"):
		cfg["score"] = (su["score"] as Array).duplicate()
	var sty := str(su.get("rival_style", ""))
	if sty != "":
		cfg["rival_style"] = sty
		cfg["roster1"] = Modes.roster_for(sty, int(cfg["format"]))
		cfg["rival_name"] = Events._team_of_style(sty)
	return cfg

## (v0.21) Reglas especiales de un desafío, en texto (para la pantalla de la historia).
static func rules_text(c: Dictionary) -> String:
	var su: Dictionary = c.get("setup", {})
	var out := []
	if su.has("court"):
		out.append("cancha " + str(Db.court_def(str(su["court"])).get("name", su["court"])))
	if str(su.get("rival_style", "")) != "":
		out.append("rival: " + Events._team_of_style(str(su["rival_style"])))
	if su.has("score"):
		out.append("empiezas %d a %d" % [int(su["score"][0]), int(su["score"][1])])
	if int(su.get("first", 0)) == 1:
		out.append("saca el rival")
	if su.has("pts_two") or su.has("pts_three"):
		out.append("canastas de %d y %d" % [int(su.get("pts_two", 2)), int(su.get("pts_three", 3))])
	if su.has("pts_dunk"):
		out.append("el mate vale %d" % int(su["pts_dunk"]))
	if su.has("shot_clock"):
		out.append("posesión de %d s" % int(su["shot_clock"]))
	if bool(su.get("no_skills", false)):
		out.append("sin habilidades")
	if bool(su.get("no_talents", false)):
		out.append("sin talentos")
	if su.has("energy_cap_all"):
		out.append("energía máxima %d %%" % int(round(float(su["energy_cap_all"]) * 100)))
	if su.has("ai_level"):
		out.append("IA al %d %%" % int(round(float(su["ai_level"]) * 100)))
	if su.has("target") and int(su["target"]) < 99:
		out.append("a %d puntos" % int(su["target"]))
	return " · ".join(out)

## (v0.21) Tipo de desafío para la pantalla.
static func type_text(c: Dictionary) -> String:
	var su: Dictionary = c.get("setup", {})
	match str(su.get("type", "match")):
		"contest": return "TRIPLE CONTEST"
		"dunk": return "DUNK BATTLE"
	var f: String = ["", "1 CONTRA 1", "2 CONTRA 2", "3 CONTRA 3"][clampi(int(su.get("format", 3)), 1, 3)]
	if str(c.get("end", "")) == "clutch":
		return f + " · FINAL AJUSTADO"
	if str(c.get("end", "")) == "survive":
		return f + " · DEFENSA"
	return f

## (v0.21) Un concurso dentro de la historia ha terminado: guarda el intento y, si se superó, entrega la
## recompensa del desafío una sola vez (igual que Scenario._end).
static func story_finish(id: String, cid: String, w: bool) -> Dictionary:
	if not Save.data.has("career") or not Save.data["career"] is Dictionary:
		Save.data["career"] = {}
	var e: Dictionary = Save.data["career"].get(id, {"done": false, "tries": 0})
	e["tries"] = int(e.get("tries", 0)) + 1
	var out := {"granted": false}
	if w:
		e["done"] = true
		var r: Dictionary = Db.challenge(id).get("reward", {})
		var rw := {"coins": int(r.get("coins", 0)), "xp": int(r.get("xp", 0)), "char": cid, "char_xp": int(r.get("char_xp", 0)),
			"items": [], "gems": int(r.get("gems", Db.economy.get("gems_rewards", {}).get("career_first", 0)))}
		if r.has("bag"):
			rw["bag"] = (r["bag"] as Dictionary).duplicate()
		out = Save.grant("career:" + id, rw)
	Save.data["career"][id] = e
	Save.save_game()
	return out

static func reward_line(g: Dictionary) -> String:
	if not g.get("granted", false):
		return "Recompensa del desafío ya recibida la primera vez."
	var parts := ["+%d MONEDAS" % int(g.get("coins", 0))]
	if int(g.get("gems", 0)) > 0:
		parts.append("+%d GEMAS" % int(g["gems"]))
	return "RECOMPENSA DEL DESAFÍO  ·  " + "   ·   ".join(parts)

static func _ids(poss: Array, taken: Array) -> Array:
	var out := []
	for p in poss:
		out.append(Match._cid_for(p, taken + out))
	return out
