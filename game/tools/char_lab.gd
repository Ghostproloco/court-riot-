## COURT RIOT · LABORATORIO DE PERSONAJES (Reborn, punto 64). No es parte del juego.
## Revisa personajes y animaciones sin jugar un partido, con el MISMO material, luz y cancha que el partido.
##
## Interactivo (con pantalla):
##   godot --path game res://tools/char_lab.tscn [-- --cid=kai --anim=crossover --court=block7]
##   Teclas: ←/→ personaje · ↑/↓ animación · ESPACIO reproducir/pausar · , . fotograma a fotograma
##           [ ] velocidad · arrastrar = girar cámara · rueda = acercar · 1-6 vistas (frente, 3/4, perfil,
##           espalda, cara, manos) · K esqueleto · C contactos (palmas, pies) · E eventos · O ropa base/alt
##           L luz (cancha siguiente) · P captura
## Por lotes (auditoría):
##   xvfb-run godot --path game --resolution 480x640 res://tools/char_lab.tscn -- --audit --out=DIR [--cids=kai,rocco] [--tag=antes]
##     Guarda DIR/<tag>_<cid>_<NN>_<vista>.png (12 vistas por personaje) y DIR/<tag>_medidas.json (proporciones).
##   ... -- --frames --cid=kai --anim=crossover --out=DIR [--yaw=35]   (todos los fotogramas de una animación)
extends Node3D

const BALL_R := 0.12
# Referencias humanas (fracción de la estatura; Drillis y Contini, 1966) para la validación anatómica.
# El margen permite la exageración anime deliberada (piernas algo largas, cabeza algo grande).
const REF := {
	# (Reborn) medida desde la articulación Head de VRoid (por encima de la barbilla), no coronilla-barbilla (0,130)
	"cabeza": [0.105, 0.090, 0.125],
	"hombros": [0.215, 0.190, 0.245],       # entre los CENTROS de las articulaciones (por fuera, biacromial ≈ 0,259 H)
	# (Reborn) centros articulares: con los 0,186 de Drillis-Contini (medidos desde el acromion) la envergadura
	# saldría ~1,12 H; se ajusta para que brazo + antebrazo + mano cuadren con una envergadura de ~1,0-1,07 H
	"brazo": [0.170, 0.155, 0.190],         # hombro-codo
	"antebrazo": [0.140, 0.125, 0.160],     # codo-muñeca
	"mano": [0.108, 0.095, 0.120],          # muñeca-punta del corazón
	"envergadura": [1.03, 0.97, 1.08],      # punta a punta con los brazos en cruz (+ ancho de hombros por fuera)
	"cadera": [0.530, 0.480, 0.570],        # altura de la articulación de la cadera (trocánter 0,530 H)
	"muslo": [0.245, 0.225, 0.275],         # cadera-rodilla
	"pierna": [0.246, 0.225, 0.275],        # rodilla-tobillo
	"cuello": [0.052, 0.035, 0.075],        # base del cuello a la barbilla (aprox.)
}

var cids: Array = []
var anims: Array = []
var cid := "kai"
var anim := "idle"
var t := 0.0
var playing := true
var speed := 1.0
var court_id := "block7"
var outfit := "base"
var team := 0

var world: Node3D
var holder: Node3D
var model: Node3D
var ap: AnimationPlayer
var skel: Skeleton3D
var mat: ShaderMaterial
var ball: MeshInstance3D
var cam: Camera3D
var yaw := 0.0
var pitch := 6.0
var dist := 4.4
var focus := Vector3(0, 0.95, 0)
var show_skel := false
var show_contacts := false
var show_events := true
var lines: MeshInstance3D
var imm: ImmediateMesh
var hud: Label
var air_h := 0.0

func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--"):
			var kv := s.substr(2).split("=", true, 1)
			a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	cids = Db.chars.keys()
	cid = a.get("cid", cid)
	anim = a.get("anim", anim)
	court_id = a.get("court", court_id)
	_build_world()
	_load_char(cid)
	if a.has("audit"):
		await _audit(a)
		get_tree().quit()
	elif a.has("frames"):
		await _frames(a)
		get_tree().quit()
	else:
		_build_hud()

# ------------------------------------------------------------------ escena

func _build_world() -> void:
	if world != null:
		world.queue_free()
	world = CourtWorld.new(court_id)
	add_child(world)
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 30.0
		add_child(cam)
		cam.current = true
		ball = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = BALL_R
		sm.height = BALL_R * 2
		ball.mesh = sm
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color("#e0651e")
		ball.material_override = bm
		add_child(ball)
		imm = ImmediateMesh.new()
		lines = MeshInstance3D.new()
		lines.mesh = imm
		var lm := StandardMaterial3D.new()
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.vertex_color_use_as_albedo = true
		lm.no_depth_test = true
		lm.render_priority = 10
		lines.material_override = lm
		add_child(lines)

func _load_char(id: String) -> void:
	cid = id
	if holder != null:
		holder.queue_free()
	holder = Node3D.new()
	holder.position = Vector3(0, 0, 4.0)       # en la pista, cerca del centro
	add_child(holder)
	var mid: String = Db.chars[cid]["model"]
	model = load("res://assets/characters/%s.glb" % mid).instantiate()
	holder.add_child(model)
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	mat = PlayerVisual.make_material(mid, team, float(Db.chars[cid]["height"]))
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
		(mi as MeshInstance3D).layers = 1 | PlayerVisual.CHAR_LAYER
	anims = Array(ap.get_animation_list())
	anims.sort()
	for n in anims:
		var info := Db.anim_info(n)
		ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR if info.get("loop", false) else Animation.LOOP_NONE
	_outfit(outfit)
	if not anims.has(anim):
		anim = "idle"
	_set_anim(anim, 0.0)

func _outfit(o: String) -> void:
	outfit = o
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var parts := String(mi.name).split("_")
		if parts.size() >= 3 and parts[parts.size() - 1] in ["base", "alt"]:
			mi.visible = parts[parts.size() - 1] == o

func _set_anim(n: String, at: float) -> void:
	anim = n
	ap.play(n, 0.0)
	t = clampf(at, 0.0, ap.current_animation_length)
	ap.seek(t, true)
	_pose_extras()

func _H() -> float:
	return float(Db.chars[cid]["height"])

# altura del salto: el juego sube la raíz entre 'takeoff' y 'land' (las animaciones no suben la cadera)
func _air(n: String, at: float) -> float:
	var ev: Dictionary = Db.anim_info(n)["events"]
	if not (ev.has("takeoff") and ev.has("land")):
		return 0.0
	var a0 := float(ev["takeoff"])
	var a1 := float(ev["land"])
	if at <= a0 or at >= a1:
		return 0.0
	var h := 0.75 if n.begins_with("dunk") or n.begins_with("alley") else (0.55 if n in ["block", "rebound"] else 0.35)
	return h * sin(PI * (at - a0) / (a1 - a0))

func _bp(b: String) -> Vector3:
	var i := skel.find_bone(b)
	if i < 0:
		return Vector3.ZERO
	return skel.global_transform * skel.get_bone_global_pose(i).origin

func _palm(side: String) -> Array:
	var n := "Left" if side == "L" else "Right"
	var h := _bp(n + "Hand")
	var f1 := _bp(n + "Fingers1")
	var d := (f1 - h).normalized()
	var across := (_bp(n + "Index1") - _bp(n + "Little1")).normalized()
	var nv := (d.cross(across) if side == "L" else across.cross(d)).normalized()
	return [h.lerp(f1, 0.6), nv]

func _ball_point() -> Variant:
	var info := Db.anim_info(anim)
	var ev: Dictionary = info["events"]
	var two = info.get("two_hand_until", "")
	if anim in ["idle", "run", "walk", "defense", "block", "steal", "brake", "celebrate", "screen", "screen_hit"] \
			or anim.begins_with("stumble") or anim.begins_with("cel_") or info.has("ball"):
		return null
	if anim in ["catch", "rebound"] or (str(two) != "" and t <= float(ev.get(two, 99.0))):
		if anim == "rebound" and t < float(ev.get("grab", 0.0)):
			return null
		var a: Array = _palm("L")
		var b: Array = _palm("R")
		return (a[0] + b[0]) * 0.5
	for k in ["release", "release_rim", "slam"]:
		if ev.has(k) and t > float(ev[k]) + 0.02:
			return null
	var pr: Array = _palm(str(info.get("hand", "R")))
	return pr[0] + pr[1] * (BALL_R + 0.012)

func _pose_extras() -> void:
	air_h = _air(anim, t)
	model.position.y = air_h
	var bp = _ball_point()
	ball.visible = bp != null
	if bp != null:
		ball.global_position = bp
	_draw_debug()

func _draw_debug() -> void:
	imm.clear_surfaces()
	if not (show_skel or show_contacts):
		return
	imm.surface_begin(Mesh.PRIMITIVE_LINES)
	if show_skel:
		for i in skel.get_bone_count():
			var par := skel.get_bone_parent(i)
			if par < 0:
				continue
			var nm := skel.get_bone_name(i)
			if nm.ends_with("Half") or nm.ends_with("Twist"):
				continue
			var col := Color(1, 0.85, 0.2) if ("Left" in nm) else (Color(0.2, 0.9, 1) if "Right" in nm else Color(1, 1, 1))
			var a := skel.global_transform * skel.get_bone_global_pose(par).origin
			var b := skel.global_transform * skel.get_bone_global_pose(i).origin
			# líneas triples (en pantalla, 1 px se pierde): desplazadas 4 mm
			for o in [Vector3.ZERO, Vector3(0.004, 0, 0), Vector3(0, 0.004, 0), Vector3(0, 0, 0.004)]:
				imm.surface_set_color(col)
				imm.surface_add_vertex(a + o)
				imm.surface_set_color(col)
				imm.surface_add_vertex(b + o)
			# cruz en la articulación
			for ax in [Vector3(0.02, 0, 0), Vector3(0, 0.02, 0), Vector3(0, 0, 0.02)]:
				imm.surface_set_color(Color(1, 0.2, 0.5))
				imm.surface_add_vertex(b - ax)
				imm.surface_set_color(Color(1, 0.2, 0.5))
				imm.surface_add_vertex(b + ax)
	if show_contacts:
		for s in ["L", "R"]:
			var pr: Array = _palm(s)
			imm.surface_set_color(Color(0.2, 1, 0.4))
			imm.surface_add_vertex(pr[0])
			imm.surface_set_color(Color(0.2, 1, 0.4))
			imm.surface_add_vertex(pr[0] + pr[1] * 0.15)
			for b in ["Foot", "Toes"]:
				var fp := _bp(("Left" if s == "L" else "Right") + b)
				var on_floor := fp.y < 0.09
				var c := Color(0.2, 1, 0.4) if on_floor else Color(1, 0.3, 0.3)
				imm.surface_set_color(c)
				imm.surface_add_vertex(fp)
				imm.surface_set_color(c)
				imm.surface_add_vertex(Vector3(fp.x, 0.005, fp.z))
	imm.surface_end()

func _place_cam() -> void:
	var c := holder.global_position + focus
	var r := deg_to_rad(yaw)
	var pr := deg_to_rad(pitch)
	# yaw 0 = de frente (el modelo mira a +Z: la cámara se pone en +Z del personaje); yaw 90 = su izquierda
	var dir := Vector3(sin(r) * cos(pr), sin(pr), cos(r) * cos(pr))
	cam.global_position = c + dir * dist
	cam.look_at(c, Vector3.UP)

func _frame_view(kind: String) -> void:
	var H := _H()
	match kind:
		"full":
			focus = Vector3(0, H * 0.5 + air_h * 0.5, 0)
			dist = (H * 0.62 + air_h * 0.5) / tan(deg_to_rad(cam.fov * 0.5))
			pitch = 4.0
		"face":
			var hp := _bp("Head") - holder.global_position
			focus = hp + Vector3(0, 0.09, 0)
			dist = 0.21 / tan(deg_to_rad(cam.fov * 0.5))
			pitch = 2.0
		"hand":
			var wp := _bp("RightHand") - holder.global_position
			focus = wp + (_bp("RightFingers1") - _bp("RightHand")) * 0.6
			dist = 0.2 / tan(deg_to_rad(cam.fov * 0.5))
			pitch = 15.0
		"feet":
			var fp := (_bp("LeftFoot") + _bp("RightFoot")) * 0.5 - holder.global_position
			focus = Vector3(fp.x, 0.15, fp.z)
			dist = 0.45 / tan(deg_to_rad(cam.fov * 0.5))
			pitch = 20.0
		"match":
			# como la cámara del partido: alta, detrás y lejos
			focus = Vector3(0, 1.0, 0)
			dist = 11.0
			pitch = 32.0

# ------------------------------------------------------------------ auditoría por lotes

const AUDIT := [
	# [nombre, animación, tiempo (o evento), yaw de cámara, encuadre, esqueleto]
	["frente", "idle", 0.0, 0.0, "full", false],
	["tres_cuartos", "idle", 0.0, 35.0, "full", false],
	["perfil", "idle", 0.0, 90.0, "full", false],
	["espalda", "idle", 0.0, 180.0, "full", false],
	["cara", "idle", 0.0, 18.0, "face", false],
	["manos", "idle_ball", 0.0, 60.0, "hand", false],
	["esqueleto", "idle", 0.0, 35.0, "full", true],
	["defensa", "defense", 0.15, 30.0, "full", false],
	["tiro", "shoot", "release", 40.0, "full", false],
	["carrera", "run", 0.1, 90.0, "full", false],
	["regate", "crossover", 0.2, 25.0, "full", false],
	["salto", "dunk", "slam", 55.0, "full", false],
]

func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func _audit(a: Dictionary) -> void:
	var out: String = a.get("out", "/tmp")
	var tag: String = a.get("tag", "antes")
	DirAccess.make_dir_recursive_absolute(out)
	var sel: Array = cids if not a.has("cids") else Array(str(a["cids"]).split(","))
	var meas := {}
	for id in sel:
		_load_char(id)
		await get_tree().process_frame
		meas[id] = measure()
		for i in AUDIT.size():
			var s: Array = AUDIT[i]
			var at := float(Db.ev(s[1], s[2])) if s[2] is String else float(s[2])
			_set_anim(s[1], at)
			show_skel = s[5]
			_pose_extras()
			yaw = float(s[3])
			_frame_view(s[4])
			_place_cam()
			await _snap("%s/%s_%s_%02d_%s.png" % [out, tag, id, i + 1, s[0]])
		show_skel = false
		print("auditoría: ", id)
	var f := FileAccess.open("%s/%s_medidas.json" % [out, tag], FileAccess.WRITE)
	f.store_string(JSON.stringify(meas, "  "))
	f.close()
	print_table(meas)

func _frames(a: Dictionary) -> void:
	var out: String = a.get("out", "/tmp")
	DirAccess.make_dir_recursive_absolute(out)
	yaw = float(a.get("yaw", "35"))
	show_skel = a.has("skel")
	show_contacts = a.has("contacts")
	var L := Db.anim_info(anim)["length"] as float
	var n := int(round(L * 30.0))
	var view: String = a.get("view", "full")
	for fr in n + 1:
		_set_anim(anim, minf(fr / 30.0, L - 0.001))
		_frame_view(view)
		if view == "full":     # encuadre fijo (sin seguir el salto) para ver el movimiento
			focus = Vector3(0, _H() * 0.55, 0)
			dist = (_H() * 0.62 + 0.4) / tan(deg_to_rad(cam.fov * 0.5))
		_place_cam()
		await _snap("%s/%s_%s_%03d.png" % [out, cid, anim, fr])

## Proporciones en la pose de reposo del esqueleto, como fracción de la estatura.
func measure() -> Dictionary:
	var H := _H()
	var R := {}
	var rp := func(b: String) -> Vector3:
		var i := skel.find_bone(b)
		return skel.get_bone_global_rest(i).origin if i >= 0 else Vector3.ZERO
	var top := H
	var tip: Vector3 = rp.call("RightMiddle3") + (rp.call("RightMiddle3") - rp.call("RightFingers2")) * 0.9
	var upper: float = rp.call("RightUpperArm").distance_to(rp.call("RightLowerArm"))
	var fore: float = rp.call("RightLowerArm").distance_to(rp.call("RightHand"))
	var hand: float = rp.call("RightHand").distance_to(tip)
	var shw: float = rp.call("LeftUpperArm").distance_to(rp.call("RightUpperArm"))
	R["cabeza"] = (top - rp.call("Head").y) / H
	R["cuello"] = (rp.call("Head").y - rp.call("Neck").y) / H
	R["hombros"] = shw / H
	R["brazo"] = upper / H
	R["antebrazo"] = fore / H
	R["mano"] = hand / H
	R["envergadura"] = (shw * 1.2 + 2.0 * (upper + fore + hand)) / H
	R["cadera"] = rp.call("RightUpperLeg").y / H
	R["muslo"] = rp.call("RightUpperLeg").distance_to(rp.call("RightLowerLeg")) / H
	R["pierna"] = rp.call("RightLowerLeg").distance_to(rp.call("RightFoot")) / H
	R["_antebrazo_sobre_brazo"] = fore / maxf(upper, 0.001)
	R["_estatura"] = H
	R["_huesos"] = skel.get_bone_count()
	var tris := 0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var idx = arr[Mesh.ARRAY_INDEX]
			tris += (idx.size() if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	R["_triangulos_todas_las_prendas"] = tris
	return R

func print_table(meas: Dictionary) -> void:
	var keys := REF.keys()
	var head := "medida        ref    "
	for id in meas.keys():
		head += "%-7s" % str(id)
	print(head)
	for k in keys:
		var r: Array = REF[k]
		var line := "%-13s %.3f  " % [k, r[0]]
		for id in meas.keys():
			var v := float(meas[id][k])
			var flag := "!" if v < r[1] or v > r[2] else " "
			line += "%.3f%s " % [v, flag]
		print(line)

# ------------------------------------------------------------------ modo interactivo

func _build_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = Label.new()
	hud.position = Vector2(12, 8)
	hud.add_theme_font_size_override("font_size", 16)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 4)
	cl.add_child(hud)
	_frame_view("full")

func _process(dt: float) -> void:
	if hud == null:
		return
	if playing:
		t += dt * speed
		var L := ap.current_animation_length
		t = fmod(t, L) if Db.anim_info(anim).get("loop", false) else minf(t, L)
		if not Db.anim_info(anim).get("loop", false) and t >= L:
			t = 0.0
		ap.seek(t, true)
	_pose_extras()
	_place_cam()
	var info := Db.anim_info(anim)
	var evs := ""
	if show_events:
		for k in info["events"].keys():
			var v = info["events"][k]
			var at := float(v[0]) if v is Array else float(v)
			evs += "  %s %.2f%s" % [k, at, " ◄" if absf(at - t) < 0.034 else ""]
	hud.text = "%s · %s   %.2f / %.2f s   fotograma %d   x%.2f   %s\n%s\n[←→] personaje [↑↓] animación [ESPACIO] [, .] [[ ]] [1-6] vistas [K] esqueleto [C] contactos [E] eventos [O] ropa [L] luz [P] captura" % [
		cid.to_upper(), anim, t, ap.current_animation_length, int(round(t * 30.0)), speed, outfit, evs]

var _drag := false

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_drag = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = maxf(0.4, dist * 0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = minf(14.0, dist * 1.1)
	elif e is InputEventMouseMotion and _drag:
		yaw += (e as InputEventMouseMotion).relative.x * 0.4
		pitch = clampf(pitch + (e as InputEventMouseMotion).relative.y * 0.3, -30.0, 70.0)
	elif e is InputEventKey and e.pressed:
		var k := (e as InputEventKey).keycode
		match k:
			KEY_RIGHT, KEY_LEFT:
				var i := cids.find(cid) + (1 if k == KEY_RIGHT else -1)
				_load_char(cids[posmod(i, cids.size())])
			KEY_UP, KEY_DOWN:
				var j := anims.find(anim) + (1 if k == KEY_DOWN else -1)
				_set_anim(anims[posmod(j, anims.size())], 0.0)
			KEY_SPACE:
				playing = not playing
			KEY_COMMA, KEY_PERIOD:
				playing = false
				t = clampf(t + (1.0 if k == KEY_PERIOD else -1.0) / 30.0, 0.0, ap.current_animation_length)
				ap.seek(t, true)
			KEY_BRACKETLEFT:
				speed = maxf(0.05, speed * 0.5)
			KEY_BRACKETRIGHT:
				speed = minf(2.0, speed * 2.0)
			KEY_1, KEY_2, KEY_3, KEY_4:
				yaw = [0.0, 35.0, 90.0, 180.0][k - KEY_1]
				_frame_view("full")
			KEY_5:
				_frame_view("face")
			KEY_6:
				_frame_view("hand")
			KEY_K:
				show_skel = not show_skel
			KEY_C:
				show_contacts = not show_contacts
			KEY_E:
				show_events = not show_events
			KEY_O:
				_outfit("alt" if outfit == "base" else "base")
			KEY_L:
				var ids: Array = Db.court_ids()
				court_id = ids[posmod(ids.find(court_id) + 1, ids.size())]
				_build_world()
			KEY_P:
				var p := "user://lab_%s_%s_%03d.png" % [cid, anim, int(round(t * 30.0))]
				get_viewport().get_texture().get_image().save_png(p)
				print("captura: ", ProjectSettings.globalize_path(p))
