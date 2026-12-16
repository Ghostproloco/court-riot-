## Capturas de revisión (no es parte del juego). Uso:
##   xvfb-run godot --path game res://tools/shots.tscn -- --out=/ruta
extends Node
var out := "/tmp"
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var app = load("res://scripts/app/app.gd").new()
	add_child(app)
	await _frames(90)
	_snap("01_menu")
	app.current.go("chars")
	await _frames(20)
	_snap("02_personajes")
	app.current.go("settings")
	await _frames(10)
	_snap("03_ajustes")
	app.current.go("skills")
	await _frames(40)
	_snap("03b_habilidades")
	app.current.go("play")
	await _frames(10)
	_snap("03c_jugar")
	app.start_match({"mode": "match", "seed": 5, "human": "ghost", "lineup_seed": 1})
	await _frames(40)
	_snap("04_saque")
	var m = app.current
	# que la IA juegue también por el humano para ver acción
	for k in [1, 2, 3, 4, 5, 6]:
		await _frames(150)
		_snap("05_juego_%d" % k)
	app.start_match({"mode": "training", "seed": 3})
	await _frames(60)
	_snap("06_entrenamiento")
	get_tree().quit()
func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	print("captura ", name)
