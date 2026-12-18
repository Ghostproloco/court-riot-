## Datos del juego (personajes, cancha, reglas, eventos de animación) y mapa de entradas.
extends Node

var chars: Dictionary = {}
var court: Dictionary = {}
var rules: Dictionary = {}
var anims: Dictionary = {}   # id_modelo -> {info, anims}
var positions: Dictionary = {}
var skills_doc: Dictionary = {}
var skills: Dictionary = {}  # id -> definición
var wardrobe: Dictionary = {}  # documento de data/wardrobe.json
var items: Dictionary = {}     # id de prenda -> definición
var talents_doc: Dictionary = {}
var missions_doc: Dictionary = {}     # (v0.11) misiones diarias y logros
var career_doc: Dictionary = {}
var drills_doc: Dictionary = {}
var rating: Dictionary = {}          # (v0.14) valoración y MVP
var courts: Dictionary = {}          # (v0.15) canchas: decorado, cielo y luz
var economy: Dictionary = {}         # (v0.13) gemas, fichajes, grados, objetos, premio diario
var powers: Dictionary = {}          # (v0.28) RIOT POWER: un poder por personaje
var moves: Dictionary = {}           # (Reborn) movimientos por nivel: formas de tiro
var styles: Dictionary = {}          # (Reborn) estilos de movimiento por personaje
var modes: Dictionary = {}           # (v0.18) modos offline: estilos, copa, liga, rey de la pista, último tiro, eventos

func _ready() -> void:
	_font_fallbacks()
	chars = _json("res://data/characters.json")
	chars.erase("_nota")
	court = _json("res://data/court.json")
	rules = _json("res://data/rules.json")
	rating = _json("res://data/rating.json")
	courts = _json("res://data/courts.json")
	anims = _json("res://assets/characters/anim_events.json")
	positions = _json("res://data/positions.json")
	positions.erase("_nota")
	skills_doc = _json("res://data/skills.json")
	dribbles_doc = _json("res://data/dribbles.json")
	for sk in skills_doc.get("list", []):
		skills[sk["id"]] = sk
	wardrobe = _json("res://data/wardrobe.json")
	for it in wardrobe.get("items", []):
		items[it["id"]] = it
	talents_doc = _json("res://data/talents.json")
	missions_doc = _json("res://data/missions.json")
	career_doc = _json("res://data/career.json")
	drills_doc = _json("res://data/drills.json")
	economy = _json("res://data/economy.json")
	modes = _json("res://data/modes.json")
	styles = _json("res://data/styles.json")
	moves = _json("res://data/moves.json")
	powers = _json("res://data/powers.json")
	styles.erase("_nota")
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

func skill_ids_for(position: String, cid := "") -> Array:
	var out := []
	for id in skills.keys():
		if position in skills[id]["positions"] and (cid == "" and not skills[id].has("exclusive") or skill_fits(id, cid)):
			out.append(id)
	return out

## (v0.17) ¿Puede llevar este personaje esta habilidad? De su posición y, si es exclusiva, solo la suya.
func skill_fits(id: String, cid: String) -> bool:
	if not skills.has(id) or not chars.has(cid):
		return false
	var sk: Dictionary = skills[id]
	if sk.has("exclusive") and str(sk["exclusive"]) != cid:
		return false
	return position_of(cid) in sk["positions"]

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

func item_id(cid: String, slot: String, variant: String) -> String:
	return "%s_%s_%s" % [cid, slot, variant]

## Prendas de un personaje para una ranura (en orden: base, alt).
func items_for(cid: String, slot: String) -> Array:
	var out := []
	for it in wardrobe.get("items", []):
		if it["cid"] == cid and it["slot"] == slot:
			out.append(it)
	return out

func talents_for(cid: String) -> Array:
	return talents_doc.get("by_position", {}).get(position_of(cid), [])

func talent(cid: String, tid: String) -> Dictionary:
	for t in talents_for(cid):
		if t["id"] == tid:
			return t
	return {}

const ATTR_SHORT := {"speed": "VELOCIDAD", "accel": "ACELERACIÓN", "handling": "MANEJO", "passing": "PASE", "three": "TRIPLE",
	"mid": "MEDIA DIST.", "finish": "BANDEJA", "dunk": "MATE", "steal": "ROBO", "block": "TAPÓN", "rebound": "REBOTE",
	"strength": "FUERZA", "jump": "SALTO", "stamina": "AGUANTE"}

## Qué significa en el juego un atributo (0..1): el número concreto que cambia, con la misma fórmula
## que usa el partido (match.gd / player.gd). Sirve para enseñar el efecto real de una mejora.
func attr_meaning(key: String, v: float) -> String:
	match key:
		"three": return "triple sin defensa a 7 m: %d %%" % int(round(100.0 * (0.16 + 0.42 * v)))
		"mid": return "tiro de 4,5 m sin defensa: %d %%" % int(round(100.0 * (0.27 + 0.43 * v - 0.018 * 2.3)))
		"finish": return "bandeja sin defensa: %d %%" % int(round(100.0 * (0.58 + 0.34 * v)))
		"speed": return "velocidad máxima: %.2f m/s" % lerpf(pace("speed_min", 4.4), pace("speed_max", 6.3), v)
		"accel": return "aceleración: %.1f m/s²" % lerpf(pace("accel_min", 16.0), pace("accel_max", 34.0), v)
		"passing": return "velocidad del pase: %.1f m/s" % lerpf(pace("pass_min", 10.5), pace("pass_max", 15.0), v)
		"steal": return "alcance para interceptar: %.2f m" % (0.55 + 0.4 * v)
		"rebound": return "alcance extra al rebote: %.2f m" % (0.25 * v)
		"block": return "tapón base (mano encima): %d %%" % int(round(100.0 * (0.12 + 0.38 * v)))
		"handling": return "balón protegido al botar: %d %% menos robos" % int(round(24.0 * v))
		"stamina": return "recuperación de energía: %.2f por s" % (0.12 + 0.1 * v)
		"dunk": return "mate: %d de 100" % int(round(100.0 * v))
		"jump": return "salto: %d de 100" % int(round(100.0 * v))
		"strength": return "fuerza en choques: %d de 100" % int(round(100.0 * v))
	return ""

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
		"switch": [KEY_Q], "pause": [KEY_ESCAPE, KEY_P], "power": [KEY_E, KEY_F],
	}
	var pads := {"shoot": JOY_BUTTON_A, "pass": JOY_BUTTON_B, "action": JOY_BUTTON_X,
		"sprint": JOY_BUTTON_RIGHT_SHOULDER, "switch": JOY_BUTTON_LEFT_SHOULDER, "pause": JOY_BUTTON_START, "power": JOY_BUTTON_Y}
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

func challenge(id: String) -> Dictionary:
	for c in career_doc.get("challenges", []):
		if c["id"] == id:
			return c
	return {}

func drill_def(id: String) -> Dictionary:
	for d in drills_doc.get("list", []):
		if d["id"] == id:
			return d
	return {}


## Las fuentes de la interfaz (Anton y Barlow) no traen flechas ni símbolos
## (→ ↶ ✓ ✗ 🔒…). Se les añade de respaldo un recorte de DejaVu Sans Bold y de
## FreeSerif con solo esos caracteres. load() comparte el recurso en caché, así
## que basta con hacerlo una vez aquí, antes de que se cree la interfaz; las
## fuentes se guardan en ui_fonts para que la caché no las suelte y las recargue
## sin respaldo.
const UI_FONTS := ["res://assets/fonts/Anton-Regular.ttf",
	"res://assets/fonts/BarlowCondensed-Bold.ttf",
	"res://assets/fonts/BarlowCondensed-SemiBold.ttf"]
const SYMBOL_FONTS := ["res://assets/fonts/DejaVuSans-Bold-simbolos.ttf",
	"res://assets/fonts/FreeSerif-simbolos.ttf"]


var ui_fonts: Array[Font] = []


var dribbles_doc := {}

## (v0.16) Ritmo del partido (data/rules.json -> "pace"): velocidades, aceleración, pausas.
func pace(key: String, def: float) -> float:
	return float(rules.get("pace", {}).get(key, def))

## Definición de un regate (data/dribbles.json).
func drib(id: String) -> Dictionary:
	return dribbles_doc.get("moves", {}).get(id, {})


func _font_fallbacks() -> void:
	var extra: Array[Font] = []
	for path in SYMBOL_FONTS:
		var f := load(path) as Font
		if f:
			extra.append(f)
	for path in UI_FONTS:
		var f := load(path) as Font
		if f:
			f.fallbacks = extra
			ui_fonts.append(f)

## (v0.15) Cancha por id (si no existe, Block 7). Todas comparten medidas: solo cambia el escenario.
func court_def(id: String) -> Dictionary:
	var cs: Dictionary = courts.get("courts", {})
	return cs.get(id, cs.get("block7", {}))

func court_ids() -> Array:
	return courts.get("order", ["block7"])


## (Reborn) estilo de movimiento del personaje: {id, name, desc} (id vacío si no tiene)
func style_of(cid: String) -> Dictionary:
	var sid := str(chars.get(cid, {}).get("style", ""))
	var st: Dictionary = styles.get(sid, {})
	return {"id": sid, "name": str(st.get("name", sid)), "desc": str(st.get("desc", ""))}


## (Reborn) formas de tiro (data/moves.json → shots), en orden de nivel
func shot_forms() -> Array:
	return moves.get("shots", [])

func shot_form(id: String) -> Dictionary:
	for f in shot_forms():
		if str(f["id"]) == id:
			return f
	return shot_forms()[0] if not shot_forms().is_empty() else {"id": "base", "anim": "shoot", "tempo": 1.0, "contest": 1.0, "prob": 1.0, "level": 1}
