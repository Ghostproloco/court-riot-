## Carga todos los scripts (con los autoloads ya activos) para detectar errores de análisis.
## Uso: godot --headless --path game res://tools/check.tscn
extends Node
func _ready() -> void:
	var bad := 0
	for f in _walk("res://scripts") + _walk("res://tests"):
		var s = load(f)
		if s == null or not (s as GDScript).can_instantiate():
			print("FALLA: ", f)
			bad += 1
	print("scripts con errores: ", bad)
	get_tree().quit(1 if bad > 0 else 0)
func _walk(dir: String) -> Array:
	var out := []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for d in DirAccess.get_directories_at(dir):
		out += _walk(dir + "/" + d)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	return out
