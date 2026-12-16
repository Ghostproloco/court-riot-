extends Node
func _ready() -> void:
	var probs := []
	var timing := {}
	var contests := []
	var kinds := {}
	for seed in [1000, 1001, 1002]:
		var m := Match.new()
		m.configure({"mode": "match", "headless": true, "ai_only": true, "seed": seed, "minutes": 3.0, "target": 21, "difficulty": "normal"})
		add_child(m)
		m.set_physics_process(false)
		for i in 60 * 300:
			m.step(1.0 / 60.0)
			if m.phase == "over":
				break
		for e in m.log_events:
			kinds[e[1]] = kinds.get(e[1], 0) + 1
			if e[1] == "shot":
				probs.append(snappedf(e[2]["prob"], 0.01))
				timing[e[2]["timing"]] = timing.get(e[2]["timing"], 0) + 1
				contests.append(snappedf(e[2]["contest"], 0.01))
		m.queue_free()
	print("eventos ", kinds)
	print("timing ", timing)
	print("probs ", probs)
	print("contest ", contests)
	get_tree().quit()
