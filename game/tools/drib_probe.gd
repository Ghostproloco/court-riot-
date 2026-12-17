## Sonda numérica de regates (no es parte del juego): por fotograma, el balón dibujado y las dos palmas en
## coordenadas del personaje con el convenio de blender/anims.py (x+ = izquierda del jugador, y− = delante,
## z = altura), y la normal de cada palma. Sirve para ajustar las animaciones sin depender de capturas.
##   godot --headless --path game res://tools/drib_probe.tscn -- --move=cross [--cid=kai] [--hand=R] [--run]
extends Node
const DT := 1.0 / 60.0

func _ready() -> void:
	var mv := "cross"
	var cid := "kai"
	var hand := "R"
	var run := false
	var pre := 26
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--move="): mv = a.substr(7)
		if a.begins_with("--cid="): cid = a.substr(6)
		if a.begins_with("--hand="): hand = a.substr(7)
		if a.begins_with("--pre="): pre = int(a.substr(6))
		if a == "--run": run = true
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
		p.frozen = p != me
	me.yaw = PI
	m.ball.give(me)
	me.hand = hand
	me.energy = 1.0
	VInput.stick = Vector2(0.75, 0) if run else Vector2.ZERO
	for i in pre:
		m.step(DT)
		m._process(DT)
	var ok := true
	if mv != "none":
		ok = me.begin_dribble(mv)
	print("empieza ", mv, " ok=", ok)
	var vis = me.visual
	for f in 60:
		m.step(DT)
		m._process(DT)
		var inv: Transform3D = vis.skel.global_transform.affine_inverse()
		var bp: Vector3 = _b(inv * m.ball.visual_pos)
		var l: Array = vis.palm("L")
		var r: Array = vis.palm("R")
		var lp := _b(inv * l[0])
		var rp := _b(inv * r[0])
		var ln := _b(inv.basis * l[1])
		var rn := _b(inv.basis * r[1])
		var wb: Vector3 = m.ball.visual_pos
		print("     pos(%5.2f %5.2f) vel(%5.2f %5.2f) balón_mundo(%5.2f %5.2f %5.2f)" % [me.position.x, me.position.z, me.vel.x, me.vel.z, wb.x, wb.y, wb.z])
		print("f%02d t=%.3f %-14s %-5s balón(%5.2f %5.2f %5.2f) R(%5.2f %5.2f %5.2f n %4.1f %4.1f %4.1f) dR=%.2f L(%5.2f %5.2f %5.2f n %4.1f %4.1f %4.1f) dL=%.2f" % [
			f, me.t, vis.cur, str(me.state), bp.x, bp.y, bp.z, rp.x, rp.y, rp.z, rn.x, rn.y, rn.z, bp.distance_to(rp),
			lp.x, lp.y, lp.z, ln.x, ln.y, ln.z, bp.distance_to(lp)])
		if mv != "none" and me.state != Player.DRIB and f > 20:
			break
	get_tree().quit()

func _b(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.z, v.y)
