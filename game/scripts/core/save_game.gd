## Guardado local con versión de esquema. Si el archivo está roto se aparta como save.corrupt.json y se
## empieza con valores por defecto. NO es a prueba de manipulación: es un archivo JSON en user://.
extends Node

const SCHEMA := 5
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
			"points": 0, "assists": 0, "rebounds": 0, "steals": 0, "blocks": 0, "fgm": 0, "fga": 0,
			"mvp": 0, "turnovers": 0, "tpm": 0, "dunks": 0},     # (v0.14)
		"selected": "kai",
		# (v0.13) se empieza solo con KAI; el resto se ficha (FICHAR) con monedas o gemas
		"unlocked": (Db.economy.get("start", {}).get("unlocked", ["kai"]) as Array).duplicate(),
		"coins": int(Db.economy.get("start", {}).get("coins", 0)),
		"gems": int(Db.economy.get("start", {}).get("gems", 0)),           # (v0.13) solo se ganan jugando
		"bag": (Db.economy.get("start", {}).get("bag", {}) as Dictionary).duplicate(),   # objetos: bebidas y balones
		"grades": {},          # (v0.13) personaje -> grado 0..3 (C, B, A, S)
		"login": {"day": "", "index": 0},   # (v0.13) premio por entrar: último día recogido y paso del ciclo
		"skills": {},          # id -> {"level": n}  (solo las desbloqueadas)
		"loadout": {},         # personaje -> [ids de habilidades equipadas]
		"cosmetic": {},        # (v0.9) personaje -> id de la habilidad estética elegida ("" = celebración normal)
		"char_xp": {},         # personaje -> {"level": n, "xp": n}
		"settings": {
			"joystick": "floating", "deadzone": 0.15, "ui_scale": 1.0, "opacity": 0.85, "button_size": 1.0,
			"shake": true, "quality": "medium", "difficulty": "normal", "minutes": 3, "target": 21,
			"sfx": 0.8, "crowd": true, "meter": true,      # (v0.14) medidor visible: soltar a tiempo importa
			"control": "single", "format": 3,
			"drib_wheel": "training",    # (v0.5) rueda de regates junto al joystick: always | training | never
			"guard_arc": true,           # (v0.7) arco de defensa delante del rival que marcas
			"lefty": false,              # (v0.14) zurdo: joystick a la derecha y botones a la izquierda
			"stick_sens": 1.0,           # (v0.14) sensibilidad del joystick (más = menos recorrido para correr)
			"vibration": true,           # (v0.14) vibración en mates, tapones y robos (solo donde el sistema la permite)
			"court": "block7",           # (v0.15) cancha de los partidos rápidos (data/courts.json)
			"camera": "normal",          # (v0.15) distancia de la cámara: near | normal | far
			"fx": "normal"               # (v0.15) intensidad de los efectos de jugada: low | normal | high
		},
		"training": {"makes": 0, "attempts": 0, "perfects": 0},
		# v0.4 (esquema 3)
		"owned": [],           # prendas compradas o ganadas (las «base» se tienen siempre)
		"outfits": {},         # personaje -> {ranura: "base"|"alt"}
		"talents": {},         # personaje -> {id de talento: rango}
		"career": {},          # id de desafío -> {"done": bool, "best": n, "tries": n}
		"drills": {},          # id de ejercicio -> {"done": bool, "tries": n}
		"granted": [],         # recompensas ya entregadas (clave única): no se repiten
		# v0.11 (esquema 3, campos nuevos con valor por defecto)
		"stats": {},           # contadores de toda tu historia (logros): pts, dunks, alleys, moves...
		"missions": {"day": "", "list": [], "progress": {}, "claimed": []},   # misiones del día
		"achievements": {}     # id de logro -> niveles ya recogidos (0-3)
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

## (v0.14) Claves de los controles (las que «RESTAURAR CONTROLES» devuelve a su valor de fábrica).
const CONTROL_KEYS := ["joystick", "deadzone", "ui_scale", "button_size", "opacity", "meter", "drib_wheel", "guard_arc",
	"lefty", "stick_sens", "vibration", "control"]

func reset_controls() -> void:
	var d: Dictionary = defaults()["settings"]
	for k in CONTROL_KEYS:
		data["settings"][k] = d[k]
	data = _sanitize(data)
	save_game()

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
	# schema 2 -> 3: vestuario, talentos, carrera y ejercicios. No se toca nada de lo anterior
	# (habilidades, monedas, niveles): _merge añade los campos nuevos vacíos.
	if int(d.get("schema", 2)) < 3:
		d["schema"] = 3
	# schema 3 -> 4 (v0.13): gemas, objetos, grados y premio diario. Quien ya jugaba conserva a todos sus
	# personajes (antes venían todos desbloqueados) y empieza con las gemas y objetos de inicio.
	if int(d.get("schema", 3)) < 4:
		if not d.has("unlocked"):
			d["unlocked"] = ["kai", "nova", "ghost", "brick", "rocco"]
		d["schema"] = 4
	# schema 4 -> 5 (v0.14): mantener pulsado ya no da un tiro «bien», así que el medidor se enciende una vez
	# (se puede volver a apagar en AJUSTES). Las estadísticas nuevas del perfil se rellenan a 0 solas.
	if int(d.get("schema", 4)) < 5:
		if d.has("settings") and d["settings"] is Dictionary:
			d["settings"]["meter"] = true
		d["schema"] = 5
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
	s["stick_sens"] = clampf(float(s.get("stick_sens", 1.0)), 0.6, 1.6)     # (v0.14)
	s["lefty"] = bool(s.get("lefty", false))
	s["vibration"] = bool(s.get("vibration", true))
	s["button_size"] = clampf(float(s["button_size"]), 0.7, 1.5)
	s["sfx"] = clampf(float(s["sfx"]), 0.0, 1.0)
	s["minutes"] = clampi(int(s["minutes"]), 1, 10)
	s["target"] = clampi(int(s["target"]), 7, 33)
	s["guard_arc"] = bool(s.get("guard_arc", true))
	if not s["drib_wheel"] in ["always", "training", "never"]:
		s["drib_wheel"] = "training"
	if not s["joystick"] in ["floating", "fixed"]:
		s["joystick"] = "floating"
	if not s["quality"] in ["low", "medium", "high"]:
		s["quality"] = "medium"
	if not s["difficulty"] in ["easy", "normal", "hard"]:
		s["difficulty"] = "normal"
	if not s["control"] in ["single", "team"]:
		s["control"] = "single"
	s["format"] = clampi(int(s["format"]), 1, 3)
	if not Db.court_ids().has(str(s.get("court", ""))):
		s["court"] = "block7"
	if not str(s.get("camera", "")) in ["near", "normal", "far"]:
		s["camera"] = "normal"
	if not str(s.get("fx", "")) in ["low", "normal", "high"]:
		s["fx"] = "normal"
	d["coins"] = maxi(0, int(d["coins"]))
	d["gems"] = maxi(0, int(d["gems"])) if _is_num(d.get("gems")) else 0
	if not (d.get("bag") is Dictionary):
		d["bag"] = {}
	for k in d["bag"].keys():
		if not Db.economy.get("items", {}).has(k) or not _is_num(d["bag"][k]):
			d["bag"].erase(k)
		else:
			d["bag"][k] = maxi(0, int(d["bag"][k]))
	if not (d.get("grades") is Dictionary):
		d["grades"] = {}
	for k in d["grades"].keys():
		d["grades"][k] = clampi(int(d["grades"][k]) if _is_num(d["grades"][k]) else 0, 0, 3)
	var lg = d.get("login")
	if not (lg is Dictionary) or not _is_num(lg.get("index", 0)):
		d["login"] = {"day": "", "index": 0}
	if not d.has("cosmetic"):
		d["cosmetic"] = {}
	for k in ["skills", "loadout", "cosmetic", "char_xp", "outfits", "talents", "career", "drills", "stats", "achievements"]:
		if not (d[k] is Dictionary):
			d[k] = {}
	for k in ["owned", "granted"]:
		if not (d[k] is Array):
			d[k] = []
	var ms = d.get("missions")
	if not (ms is Dictionary) or not (ms.get("list") is Array) or not (ms.get("progress") is Dictionary) or not (ms.get("claimed") is Array):
		d["missions"] = {"day": "", "list": [], "progress": {}, "claimed": []}
	for k in d["stats"].keys():
		d["stats"][k] = maxi(0, int(d["stats"][k])) if _is_num(d["stats"][k]) else 0
	for k in d["achievements"].keys():
		d["achievements"][k] = clampi(int(d["achievements"][k]) if _is_num(d["achievements"][k]) else 0, 0, 3)
	var p: Dictionary = d["profile"]
	for k in p.keys():
		if k != "name":
			p[k] = maxi(0, int(p[k]))
	p["level"] = maxi(1, int(p["level"]))
	if not (d["unlocked"] is Array) or (d["unlocked"] as Array).is_empty():
		d["unlocked"] = ["kai"]
	if not str(d["selected"]) in d["unlocked"]:
		d["selected"] = "kai"
	return d

## Experiencia: nivel n requiere 400 + 150*(n-1) XP acumulables desde el anterior.
## (v0.13) Cada nivel de cuenta da gemas y libera los niveles de personaje que esperaban.
func add_xp(amount: int) -> Dictionary:
	var p: Dictionary = data["profile"]
	var before: int = p["level"]
	p["xp"] = int(p["xp"]) + amount
	while p["xp"] >= xp_for_next(p["level"]):
		p["xp"] -= xp_for_next(p["level"])
		p["level"] += 1
	if int(p["level"]) > before:
		data["gems"] = int(data["gems"]) + (int(p["level"]) - before) * int(Db.economy.get("gems_rewards", {}).get("account_level", 0))
		for cid in data["char_xp"].keys():
			add_char_xp(cid, 0)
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
			if Db.skills.has(id) and pos in Db.skills[id]["positions"] and skill_unlocked(id) and not id in out \
					and Db.skills[id]["activation"] != "estetica":
				out.append(id)
	else:  # por defecto: las desbloqueadas de su posición
		for id in Db.skill_ids_for(pos):
			if skill_unlocked(id) and Db.skills[id]["positions"][0] == pos and Db.skills[id]["activation"] != "estetica":
				out.append(id)
	return out.slice(0, int(Db.skills_doc.get("slots", 2)))

## (v0.9) Habilidad estética (celebración) elegida para un personaje; "" = la normal.
func cosmetic(cid: String) -> String:
	var id := str(data.get("cosmetic", {}).get(cid, ""))
	if Db.skills.has(id) and skill_unlocked(id) and Db.skills[id]["activation"] == "estetica":
		return id
	return ""

func set_cosmetic(cid: String, id: String) -> void:
	data["cosmetic"][cid] = id
	save_game()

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
	# (v0.13) como en la referencia: el nivel de un personaje no puede pasar del nivel de cuenta (la XP
	# sobrante se guarda y sube en cuanto sube la cuenta, ver add_xp)
	while int(e["level"]) < mini(10, char_level_cap()) and int(e["xp"]) >= 300 + 100 * (int(e["level"]) - 1):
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

# ------------------------------------------------------------------ vestuario (v0.4)

func owns(item: String) -> bool:
	if not Db.items.has(item):
		return false
	return Db.items[item]["var"] == "base" or item in data["owned"]

## Comprar una prenda. Idempotente: si ya la tienes no cobra nada y devuelve false.
func buy_item(item: String) -> bool:
	if not Db.items.has(item) or owns(item):
		return false
	var price := int(Db.items[item].get("price", 0))
	if int(data["coins"]) < price:
		return false
	data["coins"] = int(data["coins"]) - price
	data["owned"].append(item)
	save_game()
	return true

func outfit(cid: String) -> Dictionary:
	var out := {}
	var o = data["outfits"].get(cid, {})
	for slot in Db.wardrobe.get("order", []):
		var v: String = str(o.get(slot, "base")) if o is Dictionary else "base"
		out[slot] = v if owns(Db.item_id(cid, slot, v)) else "base"
	return out

func equip_item(item: String) -> bool:
	if not owns(item):
		return false
	var it: Dictionary = Db.items[item]
	var o: Dictionary = outfit(it["cid"])
	o[it["slot"]] = it["var"]
	data["outfits"][it["cid"]] = o
	save_game()
	return true

# ------------------------------------------------------------------ talentos (v0.4)

func talent_points(cid: String) -> int:
	var n := 0
	for lv in Db.talents_doc.get("points_at_levels", []):
		if char_level(cid) >= int(lv):
			n += 1
	return n

func talent_rank(cid: String, tid: String) -> int:
	var t = data["talents"].get(cid, {})
	return int(t.get(tid, 0)) if t is Dictionary else 0

func talent_spent(cid: String) -> int:
	var n := 0
	var t = data["talents"].get(cid, {})
	if t is Dictionary:
		for k in t.keys():
			n += int(t[k])
	return n

func can_add_talent(cid: String, tid: String) -> bool:
	return not Db.talent(cid, tid).is_empty() and talent_spent(cid) < talent_points(cid) \
		and talent_rank(cid, tid) < int(Db.talents_doc.get("max_rank", 2))

func add_talent(cid: String, tid: String) -> bool:
	if not can_add_talent(cid, tid):
		return false
	var t = data["talents"].get(cid, {})
	if not (t is Dictionary):
		t = {}
	t[tid] = int(t.get(tid, 0)) + 1
	data["talents"][cid] = t
	save_game()
	return true

func reset_talents(cid: String) -> void:
	data["talents"][cid] = {}
	save_game()

## Suma de atributos por talentos (0..100), con los límites de equilibrio: +cap por atributo y máximo 99.
func talent_bonus(cid: String) -> Dictionary:
	var out := {}
	var cap := int(Db.talents_doc.get("cap_per_attr", 4))
	for t in Db.talents_for(cid):
		var r := mini(talent_rank(cid, t["id"]), int(Db.talents_doc.get("max_rank", 2)))
		for k in t["per_rank"].keys():
			out[k] = int(out.get(k, 0)) + int(t["per_rank"][k]) * r
	for k in out.keys():
		var base := int(Db.chars[cid]["attr"].get(k, 50))
		out[k] = clampi(int(out[k]), 0, mini(cap, 99 - base))
	return out

# ------------------------------------------------------------------ recompensas sin duplicados (v0.4)

## Nivel de cuenta: +5 % de monedas por nivel por encima del 1, como mucho +25 %.
func coin_bonus() -> float:
	return minf(0.25, 0.05 * float(int(data["profile"]["level"]) - 1))

func was_granted(key: String) -> bool:
	return key in data["granted"]

## Entrega una recompensa una sola vez por clave (desafío, ejercicio o partido concreto). Si la clave ya
## está registrada no entrega nada. rewards: {coins, xp, char: cid, char_xp, items: [...]}
func grant(key: String, rewards: Dictionary) -> Dictionary:
	if was_granted(key):
		return {"granted": false}
	data["granted"].append(key)
	# los partidos sueltos solo se recuerdan un rato (los desafíos y ejercicios, siempre)
	var matches := 0
	for k in data["granted"]:
		if str(k).begins_with("match:"):
			matches += 1
	if matches > 40:
		for i in data["granted"].size():
			if str(data["granted"][i]).begins_with("match:"):
				data["granted"].remove_at(i)
				break
	var out := {"granted": true, "coins": int(rewards.get("coins", 0)), "items": [], "gems": int(rewards.get("gems", 0))}
	data["coins"] = int(data["coins"]) + out["coins"]
	data["gems"] = int(data["gems"]) + out["gems"]
	for k in rewards.get("bag", {}).keys():
		add_bag(str(k), int(rewards["bag"][k]))
	for it in rewards.get("items", []):
		if Db.items.has(it) and not owns(it):
			data["owned"].append(it)
			out["items"].append(it)
	if int(rewards.get("xp", 0)) > 0:
		out["account"] = add_xp(int(rewards["xp"]))
	if rewards.has("char") and int(rewards.get("char_xp", 0)) > 0:
		out["char"] = add_char_xp(str(rewards["char"]), int(rewards["char_xp"]))
	save_game()
	return out

# ------------------------------------------------------------------ (v0.13) gemas, fichajes, grados, objetos
# Estructura inspirada en Dunk Nation 3X3; números propios en data/economy.json. Economía LOCAL: no hay pagos
# con dinero real y todo se puede manipular editando el guardado.

func gems() -> int:
	return int(data.get("gems", 0))

func add_gems(n: int) -> void:
	data["gems"] = maxi(0, gems() + n)
	save_game()

func is_unlocked(cid: String) -> bool:
	return cid in data["unlocked"]

## Precio de fichaje: {"coins": n, "gems": n}.
func sign_price(cid: String) -> Dictionary:
	var s: Dictionary = Db.economy.get("sign", {})
	return s.get(cid, {"coins": 3500, "gems": 120})

## Fichar con "coins" o "gems". Idempotente: si ya está fichado no cobra nada y devuelve false.
func sign_char(cid: String, currency: String) -> bool:
	if not Db.chars.has(cid) or is_unlocked(cid) or not currency in ["coins", "gems"]:
		return false
	var price := int(sign_price(cid).get(currency, 999999))
	if int(data[currency]) < price:
		return false
	data[currency] = int(data[currency]) - price
	data["unlocked"].append(cid)
	for k in Db.economy.get("sign", {}).get("gift", {}).keys():
		add_bag(k, int(Db.economy["sign"]["gift"][k]), false)
	save_game()
	return true

func bag_count(item: String) -> int:
	return int(data["bag"].get(item, 0))

func add_bag(item: String, n: int, save := true) -> void:
	if not Db.economy.get("items", {}).has(item):
		return
	data["bag"][item] = maxi(0, bag_count(item) + n)
	if save:
		save_game()

## Usar una bebida en un personaje: suma su XP (respeta el tope del nivel de cuenta).
func use_drink(item: String, cid: String) -> Dictionary:
	var it: Dictionary = Db.economy.get("items", {}).get(item, {})
	if not it.has("char_xp") or bag_count(item) <= 0 or not is_unlocked(cid):
		return {}
	if char_level(cid) >= mini(10, char_level_cap()):
		return {}
	data["bag"][item] = bag_count(item) - 1
	return add_char_xp(cid, int(it["char_xp"]))

## Tope del nivel de personaje: el nivel de cuenta (como en la referencia, el «nivel de equipo»).
func char_level_cap() -> int:
	return maxi(1, int(data["profile"]["level"]))

func grade(cid: String) -> int:
	return clampi(int(data["grades"].get(cid, 0)), 0, 3)

func grade_name(cid: String) -> String:
	return str(Db.economy.get("grades", {}).get("names", ["C", "B", "A", "S"])[grade(cid)])

## Qué falta para entrenar al siguiente grado: {"ok": bool, "level", "balls", "coins", "why"}.
func train_need(cid: String) -> Dictionary:
	var g := grade(cid)
	var G: Dictionary = Db.economy.get("grades", {})
	if g >= 3:
		return {"ok": false, "why": "grado máximo"}
	var lv := int(G["need_level"][g + 1])
	var balls := int(G["balls"][g + 1])
	var coins := int(G["coins"][g + 1])
	var why := ""
	if not is_unlocked(cid):
		why = "sin fichar"
	elif char_level(cid) < lv:
		why = "necesita nivel %d" % lv
	elif bag_count("ball") < balls:
		why = "faltan balones (%d/%d)" % [bag_count("ball"), balls]
	elif int(data["coins"]) < coins:
		why = "faltan monedas"
	return {"ok": why == "", "level": lv, "balls": balls, "coins": coins, "why": why}

func train_grade(cid: String) -> bool:
	var n := train_need(cid)
	if not n["ok"]:
		return false
	data["bag"]["ball"] = bag_count("ball") - int(n["balls"])
	data["coins"] = int(data["coins"]) - int(n["coins"])
	data["grades"][cid] = grade(cid) + 1
	save_game()
	return true

## Suma por grado a todos los atributos (nunca más de 99).
func grade_bonus(cid: String) -> Dictionary:
	var b := int(Db.economy.get("grades", {}).get("bonus", [0, 1, 2, 4])[grade(cid)])
	var out := {}
	if b <= 0 or not Db.chars.has(cid):
		return out
	for k in Db.chars[cid]["attr"].keys():
		out[k] = clampi(b, 0, 99 - int(Db.chars[cid]["attr"][k]))
	return out

## Talentos + grado: lo que se suma a los atributos del humano en el partido.
func attr_bonus(cid: String) -> Dictionary:
	var out := talent_bonus(cid)
	var g := grade_bonus(cid)
	for k in g.keys():
		var base := int(Db.chars[cid]["attr"].get(k, 50))
		out[k] = clampi(int(out.get(k, 0)) + int(g[k]), 0, 99 - base)
	return out

## Tienda: comprar un objeto con "coins" o "gems".
func shop_buy(item: String, currency: String) -> bool:
	var it: Dictionary = Db.economy.get("items", {}).get(item, {})
	var key := "shop_" + currency
	if not it.has(key) or not currency in ["coins", "gems"] or int(data[currency]) < int(it[key]):
		return false
	data[currency] = int(data[currency]) - int(it[key])
	add_bag(item, 1, false)
	save_game()
	return true

## Cambiar gemas por monedas (bloques fijos). Devuelve false si no hay gemas suficientes.
func exchange_gems() -> bool:
	var ex: Dictionary = Db.economy.get("exchange", {})
	if gems() < int(ex.get("gems", 10)):
		return false
	data["gems"] = gems() - int(ex.get("gems", 10))
	data["coins"] = int(data["coins"]) + int(ex.get("coins", 500))
	save_game()
	return true

## Premio por entrar: {"can": bool, "index": paso del ciclo (0-6), "reward": {...}}. today = "AAAA-MM-DD".
func login_state(today := "") -> Dictionary:
	if today == "":
		today = Time.get_date_string_from_system()
	var days: Array = Db.economy.get("login", {}).get("days", [])
	var lg: Dictionary = data["login"]
	var idx := int(lg.get("index", 0)) % maxi(1, days.size())
	return {"can": str(lg.get("day", "")) != today and not days.is_empty(), "index": idx,
		"reward": days[idx] if not days.is_empty() else {}, "days": days}

func claim_login(today := "") -> Dictionary:
	if today == "":
		today = Time.get_date_string_from_system()
	var st := login_state(today)
	if not st["can"]:
		return {"granted": false}
	var r: Dictionary = st["reward"]
	data["login"] = {"day": today, "index": (int(st["index"]) + 1) % maxi(1, (st["days"] as Array).size())}
	data["coins"] = int(data["coins"]) + int(r.get("coins", 0))
	data["gems"] = gems() + int(r.get("gems", 0))
	for k in r.get("bag", {}).keys():
		add_bag(str(k), int(r["bag"][k]), false)
	save_game()
	return {"granted": true, "reward": r, "index": st["index"]}
