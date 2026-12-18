## Dibujo de un jugador: modelo GLB, colores del equipo, animación sincronizada con la lógica y
## colocación del balón en las manos (la lógica decide; esto solo lo hace verse conectado).
class_name PlayerVisual
extends Node3D

const TEAM_COLORS := [
	[Color("#ff6a1a"), Color("#1d1f24")],   # RIOT (naranja)
	[Color("#f2ede4"), Color("#16c6d8")],   # BLOCK 7 (blanco cálido y cian)
]
const ACTIONS := ["shoot", "layup", "dunk", "pass", "catch", "steal", "block", "rebound", "crossover", "celebrate", "hook", "spin",
	"dunk_one", "dunk_tomahawk", "dunk_windmill", "euro", "floater", "fadeaway", "pass_bounce", "pass_nolook", "cel_sky", "cel_cool", "cel_flex", "cel_shh", "cel_chest",
	"alley_one", "alley_windmill", "alley_tomahawk", "pass_behind", "shoot_quick", "shoot_high",
	"legs", "behind", "hesi", "retreat", "stumble"]

const CHAR_LAYER := 2              # capa de render de los jugadores (luz de jugadores en court_world.gd)

static var _scenes := {}

var p                       # Player
var model: Node3D
var ap: AnimationPlayer
var skel: Skeleton3D
var mat: ShaderMaterial
const ANIME_DIFFUSE := 0.5
const ANIME_AMBIENT := 0.6
var ring: MeshInstance3D
var cur := ""
var bones := {}
var _last_phase := 0.0
var five_fingers := false       # (v0.12) modelo con los cinco dedos separados
var _rel_pt := Vector3.ZERO     # (v0.12) dónde soltó la mano el balón en el bote actual
var _rel_anim := ""
var flash_t := 0.0
var model_id := ""             # modelo GLB en uso (los puntos de bote de los regates dependen de la estatura)
var _last_ball := Vector3.ZERO # balón dibujado en el fotograma anterior (continuidad al soltarlo)
var _ball_mode := ""            # (v0.5) de qué regla sale el balón dibujado (regate, bote, tiro...)
var _ball_frame := -9           # fotograma en que se dibujó por última vez (para no fundir desde otra posesión)
var _mode_st = null
var _drib_gen := 0
var _blend_from := Vector3.ZERO
var _blend_t := 0.0
var _blend_len := 0.1
const BALL_BLEND := 0.1         # s para pasar de una regla a otra sin salto (p. ej. fin de regate → bote)
var _drib_st = null            # estado de regate al que pertenecen los tramos guardados
var _drib_seg := {}            # tramo i -> {p0, fl, snd}

func setup(player) -> void:
	p = player
	var cid: String = Db.chars[p.cid]["model"]
	var scale_k := 1.0
	if not ResourceLoader.exists("res://assets/characters/%s.glb" % cid):
		# modelo de reserva mientras no exista el propio (se escala a su altura)
		var fb := "rocco" if p.H > 1.95 else "nova"
		scale_k = p.H / float(Db.chars[fb]["height"])
		push_warning("Falta el modelo %s.glb: uso %s" % [cid, fb])
		cid = fb
	if not _scenes.has(cid):
		_scenes[cid] = load("res://assets/characters/%s.glb" % cid)
	model_id = cid
	model = _scenes[cid].instantiate()
	model.scale = Vector3.ONE * scale_k
	add_child(model)
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	# (v0.5) la animación avanza en update(), antes de colocar el balón: así el balón se calcula con la
	# misma pose que se dibuja en ese fotograma (antes la leía del fotograma anterior)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	mat = make_material(cid, p.team, p.H)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
		(mi as MeshInstance3D).layers = 1 | CHAR_LAYER   # capa 2: la luz propia de los jugadores
	for n in ap.get_animation_list():
		var info := Db.anim_info(n)
		var an := ap.get_animation(n)
		an.loop_mode = Animation.LOOP_LINEAR if info.get("loop", false) else Animation.LOOP_NONE
	for b in ["LeftHand", "RightHand", "LeftFingers1", "RightFingers1", "LeftFingers2", "RightFingers2",
			"LeftIndex1", "RightIndex1", "LeftLittle1", "RightLittle1"]:
		bones[b] = skel.find_bone(b)
	five_fingers = bones["LeftIndex1"] >= 0 and bones["RightLittle1"] >= 0
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.5
	tm.rings = 32
	tm.ring_segments = 6
	ring.mesh = tm
	ring.scale = Vector3(1, 0.05, 1)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color("#16c6d8")
	ring.material_override = rm
	ring.position.y = 0.02
	ring.visible = false
	add_child(ring)
	apply_outfit(p.outfit)
	play("idle", 0.0)

## (Reborn) Material de un personaje (el mismo en el partido, el menú y el laboratorio de personajes):
## colores del equipo, atlas de la cara, sombreado anime en dos tonos y contorno (salvo calidad baja).
static func make_material(cid: String, team: int, H: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/character.gdshader")
	m.set_shader_parameter("team_primary", TEAM_COLORS[team][0])
	m.set_shader_parameter("team_secondary", TEAM_COLORS[team][1])
	# (v0.8) personajes anime: atlas de la cara, sombreado en dos tonos y contorno
	var atlas_path := "res://assets/characters/%s_atlas.png" % cid
	if ResourceLoader.exists(atlas_path):
		var tex: Texture2D = load(atlas_path)
		m.set_shader_parameter("use_atlas", true)
		m.set_shader_parameter("atlas", tex)
		m.set_shader_parameter("toon", 1.0)
		m.set_shader_parameter("rim_amount", 0.5)
		# (v0.13) sin quemar la piel clara y con la cara plana de anime (ver character.gdshader)
		m.set_shader_parameter("diffuse_k", ANIME_DIFFUSE)
		m.set_shader_parameter("ambient_k", ANIME_AMBIENT)
		m.set_shader_parameter("face_flat", 1.0)
		if Save.setting("quality") != "low":
			var ol := ShaderMaterial.new()
			ol.shader = load("res://shaders/outline.gdshader")
			ol.set_shader_parameter("use_atlas", true)
			ol.set_shader_parameter("atlas", tex)
			ol.set_shader_parameter("width", 0.0065 * H / 1.85)
			m.next_pass = ol
	return m

var hint: MeshInstance3D

## Aro blanco de ayuda (ejercicios: «pasa a este»).
func set_hint(on: bool) -> void:
	if hint == null:
		hint = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.56
		tm.outer_radius = 0.68
		tm.rings = 32
		tm.ring_segments = 6
		hint.mesh = tm
		hint.scale = Vector3(1, 0.05, 1)
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.albedo_color = Color("#f2ede4")
		hint.material_override = rm
		hint.position.y = 0.03
		add_child(hint)
	hint.visible = on

## Vestuario modular: cada prenda es una malla del GLB llamada <modelo>_<ranura>_<variante>. Se muestra
## una variante por ranura (por defecto la «base»). El cuerpo (<modelo>_body) siempre está.
func apply_outfit(o: Dictionary) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var parts := String(mi.name).split("_")
		if parts.size() >= 3 and parts[parts.size() - 1] in ["base", "alt"]:
			var slot: String = parts[parts.size() - 2]
			mi.visible = parts[parts.size() - 1] == str(o.get(slot, "base"))

## (v0.23) Transiciones de animación: el fundido depende de lo que se deja y de lo que empieza. Tras un salto
## (mate, tiro, tapón, rebote, bandeja) la caída se funde despacio con la carrera; entre parado, andar y correr el
## paso cambia suave; las reacciones (recepción, robo, pase, desequilibrio) entran rápidas para que se lean.
const HEAVY := ["dunk", "dunk_one", "dunk_tomahawk", "dunk_windmill", "alley_one", "alley_windmill", "alley_tomahawk",
	"shoot", "shoot_quick", "shoot_high", "fadeaway", "layup", "euro", "floater", "hook", "block", "rebound"]
## (v0.27) formas de tiro: comparten los tiempos de «shoot» (despegue, suelta, caída)
const SHOOTS := ["shoot", "fadeaway", "shoot_quick", "shoot_high"]
const LOCO := ["idle", "walk", "run", "idle_ball", "run_ball", "idle_ball_L", "run_ball_L", "defense", "brake"]
const SNAP := ["catch", "steal", "stumble", "stumble_L", "ankle_fall", "ankle_fall_L", "pass", "pass_bounce", "pass_nolook", "pass_behind"]

static func blend_for(from: String, to: String, asked: float) -> float:
	if to in SNAP:
		return minf(asked, 0.07)
	if from in HEAVY and to in LOCO:
		return maxf(asked, 0.24)
	if from.begins_with("stumble") or from.begins_with("ankle_fall"):
		return maxf(asked, 0.18)
	if from.begins_with("cel_") or from == "celebrate":
		return maxf(asked, 0.3)
	if from in LOCO and to in LOCO:
		return maxf(asked, 0.16)
	return asked

func play(name: String, blend := 0.12, speed := 1.0) -> void:
	if cur != name:
		ap.play(name, blend_for(cur, name, blend), speed)
		cur = name
	else:
		ap.speed_scale = speed

## (v0.28) RIOT POWER a la vista: con la barra llena, un anillo fino del color del poder late en el suelo; con el
## poder activo, llamas detrás del cuerpo (el sombreador de la portada), anillo ancho, chispas que suben y un
## brillo que late en el personaje. Devuelve el brillo (0..1) para el material.
var pw_aura: MeshInstance3D
var pw_ring: MeshInstance3D
var pw_sparks: CPUParticles3D
var pw_col := Color.WHITE
var pw_after := 0.0
func _power_fx(_dt: float) -> float:
	if p.game == null or not p.game.power.enabled:
		return 0.0
	var d: Dictionary = RiotPower.def(p.cid)
	if d.is_empty():
		return 0.0
	var on_now: bool = p.power_on > 0.0
	# el aura no se corta en seco: tras gastar el poder (robo, mate, tiro) sigue 0,9 s apagándose
	if on_now:
		pw_after = 0.9
	else:
		pw_after = maxf(0.0, pw_after - _dt)
	var active: bool = on_now or pw_after > 0.0
	var fade: float = 1.0 if on_now else pw_after / 0.9
	var ready: bool = p.power >= 1.0 and not active
	if not active and not ready and pw_ring == null:
		return 0.0
	if pw_ring == null:
		pw_col = Color(str(d.get("color", "#ffffff")))
		pw_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.72
		tm.outer_radius = 0.86
		tm.rings = 32
		tm.ring_segments = 4
		pw_ring.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rm.albedo_color = pw_col
		pw_ring.material_override = rm
		pw_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pw_ring.position.y = 0.05
		add_child(pw_ring)
		pw_aura = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2.3, 3.1)
		pw_aura.mesh = qm
		var am := ShaderMaterial.new()
		am.shader = load("res://shaders/aura.gdshader")
		am.set_shader_parameter("tint", pw_col)
		am.set_shader_parameter("hollow", 1.0)
		pw_aura.material_override = am
		pw_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pw_aura)
		pw_sparks = CPUParticles3D.new()
		pw_sparks.amount = int(round(26.0 * PlayFx.level()))
		pw_sparks.lifetime = 0.8
		pw_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		pw_sparks.emission_sphere_radius = 0.55
		pw_sparks.direction = Vector3.UP
		pw_sparks.spread = 18.0
		pw_sparks.initial_velocity_min = 1.4
		pw_sparks.initial_velocity_max = 2.8
		pw_sparks.gravity = Vector3(0, 0.5, 0)
		pw_sparks.local_coords = false
		var sq := QuadMesh.new()
		sq.size = Vector2.ONE * 0.13
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		sm.albedo_color = Color(pw_col.r * 1.5 + 0.2, pw_col.g * 1.5 + 0.2, pw_col.b * 1.5 + 0.2)
		sq.material = sm
		pw_sparks.mesh = sq
		var sc := Curve.new()
		sc.add_point(Vector2(0, 1.0))
		sc.add_point(Vector2(1, 0.0))
		pw_sparks.scale_amount_curve = sc
		pw_sparks.position.y = 0.3
		add_child(pw_sparks)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.012 if active else 0.006))
	pw_ring.visible = active or ready
	pw_aura.visible = active
	pw_sparks.emitting = on_now
	if active:
		pw_ring.scale = Vector3(1.25 + 0.15 * pulse, 0.06, 1.25 + 0.15 * pulse)
		(pw_ring.material_override as StandardMaterial3D).albedo_color = pw_col * (1.0 + 0.6 * pulse) * fade
		pw_aura.position = Vector3(0, p.H * 0.62 + p.air, 0)
		(pw_aura.material_override as ShaderMaterial).set_shader_parameter("strength", (0.95 + 0.35 * pulse) * fade)
		return (0.06 + 0.1 * pulse) * fade
	if ready:
		pw_ring.scale = Vector3(0.9 + 0.08 * pulse, 0.03, 0.9 + 0.08 * pulse)
		(pw_ring.material_override as StandardMaterial3D).albedo_color = pw_col * (0.45 + 0.35 * pulse)
	return 0.0

func set_controlled(on: bool) -> void:
	# (v0.23) un compañero que está solo tras cortar o rodar (y pide el balón) se marca en verde
	var open: bool = not on and p.game != null and p.game.controlled != null and p.team == p.game.controlled.team \
		and p.game.sim_time - p.wants_ball_t < 1.0 and p.game.controlled.has_ball
	ring.visible = on or open
	(ring.material_override as StandardMaterial3D).albedo_color = Color("#16c6d8") if on else Color("#3ad17a")

func update(dt: float) -> void:
	_upd_n += 1
	_dt = dt
	ap.advance(dt)
	model.position.y = p.air
	rotation.y = p.yaw - p.rotation.y   # el nodo del jugador no gira; el dibujo sí
	var spinning: bool = p.state == Player.SPIN or (p.state == Player.DRIB and str(p.st.get("move", "")) == "spin")
	if not spinning and not (p.state == Player.LAYUP and p.st.get("hook", false)):
		model.rotation.y = lerp_angle(model.rotation.y, 0.0, clampf(dt * 14.0, 0.0, 1.0))
	flash_t = maxf(0.0, flash_t - dt)
	var pw_glow := _power_fx(dt)
	mat.set_shader_parameter("flash", maxf(flash_t * 1.5, pw_glow))
	var speed: float = Vector2(p.vel.x, p.vel.z).length()
	var pw_now: bool = p.power_on > 0.0
	if pw_now and not _pw_was and _has_anim("power_up"):
		pw_pose_t = 0.62
	_pw_was = pw_now
	pw_pose_t = maxf(0.0, pw_pose_t - dt)
	if p.state == Player.FREE:
		if pw_pose_t > 0.0 and not p.has_ball:
			play("power_up", 0.06, 1.3)       # (v0.28) estalla el poder (sin balón; con él sigue botando)
		elif _calling():
			play("call_ball", 0.18)
		elif p.box_on:
			play("defense", 0.15, clampf(speed / 2.4, 0.3, 1.2))   # (v0.16) bloqueo de rebote: base ancha, brazos abiertos
		elif p.brake_t > 0.0 and not p.has_ball:
			play("brake", 0.08)
		elif p.has_ball:
			var base := "run_ball" if speed > 0.7 else "idle_ball"
			if p.hand == "L":
				base += "_L"
			var sp := clampf(speed / 5.0, 0.85, 1.35) if speed > 0.7 else 1.0
			play(base, 0.15, sp)
		elif p.defending and p.mark != null and p.dist_to(p.mark) < 3.2 and not p.intent.sprint and speed < 4.6:
			play("defense", 0.18, clampf(speed / 3.2, 0.35, 1.4))
		elif speed < 0.35:
			play("idle", 0.2)
		elif speed < 2.4:
			play("walk", 0.15, clampf(speed / 1.6, 0.6, 1.5))
		else:
			play("run", 0.15, clampf(speed / 5.4, 0.75, 1.45))
	elif p.state == Player.STUN:
		if p.st.get("stumble", false):
			# desequilibrio: el peso se le va hacia el lado al que iba y se recompone
			var grade := int(p.st.get("grade", 2))
			var mirror_side: bool = p.st.get("side", "R") != "L"
			# (Reborn) grado 3, «tobillos rotos»: caída propia (resbala, rodilla y mano al suelo, se levanta)
			var fall := grade == 3 and _has_anim("ankle_fall")
			if fall:
				play("ankle_fall_L" if mirror_side else "ankle_fall", 0.05)
			else:
				play("stumble_L" if mirror_side else "stumble", 0.06)
			# (v0.23) por grados: el ligero solo inclina (media animación, deprisa); el fuerte la estira entera a
			# lo largo de su duración
			var k := clampf(p.t / maxf(float(p.st.get("dur", 0.55)), 0.05), 0.0, 1.0)
			var L := ap.current_animation_length
			var at: float = clampf(p.t, 0.0, L - 0.001)
			if grade == 1:
				at = L * 0.55 * sin(k * PI)          # se inclina y vuelve sin llegar al final
			elif grade == 3:
				at = (L - 0.001) * minf(1.0, k * 1.05)
				if not fall:
					model.position.y = p.air - 0.16 * sin(k * PI)   # modelos sin la caída: baja el cuerpo
			ap.seek(clampf(at, 0.0, L - 0.001), true)
		else:
			play("brake", 0.08)
	elif p.state == Player.DRIB:
		var mv := str(p.st.get("move", ""))
		var an := str(p.st.get("anim", "crossover"))
		if mv == "spin":
			# giro: el cuerpo pivota y el modelo da la vuelta entera hacia el lado de la mano del balón
			var right_turn: bool = p.st.get("right_turn", true)
			an = "spin" if right_turn else "spin_L"
			var u_s := smoothstep(0.0, 1.0, clampf((p.t - 0.02) / 0.47, 0.0, 1.0))
			model.rotation.y = (-TAU if right_turn else TAU) * u_s
		play(an, 0.05)
		ap.seek(clampf(p.t, 0.0, ap.current_animation_length - 0.001), true)
	elif p.state == Player.ALLEY_RUN:
		play("run", 0.12, clampf(speed / 5.4, 0.75, 1.45))
	elif p.state == Player.FAKE:
		# finta: arranca el gesto de tiro y vuelve
		play("shoot", 0.06)
		var u := clampf(p.t / Player.FAKE_LEN, 0.0, 1.0)
		var want_f := Db.ev("shoot", "takeoff") * 0.85 * sin(PI * u)
		ap.seek(want_f, true)
	elif p.state == Player.SCREEN:
		# pantalla propia: base ancha y brazos cruzados; al recibir el choque, encaja el golpe
		var hit_t: float = p.st.get("hit_t", -9.0)
		if p.t - hit_t < Db.anim_info("screen_hit")["length"]:
			play("screen_hit", 0.05)
			ap.seek(clampf(p.t - hit_t, 0.0, ap.current_animation_length - 0.001), true)
		else:
			play("screen", 0.15)
	elif p.state == Player.POST:
		# juego de espaldas: bote bajo con la mano exterior; el paso se acelera al empujar
		play("post" + ("_L" if p.hand == "L" else ""), 0.15, clampf(0.8 + speed * 0.5, 0.8, 1.4))
	elif p.state == Player.SPIN:
		# giro: el cuerpo pivota (animación propia) y el modelo da la vuelta completa hacia el lado
		# por el que sale. Derecha: pivote en el pie izquierdo; izquierda: el espejo.
		var right_turn: bool = p.st.get("right_turn", true)
		play("spin" if right_turn else "spin_L", 0.05)
		ap.seek(clampf(p.t, 0.0, ap.current_animation_length - 0.001), true)
		var u_s := smoothstep(0.0, 1.0, clampf((p.t - 0.05) / 0.42, 0.0, 1.0))
		model.rotation.y = (-TAU if right_turn else TAU) * u_s
	else:
		var n: String = p.state
		# (v0.9) variantes: mate (una mano, hachazo, molino, alley), bandeja (europeo, bombita), tiro (fade),
		# pase (picado, sin mirar) y celebración estética
		var an_v := str(p.st.get("an", ""))
		if an_v != "" and n in ["dunk", "layup", "shoot", "pass", "celebrate"] and Db.anims.get(model_id, {}).get("anims", {}).has(an_v):
			n = an_v
		if n == "crossover" and p.st.get("from", "R") == "L":
			n = "crossover_L"
		if n == "layup" and p.st.get("hook", false):
			# gancho: el hombro libre apunta al aro (cuerpo de lado) desde la recogida hasta caer
			n = "hook"
			var k := smoothstep(0.0, 0.2, p.t) * (1.0 - smoothstep(Db.ev("hook", "land"), Db.ev("hook", "land") + 0.2, p.t))
			model.rotation.y = -PI * 0.5 * k
		play(n, 0.08)
		var want: float = p.t
		if n in SHOOTS:
			var rel := Db.ev("shoot", "release")
			want = (p.t - float(p.st["delay"])) if p.st["released"] else minf(p.t, rel - 0.02)
		if absf(ap.current_animation_position - want) > 0.03:
			ap.seek(clampf(want, 0.0, ap.current_animation_length - 0.001), true)
	_look(dt)

# ------------------------------------------------------------------ vida (v0.28): mirada, pedir el balón, pose de poder

var look_yaw := 0.0
var look_pitch := 0.0
var look_on := true
var _call_hold := 0.0
var _pw_was := false
var pw_pose_t := 0.0
const LOOK_YAW := 1.05        # la cabeza gira hasta 60° a cada lado
const LOOK_PITCH := 0.42

## ¿Pide el balón? Su equipo ataca, está quieto o casi, sin balón y sin un rival encima; lo pide a ratos (cada
## jugador a su ritmo) y siempre que la IA lo marca como «solo» tras un corte.
func _calling() -> bool:
	var g = p.game
	_call_hold = maxf(0.0, _call_hold - _dt)
	if g == null or p.has_ball or p.defending or g.phase != "live" or g.ball.holder == null or g.ball.holder.team != p.team:
		_call_hold = 0.0
		return false
	if not _has_anim("call_ball") or Vector2(p.vel.x, p.vel.z).length() > 2.0:
		_call_hold = 0.0
		return false
	if _call_hold > 0.0:
		return true              # una vez levanta el brazo, lo mantiene un momento (sin parpadeos)
	var want: bool = g.sim_time - p.wants_ball_t < 1.2
	if not want and fmod(g.sim_time + p.slot * 1.9 + p.team * 0.8, 4.0) < 1.6:
		want = true
		for r in g.teams[1 - p.team]:
			if r.dist_to(p) < 2.0:
				want = false
	if want:
		_call_hold = 0.8
	return want

## Punto al que mira: el balón; el que lo lleva mira al defensor que tiene cerca o al aro.
func _look_target():
	var g = p.game
	if g == null or g.ball == null:
		return null
	if p.state in [Player.STUN, Player.CELEBRATE, Player.SHOOT, Player.DUNK, Player.LAYUP, Player.SPIN] or pw_pose_t > 0.0:
		return null
	if p.state == Player.DRIB and str(p.st.get("move", "")) == "spin":
		return null
	if p.has_ball:
		var best = null
		var bd := 4.0
		for r in g.teams[1 - p.team]:
			if r.dist_to(p) < bd:
				bd = r.dist_to(p)
				best = r
		if best != null:
			return best.position + Vector3(0, best.H * 0.9, 0)
		return Court.rim()
	return g.ball.visual_pos if g.ball.state == Ball.S.HELD else g.ball.position

func _look(dt: float) -> void:
	if not bones.has("Head"):
		bones["Head"] = skel.find_bone("Head")
		bones["Neck"] = skel.find_bone("Neck")
	var hb: int = bones["Head"]
	if hb < 0 or not look_on:
		return
	var ty := 0.0
	var tp := 0.0
	var tgt = _look_target()
	if tgt != null:
		var head_w: Vector3 = skel.global_transform * skel.get_bone_global_pose(hb).origin
		var to: Vector3 = tgt - head_w
		var flat := Vector2(to.x, to.z).length()
		if flat > 0.25:
			var off: float = wrapf(atan2(to.x, to.z) - p.yaw - model.rotation.y, -PI, PI)
			# con el balón justo detrás no se parte el cuello: mira al frente
			ty = clampf(off, -LOOK_YAW, LOOK_YAW) if absf(off) < 2.5 else 0.0
			tp = clampf(atan2(to.y, flat), -LOOK_PITCH, LOOK_PITCH)
	var k := clampf(dt * 7.0, 0.0, 1.0)
	look_yaw = lerpf(look_yaw, ty, k)
	look_pitch = lerpf(look_pitch, tp, k)
	if absf(look_yaw) < 0.01 and absf(look_pitch) < 0.01:
		return
	# giro en el espacio del esqueleto: la mitad en el cuello y la mitad en la cabeza
	var sb: Basis = skel.global_transform.basis.orthonormalized()
	var face: float = p.yaw + model.rotation.y
	var side_w := Vector3(cos(face), 0, -sin(face))        # eje lateral del jugador en el mundo
	for step in 2:
		var bi: int = bones["Neck"] if step == 0 else hb
		if bi < 0:
			continue
		var rw := Basis(Vector3.UP, look_yaw * 0.5) * Basis(side_w, -look_pitch * 0.5)
		var rs: Basis = sb.inverse() * rw * sb
		var gp: Transform3D = skel.get_bone_global_pose(bi)
		var par := skel.get_bone_parent(bi)
		var pb: Basis = skel.get_bone_global_pose(par).basis if par >= 0 else Basis.IDENTITY
		var nb: Basis = (pb.inverse() * (rs * gp.basis)).orthonormalized()
		skel.set_bone_pose_rotation(bi, nb.get_rotation_quaternion())

# ------------------------------------------------------------------ manos y balón

func _has_anim(nm: String) -> bool:
	return Db.anims.get(model_id, {}).get("anims", {}).has(nm)

func _bone_pos(name: String) -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(bones[name]).origin

## [punto de la palma, normal que sale de la palma]. (v0.12) Con los cinco dedos la normal sale de la
## dirección de los dedos y del través de la mano (índice → meñique): no depende de cuánto se doblen los dedos.
## Misma regla que anims.palm_normal() en Blender.
func palm(side: String) -> Array:
	var n := "Left" if side == "L" else "Right"
	var h := _bone_pos(n + "Hand")
	var f1 := _bone_pos(n + "Fingers1")
	var d := (f1 - h).normalized()
	var nv: Vector3
	if five_fingers:
		var across := (_bone_pos(n + "Index1") - _bone_pos(n + "Little1")).normalized()
		nv = (d.cross(across) if side == "L" else across.cross(d)).normalized()
	else:
		var f2 := _bone_pos(n + "Fingers2")
		nv = ((f2 - f1) - d * (f2 - f1).dot(d)).normalized()
	return [h.lerp(f1, 0.6), nv]

## Posición dibujada del balón si lo lleva este jugador. Misma regla que blender/render_review.py.
func ball_visual() -> Vector3:
	var v := _ball_visual_raw()
	# (v0.5) al cambiar de regla (fin de un regate, fin del giro...) el balón no salta: se funde en 0,1 s
	if p.state == Player.DRIB and not is_same(p.st, _mode_st):
		_mode_st = p.st
		_drib_gen += 1     # cada regate nuevo (también encadenado) cuenta como cambio de regla
	var mode := "drib%d" % _drib_gen if p.state == Player.DRIB and str(p.st.get("move", "")) != "spin" else cur
	var fr := _upd_n
	var cont := fr - _ball_frame <= 1 and _last_ball != Vector3.ZERO
	if cont and mode != _ball_mode and v.distance_to(_last_ball) > 0.04:
		_blend_from = _last_ball
		_blend_len = BALL_BLEND
		_blend_t = _blend_len
	elif not cont:
		_blend_t = 0.0
	if _blend_t > 0.0:
		var u := 1.0 - _blend_t / _blend_len
		v = _away_from_torso(_blend_from.lerp(v, u * u * (3.0 - 2.0 * u)), 0.26)
		_blend_t -= _dt
	_ball_mode = mode
	_ball_frame = fr
	_last_ball = v
	return v

## Aparta un punto del eje del tronco (cadera → pecho alto) hasta `min_d` (solo mientras el balón no va en
## una mano: en una fusión entre reglas, la línea recta podía cortar el cuerpo, p. ej. por detrás → giro).
func _away_from_torso(pt: Vector3, min_d: float) -> Vector3:
	if not bones.has("Hips"):
		bones["Hips"] = skel.find_bone("Hips")
		bones["UpperChest"] = skel.find_bone("UpperChest")
	if bones["Hips"] < 0 or bones["UpperChest"] < 0:
		return pt
	var a: Vector3 = _bone_pos("Hips")
	var b: Vector3 = _bone_pos("UpperChest")
	var ab := b - a
	var u := clampf((pt - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	var c := a + ab * u
	var d := pt - c
	if d.length() >= min_d:
		return pt
	if d.length() < 1e-4:
		d = Vector3(sin(p.yaw), 0, cos(p.yaw))
	return c + d.normalized() * min_d

var _upd_n := 0                 # cuántas veces se ha llamado a update() (un fotograma dibujado cada una)
var _dt := 1.0 / 60.0

## Regates (v0.5): el balón sale de una mano, bota en un punto del suelo (fijo en la cancha desde que sale:
## ya no se mueve con el cuerpo) y llega a la otra mano. Los tramos y puntos vienen de anim_events.json.
func _drib_ball() -> Vector3:
	var R := Ball.R
	var anim := str(p.st.get("anim", ""))
	var info: Dictionary = Db.anims.get(model_id, {}).get("anims", {}).get(anim, {})
	if not is_same(_drib_st, p.st):
		_drib_st = p.st
		_drib_seg = {}
	var hand_now := str(info.get("hand_from", p.st.get("from", "R")))
	var segs: Array = info.get("ball", [])
	var tt: float = p.t
	var tempo: float = maxf(float(p.st.get("tempo", 1.0)), 0.1)
	for i in segs.size():
		var b: Dictionary = segs[i]
		if tt < float(b["rel"]):
			hand_now = str(b["from"])
			break
		if tt < float(b["catch"]):
			if not _drib_seg.has(i):
				# sale de la palma de ahora (sigue a la mano); si el balón venía de otro sitio (regate
				# encadenado con el balón aún en el aire), de donde estaba, para no saltar
				var pr0: Array = palm(str(b["from"]))
				var held: Vector3 = pr0[0] + pr0[1] * (R + 0.012)
				var start: Vector3 = held if _last_ball == Vector3.ZERO or _last_ball.distance_to(held) < 0.15 else _last_ball
				_drib_seg[i] = {"p0": start, "fl": Vector3.ZERO, "snd": false}
			var sg: Dictionary = _drib_seg[i]
			if tt < float(b["floor"]):
				# (v0.12) el punto de bote va pegado al cuerpo hasta que el balón toca el suelo: antes se
				# extrapolaba con la velocidad del momento de soltar (la del amago, hacia el otro lado) y el
				# balón botaba por fuera del cuerpo cuando el jugador salía en la otra dirección
				var lp := Vector3(float(b["pt"][0]), 0.0, -float(b["pt"][1]))
				var fl: Vector3 = skel.global_transform * lp
				fl.y = R
				sg["fl"] = fl
				var u := (tt - float(b["rel"])) / maxf(float(b["floor"]) - float(b["rel"]), 0.001)
				var dn := (sg["p0"] as Vector3).lerp(fl, u)                      # de lado, a ritmo constante
				dn.y = lerpf((sg["p0"] as Vector3).y, fl.y, u * u * 0.35 + u * 0.65)   # sale empujado y acelera hacia el suelo
				return dn
			if sg["fl"] == Vector3.ZERO:
				var lp2 := Vector3(float(b["pt"][0]), 0.0, -float(b["pt"][1]))
				var fl2: Vector3 = skel.global_transform * lp2
				fl2.y = R
				sg["fl"] = fl2
			if not sg["snd"]:
				sg["snd"] = true
				Sfx.play("bounce", -5.0, 0.95 + randf() * 0.1)
			var pr: Array = palm(str(b["to"]))
			var tgt: Vector3 = pr[0] + pr[1] * (R + 0.012)
			var u2 := (tt - float(b["floor"])) / maxf(float(b["catch"]) - float(b["floor"]), 0.001)
			var up := (sg["fl"] as Vector3).lerp(tgt, u2)
			up.y = lerpf((sg["fl"] as Vector3).y, tgt.y, 1.0 - (1.0 - u2) * (1.0 - u2) * 0.35 - (1.0 - u2) * 0.65)   # sube frenando
			return up
		hand_now = str(b["to"])
	var ph: Array = palm(hand_now)
	return ph[0] + ph[1] * (R + 0.012)

## (v0.12) Bote de verdad (ver blender/anims.py, dribble_arm2): mientras la mano empuja (fase < rel) el balón
## va pegado a la palma; luego cae acelerando hasta el suelo (fase 0,5), sube frenando y llega a la palma en
## 1,0, donde la mano lo recibe. Bota algo por delante en carrera.
func _dribble_ball(phase: float, rel: float, pr: Array) -> Vector3:
	var R := Ball.R
	var on_palm: Vector3 = pr[0] + pr[1] * (R + 0.012)
	on_palm.y = maxf(on_palm.y, R)
	var prev := _last_phase
	_last_phase = phase
	if phase < rel:
		_rel_pt = on_palm
		_rel_anim = cur
		return on_palm
	if _rel_anim != cur or _rel_pt == Vector3.ZERO:
		# se entra al bote a mitad de ciclo (otra animación antes): se sale de donde estaba el balón dibujado
		_rel_pt = _last_ball if _last_ball != Vector3.ZERO and _last_ball.distance_to(on_palm) < 0.8 else on_palm
		_rel_anim = cur
	var fwd := Vector3(sin(p.yaw), 0, cos(p.yaw))
	var spd := Vector2(p.vel.x, p.vel.z).length()
	var floor_pt: Vector3 = Vector3(pr[0].x, R, pr[0].z) + fwd * (0.04 + 0.05 * clampf(spd / 5.0, 0.0, 1.0))
	if phase < 0.5:
		var s := (phase - rel) / (0.5 - rel)
		var f := 0.4 * s + 0.6 * s * s                 # sale empujado y acelera hacia el suelo
		var xz := _rel_pt.lerp(floor_pt, s)
		return Vector3(xz.x, lerpf(_rel_pt.y, R, f), xz.z)
	var u := (phase - 0.5) / 0.5
	var g := 1.0 - (0.4 * (1.0 - u) + 0.6 * (1.0 - u) * (1.0 - u))   # sube frenando hasta la mano
	var xz2 := floor_pt.lerp(on_palm, u)
	return Vector3(xz2.x, lerpf(R, on_palm.y, g), xz2.z)

func _ball_visual_raw() -> Vector3:
	if p.state == Player.DRIB and str(p.st.get("move", "")) != "spin":
		return _drib_ball()
	var R := Ball.R
	var n := cur
	var info := Db.anim_info(n)
	var two := str(info.get("two_hand_until", ""))
	if p.state == Player.CATCH or (two != "" and p.state != Player.FREE and p.t <= Db.ev(n, two, 99.0) + (float(p.st.get("delay", 0.0)) if n in SHOOTS else 0.0)):
		var l := palm("L")
		var r := palm("R")
		return (l[0] + r[0]) * 0.5
	if n.begins_with("idle_ball") or n.begins_with("run_ball") or n.begins_with("post"):
		var hs := "L" if n.ends_with("_L") else "R"
		var pr := palm(hs)
		var c: Vector3 = pr[0]
		var phase := fmod(ap.current_animation_position, info["length"]) / float(info["length"])
		if _last_phase < 0.5 and phase >= 0.5:
			Sfx.play("bounce", -6.0 + randf() * 2.0, 0.95 + randf() * 0.1)
		var rel := Db.ev(n, "release", -1.0) / float(info["length"])
		if rel <= 0.0 or not five_fingers:
			# modelo antiguo (sin el ciclo de empuje): el balón sube y baja bajo la palma
			_last_phase = phase
			var top := maxf(c.y - R, R)
			var y := R + (top - R) * pow((phase - 0.5) / 0.5, 2.0)
			return Vector3(c.x, y, c.z) + Vector3(pr[1].x, 0, pr[1].z) * 0.05
		return _dribble_ball(phase, rel, pr)
	
	if n.begins_with("crossover"):
		var from: String = p.st.get("from", "R")
		var to := "L" if from == "R" else "R"
		var a: Vector3 = palm(from)[0]
		var b: Vector3 = palm(to)[0]
		var u := clampf(p.t / float(info["length"]), 0.0, 1.0)
		var xz := a.lerp(b, smoothstep(0.0, 1.0, u))
		var hy := lerpf(a.y, b.y, u)
		if _last_phase < 0.5 and u >= 0.5:
			Sfx.play("bounce", -6.0)
		_last_phase = u
		return Vector3(xz.x, R + (hy - R) * absf(cos(PI * u)), xz.z)
	var side := str(info.get("hand", "R"))
	var pr2 := palm(side if side in ["L", "R"] else "R")
	return pr2[0] + pr2[1] * (R + 0.012)
