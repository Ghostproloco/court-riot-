## (v0.19) DUNK BATTLE: concurso de mates contra 3 matadores de la IA (offline, puntuaciones simuladas).
## Antes de cada intento eliges el mate (DOS MANOS, A UNA MANO, HACHAZO, MOLINO) y si va solo o en alley-oop
## (tu compañero lanza el pase cuando cortas al aro con CORTE). Tienes `attempt_time` segundos para machacar.
## Los jueces puntúan (máx. 50):
##   FINALIZACIÓN 10 (si machacas; un tiro, una bandeja, un pase perdido o el tiempo agotado = intento nulo, 0),
##   DIFICULTAD 0-15 (el mate, +3 alley-oop, +2 si despegas de lejos, +1 desde la línea de fondo),
##   EJECUCIÓN 0-10 (velocidad de la carrera, regates en la aproximación o el pase cogido en el aire),
##   VARIEDAD 0-10 (10 si el mate es nuevo, 5 la segunda vez, 0 desde la tercera; la repetición exacta resta 2),
##   TIEMPO 0-5 (5 si machacas en `time_full` s o menos, 0 al agotar el tiempo).
## Desde la tercera vez que repites un mate, los jueces también le bajan la dificultad a la mitad: no se puede
## ganar repitiendo siempre el mismo.
## Rondas: CLASIFICACIÓN (2 mates, pasan los 2 mejores) y FINAL (2 mates).
class_name DunkBattle
extends Scenario

var C: Dictionary = {}
var diff := "normal"
var phase := "choose"        # choose | attempt | show | done
var choice := "dunk"
var alley := false
var round_i := 0
var att_i := 0               # intento dentro de la ronda
var n_att := 0               # intentos totales
var mine: Array = [[], []]   # puntuaciones por ronda
var breakdowns: Array = []   # desglose de cada intento tuyo
var rivals: Array = []       # [{cid, name, scores: [[..], [..]]}]
var finalist := -1           # índice del rival en la final
var used := {}               # mate -> veces
var keys := {}               # clave exacta (mate, solo/alley, lado) -> veces
var s := {}                  # estado del intento
var att_t := 0.0
var show_t := 0.0
var last := {}               # último desglose (lo enseña el HUD)
var me
var mate
var result_lines: Array = []
var best_dunk := 0

func setup(g, cfg: Dictionary) -> void:
	game = g
	kind = "dunk"
	C = Db.modes.get("dunk", {})
	diff = str(cfg.get("dunk_diff", "normal"))
	if not (C.get("diffs", {}) as Dictionary).has(diff):
		diff = "normal"
	def = {"id": "dunk_" + diff, "title": "DUNK BATTLE · " + str(C["diffs"][diff]["name"])}
	story = cfg.get("story", {})
	if not story.is_empty():
		def["title"] = "HISTORIA · " + str(Db.challenge(str(story["id"])).get("title", "")) + " · " + str(C["diffs"][diff]["name"])
	me = game.controlled
	var t0: Array = game.teams[0]
	mate = t0[1] if t0.size() > 1 else null
	if mate != null:
		mate.frozen = true
	rivals = simulate_rivals(int(cfg.get("seed", 1)), diff, str(cfg.get("human", "")))
	game.ai[1].steal_rate = 0.0
	_idle()

## Puntuaciones de los rivales de la IA: media de la dificultad, algo más para quien machaca mejor.
static func simulate_rivals(seed: int, dif: String, exclude: String) -> Array:
	var c: Dictionary = Db.modes.get("dunk", {})
	var rng := Rng.new(seed * 11 + 5)
	var pool := []
	for cid in c.get("rivals", []):
		if cid != exclude and Db.chars.has(cid) and Db.chars[cid].get("ready", false):
			pool.append(cid)
	var dd: Dictionary = c["diffs"][dif]
	var out := []
	while out.size() < 3 and not pool.is_empty():
		var k := int(rng.f() * pool.size()) % pool.size()
		var cid: String = pool[k]
		pool.remove_at(k)
		var mean := float(dd.get("mean", 35)) + (Db.attr(cid, "dunk") - 0.8) * 12.0
		var rounds := []
		for r in c.get("rounds", []):
			var sc := []
			for i in int(r.get("dunks", 2)):
				# suma de 3 uniformes: campana sencilla alrededor de la media
				var z := (rng.f() + rng.f() + rng.f() - 1.5) / 0.5
				sc.append(clampi(int(round(mean + z * float(dd.get("sd", 5)))), 15, 50))
			rounds.append(sc)
		out.append({"cid": cid, "name": str(Db.chars[cid]["name"]), "scores": rounds})
	return out

## Puntuación de los jueces de un mate. Lo usa el intento y las pruebas.
static func judge(an: String, is_alley: bool, takeoff: Vector3, speed: float, drib_n: int, el: float, used_before: int, key_before: int) -> Dictionary:
	var c: Dictionary = Db.modes.get("dunk", {})
	var base := an.replace("alley", "dunk") if an.begins_with("alley") else an
	if base == "dunk_" or base == "dunk":
		base = "dunk"
	var dk: Dictionary = c.get("dunks", {}).get(base, {"diff": 4, "name": "MATE"})
	var to_d := Vector2(takeoff.x, takeoff.z).length()
	var dif := float(dk.get("diff", 4))
	var notes := []
	if is_alley:
		dif += float(c.get("alley_bonus", 3))
	if to_d >= float(c.get("far_from", 2.6)):
		dif += float(c.get("far_bonus", 2))
		notes.append("despegue de lejos (%.1f m)" % to_d)
	if takeoff.z < 0.6 and absf(takeoff.x) > 0.6:
		dif += float(c.get("baseline_bonus", 1))
		notes.append("desde la línea de fondo")
	if used_before >= 2:
		dif *= 0.5
		notes.append("mate muy repetido: dificultad a la mitad")
	var dif_i := clampi(int(round(dif)), 0, 15)
	var exe := 3.0 + 5.0 * clampf((speed - 2.5) / 3.0, 0.0, 1.0)
	exe += 2.0 if is_alley else float(mini(2, drib_n))
	var exe_i := clampi(int(round(exe)), 0, 10)
	var var_i := 10 if used_before == 0 else (5 if used_before == 1 else 0)
	if key_before > 0:
		var_i = maxi(0, var_i - 2)
	var tf := float(c.get("time_full", 4.0))
	var tl := float(c.get("attempt_time", 12.0))
	var tim_i := clampi(int(round(5.0 * clampf((tl - el) / maxf(tl - tf, 0.1), 0.0, 1.0))), 0, 5)
	var total := 10 + dif_i + exe_i + var_i + tim_i
	return {"ok": true, "name": str(dk.get("name", "MATE")) + (" EN ALLEY-OOP" if is_alley else ""), "fin": 10, "dif": dif_i,
		"exe": exe_i, "var": var_i, "time": tim_i, "total": total, "notes": notes}

static func dunk_key(base: String, is_alley: bool, takeoff: Vector3) -> String:
	var side := "centro"
	if takeoff.z < 0.6 and absf(takeoff.x) > 0.6:
		side = "fondo"
	elif takeoff.x < -1.2:
		side = "izq"
	elif takeoff.x > 1.2:
		side = "der"
	return "%s|%s|%s" % [base, "alley" if is_alley else "solo", side]

# ------------------------------------------------------------------ elegir e intentar

func choose(dunk_id: String, with_alley: bool) -> void:
	if (C.get("dunks", {}) as Dictionary).has(dunk_id):
		choice = dunk_id
	alley = with_alley and mate != null

func _put(p, pos: Vector3, look := Court.rim()) -> void:
	p.position = pos
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	p.air = 0.0
	p.energy = 1.0
	var d := look - pos
	p.yaw = atan2(d.x, d.z)

## Entre intentos: los dos quietos, el balón en manos del compañero (o del jugador si no hay compañero).
func _idle() -> void:
	me.force_dunk = ""
	_put(me, Vector3(0, 0, 9.2))
	if mate != null:
		_put(mate, Vector3(-5.5, 0, 10.6), me.position)
		game.ball.give(mate)
	else:
		game.ball.give(me)

func begin_attempt() -> void:
	if phase != "choose":
		return
	phase = "attempt"
	s = {"drib": 0, "speed": 0.0}
	att_t = 0.0
	var side := 1.0 if n_att % 2 == 0 else -1.0
	me.force_dunk = choice
	game.ball.kill()
	if alley:
		_put(me, Vector3(side * 5.2, 0, 6.6))
		_put(mate, Vector3(-side * 2.2, 0, 8.6), me.position)
		game.ball.give(mate)
	else:
		_put(me, Vector3(side * 1.4, 0, 8.8))
		if mate != null:
			_put(mate, Vector3(-side * 6.0, 0, 10.8), me.position)
		game.ball.give(me)
	game.rules.possession = me.team
	game._toast("¡ADELANTE!" if not alley else "CORTA AL ARO (CORTE)", Color("#ff6a1a"), 1.0)

func on_event(k: String, info: Dictionary) -> void:
	if done or phase != "attempt":
		return
	var mine_ev: bool = str(info.get("p", "")) == me.name
	match k:
		"drib":
			if mine_ev:
				s["drib"] = int(s["drib"]) + 1
		"shot":
			if mine_ev:
				var kd := str(info.get("kind", "jump"))
				_fail("No fue un mate: %s. Acércate al aro corriendo (SPRINT) y pulsa TIRAR cerca." % {"layup": "salió una bandeja", "hook": "salió un gancho", "floater": "salió una bombita"}.get(kd, "salió un tiro"))
		"alley_fail":
			if mine_ev:
				_fail("El alley-oop no se pudo coger. Corta con CORTE en línea recta al aro.")
		"dunk":
			if mine_ev:
				_scored(str(info.get("move", "dunk")), bool(info.get("alley", false)))

func on_score(_shot: Dictionary, _counted: bool) -> void:
	pass

func on_match_over(_result: Dictionary) -> void:
	pass

func tick(dt: float) -> void:
	if done:
		return
	t += dt
	match phase:
		"choose":
			# quietos mientras eliges
			if mate != null and game.ball.holder != mate and game.ball.holder != me:
				game.ball.give(mate)
		"attempt":
			att_t += dt
			if me.state == Player.FREE:
				s["speed"] = Vector2(me.vel.x, me.vel.z).length()
			if me.state == Player.DUNK and not s.has("takeoff"):
				s["takeoff"] = me.st.get("from", me.flat_pos())
			if alley and mate != null and mate.has_ball and mate.state == Player.FREE and not s.has("passed") and game.alley_ok(mate, me):
				s["passed"] = true
				mate.begin_pass(me)
			if game.ball.state == Ball.S.LOOSE and game.ball.position.y < 0.5 and not s.has("takeoff"):
				s["loose_t"] = float(s.get("loose_t", 0.0)) + dt
				if float(s["loose_t"]) > 0.6:
					_fail("Se te escapó el balón.")
					return
			if att_t > float(C.get("attempt_time", 12.0)) and not s.has("takeoff"):
				_fail("Se acabó el tiempo (%d s) sin machacar." % int(C.get("attempt_time", 12.0)))
		"show":
			show_t -= dt
			if show_t <= 0.0:
				_next()

func _scored(an: String, is_alley: bool) -> void:
	var to: Vector3 = s.get("takeoff", me.flat_pos())
	var base := choice
	var ub := int(used.get(base, 0))
	var key := dunk_key(base, is_alley, to)
	var kb := int(keys.get(key, 0))
	var j := judge(an, is_alley, to, float(s.get("speed", 0.0)), int(s.get("drib", 0)), att_t, ub, kb)
	used[base] = ub + 1
	keys[key] = kb + 1
	best_dunk = maxi(best_dunk, int(j["total"]))
	_record(j)

func _fail(text: String) -> void:
	_record({"ok": false, "name": "INTENTO NULO", "fin": 0, "dif": 0, "exe": 0, "var": 0, "time": 0, "total": 0, "notes": [text]})

func _record(j: Dictionary) -> void:
	last = j
	breakdowns.append(j)
	(mine[round_i] as Array).append(int(j["total"]))
	n_att += 1
	att_i += 1
	phase = "show"
	show_t = 3.2
	me.force_dunk = ""
	game._log("dunk_judged", {"total": j["total"], "round": round_i, "ok": j["ok"]})
	if bool(j["ok"]):
		game._toast("%d PUNTOS" % int(j["total"]), Color("#ffb21a"), 1.6)

func _sum(a: Array) -> int:
	var n := 0
	for x in a:
		n += int(x)
	return n

## Clasificación de la ronda r: [[nombre, total, es_tuyo, índice_rival]] de mayor a menor (empate: el rival).
func standings(r: int) -> Array:
	var out := [["TÚ", _sum(mine[r]), true, -1]]
	for i in rivals.size():
		if r == 1 and i != finalist:
			continue
		out.append([str(rivals[i]["name"]), _sum(rivals[i]["scores"][r]), false, i])
	out.sort_custom(func(a, b): return int(a[1]) > int(b[1]) or (int(a[1]) == int(b[1]) and not a[2]))
	return out

func _next() -> void:
	var rd: Array = C.get("rounds", [])
	# (v0.21) STORY MODE: en cuanto un mate llega a la meta, desafío superado (y nadie te elimina antes de 4 mates)
	if not story.is_empty() and best_dunk >= int(story["goal"]):
		_finish(true, "")
		return
	if att_i < int(rd[round_i].get("dunks", 2)):
		phase = "choose"
		_idle()
		return
	if round_i == 0:
		var st := standings(0)
		var me_pos := 0
		for i in st.size():
			if st[i][2]:
				me_pos = i
		if me_pos >= int(rd[0].get("advance", 2)) and story.is_empty():
			_finish(false, "Eliminado en la clasificación: %s." % _stand_text(st))
			return
		for row in st:
			if not row[2]:
				finalist = int(row[3])
				break
		round_i = 1
		att_i = 0
		phase = "choose"
		game._toast("¡A LA FINAL CONTRA %s!" % str(rivals[finalist]["name"]), Color("#16c6d8"), 1.8)
		_idle()
		return
	var fin := standings(1)
	_finish(fin[0][2], ("¡Campeón! Final: %s." if fin[0][2] else "Pierdes la final: %s.") % _stand_text(fin))

func _stand_text(st: Array) -> String:
	var tx := []
	for row in st:
		tx.append("%s %d" % [row[0], int(row[1])])
	return ", ".join(tx)

func _finish(w: bool, text: String) -> void:
	phase = "done"
	done = true
	won = w
	why = text
	reward_out = {"granted": false}
	var st := Modes.state("dunk")
	st["runs"] = int(st["runs"]) + 1
	var best: Dictionary = st["best"]
	var total := _sum(mine[0]) + _sum(mine[1])
	var rec := total > int(best.get(diff, 0))
	best[diff] = maxi(total, int(best.get(diff, 0)))
	st["best_dunk"] = maxi(int(st["best_dunk"]), best_dunk)
	var lines := ["%d PUNTOS EN %d MATES · mejor mate %d%s" % [total, n_att, best_dunk, "  ·  ¡NUEVO RÉCORD!" if rec else ""]]
	var reward := {"coins": total * int(C.get("per_point", 1)), "xp": 60 + total, "char": me.cid, "char_xp": 30, "items": []}
	var g := Save.grant("dunk:run:%d" % int(st["runs"]), reward)
	var parts := []
	if g.get("granted", false):
		parts.append("+%d monedas por los puntos" % int(reward["coins"]))
	if not story.is_empty():
		var goal := int(story["goal"])
		w = best_dunk >= goal
		won = w
		reward_out = Career.story_finish(str(story["id"]), me.cid, w)
		why = ("Meta cumplida: un mate de %d puntos (hacían falta %d)." if w else "Tu mejor mate se quedó en %d: hacían falta %d.") % [best_dunk, goal]
		if w:
			lines.append(Career.reward_line(reward_out))
	elif w:
		var trophies: Array = st["trophies"]
		if not diff in trophies:
			trophies.append(diff)
		var t1 := Modes._give("dunk:win:" + diff, C["diffs"][diff].get("win", {}))
		if t1 != "":
			parts.append("CAMPEÓN por primera vez: " + t1)
	if not parts.is_empty():
		lines.append("  ·  ".join(parts))
	result_lines = lines
	Save.save_game()
	game._log("dunk_end", {"won": w, "total": total})
	ended.emit(w)

# ------------------------------------------------------------------ textos

func hud_text() -> String:
	var rd: Array = C.get("rounds", [])
	var out := "[b]%s[/b]\n%s · MATE %d de %d\n" % [str(def["title"]), str(rd[round_i]["name"]), mini(att_i + (1 if phase == "attempt" else 0), int(rd[round_i]["dunks"])), int(rd[round_i]["dunks"])]
	if phase == "attempt":
		var left := maxf(0.0, float(C.get("attempt_time", 12.0)) - att_t)
		out += "[color=%s]TIEMPO %.0f s[/color] · %s%s\n" % ["#ff5a3c" if left < 4.0 else "#f2ede4", left, str(C["dunks"][choice]["name"]), " EN ALLEY-OOP" if alley else ""]
		out += "[color=#9aa6b8]%s[/color]\n" % ("Sin balón: CORTE hacia el aro y tu compañero te lanza el pase." if alley else "SPRINT hacia el aro y TIRAR cerca de él (a menos de 3 m).")
	elif not last.is_empty() and phase == "show":
		out += _breakdown_text(last) + "\n"
	for row in standings(round_i):
		out += "%s%s %d[/color]  " % ["[color=#ff9a4a]" if row[2] else "[color=#f2ede4]", str(row[0]), int(row[1])]
	if not story.is_empty():
		out += "\n[color=#16c6d8]META DEL DESAFÍO: un mate de %d · tu mejor: %d[/color]" % [int(story["goal"]), best_dunk]
	return out.strip_edges()

static func _breakdown_text(j: Dictionary) -> String:
	if not bool(j.get("ok", false)):
		return "[color=#ff8a4a]INTENTO NULO · %s[/color]" % " ".join(j.get("notes", []))
	var t := "[color=#ffb21a]%s · %d[/color]  FIN %d · DIF %d · EJE %d · VAR %d · TIEMPO %d" % [str(j["name"]), int(j["total"]), int(j["fin"]), int(j["dif"]), int(j["exe"]), int(j["var"]), int(j["time"])]
	if not (j.get("notes", []) as Array).is_empty():
		t += "\n[color=#9aa6b8]" + ", ".join(j["notes"]) + "[/color]"
	return t

func result_head() -> String:
	if not story.is_empty():
		return "SUPERADO" if won else "NO SUPERADO"
	return "¡CAMPEÓN DE MATES!" if won else "FIN DEL CONCURSO"

func intro() -> Dictionary:
	var names := []
	for r in rivals:
		names.append(str(r["name"]))
	return {"title": "DUNK BATTLE", "body": str(C.get("text", "")),
		"small": "Rivales (IA): %s · %s · %d s por intento\nAntes de cada intento eliges el mate y si va SOLO o en ALLEY-OOP. Repetir el mismo mate puntúa cada vez menos." % [
			", ".join(names), str(C["diffs"][diff]["name"]), int(C.get("attempt_time", 12.0))],
		"goals": ("DESAFÍO: consigue un mate de %d puntos o más (tienes 4 intentos)." % int(story["goal"])) if not story.is_empty() else
			"Pasa la clasificación (2 mejores) y gana la final."}
