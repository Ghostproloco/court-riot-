## (v0.18) Eventos semanales offline. Un evento por día de la semana (data/modes.json → events.days) y un TEMA
## que cambia cada semana (events.themes). El tema no es un evento programado aparte: es una lista de
## modificadores de reglas (valor del triple o del mate, sin habilidades, sin talentos, cancha, marcador
## inicial, personaje prestado, objetivo extra, IA y premio) que se aplica al desafío del día.
## La fecha sale del dispositivo. Si la cambias o viajas, ves el evento de ese día: nada se bloquea. El premio
## es uno por fecha (clave "event:AAAA-MM-DD:dia"): cambiar la fecha permite repetirlo, como todo guardado local.
class_name Events
extends RefCounted

const DAY_NAMES := ["DOMINGO", "LUNES", "MARTES", "MIÉRCOLES", "JUEVES", "VIERNES", "SÁBADO"]
static var date_override := ""        # pruebas: fecha fija «AAAA-MM-DD»

static func today_date() -> String:
	return date_override if date_override != "" else Time.get_date_string_from_system()

## Días desde 1970 de una fecha «AAAA-MM-DD» (la hora no importa: así un cambio de zona no salta de semana).
static func day_number(date: String) -> int:
	var p := date.split("-")
	if p.size() < 3:
		return 0
	var u := Time.get_unix_time_from_datetime_dict({"year": int(p[0]), "month": int(p[1]), "day": int(p[2]), "hour": 12, "minute": 0, "second": 0})
	return int(floor(float(u) / 86400.0))

## Evento de una fecha (por defecto, hoy). weekday: 0 = domingo ... 6 = sábado.
static func today(date := "") -> Dictionary:
	if date == "":
		date = today_date()
	var dn := day_number(date)
	var wd := posmod(dn + 4, 7)           # el 1-1-1970 fue jueves
	var E: Dictionary = Db.modes.get("events", {})
	var themes: Array = E.get("themes", [])
	var th: Dictionary = themes[posmod(int(floor((dn + 3) / 7.0)), themes.size())] if not themes.is_empty() else {}
	var ev: Dictionary = E.get("days", {}).get(str(wd), {})
	return {"date": date, "weekday": wd, "day_name": DAY_NAMES[wd], "event": ev, "theme": th, "key": "event:%s:%s" % [date, str(ev.get("id", ""))]}

static func reward(t: Dictionary) -> Dictionary:
	var r: Dictionary = (Db.modes.get("events", {}).get("reward", {}) as Dictionary).duplicate()
	var k := float(t.get("theme", {}).get("mods", {}).get("reward_mult", 1.0))
	for key in ["coins", "gems", "xp"]:
		if r.has(key):
			r[key] = int(round(float(r[key]) * k))
	return r

static func claimed(t: Dictionary) -> bool:
	return Save.was_granted(str(t["key"]))

## Personaje del evento: el tuyo, o el prestado por el tema (bases, pívots, aleatorio del día).
static func event_human(t: Dictionary) -> String:
	var mods: Dictionary = t.get("theme", {}).get("mods", {})
	var me: String = Save.data["selected"]
	if str(mods.get("human_pos", "")) != "":
		var pos := str(mods["human_pos"])
		if Db.position_of(me) == pos:
			return me
		for c in Db.char_ids(true):
			if Db.position_of(c) == pos and Save.is_unlocked(c):
				return c
		return Match._cid_for(pos, [])
	if bool(mods.get("random_human", false)):
		var ids: Array = Db.char_ids(true)
		ids.sort()
		return ids[posmod(day_number(str(t["date"])) * 7 + 3, ids.size())]
	return me

## Desafío del día con el tema aplicado (los días «link» devuelven {}).
static func event_def(t: Dictionary) -> Dictionary:
	var ev: Dictionary = t.get("event", {})
	if str(ev.get("kind", "")) != "scenario":
		return {}
	var d: Dictionary = (ev["def"] as Dictionary).duplicate(true)
	d["id"] = str(ev["id"])
	d["grant_key"] = str(t["key"])
	d["reward"] = reward(t)
	var mods: Dictionary = t.get("theme", {}).get("mods", {})
	var su: Dictionary = d["setup"]
	for k in ["pts_dunk", "pts_three", "no_skills", "no_talents", "court"]:
		if mods.has(k):
			su[k] = mods[k]
	if mods.has("score") and str(d.get("end", "")) == "clutch":
		su["score"] = (mods["score"] as Array).duplicate()
	if mods.has("ai_bonus"):
		su["ai_level"] = minf(1.15, float(su.get("ai_level", 0.5)) + float(mods["ai_bonus"]))
	if mods.has("extra_objective"):
		(d["objectives"] as Array).insert(0, (mods["extra_objective"] as Dictionary).duplicate())
	su["human"] = event_human(t)
	d["theme"] = str(t.get("theme", {}).get("name", ""))
	return d

## Configuración de partido de un desafío con «setup» (LAST SHOT y eventos). mode: "lastshot" | "event".
static func scenario_cfg(d: Dictionary, mode: String) -> Dictionary:
	var su: Dictionary = d.get("setup", {})
	var human: String = Save.data["selected"] if str(su.get("human", "selected")) == "selected" else str(su["human"])
	var fmt := int(su.get("format", 3))
	var r0: Array = [human]
	for m in su.get("mates", []):
		r0.append(Match._cid_for(str(m), r0))
	var r1: Array = []
	if str(su.get("rival_style", "")) != "":
		r1 = Modes.roster_for(str(su["rival_style"]), fmt)
	else:
		for m in su.get("rivals", []):
			r1.append(Match._cid_for(str(m), r1))
	var cfg := {"mode": mode, "scenario_def": d, "human": human, "format": fmt, "control": "single", "difficulty": "normal",
		"minutes": float(su.get("time", 60)) / 60.0, "target": int(su.get("target", 99)), "first": int(su.get("first", 0)),
		"roster0": r0, "roster1": r1, "ai_level": float(su.get("ai_level", 0.5)), "rival_style": str(su.get("rival_style", "")),
		"score": (su.get("score", [0, 0]) as Array).duplicate(), "no_overtime": str(d.get("end", "")) == "clutch"}
	for k in ["pts_dunk", "pts_three", "no_skills", "no_talents", "court"]:
		if su.has(k):
			cfg[k] = su[k]
	if str(su.get("rival_style", "")) != "":
		cfg["rival_name"] = _team_of_style(str(su["rival_style"]))
	return cfg

static func _team_of_style(sty: String) -> String:
	for t in Db.modes.get("teams", []):
		if str(t.get("style", "")) == sty:
			return str(t["name"])
	return "BLOCK 7"

static func event_cfg(t := {}) -> Dictionary:
	if t.is_empty():
		t = today()
	var d := event_def(t)
	if d.is_empty():
		return {}
	return scenario_cfg(d, "event")

## Días con enlace a un modo (sábado: RIOT CUP; domingo: KING OF THE COURT). Devuelve la línea del premio.
static func on_mode_result(series: String, result: Dictionary, _mid: String) -> String:
	var t := today()
	var ev: Dictionary = t["event"]
	if str(ev.get("kind", "")) != "link" or str(ev.get("mode", "")) != series or claimed(t):
		return ""
	var ok := false
	match series:
		"cup":
			ok = int(result["winner"]) == 0
		"kotc":
			var es := Modes.state("events")
			ok = es["kotc_day"] == t["date"] and int(es["kotc_today"]) >= int(ev.get("goal", 3)) and int(Modes.state("kotc")["streak"]) >= int(ev.get("goal", 3))
	if not ok:
		return ""
	var r := reward(t)
	var g := Save.grant(str(t["key"]), r)
	if not g.get("granted", false):
		return ""
	return "EVENTO DEL %s (%s) CUMPLIDO: %s" % [str(t["day_name"]), str(ev["name"]), Modes._reward_text(r)]

# ------------------------------------------------------------------ LAST SHOT

static func lastshot_list() -> Array:
	return Db.modes.get("lastshot", {}).get("list", [])

static func lastshot_def(id: String) -> Dictionary:
	for d in lastshot_list():
		if d["id"] == id:
			return d
	return {}

static func lastshot_done(id: String) -> bool:
	var e = Modes.state("lastshot").get(id, {})
	return e is Dictionary and bool(e.get("done", false))

static func lastshot_done_count() -> int:
	var n := 0
	for d in lastshot_list():
		if lastshot_done(str(d["id"])):
			n += 1
	return n

## Abiertos: los superados y los N siguientes (open_ahead), para no tener que hacerlos en orden estricto.
static func lastshot_open(i: int) -> bool:
	return i < lastshot_done_count() + int(Db.modes.get("lastshot", {}).get("open_ahead", 5)) or lastshot_done(str(lastshot_list()[i]["id"]))

static func lastshot_cfg(id: String) -> Dictionary:
	return scenario_cfg(lastshot_def(id), "lastshot")
