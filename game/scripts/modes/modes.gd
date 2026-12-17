## (v0.18) Modos offline: KING OF THE COURT, RIOT CUP, STREET LEAGUE, LAST SHOT y eventos semanales.
## Todo es local y contra la IA: no hay jugadores humanos, perfiles conectados ni clasificaciones mundiales.
## El estado vive en Save.data["modes"][id]; los premios se entregan con Save.grant (clave única: nunca dos veces).
## Datos en data/modes.json. Un partido de un modo lleva cfg["series"] = "kotc" | "cup" | "league"; al acabar,
## Hud.show_results llama a on_result(), que avanza el modo y devuelve el texto y el siguiente partido.
class_name Modes
extends RefCounted

const DEFAULTS := {
	"kotc": {"streak": 0, "best": 0, "run": 0, "games": 0, "wins": 0, "pending": false, "last": "", "note": ""},
	"cup": {"active": false, "run": 0, "diff": "normal", "teams": [], "round": 0, "games": [[], [], []], "out": false,
		"done": false, "champion": "", "trophies": [], "last": "", "seed": 0},
	"league": {"div": 0, "lp": 0, "games": 0, "wins": 0, "best": 0, "seq": 0, "last": ""},
	"lastshot": {},
	"events": {"kotc_day": "", "kotc_today": 0},
}
const ME := "riot"
const KOTC_MILESTONES := [3, 5, 10, 15, 20]

static func state(id: String) -> Dictionary:
	if not Save.data.has("modes") or not Save.data["modes"] is Dictionary:
		Save.data["modes"] = {}
	var m: Dictionary = Save.data["modes"]
	if not m.has(id) or not m[id] is Dictionary:
		m[id] = (DEFAULTS.get(id, {}) as Dictionary).duplicate(true)
	else:
		# campos nuevos con su valor por defecto (guardados de versiones anteriores)
		for k in (DEFAULTS.get(id, {}) as Dictionary).keys():
			if not m[id].has(k):
				m[id][k] = DEFAULTS[id][k] if not DEFAULTS[id][k] is Dictionary and not DEFAULTS[id][k] is Array else DEFAULTS[id][k].duplicate(true)
	return m[id]

static func D(id: String) -> Dictionary:
	return Db.modes.get(id, {})

static func style_def(id: String) -> Dictionary:
	return Db.modes.get("styles", {}).get(id, Db.modes.get("styles", {}).get("", {}))

static func team_def(id: String) -> Dictionary:
	if id == ME:
		return {"id": ME, "name": "RIOT", "style": "", "color": "#ff6a1a"}
	for t in Db.modes.get("teams", []):
		if t["id"] == id:
			return t
	return {"id": id, "name": id.to_upper(), "style": "", "color": "#16c6d8"}

static func team_name(id: String) -> String:
	return str(team_def(id).get("name", id))

## Plantilla de un estilo: sus personajes preferidos y, si alguno no está listo o se repite, el de la posición.
static func roster_for(style: String, format: int) -> Array:
	var sd := style_def(style)
	var cids: Array = sd.get("cids", [])
	var pos: Array = sd.get("pos", ["PG", "SF", "C"])
	var out := []
	for i in clampi(format, 1, 3):
		var c: String = str(cids[i]) if i < cids.size() else ""
		if c == "" or not Db.chars.has(c) or not Db.chars[c].get("ready", false) or c in out:
			c = Match._cid_for(str(pos[i % pos.size()]), out)
		out.append(c)
	return out

static func _base_cfg(series: String, format: int, rival_style: String, rival_name: String, level: float) -> Dictionary:
	var me: String = Save.data["selected"]
	return {"mode": "match", "series": series, "format": format, "human": me, "control": "single", "difficulty": "normal",
		"ai_level": level, "rival_style": rival_style, "rival_name": rival_name, "roster1": roster_for(rival_style, format),
		"lineup_seed": 0, "seed": int(Time.get_ticks_usec() & 0x7fffffff)}

## Estadísticas del humano en un resultado.
static func my_stats(result: Dictionary) -> Dictionary:
	for p in result.get("players", []):
		if p.get("human", false):
			return p["stats"]
	return {}

static func _reward_text(r: Dictionary) -> String:
	var parts := []
	if int(r.get("coins", 0)) > 0:
		parts.append("+%d monedas" % int(r["coins"]))
	if int(r.get("gems", 0)) > 0:
		parts.append("+%d gemas" % int(r["gems"]))
	for k in (r.get("bag", {}) as Dictionary).keys():
		parts.append("+%d %s" % [int(r["bag"][k]), str(Db.economy.get("items", {}).get(k, {}).get("name", k)).to_lower()])
	return ", ".join(parts)

## Entrega un premio de modo una sola vez por clave. Devuelve el texto («» si ya se había dado).
static func _give(key: String, r: Dictionary) -> String:
	if r.is_empty():
		return ""
	var g := Save.grant(key, r)
	return _reward_text(r) if g.get("granted", false) else ""

# ------------------------------------------------------------------ inicio y fin de partidos de modo

## Lo llama App.start_match. KING OF THE COURT: si el partido anterior quedó a medias (abandonado o
## reiniciado), cuenta como derrota: así no se puede esquivar una derrota saliendo del partido.
static func on_start(cfg: Dictionary) -> void:
	if str(cfg.get("series", "")) != "kotc":
		return
	var s := state("kotc")
	if bool(s["pending"]):
		_kotc_lose(s, "Partido abandonado: cuenta como derrota y la racha vuelve a 0.")
	s["pending"] = true
	Save.save_game()

## Resultado de un partido de modo. match_id evita procesarlo dos veces.
static func on_result(cfg: Dictionary, result: Dictionary, match_id: String) -> Dictionary:
	var series := str(cfg.get("series", ""))
	var out := {}
	match series:
		"kotc": out = _kotc_result(cfg, result, match_id)
		"cup": out = _cup_result(cfg, result, match_id)
		"league": out = _league_result(cfg, result, match_id)
		"rival": out = _rival_result(cfg, result, match_id)
	var ev := event_on_result(series, result, match_id)
	if ev != "":
		out["lines"] = (out.get("lines", []) as Array) + [ev]
	Save.save_game()
	return out

# ------------------------------------------------------------------ KING OF THE COURT

static func kotc_opponent(s := {}) -> String:
	if s.is_empty():
		s = state("kotc")
	var order: Array = D("kotc").get("order", ["kai"])
	var ready := []
	for c in order:
		if Db.chars.has(c) and Db.chars[c].get("ready", false) and c != Save.data["selected"]:
			ready.append(c)
	if ready.is_empty():
		return "kai"
	return ready[(int(s["streak"]) + int(s["run"]) * 3) % ready.size()]

static func kotc_level(streak: int) -> float:
	var k := D("kotc")
	return minf(float(k.get("level_max", 1.1)), float(k.get("level_start", 0.2)) + float(k.get("level_step", 0.05)) * streak)

static func kotc_cfg() -> Dictionary:
	var s := state("kotc")
	var opp := kotc_opponent(s)
	var sty := str(D("kotc").get("char_style", {}).get(opp, ""))
	var c := _base_cfg("kotc", 1, sty, str(Db.chars[opp]["name"]), kotc_level(int(s["streak"])))
	c["roster1"] = [opp]
	c["target"] = int(D("kotc").get("target", 11))
	c["minutes"] = float(D("kotc").get("minutes", 2))
	return c

static func kotc_next_milestone(streak: int) -> int:
	for m in KOTC_MILESTONES:
		if streak < m:
			return m
	return 0

static func _kotc_lose(s: Dictionary, note: String) -> void:
	s["streak"] = 0
	s["run"] = int(s["run"]) + 1
	s["pending"] = false
	s["note"] = note

static func _kotc_result(cfg: Dictionary, result: Dictionary, mid: String) -> Dictionary:
	var s := state("kotc")
	var won: bool = int(result["winner"]) == 0
	var lines := []
	if s["last"] == mid:
		return {"title": "KING OF THE COURT", "lines": ["Resultado ya registrado."], "next": kotc_cfg(), "next_text": "SIGUIENTE RIVAL"}
	s["last"] = mid
	s["pending"] = false
	s["games"] = int(s["games"]) + 1
	s["note"] = ""
	if won:
		s["streak"] = int(s["streak"]) + 1
		s["wins"] = int(s["wins"]) + 1
		var rec := int(s["streak"]) > int(s["best"])
		s["best"] = maxi(int(s["best"]), int(s["streak"]))
		lines.append("RACHA: %d VICTORIAS%s" % [int(s["streak"]), "  ·  ¡NUEVO RÉCORD!" if rec else "  ·  récord %d" % int(s["best"])])
		for m in KOTC_MILESTONES:
			if int(s["streak"]) >= m:
				var t := _give("kotc:m%d" % m, D("kotc").get("milestones", {}).get(str(m), {}))
				if t != "":
					lines.append("HITO DE %d VICTORIAS: %s" % [m, t])
		var nm := kotc_next_milestone(int(s["streak"]))
		if nm > 0 and not Save.was_granted("kotc:m%d" % nm):
			lines.append("Próximo hito: %d victorias seguidas." % nm)
		var ev := state("events")
		var today := Events.today_date()
		if ev["kotc_day"] != today:
			ev["kotc_day"] = today
			ev["kotc_today"] = 0
		ev["kotc_today"] = int(ev["kotc_today"]) + 1
		var nxt := kotc_cfg()
		lines.append("Siguiente: %s · IA %d%%" % [str(nxt["rival_name"]), int(round(float(nxt["ai_level"]) * 100))])
		return {"title": "KING OF THE COURT", "lines": lines, "next": nxt, "next_text": "SIGUIENTE RIVAL"}
	var lost_at := int(s["streak"])
	_kotc_lose(s, "")
	lines.append("Fin de la racha en %d victorias. Récord: %d." % [lost_at, int(s["best"])])
	return {"title": "KING OF THE COURT", "lines": lines, "next": kotc_cfg(), "next_text": "NUEVA RACHA"}

# ------------------------------------------------------------------ RIOT CUP

static func cup_start(diff: String, seed := -1) -> void:
	var s := state("cup")
	if seed < 0:
		seed = int(Time.get_ticks_usec() & 0x7fffffff)
	var rng := Rng.new(seed)
	var pool := []
	for t in Db.modes.get("teams", []):
		pool.append(str(t["id"]))
	var picked := []
	while picked.size() < 7 and not pool.is_empty():
		var i := int(rng.f() * pool.size()) % pool.size()
		picked.append(pool[i])
		pool.remove_at(i)
	picked.append(ME)
	# orden del cuadro barajado: el jugador no siempre está arriba
	for i in range(picked.size() - 1, 0, -1):
		var j := int(rng.f() * (i + 1)) % (i + 1)
		var tmp = picked[i]
		picked[i] = picked[j]
		picked[j] = tmp
	s["active"] = true
	s["run"] = int(s["run"]) + 1
	s["diff"] = diff if D("cup").get("diffs", {}).has(diff) else "normal"
	s["teams"] = picked
	s["round"] = 0
	s["games"] = [[], [], []]
	s["out"] = false
	s["done"] = false
	s["champion"] = ""
	s["seed"] = seed
	Save.save_game()

## Parejas de la ronda r: en cuartos, el orden del cuadro; luego, los ganadores en orden.
static func cup_pairs(r: int) -> Array:
	var s := state("cup")
	var teams: Array = s["teams"]
	if r == 0:
		return [[teams[0], teams[1]], [teams[2], teams[3]], [teams[4], teams[5]], [teams[6], teams[7]]]
	var prev: Array = s["games"][r - 1]
	if prev.size() < (4 >> (r - 1)):
		return []
	var w := []
	for g in prev:
		w.append(g[4])
	var out := []
	for i in range(0, w.size(), 2):
		out.append([w[i], w[i + 1]])
	return out

static func cup_opponent() -> String:
	var s := state("cup")
	for pr in cup_pairs(int(s["round"])):
		if pr[0] == ME:
			return pr[1]
		if pr[1] == ME:
			return pr[0]
	return ""

static func cup_cfg() -> Dictionary:
	var s := state("cup")
	var opp := cup_opponent()
	var td := team_def(opp)
	var dd: Dictionary = D("cup")["diffs"][s["diff"]]
	var c := _base_cfg("cup", 3, str(td.get("style", "")), str(td["name"]), float(dd["levels"][int(s["round"])]))
	c["target"] = int(D("cup").get("target", 15))
	c["minutes"] = float(D("cup").get("minutes", 3))
	c["rival_team"] = opp
	return c

## Partido entre dos equipos de la IA: resultado coherente (el ganador llega al objetivo) y reproducible.
static func _sim_game(a: String, b: String, key: int) -> Array:
	var rng := Rng.new(key)
	var target := int(D("cup").get("target", 15))
	var wa := rng.f() < 0.5
	var lose := 5 + int(rng.f() * (target - 6))
	return [a, b, target if wa else lose, lose if wa else target, a if wa else b]

static func _cup_sim_round(r: int, mine: Array) -> void:
	var s := state("cup")
	var games := []
	var pi := 0
	for pr in cup_pairs(r):
		if pr[0] == ME or pr[1] == ME:
			games.append(mine)
		else:
			games.append(_sim_game(pr[0], pr[1], int(s["seed"]) + r * 97 + pi * 13))
		pi += 1
	s["games"][r] = games

static func _cup_result(cfg: Dictionary, result: Dictionary, mid: String) -> Dictionary:
	var s := state("cup")
	if s["last"] == mid or not bool(s["active"]):
		return {"title": "RIOT CUP", "lines": ["Resultado ya registrado."], "next": {}, "menu": "cup"}
	s["last"] = mid
	var r := int(s["round"])
	var opp := cup_opponent()
	var sc: Array = result["score"]
	var won: bool = int(result["winner"]) == 0
	var pr: Array = []
	for p in cup_pairs(r):
		if ME in p:
			pr = p
	var mine: Array
	if pr[0] == ME:
		mine = [ME, opp, int(sc[0]), int(sc[1]), ME if won else opp]
	else:
		mine = [opp, ME, int(sc[1]), int(sc[0]), ME if won else opp]
	_cup_sim_round(r, mine)
	var dd: Dictionary = D("cup")["diffs"][s["diff"]]
	var rn: Array = D("cup").get("rounds", ["CUARTOS", "SEMIFINAL", "FINAL"])
	var lines := ["%s · %s %d - %d %s" % [rn[r], "RIOT", int(sc[0]), int(sc[1]), team_name(opp)]]
	if won and r == 2:
		s["active"] = false
		s["done"] = true
		s["champion"] = ME
		(s["trophies"] as Array).append({"diff": s["diff"], "date": Events.today_date(), "run": int(s["run"])})
		lines.append("¡CAMPEONES! %s" % str(dd.get("trophy", "COPA")))
		var t := _give("cup:%d:champion" % int(s["run"]), dd.get("champion", {}))
		if t != "":
			lines.append("PREMIO: " + t)
		return {"title": "RIOT CUP", "lines": lines, "next": {}, "menu": "cup"}
	if won:
		s["round"] = r + 1
		var nxt := cup_cfg()
		lines.append("Pasas a %s contra %s." % [str(rn[r + 1]).to_lower(), str(nxt["rival_name"])])
		return {"title": "RIOT CUP", "lines": lines, "next": nxt, "next_text": str(rn[r + 1])}
	# eliminado: el resto del cuadro se juega solo para ver quién gana
	s["out"] = true
	s["active"] = false
	s["done"] = true
	for rr in range(r + 1, 3):
		_cup_sim_round(rr, [])
	s["champion"] = str(s["games"][2][0][4]) if not (s["games"][2] as Array).is_empty() else ""
	lines.append("Eliminados en %s. Campeón: %s." % [str(rn[r]).to_lower(), team_name(s["champion"])])
	var key := "finalist" if r == 2 else ("semi" if r == 1 else "")
	if key != "":
		var t := _give("cup:%d:%s" % [int(s["run"]), key], dd.get(key, {}))
		if t != "":
			lines.append("PREMIO: " + t)
	return {"title": "RIOT CUP", "lines": lines, "next": {}, "menu": "cup"}

# ------------------------------------------------------------------ STREET LEAGUE (offline)

static func league_div(i := -1) -> Dictionary:
	var divs: Array = D("league").get("divisions", [])
	if i < 0:
		i = int(state("league")["div"])
	return divs[clampi(i, 0, divs.size() - 1)]

static func league_opponent() -> Dictionary:
	var s := state("league")
	var dv := league_div()
	var pool: Array = dv.get("styles", [""])
	var sty := str(pool[int(s["seq"]) % pool.size()])
	var cands := []
	for t in Db.modes.get("teams", []):
		if str(t.get("style", "")) == sty:
			cands.append(t)
	if cands.is_empty():
		return team_def("block7")
	return cands[(int(s["seq"]) / pool.size()) % cands.size()]

static func league_cfg() -> Dictionary:
	var dv := league_div()
	var td := league_opponent()
	var c := _base_cfg("league", 3, str(td.get("style", "")), str(td["name"]), float(dv.get("level", 0.5)))
	c["target"] = int(D("league").get("target", 15))
	c["minutes"] = float(D("league").get("minutes", 3))
	c["rival_team"] = td["id"]
	return c

## Valor de un reto de división en un resultado (solo cuenta si ganas).
static func challenge_value(stat: String, result: Dictionary) -> int:
	var ms := my_stats(result)
	var sc: Array = result["score"]
	match stat:
		"margin": return int(sc[0]) - int(sc[1])
		"my_pts": return int(ms.get("pts", 0))
		"my_ast": return int(ms.get("ast", 0))
		"my_reb": return int(ms.get("reb", 0))
		"my_def": return int(ms.get("stl", 0)) + int(ms.get("blk", 0))
		"my_tpm": return int(ms.get("tpm", 0))
		"my_dnk": return int(ms.get("dnk", 0))
		"opp_max": return int(sc[1])
	return 0

static func challenge_ok(ch: Dictionary, result: Dictionary) -> bool:
	if int(result["winner"]) != 0:
		return false
	var v := challenge_value(str(ch["stat"]), result)
	return v <= int(ch["goal"]) if ch["stat"] == "opp_max" else v >= int(ch["goal"])

static func _league_result(cfg: Dictionary, result: Dictionary, mid: String) -> Dictionary:
	var s := state("league")
	var L := D("league")
	if s["last"] == mid:
		return {"title": "STREET LEAGUE", "lines": ["Resultado ya registrado."], "next": league_cfg(), "next_text": "SIGUIENTE PARTIDO"}
	s["last"] = mid
	var sc: Array = result["score"]
	var won: bool = int(result["winner"]) == 0
	var d := int(s["div"])
	var dv := league_div(d)
	var lines := []
	s["games"] = int(s["games"]) + 1
	s["seq"] = int(s["seq"]) + 1
	var gain := 0
	if won:
		s["wins"] = int(s["wins"]) + 1
		gain = int(L.get("win_lp", 30))
		if int(sc[0]) - int(sc[1]) >= int(L.get("big_margin", 6)):
			gain += int(L.get("big_win_lp", 10))
	else:
		gain = int(L.get("loss_lp", -10))
	s["lp"] = maxi(0, int(s["lp"]) + gain)
	lines.append("%s  ·  %+d PL  ·  %s %d / %d PL" % ["VICTORIA" if won else "DERROTA", gain, str(dv["name"]), int(s["lp"]), int(L.get("promote", 100))])
	var ch: Dictionary = dv.get("challenge", {})
	if not ch.is_empty() and challenge_ok(ch, result):
		var t := _give("league:ch:%d" % d, dv.get("challenge_reward", {}))
		if t != "":
			lines.append("RETO DE DIVISIÓN CUMPLIDO (%s): %s" % [str(ch["text"]).to_lower(), t])
	var divs: Array = L.get("divisions", [])
	if int(s["lp"]) >= int(L.get("promote", 100)) and d < divs.size() - 1:
		s["div"] = d + 1
		s["lp"] = 0
		s["best"] = maxi(int(s["best"]), d + 1)
		var t := _give("league:promo:%d" % d, dv.get("promo", {}))
		lines.append("¡ASCENSO A %s!%s" % [str(divs[d + 1]["name"]), ("  " + t) if t != "" else ""])
	var nxt := league_cfg()
	lines.append("Siguiente: %s (%s)" % [str(nxt["rival_name"]), str(style_def(str(nxt["rival_style"])).get("name", "")).to_lower()])
	return {"title": "STREET LEAGUE", "lines": lines, "next": nxt, "next_text": "SIGUIENTE PARTIDO"}

# ------------------------------------------------------------------ RIVAL NIGHT

static func rival_cfg(team_id: String, diff: String) -> Dictionary:
	var R := D("rival")
	var td := team_def(team_id)
	var c := _base_cfg("rival", 3, str(td.get("style", "")), str(td["name"]), float(R.get("levels", {}).get(diff, 0.5)))
	c["target"] = int(R.get("target", 15))
	c["minutes"] = float(R.get("minutes", 3))
	c["rival_team"] = team_id
	c["rival_diff"] = diff
	return c

static func rival_key(team_id: String, diff: String) -> String:
	return "rival:%s:%s" % [str(team_def(team_id).get("style", "")), diff]

static func _rival_result(cfg: Dictionary, result: Dictionary, _mid: String) -> Dictionary:
	var tid := str(cfg.get("rival_team", ""))
	var diff := str(cfg.get("rival_diff", "normal"))
	var won: bool = int(result["winner"]) == 0
	var lines := ["%s contra %s (%s)" % ["VICTORIA" if won else "DERROTA", team_name(tid), str(style_def(str(cfg.get("rival_style", ""))).get("name", "")).to_lower()]]
	if won:
		var t := _give(rival_key(tid, diff), D("rival").get("first_win", {}).get(diff, {}))
		if t != "":
			lines.append("PRIMERA VICTORIA CONTRA ESTE ESTILO: " + t)
	return {"title": "RIVAL NIGHT", "lines": lines, "next": rival_cfg(tid, diff), "next_text": "REVANCHA" if not won else "OTRA VEZ"}

# ------------------------------------------------------------------ eventos (ganchos; el resto en events.gd)

static func event_on_result(series: String, result: Dictionary, mid: String) -> String:
	return Events.on_mode_result(series, result, mid)
