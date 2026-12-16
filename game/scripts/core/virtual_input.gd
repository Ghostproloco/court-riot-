## Estado de los controles táctiles (lo escribe la interfaz táctil, lo lee HumanInput).
## Los toques llegan entre pasos de física: cada pulsación o suelta se guarda y se entrega en el SIGUIENTE
## paso de física (este autoload procesa antes que el partido), así nunca se pierde un toque rápido.
extends Node

var stick := Vector2.ZERO           # -1..1, ya con zona muerta aplicada
var held := {}                      # acción -> bool
var active := false                 # hay controles táctiles en pantalla
var _pending_down := {}
var _pending_up := {}
var _down := {}                     # pulsadas en este paso de física
var _up := {}                       # soltadas en este paso de física

func _ready() -> void:
	process_physics_priority = -100

func _physics_process(_dt: float) -> void:
	_down = _pending_down
	_up = _pending_up
	_pending_down = {}
	_pending_up = {}

func press(action: String) -> void:
	if held.get(action, false):
		return
	held[action] = true
	_pending_down[action] = true

func release(action: String) -> void:
	if not held.get(action, false):
		return
	held[action] = false
	_pending_up[action] = true

func is_held(action: String) -> bool:
	return held.get(action, false)

func just_pressed(action: String) -> bool:
	return _down.get(action, false)

func just_released(action: String) -> bool:
	return _up.get(action, false)

func clear() -> void:
	stick = Vector2.ZERO
	for a in held.keys():
		held[a] = false
	_pending_down = {}
	_pending_up = {}
	_down = {}
	_up = {}
