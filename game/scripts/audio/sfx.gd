## Efectos de sonido con un pequeño grupo de reproductores reutilizables (sin crear nodos en partido).
extends Node

const NAMES := ["bounce", "bounce_soft", "swish", "rim", "board", "squeak1", "squeak2", "cheer", "buzzer",
	"whistle", "whoosh", "catch", "slam", "ui_click", "perfect",
	"slam_big", "crowd_ooh", "skill_on", "pass_snap", "spin_whoosh",   # (v0.10)
	"reward"]   # (v0.11)
var streams := {}
var pool: Array[AudioStreamPlayer] = []
var crowd: AudioStreamPlayer
var next := 0
# (v0.22) música propia (tools/gen_music.py): un reproductor con fundido entre pistas
var music_player: AudioStreamPlayer
var music_name := ""
var music_gain := 0.0
var music_want := ""        # pista pedida (aunque el volumen esté a 0, para volver a ponerla)
var _music_cache := {}
var _fade := 0.0

func _ready() -> void:
	for n in NAMES:
		streams[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	crowd = AudioStreamPlayer.new()
	var s: AudioStreamWAV = load("res://assets/sfx/crowd_loop.wav")
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = s.get_length() * s.mix_rate
	crowd.stream = s
	add_child(crowd)
	music_player = AudioStreamPlayer.new()
	add_child(music_player)

func music_vol() -> float:
	return float(Save.setting("music")) if Save.data.size() > 0 else 0.5

## Pone una pista en bucle («menu» o «match»); si ya suena, solo ajusta el volumen. "" la para.
func music(name: String, gain_db := 0.0) -> void:
	music_gain = gain_db
	music_want = name
	if name == "" or music_vol() <= 0.01:
		music_player.stop()
		music_name = ""
		return
	if name == music_name and music_player.playing:
		music_player.volume_db = gain_db + linear_to_db(music_vol())
		return
	if not _music_cache.has(name):
		var path := "res://assets/music/%s.ogg" % name
		if not ResourceLoader.exists(path):
			return
		var st = load(path)
		if st is AudioStreamOggVorbis:
			st.loop = true
		_music_cache[name] = st
	music_name = name
	music_player.stream = _music_cache[name]
	music_player.volume_db = -40.0
	_fade = 1.0
	music_player.play()

## Volumen cambiado en AJUSTES.
func music_refresh() -> void:
	if music_vol() <= 0.01:
		music_player.stop()
		music_name = ""
	elif music_player.playing:
		music_player.volume_db = music_gain + linear_to_db(music_vol())
	elif music_want != "":
		music(music_want, music_gain)

func _process(dt: float) -> void:
	if _fade > 0.0 and music_player != null and music_player.playing:
		_fade = maxf(0.0, _fade - dt / 1.2)
		var target := music_gain + linear_to_db(music_vol())
		music_player.volume_db = lerpf(target, -40.0, _fade * _fade)

func vol() -> float:
	return float(Save.setting("sfx")) if Save.data.size() > 0 else 0.8

func play(name: String, gain_db := 0.0, pitch := 1.0) -> void:
	if not streams.has(name) or vol() <= 0.01:
		return
	var p := pool[next]
	next = (next + 1) % pool.size()
	p.stream = streams[name]
	p.volume_db = gain_db + linear_to_db(vol())
	p.pitch_scale = pitch
	p.play()

func crowd_on(on: bool, level := -14.0) -> void:
	if on and Save.setting("crowd") and vol() > 0.01:
		crowd.volume_db = level + linear_to_db(vol())
		if not crowd.playing:
			crowd.play()
	else:
		crowd.stop()
