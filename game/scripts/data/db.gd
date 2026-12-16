## Datos del juego (personajes, cancha, reglas, eventos de animación) y mapa de entradas.
extends Node

var chars: Dictionary = {}
var court: Dictionary = {}
var rules: Dictionary = {}
var anims: Dictionary = {}   # id_modelo -> {info, anims}

func _ready() -> void:
	chars = _json("res://data/characters.json")
	chars.erase("_nota")
	court = _json("res://data/court.json")
	rules = _json("res://data/rules.json")
	anims = _json("res://assets/characters/anim_events.json")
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
