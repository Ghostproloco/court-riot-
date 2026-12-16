## Medida de la continuidad del balón DIBUJADO (no de la física) durante cada regate, con el modelo, el
## esqueleto y las animaciones reales del juego. Para cada personaje × regate × mano registra, fotograma a
## fotograma (60 por segundo): el mayor salto del balón entre fotogramas y la distancia mínima del balón al
## eje del tronco (cadera → pecho alto → cuello). Escribe un informe JSON y sale con error si algo se pasa.
##   godot --headless --path game res://tools/ball_track.tscn -- --out=/ruta/ball_track.json
## Criterios (decisión propia, ver docs/DRIBBLES.md):
##   · velocidad: ≤ 0,21 m por fotograma (≈ 12,6 m/s, lo más rápido creíble para un bote fuerte o un giro)
##   · sin «pop»: ningún salto de más de 0,08 m que triplique a los dos fotogramas vecinos (eso se ve como
##     teletransporte aunque la velocidad media sea baja: p. ej. al acabar un regate y pasar al bote normal)
##   · distancia al eje del tronco ≥ 0,22 m (radio del balón 0,12 + medio tronco ≈ 0,10-0,13)
## La animación se avanza en PlayerVisual.update (AnimationPlayer en modo manual, como en el juego desde la v0.5).
extends Node

const DT := 1.0 / 60.0
const MAX_JUMP := 0.21
const POP_MIN := 0.08
const MIN_TORSO := 0.22
var out := ""
var detail := ""            # --detail=cid,move,hand: imprime cada fotograma de esa combinación

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--detail="):
			detail = a.substr(9)
	var rows := []
	var bad := 0
	for cid in ["kai", "nova", "ghost", "brick", "rocco"]:
		for mv in Db.dribbles_doc["moves"]:
			for hand in ["R", "L"]:
				var r := await _track(cid, mv, hand)
				rows.append(r)
				var okr: bool = r["max_jump"] <= MAX_JUMP and r["min_torso"] >= MIN_TORSO and r["pops"].is_empty()
				if not okr:
					bad += 1
				print("%-6s %-8s %s  salto máx %.3f m (fotograma %d)  tronco mín %.3f m (fotograma %d)  pops %s  %s" % [cid, mv, hand,
					r["max_jump"], r["jump_f"], r["min_torso"], r["torso_f"], str(r["pops"]), "bien" if okr else "REVISAR"])
	# regates encadenados en la ventana de enlace (el segundo empieza con el balón recién recogido)
	for pair in [["cross", "legs"], ["hesi", "cross"], ["legs", "behind"], ["cross", "cross"], ["retreat", "hesi"], ["behind", "spin"], ["inout", "cross"], ["cross", "inout"]]:
		for cid in ["kai", "rocco"]:
			var r := await _track(cid, pair[0], "R", pair[1])
			rows.append(r)
			var okr: bool = r["max_jump"] <= MAX_JUMP and r["min_torso"] >= MIN_TORSO and r["pops"].is_empty()
			if not okr:
				bad += 1
			print("%-6s %s→%s  salto máx %.3f m  tronco mín %.3f m  pops %s  %s" % [cid, pair[0], pair[1], r["max_jump"], r["min_torso"],
				str(r["pops"]), "bien" if okr else "REVISAR"])
	print("RESULTADO: %d de %d combinaciones fuera de criterio" % [bad, rows.size()])
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify({"max_jump": MAX_JUMP, "pop_min": POP_MIN, "min_torso": MIN_TORSO, "rows": rows}, " "))
		f.close()
	get_tree().quit(1 if bad > 0 else 0)

func _track(cid: String, mv: String, hand: String, then := "") -> Dictionary:
	var m := Match.new()
	m.configure({"mode": "match", "headless": false, "seed": 3, "human": cid, "format": 1, "control": "single",
		"difficulty": "normal", "minutes": 3.0, "target": 21, "lineup_seed": 0, "no_skills": true})
	add_child(m)
	m.set_physics_process(false)
	m.set_process(false)
	m.phase = "live"
	var me = m.controlled
	for p in m.players:
		p.position = Vector3(30, 0, 30) if p != me else Vector3(0, 0, 6.5)
		p.vel = Vector3.ZERO
		p.cancel_to_free()
	me.yaw = PI
	m.ball.give(me)
	me.hand = hand
	me.energy = 1.0
	# un instante con balón para que la animación de bote esté puesta
	for i in 6:
		m.step(DT)
		m._process(DT)
	var ok: bool = me.begin_dribble(mv)
	var prev := Vector3.ZERO
	var res := {"cid": cid, "move": mv + ("→" + then if then != "" else ""), "hand": hand, "started": ok, "max_jump": 0.0, "jump_f": -1, "min_torso": 9.0, "torso_f": -1, "frames": 0, "pops": []}
	var jumps := []
	var vis = me.visual
	var f := 0
	while ok and f < 90:
		m.step(DT)
		m._process(DT)
		var bp: Vector3 = m.ball.visual_pos
		var jj := bp.distance_to(prev) if prev != Vector3.ZERO else 0.0
		jumps.append(jj)
		if prev != Vector3.ZERO:
			var j := bp.distance_to(prev)
			if j > res["max_jump"]:
				res["max_jump"] = snappedf(j, 0.001)
				res["jump_f"] = f
		prev = bp
		var dt_ := _torso_dist(vis, bp)
		if detail == "%s,%s,%s" % [cid, str(res["move"]), hand]:
			print("  f%02d t=%.3f anim=%s estado=%s balón=(%.2f, %.2f, %.2f) salto=%.3f tronco=%.3f" % [f, me.t, vis.cur, me.state,
				bp.x, bp.y, bp.z, jj, dt_])
		if dt_ < res["min_torso"]:
			res["min_torso"] = snappedf(dt_, 0.001)
			res["torso_f"] = f
		f += 1
		if then != "" and me.drib_can_chain():
			me.energy = 1.0
			me.begin_dribble(then)
			then = ""
		if me.state != Player.DRIB:
			break
	res["frames"] = f
	# 10 fotogramas más tras el regate: la transición al bote normal también cuenta
	for k in 10:
		m.step(DT)
		m._process(DT)
		var bp2: Vector3 = m.ball.visual_pos
		jumps.append(bp2.distance_to(prev))
		res["max_jump"] = maxf(res["max_jump"], snappedf(bp2.distance_to(prev), 0.001))
		prev = bp2
	for i in range(1, jumps.size() - 1):
		var nb := maxf(jumps[i - 1], jumps[i + 1])
		if jumps[i] > POP_MIN and jumps[i] > 3.0 * nb:
			res["pops"].append([i, snappedf(jumps[i], 0.001)])
	m.queue_free()
	await get_tree().process_frame
	return res

## Distancia del punto al eje del tronco (segmentos cadera → pecho alto → cuello).
func _torso_dist(vis, pt: Vector3) -> float:
	var sk: Skeleton3D = vis.skel
	var names := ["Hips", "UpperChest", "Neck"]
	var pts := []
	for n in names:
		var b := sk.find_bone(n)
		if b >= 0:
			pts.append(sk.global_transform * sk.get_bone_global_pose(b).origin)
	var best := 9.0
	for i in range(pts.size() - 1):
		best = minf(best, _seg_dist(pt, pts[i], pts[i + 1]))
	return best

func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var u := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * u)
