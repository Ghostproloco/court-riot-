## Pruebas de PROJECT REBORN (v0.25-v0.26): proporciones de los 9 modelos (validación anatómica con referencias
## humanas), estilos de movimiento por personaje y que los estilos no cambien los tiempos de los eventos.
extends Node

var h

func run(host) -> void:
	h = host
	print("== Reborn: proporciones de los modelos")
	test_proportions()
	print("== Reborn: estilos de movimiento")
	test_styles()
	print("== Reborn: los estilos no cambian los tiempos del juego")
	test_event_timing()
	print("== Reborn C2: formas de tiro por nivel")
	test_shot_forms_data()
	test_shot_form_unlock()
	test_shot_form_match()
	print("== Reborn C2: caída de «tobillos rotos» (grado 3)")
	await test_ankle_fall()

func _rest(skel: Skeleton3D, b: String) -> Vector3:
	var i := skel.find_bone(b)
	return skel.get_bone_global_rest(i).origin if i >= 0 else Vector3.ZERO

func test_proportions() -> void:
	for cid in Db.char_ids(true):
		var ps: PackedScene = load("res://assets/characters/%s.glb" % cid)
		if ps == null:
			h.ok(false, "%s: modelo cargado" % cid)
			continue
		var n := ps.instantiate()
		var sk: Array = n.find_children("*", "Skeleton3D", true, false)
		if sk.is_empty():
			h.ok(false, "%s: tiene esqueleto" % cid)
			n.free()
			continue
		var s: Skeleton3D = sk[0]
		var H := float(Db.chars[cid]["height"])
		var up := _rest(s, "RightUpperArm").distance_to(_rest(s, "RightLowerArm"))
		var fo := _rest(s, "RightLowerArm").distance_to(_rest(s, "RightHand"))
		var th := _rest(s, "RightUpperLeg").distance_to(_rest(s, "RightLowerLeg"))
		var sh := _rest(s, "RightLowerLeg").distance_to(_rest(s, "RightFoot"))
		# antes de Reborn el antebrazo era más largo que el brazo (1,13) y el muslo más corto que la pierna
		h.ok(fo / up > 0.72 and fo / up < 0.92, "%s: antebrazo/brazo %.2f (humano ~0,8)" % [cid, fo / up])
		h.ok(up / H > 0.155 and up / H < 0.19, "%s: brazo %.3f H" % [cid, up / H])
		h.ok(th / H > 0.23 and th / H < 0.265, "%s: muslo %.3f H" % [cid, th / H])
		h.ok(absf(th - sh) / H < 0.02, "%s: muslo y pierna parecidos (%.3f / %.3f H)" % [cid, th / H, sh / H])
		n.free()

func test_styles() -> void:
	var seen := {}
	for cid in Db.char_ids(true):
		var st := Db.style_of(cid)
		h.ok(st["id"] != "" and Db.styles.has(st["id"]), "%s: estilo válido (%s)" % [cid, st["id"]])
		h.ok(st["desc"] != "", "%s: el estilo tiene descripción" % cid)
		seen[st["id"]] = true
	h.ok(seen.size() >= 6, "al menos 6 estilos distintos en uso (%d)" % seen.size())
	for sid in ["TECHNICIAN", "SHOWMAN", "SNIPER", "ACROBAT", "POWER", "GUARDIAN", "FLOW"]:
		h.ok(Db.styles.has(sid), "existe el estilo %s" % sid)

func test_event_timing() -> void:
	var ids: Array = Db.char_ids(true)
	var ref: Dictionary = Db.anims.get(ids[0], {}).get("anims", {})
	var bad := []
	for cid in ids:
		var a: Dictionary = Db.anims.get(cid, {}).get("anims", {})
		for nm in ["shoot", "layup", "dunk", "crossover", "spin", "steal", "block", "pass"]:
			if not ref.has(nm) or not a.has(nm):
				continue
			if absf(float(a[nm]["length"]) - float(ref[nm]["length"])) > 0.001 or str(a[nm]["events"]) != str(ref[nm]["events"]):
				bad.append("%s/%s" % [cid, nm])
	h.ok(bad.is_empty(), "mismos tiempos de eventos en los 9 %s" % ("" if bad.is_empty() else str(bad)))

# ------------------------------------------------------------------ (C2) formas de tiro

func test_shot_forms_data() -> void:
	var forms: Array = Db.shot_forms()
	h.ok(forms.size() >= 3, "hay %d formas de tiro (mínimo 3)" % forms.size())
	h.ok(str(forms[0]["id"]) == "base" and int(forms[0]["level"]) == 1, "la primera forma es la de serie y está en el nivel 1")
	var ids := {}
	for f in forms:
		ids[str(f["id"])] = true
	h.ok(ids.size() == forms.size(), "ids de formas de tiro sin repetir")
	var bad := []
	for cid in Db.char_ids(true):
		var a: Dictionary = Db.anims.get(cid, {}).get("anims", {})
		for f in forms:
			var nm := str(f["anim"])
			if not a.has(nm):
				bad.append("%s:%s falta" % [cid, nm])
			elif str(a[nm]["events"]) != str(a["shoot"]["events"]) or absf(float(a[nm]["length"]) - float(a["shoot"]["length"])) > 0.001:
				bad.append("%s:%s tiempos" % [cid, nm])
	h.ok(bad.is_empty(), "las animaciones de cada forma existen en los 9 con los tiempos del tiro %s" % str(bad.slice(0, 4)))
	var dk_bad := []
	for k in Db.moves.get("dunks", []):
		if not Db.anims.get("kai", {}).get("anims", {}).has(str(k["anim"])):
			dk_bad.append(str(k["anim"]))
		if k.has("skill") and not Db.skills.has(str(k["skill"])):
			dk_bad.append(str(k["skill"]))
	h.ok(Db.moves.get("dunks", []).size() >= 6 and dk_bad.is_empty(), "catálogo de mates con animaciones y habilidades reales %s" % str(dk_bad))

func test_shot_form_unlock() -> void:
	var bk = Save.data.duplicate(true)
	# un guardado de antes de v0.27 (sin «shot_form») se completa solo
	Save.data = Save._sanitize(Save._merge(Save.defaults(), {"coins": 5}))
	h.ok(Save.data.get("shot_form") is Dictionary, "guardado antiguo: se crea «shot_form» al cargar")
	h.ok(Save.shot_form("kai") == "base", "nivel 1: forma de serie")
	h.ok(not Save.set_shot_form("kai", "quick"), "nivel 1: RÁPIDO bloqueado")
	Save.data["char_xp"]["kai"] = {"level": 3, "xp": 0}
	h.ok(Save.set_shot_form("kai", "quick") and Save.shot_form("kai") == "quick", "nivel 3: RÁPIDO se equipa")
	h.ok(not Save.set_shot_form("kai", "high"), "nivel 3: ALTO sigue bloqueado")
	h.ok(Save.shot_form("rocco") == "base", "la forma es por personaje (ROCCO sigue con la de serie)")
	Save.data["char_xp"]["kai"] = {"level": 5, "xp": 0}
	h.ok(Save.set_shot_form("kai", "high") and Save.shot_form("kai") == "high", "nivel 5: ALTO se equipa")
	Save.data["shot_form"]["kai"] = "nada"
	h.ok(Save.shot_form("kai") == "base", "una forma que no existe vuelve a la de serie")
	Save.data["shot_form"]["kai"] = "high"
	Save.data["char_xp"]["kai"] = {"level": 2, "xp": 0}
	h.ok(Save.shot_form("kai") == "base", "si el nivel no llega (guardado tocado), se juega con la de serie")
	Save.data = bk

## Tirador a 6 m del aro con un defensor quieto delante: compara presión, ritmo y animación de cada forma.
func _shot_case(form: String) -> Dictionary:
	VInput.clear()
	var m: Match = h._hm({"format": 1, "human": "kai", "seed": 5, "drive_input": true, "no_ai_skills": true, "no_skills": true, "shot_form": form})
	m.phase = "live"
	m.rules.need_clear = false
	var p = m.controlled
	var rv = m.teams[1][0]
	rv.frozen = true
	var rim := Court.rim() * Vector3(1, 0, 1)
	var dir := Vector3(0, 0, 1)
	p.position = rim + dir * 6.0
	p.vel = Vector3.ZERO
	p.cancel_to_free()
	p.energy = 1.0
	p.yaw = atan2(-dir.x, -dir.z)
	rv.position = rim + dir * 5.1
	rv.vel = Vector3.ZERO
	rv.cancel_to_free()
	rv.yaw = atan2(dir.x, dir.z)
	m.ball.give(p)
	VInput.press("shoot")       # tiro mantenido (un toque corto sería finta)
	h._tick(m)
	var out := {"state": p.state, "an": str(p.st.get("an", "")), "tempo": float(p.st.get("tempo", 1.0)), "contest": m.contest(p), "form": p.shot_form}
	var released := false
	var rel_t := -1.0
	for i in 150:
		if i == int(Db.ev("shoot", "release") * 60.0 / float(out["tempo"])):
			VInput.release("shoot", i * 1000.0 / 60.0)    # suelta en el punto alto, como un jugador (duración real del toque)
		h._tick(m)
		if not released and (p.state != Player.SHOOT or p.st.get("released", false)):
			released = p.st.get("released", false) or m.ball.state != Ball.S.HELD
			rel_t = i / 60.0
	VInput.clear()
	out["released"] = released
	out["rel_t"] = rel_t
	m.queue_free()
	return out

func test_shot_form_match() -> void:
	var b := _shot_case("base")
	var q := _shot_case("quick")
	var hi := _shot_case("high")
	h.ok(b["state"] == Player.SHOOT and b["an"] == "", "CLÁSICO: tiro normal con la animación «shoot»")
	h.ok(q["an"] == "shoot_quick" and hi["an"] == "shoot_high", "RÁPIDO y ALTO usan su animación (%s, %s)" % [q["an"], hi["an"]])
	h.ok(absf(q["tempo"] / b["tempo"] - 1.12) < 0.01, "RÁPIDO: ritmo ×1,12 (%.3f)" % (q["tempo"] / b["tempo"]))
	h.ok(absf(hi["tempo"] / b["tempo"] - 0.93) < 0.01, "ALTO: ritmo ×0,93 (%.3f)" % (hi["tempo"] / b["tempo"]))
	h.ok(b["contest"] > 0.05 and absf(hi["contest"] / b["contest"] - 0.85) < 0.02, "ALTO: presión del defensor ×0,85 (%.2f → %.2f)" % [b["contest"], hi["contest"]])
	h.ok(absf(q["contest"] - b["contest"]) < 0.001, "RÁPIDO: misma presión en el mismo instante")
	h.ok(b["released"] and q["released"] and hi["released"], "las tres formas sueltan el balón (%.2f / %.2f / %.2f s)" % [b["rel_t"], q["rel_t"], hi["rel_t"]])

func test_ankle_fall() -> void:
	var bad := []
	for cid in Db.char_ids(true):
		var a: Dictionary = Db.anims.get(cid, {}).get("anims", {})
		for nm in ["ankle_fall", "ankle_fall_L"]:
			if not a.has(nm):
				bad.append("%s:%s" % [cid, nm])
	h.ok(bad.is_empty(), "la caída existe en los 9, a los dos lados %s" % str(bad.slice(0, 4)))
	# dura lo mismo que el desequilibrio de grado 3 (0,55 s × 1,65), con margen de un fotograma
	var dur3: float = float(Db.dribbles_doc["break"]["dur"]) * 1.65
	var L: float = float(Db.anim_info("ankle_fall").get("length", 0.0))
	h.ok(absf(L - dur3) < 0.06, "la caída (%.2f s) cabe en el desequilibrio de grado 3 (%.2f s)" % [L, dur3])
	h.ok(Db.ev("ankle_fall", "recover") > 0.0 and Db.ev("ankle_fall", "recover") < L, "la caída tiene el punto de recuperación")
	# en un partido con imagen, el defensor de grado 3 reproduce la caída (y el de grado 2, el tropiezo)
	var m: Match = h._hm({"format": 1, "human": "kai", "seed": 5, "no_skills": true, "headless": false})
	await get_tree().process_frame
	var d = m.teams[1][0]
	var got := {}
	for g in [2, 3]:
		d.cancel_to_free()
		d.lose_balance(0.9, d.right(), g)
		d.t = 0.3
		d.visual.update(1.0 / 60.0)
		got[g] = d.visual.cur
	h.ok(str(got[3]).begins_with("ankle_fall") and str(got[2]).begins_with("stumble"), "grado 3 → caída, grado 2 → tropiezo (%s / %s)" % [got[3], got[2]])
	m.queue_free()
