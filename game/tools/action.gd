## Capturas de acción con IA en los dos equipos (revisión visual, no es parte del juego).
extends Node
var out := "/tmp"
var taken := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await get_tree().process_frame
	app.start_match({"mode": "match", "seed": 11, "ai_only": true})
	var m = app.current
	var frames := 0
	while frames < 2000:
		await get_tree().process_frame
		frames += 1
		for p in m.players:
			if p.state == Player.SHOOT and p.st.get("released", false) and p.t > 0.62 and p.t < 0.7:
				_snap("tiro", 2)
			elif p.state == Player.DUNK and p.t > 0.7 and p.t < 0.8:
				_snap("mate", 2)
			elif p.state == Player.LAYUP and p.t > 0.4 and p.t < 0.5:
				_snap("bandeja", 2)
			elif p.state == Player.BLOCK and p.t > 0.3 and p.t < 0.4:
				_snap("tapon", 1)
		if frames % 600 == 300:
			_snap("general", 3)
	print("frames ", frames, " capturas ", taken)
	get_tree().quit()
func _snap(kind: String, maxn: int) -> void:
	var n: int = taken.get(kind, 0)
	if n >= maxn:
		return
	if Engine.get_process_frames() - int(taken.get(kind + "_f", -100)) < 30:
		return
	taken[kind] = n + 1
	taken[kind + "_f"] = Engine.get_process_frames()
	get_viewport().get_texture().get_image().save_png("%s/act_%s_%d.png" % [out, kind, n])
