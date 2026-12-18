## STREET LAB (v0.20): laboratorio libre de habilidades y movimientos.
## Eliges personaje (también uno no fichado, prestado), hasta 3 habilidades (las ranuras) de su posición (también las que no
## tienes) y su nivel, el defensor (ninguno, maniquí quieto, IA normal o IA difícil), la situación (frontal, ala,
## poste o contraataque) y si la energía es infinita. Cada repetición coloca a los dos jugadores, y al acabar
## (canasta, fallo, robo, tapón, balón suelto o 14 s) se vuelve a colocar. No termina: se sale desde la pausa.
## El panel muestra, con números, lo que pasó: calidad y efecto de cada regate, probabilidad y momento de cada
## tiro, habilidades activadas, energía, y el resumen de la sesión. No da premios (es para probar).
class_name StreetLab
extends Scenario

const PAUSE := 1.4
const TIMEOUT := 14.0
const SITUATIONS := {
	"top": {"name": "FRONTAL", "me": Vector3(0, 0, 8.2), "d": 1.25},
	"wing": {"name": "ALA", "me": Vector3(5.6, 0, 5.0), "d": 1.25},
	"post": {"name": "POSTE BAJO", "me": Vector3(2.4, 0, 2.6), "d": 0.95},
	"break": {"name": "CONTRAATAQUE", "me": Vector3(0, 0, 12.5), "d": -2.2},
}
const DEFENDERS := {"none": "SIN DEFENSOR", "dummy": "MANIQUÍ", "normal": "IA NORMAL", "hard": "IA DIFÍCIL"}

var me
var rival
var situation := "top"
var defender := "normal"
var infinite := true
var rep := 0
var active := false
var pause_t := 0.0
var rep_t := 0.0
var s := {}
var lines: Array = []          # últimas lecturas, la más reciente al final
var stats := {"shots": 0, "makes": 0, "pts": 0, "threes": 0, "three_makes": 0, "dunks": 0, "dribs": 0, "ankles": 0,
	"lost": 0, "blocked": 0, "perfect": 0}
var skill_uses := {}           # id -> veces
var side := 1.0

func setup(g, cfg: Dictionary) -> void:
	game = g
	kind = "streetlab"
	def = {"title": "STREET LAB"}
	situation = str(cfg.get("lab_situation", "top"))
	if not SITUATIONS.has(situation):
		situation = "top"
	defender = str(cfg.get("lab_def", "normal"))
	if not DEFENDERS.has(defender):
		defender = "normal"
	infinite = bool(cfg.get("lab_infinite", true))
	me = game.controlled
	rival = game.teams[1][0] if not game.teams[1].is_empty() else null
	if rival != null:
		game.ai[1].set_level(1.0 if defender == "hard" else 0.5)
	_reset()

## Descripción de la situación para la pantalla y la intro.
static func situation_name(k: String) -> String:
	return str(SITUATIONS.get(k, SITUATIONS["top"])["name"])

func _put(p, pos: Vector3, look := Court.rim()) -> void:
	p.position = pos
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	p.air = 0.0
	p.role = ""
	p.home = pos
	var d := look - pos
	p.yaw = atan2(d.x, d.z)

func _reset() -> void:
	rep += 1
	s = {}
	rep_t = 0.0
	active = true
	game.ball.kill()
	side = -side if situation in ["wing", "post"] else 1.0
	var sp: Dictionary = SITUATIONS[situation]
	var pos: Vector3 = sp["me"]
	pos.x *= side
	_put(me, pos)
	if infinite or rep == 1:
		me.energy = me.energy_cap
	if rival != null:
		var to_rim := (Court.rim() - pos)
		to_rim.y = 0
		to_rim = to_rim.normalized()
		_put(rival, pos + to_rim * float(sp["d"]), pos)
		rival.energy = rival.energy_cap
		rival.frozen = defender == "dummy"
		if situation == "post":
			me.yaw = atan2(-to_rim.x, -to_rim.z)   # de espaldas al aro, como en el poste
	game.ball.visible = true
	game.ball.give(me)
	s["start_rim"] = me.dist_rim()

func objectives_status() -> Array:
	return []

func reward_for() -> Dictionary:
	return {}

func _add(line: String) -> void:
	lines.append(line)
	while lines.size() > 4:
		lines.pop_front()

func on_event(k: String, info: Dictionary) -> void:
	if done or me == null:
		return
	var mine: bool = str(info.get("p", "")) == me.name
	match k:
		"drib":
			if mine:
				stats["dribs"] += 1
				s["last_drib"] = str(info.get("move", ""))
				var dname := str(Db.drib(str(info["move"])).get("name", info["move"]))
				_add("%s · calidad %d %% · defensor a %.1f m%s" % [dname, int(round(float(info.get("q", 0.0)) * 100)),
					float(info.get("d", 0.0)), " · ENLACE" if bool(info.get("combo", false)) else ""])
		"drib_fail":
			if mine:
				_add("[color=#ff8a4a]%s no salió: %s (coste %d %%, te quedaba %d %%)[/color]" % [str(Db.drib(str(info["move"])).get("name", info["move"])),
					"sin energía" if str(info.get("why", "")) == "energy" else str(info.get("why", "")), int(round(float(info.get("cost", 0)) * 100)), int(round(float(info.get("energy", 0)) * 100))])
		"drib_read":
			if mine and not bool(info.get("broke", false)):
				_add("  el defensor leyó el regate (iba %.1f m/s al lado malo; hacía falta %.1f)" % [maxf(0.0, float(info.get("wrong", 0.0))), float(info.get("need", 0.0))])
		"ankle":
			if mine:
				stats["ankles"] += 1
				_add("[color=#7ee08a]  ¡DESEQUILIBRASTE al defensor![/color]")
		"skill":
			if mine:
				var id := str(info.get("id", ""))
				skill_uses[id] = int(skill_uses.get(id, 0)) + 1
				if Db.skills.has(id):
					_add("[color=#16c6d8]Habilidad: %s[/color]" % str(Db.skills[id]["name"]))
		"shot":
			if mine:
				stats["shots"] += 1
				if bool(info.get("three", false)):
					stats["threes"] += 1
				if str(info.get("timing", "")) == "perfect":
					stats["perfect"] += 1
				var v: Dictionary = Match.shot_verdict(info)
				var what: String = "TRIPLE" if bool(info.get("three", false)) else {"layup": "BANDEJA", "hook": "GANCHO"}.get(str(info.get("kind", "jump")), "TIRO")
				_add("%s a %.1f m · %s%s · presión %d %% · %d %% de entrar" % [what, float(info.get("dist", 0.0)),
					str(v["label"]) if str(v["label"]) != "" else "—", (" · " + str(v["why"])) if str(v["why"]) != "" else "",
					int(round(float(info.get("contest", 0.0)) * 100)), int(round(float(info.get("prob", 0.0)) * 100))])
				s["shot_t"] = game.sim_time
		"dunk":
			if mine:
				stats["dunks"] += 1
				s["shot_t"] = game.sim_time
				_add("MATE (%s)" % str(info.get("move", "")))
		"steal":
			if str(info.get("h", "")) == me.name:
				stats["lost"] += 1
				_add("[color=#ff8a4a]Te robaron el balón[/color]")
				_end_rep()
		"block":
			if str(info.get("s", "")) == me.name:
				stats["blocked"] += 1
				_add("[color=#ff8a4a]Te taponaron[/color]")
				s["shot_t"] = game.sim_time

func on_score(shot: Dictionary, counted: bool) -> void:
	if done or not counted:
		return
	if shot["shooter"] == me:
		stats["makes"] += 1
		stats["pts"] += int(shot["points"])
		if bool(shot.get("info", {}).get("three", false)) and not shot.get("dunk", false):
			stats["three_makes"] += 1
		_add("[color=#7ee08a]  DENTRO (+%d)[/color]" % int(shot["points"]))
		_end_rep()

func _end_rep() -> void:
	if not active:
		return
	active = false
	pause_t = PAUSE
	# en la pausa el defensor se queda quieto: si robó, no se va a anotar antes de recolocar
	if rival != null:
		rival.frozen = true

func tick(dt: float) -> void:
	if done:
		return
	t += dt
	if infinite:
		me.energy = me.energy_cap
	if pause_t > 0.0:
		pause_t -= dt
		if pause_t <= 0.0:
			_reset()
		return
	if not active:
		return
	rep_t += dt
	# el tiro ya se resolvió: fallo (el balón cae) o pasó demasiado tiempo
	if s.has("shot_t"):
		var since: float = game.sim_time - float(s["shot_t"])
		if (game.ball.state in [Ball.S.LOOSE, Ball.S.HELD] and since > 0.8) or since > 4.0:
			if game.ball.state == Ball.S.LOOSE or game.ball.holder != me:
				_add("  fuera")
			_end_rep()
			return
	if game.ball.holder != null and game.ball.holder != me and not s.has("shot_t"):
		_end_rep()
		return
	if game.ball.is_free() and game.ball.position.y < 0.4 and not s.has("shot_t"):
		s["loose_t"] = float(s.get("loose_t", 0.0)) + dt
		if float(s["loose_t"]) > 3.0:
			_add("Balón suelto: repetimos")
			_end_rep()
			return
	if rep_t > TIMEOUT:
		_add("%d s sin terminar la jugada: repetimos" % int(TIMEOUT))
		_end_rep()

func on_match_over(_result: Dictionary) -> void:
	pass

func time_left() -> float:
	return 0.0

# ------------------------------------------------------------------ textos

func hud_text() -> String:
	var out := "[b]STREET LAB[/b] · %s · %s · repetición %d\n" % [situation_name(situation), DEFENDERS[defender], rep]
	var att := int(stats["shots"]) + int(stats["dunks"])
	var pct := "—" if att == 0 else "%d %%" % int(round(100.0 * float(stats["makes"]) / float(att)))
	out += "[color=#16c6d8]%d/%d (%s) · %d pts · %d perfectos · %d regates · %d desequilibrios · %d pérdidas[/color]\n" % [
		int(stats["makes"]), int(stats["shots"]) + int(stats["dunks"]), pct, int(stats["pts"]), int(stats["perfect"]),
		int(stats["dribs"]), int(stats["ankles"]), int(stats["lost"])]
	var sk := []
	for id in me.skills.keys():
		if Db.skills.has(id):
			sk.append("%s nv%d ×%d" % [str(Db.skills[id]["name"]), int(me.skills[id]), int(skill_uses.get(id, 0))])
	if not sk.is_empty():
		out += "Habilidades: " + ", ".join(sk) + "\n"
	out += "Energía %d %%%s · tiro %s\n" % [int(round(me.energy * 100)), " (infinita)" if infinite else "", str(Db.shot_form(me.shot_form).get("name", "CLÁSICO"))]
	for l in lines:
		out += str(l) + "\n"
	return out.strip_edges()

func intro() -> Dictionary:
	var sk := []
	for id in me.skills.keys():
		if Db.skills.has(id):
			sk.append("%s (nivel %d)" % [str(Db.skills[id]["name"]), int(me.skills[id])])
	return {"title": "STREET LAB",
		"body": "Laboratorio libre: prueba movimientos y habilidades todas las veces que quieras. Cada jugada se vuelve a colocar sola y el panel te dice, con números, qué pasó.",
		"small": "%s · %s · %s · energía %s · tiro %s\nHabilidades: %s" % [str(Db.chars[me.cid]["name"]), situation_name(situation), DEFENDERS[defender],
			"infinita" if infinite else "real", str(Db.shot_form(me.shot_form).get("name", "CLÁSICO")), ", ".join(sk) if not sk.is_empty() else "ninguna"],
		"goals": "Sin premios ni derrota: para salir, PAUSA → SALIR AL MENÚ."}
