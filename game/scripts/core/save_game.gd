## Guardado local con versión de esquema. Si el archivo está roto se aparta como save.corrupt.json y se
## empieza con valores por defecto. NO es a prueba de manipulación: es un archivo JSON en user://.
extends Node

const SCHEMA := 1
const PATH := "user://save.json"
const TMP := "user://save.tmp"

var data: Dictionary = {}
var last_error := ""

func _ready() -> void:
	load_game()

func defaults() -> Dictionary:
	return {
		"schema": SCHEMA,
		"profile": {"name": "JUGADOR", "xp": 0, "level": 1, "games": 0, "wins": 0,
			"points": 0, "assists": 0, "rebounds": 0, "steals": 0, "blocks": 0, "fgm": 0, "fga": 0},
		"selected": "kai",
		"unlocked": ["kai", "rocco", "nova"],
		"settings": {
			"joystick": "floating", "deadzone": 0.15, "ui_scale": 1.0, "opacity": 0.85, "button_size": 1.0,
			"shake": true, "quality": "medium", "difficulty": "normal", "minutes": 3, "target": 21,
			"sfx": 0.8, "crowd": true, "meter": true
		},
		"training": {"makes": 0, "attempts": 0, "perfects": 0}
	}

func load_game() -> void:
	var d := defaults()
	if FileAccess.file_exists(PATH):
		var txt := FileAccess.get_file_as_string(PATH)
		var parsed = JSON.parse_string(txt)
		if parsed is Dictionary and parsed.has("schema"):
			d = _merge(d, _migrate(parsed))
		else:
			last_error = "save inválido: se aparta y se usan valores por defecto"
			push_warning(last_error)
			DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path("user://save.corrupt.json"))
	data = _sanitize(d)

func save_game() -> bool:
	data["schema"] = SCHEMA
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	if f == null:
		last_error = "no se pudo escribir el guardado"
		return false
	f.store_string(JSON.stringify(data, " "))
	f.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(TMP), ProjectSettings.globalize_path(PATH))
	return err == OK

func setting(key: String):
	return data["settings"].get(key, defaults()["settings"].get(key))

func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	data = _sanitize(data)
	save_game()

func _migrate(d: Dictionary) -> Dictionary:
	# Futuras versiones: convertir aquí de schema N a N+1.
	return d

## Mezcla recursiva: conserva lo guardado y rellena lo que falte con los valores por defecto.
func _merge(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for k in over.keys():
		if out.has(k) and out[k] is Dictionary and over[k] is Dictionary:
			out[k] = _merge(out[k], over[k])
		elif out.has(k) and typeof(out[k]) != typeof(over[k]) and not (_is_num(out[k]) and _is_num(over[k])):
			continue  # tipo incorrecto: se queda el valor por defecto
		else:
			out[k] = over[k]
	return out

func _is_num(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT

func _sanitize(d: Dictionary) -> Dictionary:
	var s: Dictionary = d["settings"]
	s["deadzone"] = clampf(float(s["deadzone"]), 0.0, 0.5)
	s["ui_scale"] = clampf(float(s["ui_scale"]), 0.7, 1.4)
	s["opacity"] = clampf(float(s["opacity"]), 0.2, 1.0)
	s["button_size"] = clampf(float(s["button_size"]), 0.7, 1.5)
	s["sfx"] = clampf(float(s["sfx"]), 0.0, 1.0)
	s["minutes"] = clampi(int(s["minutes"]), 1, 10)
	s["target"] = clampi(int(s["target"]), 7, 33)
	if not s["joystick"] in ["floating", "fixed"]:
		s["joystick"] = "floating"
	if not s["quality"] in ["low", "medium", "high"]:
		s["quality"] = "medium"
	if not s["difficulty"] in ["easy", "normal", "hard"]:
		s["difficulty"] = "normal"
	var p: Dictionary = d["profile"]
	for k in p.keys():
		if k != "name":
			p[k] = maxi(0, int(p[k]))
	p["level"] = maxi(1, int(p["level"]))
	if not (d["unlocked"] is Array):
		d["unlocked"] = ["kai", "rocco", "nova"]
	if not str(d["selected"]) in d["unlocked"]:
		d["selected"] = "kai"
	return d

## Experiencia: nivel n requiere 400 + 150*(n-1) XP acumulables desde el anterior.
func add_xp(amount: int) -> Dictionary:
	var p: Dictionary = data["profile"]
	var before: int = p["level"]
	p["xp"] = int(p["xp"]) + amount
	while p["xp"] >= xp_for_next(p["level"]):
		p["xp"] -= xp_for_next(p["level"])
		p["level"] += 1
	save_game()
	return {"level_before": before, "level": p["level"], "xp": p["xp"], "next": xp_for_next(p["level"])}

func xp_for_next(level: int) -> int:
	return 400 + 150 * (level - 1)
