## Datos del juego (personajes, cancha, reglas, eventos de animación) y mapa de entradas.
extends Node

var chars: Dictionary = {}
var court: Dictionary = {}
var rules: Dictionary = {}
var anims: Dictionary = {}   # id_modelo -> {info, anims}
var positions: Dictionary = {}
var skills_doc: Dictionary = {}
var skills: Dictionary = {}  # id -> definición

func _ready() -> void:
	chars = _json("res://data/characters.json")
	chars.erase("_nota")
	court = _json("res://data/court.json")
	rules = _json("res://data/rules.json")
	anims = _json("res://assets/characters/anim_events.json")
	positions = _json("res://data/positions.json")
	positions.erase("_nota")
	skills_doc = _json("res://data/skills.json")
	for sk in skills_doc.get("list", []):
		skills[sk["id"]] = sk
	_setup_input()

func _json(path: String) -> Dictionary:
	var txt := FileAccess.get_file_as_string(path)
	var d = JSON.parse_string(txt)
	if d is Dictionary:
		return d
	push_error("No se pudo leer " + path)
	return {}

func char_ids(only_ready := false) -> Array:
	var out := []
	for k in chars.keys():
		if not only_ready or chars[k]["ready"]:
			out.append(k)
	return out

func position_of(cid: String) -> String:
	return str(chars[cid].get("position", "SF"))

## Perfil de la posición de un personaje (data/positions.json).
func pos_profile(cid: String) -> Dictionary:
	return positions.get(position_of(cid), positions.get("SF", {}))

func pos_value(cid: String, key: String, fallback := 1.0) -> float:
	return float(pos_profile(cid).get(key, fallback))

## Valor de una habilidad a un nivel: base + per_level * (nivel - 1).
func skill_value(id: String, key: String, level: int) -> float:
	var v: Dictionary = skills[id]["values"][key]
	return float(v["base"]) + float(v["per_level"]) * float(maxi(level, 1) - 1)

func skill_ids_for(position: String) -> Array:
	var out := []
	for id in skills.keys():
		if position in skills[id]["positions"]:
			out.append(id)
	return out

## Texto de los efectos de una habilidad a un nivel, con números ("+0,30 m de alcance...").
func skill_effects_text(id: String, level: int) -> Array:
	var out := []
	for line in skills[id].get("show", []):
		var t: String = line
		for key in skills[id]["values"].keys():
			var v := skill_value(id, key, level)
			t = t.replace("{%s%%}" % key, "%d %%" % int(round(v * 100.0)))
			t = t.replace("{%s}" % key, ("%.2f" % v).replace(".", ","))
		out.append(t)
	return out

func attr(cid: String, key: String) -> float:
	return float(chars[cid]["attr"].get(key, 50)) / 100.0

## Eventos de una animación (en segundos). Todos los personajes comparten tiempos.
func anim_info(name: String) -> Dictionary:
	var m: Dictionary = anims.get("kai", {}).get("anims", {})
	return m.get(name, {"length": 1.0, "loop": false, "events": {}})

func ev(name: String, event: String, fallback := 0.0) -> float:
	var e = anim_info(name)["events"].get(event, fallback)
	if e is Array:
		return float(e[0])
	return float(e)

func ev_window(name: String, event: String) -> Vector2:
	var e = anim_info(name)["events"].get(event, [0.0, 0.0])
	return Vector2(float(e[0]), float(e[1]))

func _setup_input() -> void:
	var map := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"shoot": [KEY_SPACE, KEY_J], "pass": [KEY_K], "action": [KEY_L], "sprint": [KEY_SHIFT],
		"switch": [KEY_Q], "pause": [KEY_ESCAPE, KEY_P],
	}
	var pads := {"shoot": JOY_BUTTON_A, "pass": JOY_BUTTON_B, "action": JOY_BUTTON_X,
		"sprint": JOY_BUTTON_RIGHT_SHOULDER, "switch": JOY_BUTTON_LEFT_SHOULDER, "pause": JOY_BUTTON_START}
	var axes := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0]}
	for action in map.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for k in map[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
		if pads.has(action):
			var b := InputEventJoypadButton.new()
			b.button_index = pads[action]
			InputMap.action_add_event(action, b)
		if axes.has(action):
			var a := InputEventJoypadMotion.new()
			a.axis = axes[action][0]
			a.axis_value = axes[action][1]
			InputMap.action_add_event(action, a)
