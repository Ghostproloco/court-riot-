## (v0.14) Equilibrio: muchos partidos de IA contra IA y estadísticas de lo que pasa en ellos.
## No es parte del juego. Las simulaciones NO sustituyen a probar con personas: sirven para ver números raros.
##   godot --headless --path game res://tools/balance.tscn -- [--n=30] [--minutes=3] [--format=3|2|1|all]
##        [--difficulty=easy|normal|hard|all] [--seed=9000] [--json=ruta.json]
## Imprime: % de tiro (total, de 2, de 3, mates, bandejas, ganchos), tiros por momento de soltar y por presión,
## pases, pérdidas, robos, tapones, rebotes (ataque/defensa), asistencias, regates y desequilibrios, duración,
## posesiones agotadas, fueras, victorias por personaje y por posición, energía media y MVP por posición.
extends Node

const DT := 1.0 / 60.0

func _ready() -> void:
	var n := 30
	var minutes := 3.0
	var fmt := "all"
	var diff := "all"
	var seed0 := 9000
	var json_out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
		elif a.begins_with("--minutes="): minutes = float(a.substr(10))
		elif a.begins_with("--format="): fmt = a.substr(9).get_slice("v", 0)  # acepta 3 o 3v3
		elif a.begins_with("--difficulty="): diff = a.substr(13)
		elif a.begins_with("--seed="): seed0 = int(a.substr(7))
		elif a.begins_with("--json="): json_out = a.substr(7)
	var cids := ["kai", "rocco", "nova", "ghost", "brick"]
	var agg := new_agg()
	var t0 := Time.get_ticks_msec()
	for k in n:
		var f: int = [3, 2, 1][(k / 3) % 3] if fmt == "all" else int(fmt)
		var d: String = ["easy", "normal", "hard"][k % 3] if diff == "all" else diff
		var cfg := {"mode": "match", "headless": true, "ai_only": true, "seed": seed0 + k, "minutes": minutes, "target": 21,
			"difficulty": d, "human": cids[k % 5], "format": f}
		var r := play(cfg)
		add(agg, r)
		print("partido %2d  %dv%d %-6s → %s  %.0f s%s" % [k, f, f, d, str(r["score"]), r["t"], "" if r["over"] else "  (SIN TERMINAR)"])
	var rep := report(agg)
	print(rep["text"])
	print("RESULTADO: %d partidos en %.0f s" % [n, (Time.get_ticks_msec() - t0) / 1000.0])
	if json_out != "":
		var fh := FileAccess.open(json_out, FileAccess.WRITE)
		if fh != null:
			fh.store_string(JSON.stringify(rep["data"], "  "))
	get_tree().quit(0)

static func new_agg() -> Dictionary:
	return {"games": 0, "unfinished": 0, "time": 0.0, "shots": {}, "timing": {}, "contest": {}, "team": {},
		"char": {}, "pos": {}, "mvp_pos": {}, "zone": {}, "events": {}, "energy": [0.0, 0, 0, 0.0], "points": 0}

## Juega un partido entero sin dibujar y devuelve lo que se necesita para las estadísticas.
func play(cfg: Dictionary) -> Dictionary:
	VInput.clear()
	var m := Match.new()
	if "--no-powers" in OS.get_cmdline_user_args():
		cfg["powers"] = false        # (v0.28) para comparar con y sin RIOT POWER
	m.configure(cfg)
	add_child(m)
	m.set_physics_process(false)
	var shots := []
	var events := {}
	m.log_listener = func(kind: String, info: Dictionary) -> void:
		events[kind] = events.get(kind, 0) + 1
		if kind == "shot":
			shots.append({"make": info.get("make", false), "kind": info.get("kind", "jump"), "timing": info.get("timing", ""),
				"contest": float(info.get("contest", 0.0)), "three": bool(info.get("three", false)),
				"dist": float(info.get("dist", 0.0)), "prob": float(info.get("prob", 0.0)), "p": str(info.get("p", ""))})
		elif kind == "rule":
			events["rule_" + str(info.get("kind", ""))] = events.get("rule_" + str(info.get("kind", "")), 0) + 1
	var result := {}       # (las funciones anónimas no pueden reasignar variables de fuera: se rellena el diccionario)
	m.finished.connect(func(r: Dictionary) -> void: result.merge(r, true))
	var limit := int((float(cfg["minutes"]) * 60.0 * 2.0 + 180.0) / DT)
	var en := [0.0, 0, 0, 0.0]     # suma, muestras, muestras por debajo de 0,3, segundos esprintando
	for i in limit:
		m.step(DT)
		if i % 30 == 0:
			for p in m.players:
				en[0] += p.energy
				en[1] += 1
				if p.energy < 0.3:
					en[2] += 1

		if m.phase == "over":
			break
	# los tiros que entraron: «shot» dice si estaba previsto que entrase; se cruzan con los puntos al final
	var players := []
	for p in m.players:
		en[3] += p.energy_used / float(m.players.size())
		players.append({"cid": p.cid, "team": p.team, "pos": p.position_id, "stats": p.stats.duplicate(), "name": p.name})
	var rec := 0
	for t_ai in m.ai:
		if t_ai != null:
			rec += int(t_ai.recover_n)
	var out := {"recover": rec, "score": m.rules.score.duplicate(), "winner": m.rules.winner, "over": m.phase == "over", "t": m.sim_time,
		"players": players, "shots": shots, "events": events, "energy": en, "awards": result.get("awards", {}),
		"result_players": result.get("players", [])}
	m.queue_free()
	return out

static func _inc(d: Dictionary, key: String, field: String, v := 1) -> void:
	if not d.has(key):
		d[key] = {}
	d[key][field] = d[key].get(field, 0) + v

static func add(agg: Dictionary, r: Dictionary) -> void:
	agg["games"] += 1
	if not r["over"]:
		agg["unfinished"] += 1
	agg["time"] += float(r["t"])
	agg["energy"][0] += float(r["energy"][0])
	agg["energy"][1] += int(r["energy"][1])
	agg["energy"][2] += int(r["energy"][2])
	agg["energy"][3] += float(r["energy"][3])
	agg["recover"] = int(agg.get("recover", 0)) + int(r.get("recover", 0))
	for s in r["shots"]:
		var k: String = s["kind"]
		_inc(agg["shots"], k, "att")
		_inc(agg["shots"], k, "prob_x100", int(round(100.0 * s["prob"])))
		if s["make"]:
			_inc(agg["shots"], k, "made")
		if k == "jump":
			_inc(agg["timing"], str(s["timing"]), "att")
			if s["make"]:
				_inc(agg["timing"], str(s["timing"]), "made")
		if k == "jump":
			var zone := "triple" if s["three"] else ("media" if s["dist"] >= 2.2 else "cerca")
			var band := "abierto" if s["contest"] < 0.3 else ("medio" if s["contest"] < 0.6 else "fuerte")
			var zk := "%s · %s" % [zone, band]
			_inc(agg["zone"], zk, "att")
			_inc(agg["zone"], zk, "prob_x100", int(round(100.0 * s["prob"])))
			if s["make"]:
				_inc(agg["zone"], zk, "made")
		var cb := "abierto (<0,3)" if s["contest"] < 0.3 else ("presión media" if s["contest"] < 0.6 else ("presión alta" if s["contest"] < 0.85 else "forzado (≥0,85)"))
		_inc(agg["contest"], cb, "att")
		if s["make"]:
			_inc(agg["contest"], cb, "made")
	for ev in r["events"].keys():
		agg["events"][ev] = agg["events"].get(ev, 0) + int(r["events"][ev])
	for p in r["players"]:
		var st: Dictionary = p["stats"]
		for f in st.keys():
			_inc(agg["team"], "all", f, int(st[f]))
		agg["points"] += int(st["pts"])
		var won := int(p["team"]) == int(r["winner"])
		_inc(agg["char"], p["cid"], "games")
		_inc(agg["pos"], p["pos"], "games")
		if won:
			_inc(agg["char"], p["cid"], "wins")
			_inc(agg["pos"], p["pos"], "wins")
		for f in ["pts", "fga", "fgm", "tpa", "tpm", "reb", "ast", "stl", "blk", "tov"]:
			_inc(agg["char"], p["cid"], f, int(st.get(f, 0)))
	var mvp := int(r["awards"].get("mvp", -1))
	if mvp >= 0 and mvp < r["result_players"].size():
		var pos: String = str(r["result_players"][mvp].get("pos", "?"))
		agg["mvp_pos"][pos] = agg["mvp_pos"].get(pos, 0) + 1

static func _pct(m: int, a: int) -> String:
	return "—" if a == 0 else "%d%%" % int(round(100.0 * m / a))

static func report(agg: Dictionary) -> Dictionary:
	var g: int = maxi(1, agg["games"])
	var L := []
	var data := {"games": agg["games"], "unfinished": agg["unfinished"], "avg_seconds": agg["time"] / g}
	L.append("")
	L.append("=== EQUILIBRIO: %d partidos (%d sin terminar), duración media %.0f s de juego simulado ===" % [agg["games"], agg["unfinished"], agg["time"] / g])
	var tt: Dictionary = agg["team"].get("all", {})
	var fga := int(tt.get("fga", 0))
	var fgm := int(tt.get("fgm", 0))
	var tpa := int(tt.get("tpa", 0))
	var tpm := int(tt.get("tpm", 0))
	L.append("Tiro de campo %s (%d/%d) · de 2 %s · de 3 %s (%d/%d) · mates %d" % [_pct(fgm, fga), fgm, fga, _pct(fgm - tpm, fga - tpa), _pct(tpm, tpa), tpm, tpa, int(tt.get("dnk", 0))])
	data["fg"] = [fgm, fga]
	data["three"] = [tpm, tpa]
	var per := func(f: String) -> float: return float(tt.get(f, 0)) / g
	L.append("Por partido (los dos equipos): puntos %.1f · pases %.1f (completados %.1f, %s) · pérdidas %.1f · robos %.1f · tapones %.1f" % [
		float(agg["points"]) / g, per.call("pa"), per.call("pc"), _pct(int(tt.get("pc", 0)), int(tt.get("pa", 0))), per.call("tov"), per.call("stl"), per.call("blk")])
	L.append("Rebotes %.1f (ataque %.1f · defensa %.1f) · asistencias %.1f · pantallas que frenan %.1f" % [per.call("reb"), per.call("oreb"), per.call("dreb"), per.call("ast"), per.call("scr")])
	for f in ["pa", "pc", "tov", "stl", "blk", "reb", "oreb", "dreb", "ast", "scr", "pts"]:
		data["per_game_" + f] = per.call(f)
	var ev: Dictionary = agg["events"]
	L.append("Regates %.1f · desequilibrios %.1f · fintas %.1f · alley-oops %d/%d · posesiones agotadas %.1f · fueras %.1f" % [
		float(ev.get("drib", 0)) / g, float(ev.get("ankle", 0)) / g, float(ev.get("fake", 0)) / g, int(ev.get("alley_catch", 0)), int(ev.get("alley_pass", 0)),
		float(ev.get("rule_shot_clock", 0)) / g, float(ev.get("out", 0)) / g])
	data["events"] = ev
	L.append("Energía media de los jugadores: %.2f · por debajo de 0,3: %.1f %% del tiempo · energía gastada por jugador y partido %.2f" % [float(agg["energy"][0]) / maxi(1, int(agg["energy"][1])),
		100.0 * float(agg["energy"][2]) / maxi(1, int(agg["energy"][1])), float(agg["energy"][3]) / maxi(1, int(agg["games"]))])
	L.append("— Por tipo de tiro —")
	for k in agg["shots"].keys():
		var s: Dictionary = agg["shots"][k]
		L.append("  %-8s %s (%d/%d) · modelo %d%%" % [k, _pct(int(s.get("made", 0)), int(s.get("att", 0))), int(s.get("made", 0)), int(s.get("att", 0)),
			int(round(float(s.get("prob_x100", 0)) / maxf(1.0, float(s.get("att", 0)))))])
	ev = agg["events"]
	L.append("  mates    %d metidos · %d se salen · %d taponados (aprox.)" % [int(ev.get("dunk", 0)), int(ev.get("dunk_miss", 0)), int(ev.get("block_dunk", 0))])
	L.append("  bloqueo y continuación: %.1f por partido (rueda %d · se abre %d · pases al que sale %d) · esprint para recuperar en defensa %.1f s por partido" % [
		float(int(ev.get("roll", 0)) + int(ev.get("pop", 0))) / maxf(1.0, float(agg["games"])), int(ev.get("roll", 0)), int(ev.get("pop", 0)), int(ev.get("pnr_pass", 0)), float(agg.get("recover", 0)) / 60.0 / maxf(1.0, float(agg["games"]))])
	L.append("— Tiros en suspensión por momento de soltar (lo que la IA consigue) —")
	for k in agg["timing"].keys():
		var s: Dictionary = agg["timing"][k]
		L.append("  %-8s %s (%d/%d) · modelo %d%%" % [k, _pct(int(s.get("made", 0)), int(s.get("att", 0))), int(s.get("made", 0)), int(s.get("att", 0)),
			int(round(float(s.get("prob_x100", 0)) / maxf(1.0, float(s.get("att", 0)))))])
	ev = agg["events"]
	L.append("  mates    %d metidos · %d se salen · %d taponados (aprox.)" % [int(ev.get("dunk", 0)), int(ev.get("dunk_miss", 0)), int(ev.get("block_dunk", 0))])
	L.append("— Tiros en suspensión por zona y presión (acierto real · probabilidad media del modelo) —")
	var zk: Array = agg["zone"].keys()
	zk.sort()
	for k in zk:
		var s: Dictionary = agg["zone"][k]
		var at: int = int(s.get("att", 0))
		L.append("  %-18s %s (%d/%d) · modelo %d%%" % [k, _pct(int(s.get("made", 0)), at), int(s.get("made", 0)), at, int(round(float(s.get("prob_x100", 0)) / maxi(1, at)))])
	data["zone"] = agg["zone"]
	L.append("— Todos los tiros por presión del defensor —")
	for k in ["abierto (<0,3)", "presión media", "presión alta", "forzado (≥0,85)"]:
		var s: Dictionary = agg["contest"].get(k, {})
		L.append("  %-16s %s (%d/%d)" % [k, _pct(int(s.get("made", 0)), int(s.get("att", 0))), int(s.get("made", 0)), int(s.get("att", 0))])
	data["contest"] = agg["contest"]
	data["timing"] = agg["timing"]
	data["shots"] = agg["shots"]
	L.append("— Por personaje (victorias · pts/partido · TC · triples · reb · ast · rob · tap · pérdidas por partido) —")
	for c in agg["char"].keys():
		var s: Dictionary = agg["char"][c]
		var gg: int = maxi(1, int(s.get("games", 0)))
		L.append("  %-6s %s de %d · %.1f pts · %s · %s · %.1f reb · %.1f ast · %.1f rob · %.1f tap · %.1f pér" % [c, _pct(int(s.get("wins", 0)), gg), gg,
			float(s.get("pts", 0)) / gg, _pct(int(s.get("fgm", 0)), int(s.get("fga", 0))), _pct(int(s.get("tpm", 0)), int(s.get("tpa", 0))),
			float(s.get("reb", 0)) / gg, float(s.get("ast", 0)) / gg, float(s.get("stl", 0)) / gg, float(s.get("blk", 0)) / gg, float(s.get("tov", 0)) / gg])
	data["chars"] = agg["char"]
	var mv := []
	for k in agg["mvp_pos"].keys():
		mv.append("%s %d" % [k, agg["mvp_pos"][k]])
	L.append("MVP por posición: " + ", ".join(mv))
	data["mvp_pos"] = agg["mvp_pos"]
	return {"text": "\n".join(L), "data": data}
