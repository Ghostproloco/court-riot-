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
