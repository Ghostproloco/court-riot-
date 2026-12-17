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
