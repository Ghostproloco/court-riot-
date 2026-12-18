## (v0.23) Diagnóstico: triples previstos como canasta que no entran. Dice quién los coge, dónde y cómo.
##   godot --headless --path game res://tools/diag_threes.tscn -- --n=30
extends Node
const DT := 1.0 / 60.0

func _ready() -> void:
	var n := 30
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
	var good := 0
	var bad := []
	var cids := ["kai", "rocco", "nova", "ghost", "brick"]
	for k in n:
		var m := Match.new()
		m.configure({"mode": "match", "headless": true, "ai_only": true, "seed": 7000 + k, "minutes": 3.0, "target": 21,
			"difficulty": ["easy", "normal", "hard"][k % 3], "human": cids[k % 5], "format": [3, 2, 1][(k / 3) % 3]})
		add_child(m)
		m.set_physics_process(false)
		var cur := {}
		var last := [""]
		m.log_listener = func(kind: String, _info: Dictionary) -> void: last[0] = kind
		var board := false
		for i in int(500.0 / DT):
			var b: Ball = m.ball
			var prev_shot := cur
			m.step(DT)
			if b.state == Ball.S.SHOT and b.shot.get("make_planned", false) and bool((b.shot.get("info", {}) as Dictionary).get("three", false)):
				if cur != b.shot:
					cur = b.shot
					board = false
					good += 1
					cur["_from"] = b.position
					cur["_v0"] = b.vel
					cur["_min"] = 99.0
			if not cur.is_empty():
				cur["_min"] = minf(float(cur["_min"]), b.position.distance_to(Court.rim()))
			if not cur.is_empty() and cur.get("scored", false):
				cur = {}
			elif not cur.is_empty() and b.state == Ball.S.HELD:
				var h = b.holder
				bad.append({"last": last[0], "by": h.position_id, "team_same": h.team == int(cur.get("team", -1)), "rim": cur.get("touched_rim", false),
					"ball": b.position, "hd": Vector2(b.position.x, b.position.z).length(), "air": h.air, "state": h.state})
				cur = {}
			elif not cur.is_empty() and b.state in [Ball.S.LOOSE, Ball.S.DEAD] and not cur.get("scored", false):
				bad.append({"loose": true, "last": last[0], "rim": cur.get("touched_rim", false), "min": snappedf(cur["_min"], 0.01), "from": cur["_from"], "v0": cur["_v0"], "dist": (cur["info"] as Dictionary).get("dist"), "kind": (cur["info"] as Dictionary).get("kind"), "timing": (cur["info"] as Dictionary).get("timing")})
				cur = {}
			if m.phase == "over":
				break
		m.queue_free()
	print("triples previstos dentro: %d · no entraron: %d" % [good, bad.size()])
	for e in bad:
		print("  ", e)
	get_tree().quit(0)
