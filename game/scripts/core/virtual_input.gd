## Estado de los controles táctiles (lo escribe la interfaz táctil, lo lee HumanInput).
extends Node

var stick := Vector2.ZERO           # -1..1, ya con zona muerta aplicada
var held := {}                      # acción -> bool
var pressed_frame := {}             # acción -> frame en que se pulsó
var released_frame := {}            # acción -> frame en que se soltó
var active := false                 # hay controles táctiles en pantalla

func press(action: String) -> void:
	if held.get(action, false):
		return
	held[action] = true
	pressed_frame[action] = Engine.get_physics_frames()

func release(action: String) -> void:
	if not held.get(action, false):
		return
	held[action] = false
	released_frame[action] = Engine.get_physics_frames()

func is_held(action: String) -> bool:
	return held.get(action, false)

func just_pressed(action: String) -> bool:
	return pressed_frame.get(action, -10) == Engine.get_physics_frames()

func just_released(action: String) -> bool:
	return released_frame.get(action, -10) == Engine.get_physics_frames()

func clear() -> void:
	stick = Vector2.ZERO
	for a in held.keys():
		held[a] = false
