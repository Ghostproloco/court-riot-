## Guardado local con versión de esquema. Si el archivo está roto se aparta como save.corrupt.json y se
## empieza con valores por defecto. NO es a prueba de manipulación: es un archivo JSON en user://.
extends Node

const SCHEMA := 2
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
		"unlocked": ["kai", "nova", "ghost", "brick", "rocco"],
		"coins": 0,
		"skills": {},          # id -> {"level": n}  (solo las desbloqueadas)
		"loadout": {},         # personaje -> [ids de habilidades equipadas]
		"char_xp": {},         # personaje -> {"level": n, "xp": n}
		"settings": {
			"joystick": "floating", "deadzone": 0.15, "ui_scale": 1.0, "opacity": 0.85, "button_size": 1.0,
			"shake": true, "quality": "medium", "difficulty": "normal", "minutes": 3, "target": 21,
			"sfx": 0.8, "crowd": true, "meter": false,
			"control": "single", "format": 3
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
	# schema 1 -> 2: posiciones nuevas (GHOST, BRICK), monedas, habilidades, equipamiento y nivel de personaje.
	# Lo que falta lo rellena _merge con los valores por defecto; aquí solo se arregla lo que cambia de sentido.
	if int(d.get("schema", 1)) < 2:
		var un = d.get("unlocked", [])
		if un is Array:
			for c in ["ghost", "brick"]:
				if not c in un:
					un.append(c)
		d["schema"] = 2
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
	if not s["control"] in ["single", "team"]:
		s["control"] = "single"
	s["format"] = clampi(int(s["format"]), 1, 3)
	d["coins"] = maxi(0, int(d["coins"]))
	for k in ["skills", "loadout", "char_xp"]:
		if not (d[k] is Dictionary):
			d[k] = {}
	var p: Dictionary = d["profile"]
	for k in p.keys():
		if k != "name":
			p[k] = maxi(0, int(p[k]))
	p["level"] = maxi(1, int(p["level"]))
	if not (d["unlocked"] is Array):
		d["unlocked"] = ["kai", "nova", "ghost", "brick", "rocco"]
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

# ------------------------------------------------------------------ habilidades y monedas (economía LOCAL de prueba)
# Todo esto vive en el guardado del dispositivo: se puede manipular. No vale para nada competitivo ni online.

func skill_level(id: String) -> int:
	var e = data["skills"].get(id)
	if e is Dictionary:
		return clampi(int(e.get("level", 1)), 1, int(Db.skills_doc.get("max_level", 3)))
	return 1 if int(Db.skills[id].get("unlock", 0)) == 0 else 0

func skill_unlocked(id: String) -> bool:
	return skill_level(id) > 0

func buy_skill(id: String) -> bool:
	var price := int(Db.skills[id].get("unlock", 0))
	if skill_unlocked(id) or int(data["coins"]) < price:
		return false
	data["coins"] = int(data["coins"]) - price
	data["skills"][id] = {"level": 1}
	save_game()
	return true

func upgrade_cost(id: String) -> int:
	var lv := skill_level(id)
	var costs: Array = Db.skills_doc.get("upgrade_cost", [0, 150, 300])
	if lv <= 0 or lv >= costs.size():
		return -1
	return int(costs[lv])

func upgrade_skill(id: String) -> bool:
	var c := upgrade_cost(id)
	if c < 0 or int(data["coins"]) < c:
		return false
	data["coins"] = int(data["coins"]) - c
	data["skills"][id] = {"level": skill_level(id) + 1}
	save_game()
	return true

## Habilidades equipadas de un personaje (solo las desbloqueadas y compatibles con su posición).
func loadout(cid: String) -> Array:
	var pos := Db.position_of(cid)
	var out := []
	var lo = data["loadout"].get(cid)
	if lo is Array:
		for id in lo:
			if Db.skills.has(id) and pos in Db.skills[id]["positions"] and skill_unlocked(id) and not id in out:
				out.append(id)
	else:  # por defecto: las desbloqueadas de su posición
		for id in Db.skill_ids_for(pos):
			if skill_unlocked(id) and Db.skills[id]["positions"][0] == pos:
				out.append(id)
	return out.slice(0, int(Db.skills_doc.get("slots", 2)))

func set_loadout(cid: String, ids: Array) -> void:
	data["loadout"][cid] = ids.slice(0, int(Db.skills_doc.get("slots", 2)))
	save_game()

func add_coins(n: int) -> void:
	data["coins"] = maxi(0, int(data["coins"]) + n)
	save_game()

## Nivel de personaje: sube jugando con él. 300 + 100·(n-1) XP por nivel, máximo 10.
func add_char_xp(cid: String, amount: int) -> Dictionary:
	var e = data["char_xp"].get(cid)
	if not (e is Dictionary):
		e = {"level": 1, "xp": 0}
	var before: int = int(e["level"])
	e["xp"] = int(e["xp"]) + amount
	while int(e["level"]) < 10 and int(e["xp"]) >= 300 + 100 * (int(e["level"]) - 1):
		e["xp"] = int(e["xp"]) - (300 + 100 * (int(e["level"]) - 1))
		e["level"] = int(e["level"]) + 1
	data["char_xp"][cid] = e
	save_game()
	return {"level_before": before, "level": e["level"], "xp": e["xp"]}

func char_level(cid: String) -> int:
	var e = data["char_xp"].get(cid)
	return int(e["level"]) if e is Dictionary else 1

func xp_for_next(level: int) -> int:
	return 400 + 150 * (level - 1)
