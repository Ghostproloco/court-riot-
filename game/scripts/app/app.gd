## Raíz del juego: cambia entre el menú y un partido. Solo hay una cosa activa a la vez.
extends Node

var current: Node = null
var last_cfg := {}

func _ready() -> void:
	add_to_group("app")
	var args := OS.get_cmdline_user_args()
	if "--quickmatch" in args:
		start_match({"mode": "match", "human": Save.data["selected"]})
	elif "--training" in args:
		start_match({"mode": "training", "human": Save.data["selected"]})
	else:
		show_menu()

func _swap(n: Node) -> void:
	if current != null:
		current.queue_free()
	VInput.clear()
	VInput.active = false
	Sfx.crowd_on(false)
	current = n
	add_child(n)

func show_menu(page := "main") -> void:
	Save.save_game()
	var m := MainMenu.new()
	m.start_page = page
	_swap(m)
	Sfx.music("menu")        # (v0.22)

func start_match(cfg: Dictionary) -> void:
	Save.save_game()
	var c := cfg.duplicate()
	for k in ["difficulty", "minutes", "target", "control", "format", "meter", "court"]:
		if not c.has(k):
			c[k] = Save.setting(k)
	if not c.has("human"):
		c["human"] = Save.data["selected"]
	last_cfg = c
	Modes.on_start(c)       # (v0.18) KING OF THE COURT: un partido abandonado cuenta como derrota
	var m := Match.new()
	m.configure(c)
	_swap(m)
	Sfx.music("match", -7.0)   # (v0.22) más baja en el partido: que se oigan el balón y el público
