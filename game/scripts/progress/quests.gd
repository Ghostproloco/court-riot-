## Misiones diarias y logros (v0.11). Todo es local: la fecha del dispositivo decide las misiones del día
## (3 del catálogo de data/missions.json, elegidas con la fecha como semilla, así que el mismo día salen
## siempre las mismas) y los logros suman toda la historia guardada. Las recompensas se recogen a mano.
class_name Quests
extends RefCounted

## Para las pruebas: fecha fija («» = la del dispositivo).
static var day_override := ""

static func today() -> String:
	return day_override if day_override != "" else Time.get_date_string_from_system()

static func mission_def(id: String) -> Dictionary:
	for m in Db.missions_doc.get("missions", []):
		if m["id"] == id:
			return m
	return {}

static func achievement_def(id: String) -> Dictionary:
	for a in Db.missions_doc.get("achievements", []):
		if a["id"] == id:
			return a
	return {}

## Las 3 misiones del día (las cambia al cambiar la fecha; el progreso del día anterior se pierde).
static func refresh() -> void:
	var ms: Dictionary = Save.data["missions"]
	var day := today()
	if str(ms.get("day", "")) == day and not (ms["list"] as Array).is_empty():
		return
	var pool: Array = Db.missions_doc.get("missions", [])
	var r := Rng.new()
	r.reseed(absi(hash(day)) % 2147483647 + 1)
	var ids := []
	var n := mini(int(Db.missions_doc.get("daily_count", 3)), pool.size())
	var guard := 0
	while ids.size() < n and guard < 500:
		guard += 1
		var id: String = pool[mini(int(r.f() * pool.size()), pool.size() - 1)]["id"]
		if not id in ids:
			ids.append(id)
	Save.data["missions"] = {"day": day, "list": ids, "progress": {}, "claimed": []}

## [{def, cur, goal, done, claimed}] de las misiones de hoy.
static func daily() -> Array:
	refresh()
	var ms: Dictionary = Save.data["missions"]
	var out := []
	for id in ms["list"]:
		var d := mission_def(str(id))
		if d.is_empty():
			continue
		var cur := int(ms["progress"].get(id, 0))
		out.append({"def": d, "cur": mini(cur, int(d["goal"])), "goal": int(d["goal"]), "done": cur >= int(d["goal"]),
			"claimed": id in ms["claimed"]})
	return out

## Suma lo que hiciste en un partido, desafío o ejercicio (contadores de tu jugador).
static func add(counters: Dictionary) -> Array:
	refresh()
	var st: Dictionary = Save.data["stats"]
	var ms: Dictionary = Save.data["missions"]
	var newly := []      # misiones que se completan con esta suma
	for k in counters.keys():
		var v := int(counters[k])
		if v <= 0:
			continue
		st[k] = int(st.get(k, 0)) + v
	for id in ms["list"]:
		var d := mission_def(str(id))
		if d.is_empty():
			continue
		var before := int(ms["progress"].get(id, 0))
		var v2 := int(counters.get(d["stat"], 0))
		if v2 > 0:
			ms["progress"][id] = before + v2
			if before < int(d["goal"]) and before + v2 >= int(d["goal"]):
				newly.append(d)
	Save.save_game()
	return newly

static func claim_mission(id: String) -> Dictionary:
	refresh()
	var ms: Dictionary = Save.data["missions"]
	var d := mission_def(id)
	if d.is_empty() or not id in ms["list"] or id in ms["claimed"] or int(ms["progress"].get(id, 0)) < int(d["goal"]):
		return {"granted": false}
	ms["claimed"].append(id)
	Save.data["stats"]["missions_done"] = int(Save.data["stats"].get("missions_done", 0)) + 1
	var rw: Dictionary = d.get("reward", {}).duplicate()
	rw["gems"] = int(rw.get("gems", Db.economy.get("gems_rewards", {}).get("mission", 0)))
	return _pay(rw)

## Niveles de un logro alcanzados (0-3) y ya recogidos.
static func achievement_state(id: String) -> Dictionary:
	var a := achievement_def(id)
	var cur := int(Save.data["stats"].get(str(a.get("stat", "")), 0))
	var reached := 0
	for g in a.get("tiers", []):
		if cur >= int(g):
			reached += 1
	var claimed := int(Save.data["achievements"].get(id, 0))
	var tiers: Array = a.get("tiers", [])
	var next_goal := int(tiers[mini(reached, tiers.size() - 1)]) if not tiers.is_empty() else 0
	return {"cur": cur, "reached": reached, "claimed": claimed, "next": next_goal, "max": tiers.size()}

static func claim_achievement(id: String) -> Dictionary:
	var s := achievement_state(id)
	if int(s["claimed"]) >= int(s["reached"]):
		return {"granted": false}
	var tier := int(s["claimed"])
	Save.data["achievements"][id] = tier + 1
	var rw: Array = Db.missions_doc.get("tier_rewards", [])
	var r: Dictionary = (rw[mini(tier, rw.size() - 1)] if not rw.is_empty() else {}).duplicate()
	var gt: Array = Db.economy.get("gems_rewards", {}).get("achievement_tiers", [])
	if not gt.is_empty():
		r["gems"] = int(r.get("gems", gt[mini(tier, gt.size() - 1)]))
	return _pay(r)

## Recompensas por recoger (misiones cumplidas + niveles de logro), para el aviso de la portada.
static func pending() -> int:
	var n := 0
	for m in daily():
		if m["done"] and not m["claimed"]:
			n += 1
	for a in Db.missions_doc.get("achievements", []):
		var s := achievement_state(a["id"])
		n += maxi(0, int(s["reached"]) - int(s["claimed"]))
	return n

static func _pay(r: Dictionary) -> Dictionary:
	var out := {"granted": true, "coins": int(r.get("coins", 0)), "xp": int(r.get("xp", 0)), "gems": int(r.get("gems", 0))}
	Save.data["coins"] = int(Save.data["coins"]) + out["coins"]
	Save.data["gems"] = int(Save.data["gems"]) + out["gems"]
	if out["xp"] > 0:
		out["account"] = Save.add_xp(out["xp"])
	Save.save_game()
	return out
