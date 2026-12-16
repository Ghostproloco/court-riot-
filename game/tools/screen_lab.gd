## Revisión de la pantalla (no es parte del juego). Ejecuta ScreenScenario con y sin pantalla, guarda
## las trayectorias en JSON y, con --visual, hace capturas desde arriba y desde la cámara del partido.
##   godot --headless --path game res://tools/screen_lab.tscn -- --out=/ruta --tag=antes
##   xvfb-run godot --path game res://tools/screen_lab.tscn -- --out=/ruta --tag=despues --visual
extends Node

var out := "/tmp"
var tag := "x"
var visual := false
var cam_top: Camera3D
var snaps := []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--tag="):
			tag = a.substr(6)
		elif a == "--visual":
			visual = true
	var res := {}
	for ws in [false, true]:
		var m := Match.new()
		m.configure({"mode": "match", "headless": not visual, "seed": 5, "human": "kai", "format": 2, "control": "single",
			"difficulty": "normal", "minutes": 3.0, "target": 21, "lineup_seed": 0})
		add_child(m)
		m.set_physics_process(false)
		await get_tree().process_frame
		var cb := Callable()
		if visual:
			m.hud.visible = false
			m.touch.visible = false
			cam_top = Camera3D.new()
			m.add_child(cam_top)
			cam_top.fov = 38.0
			cam_top.global_position = Vector3(1.2, 9.5, 10.6)
			cam_top.look_at(Vector3(1.0, 0.0, 5.9), Vector3.UP)
			cam_top.current = true
			snaps = [0.25, 0.55, 0.85, 1.15]
			var label := "con" if ws else "sin"
			cb = func(t: float) -> void:
				await get_tree().process_frame
				if not snaps.is_empty() and t >= snaps[0]:
					var k: float = snaps.pop_front()
					var img := get_viewport().get_texture().get_image()
					img.save_png("%s/%s_pantalla_%s_%03d.png" % [out, tag, label, int(k * 100)])
		var r: Dictionary = await ScreenScenario.run(m, ws, 1.6, cb)
		res["con" if ws else "sin"] = r
		print("%s pantalla: separación base-defensor %.2f m · el defensor queda a %.2f m de su sitio · contacto %.2f s · recorrido defensor %.2f m · vel. máx %.2f (límite %.2f) · salto máx por fotograma %.2f m/s · frenado restante %.2f" % [
			"CON" if ws else "SIN", r["sep"], r["lag"], r["contact_t"], r["path_d1"], r["max_speed"], r["d1_max_speed_allowed"], r["max_jump"], r["screened_t"]])
		m.queue_free()
		await get_tree().process_frame
	for k in [0.8, 1.0, 1.2]:
		print("  a %.1f s: separación sin pantalla %.2f m, con pantalla %.2f m (+%.2f)" % [k, res["sin"]["sep_at"][k], res["con"]["sep_at"][k], res["con"]["sep_at"][k] - res["sin"]["sep_at"][k]])
	var fs: Array = res["sin"]["frames"]
	var fc: Array = res["con"]["frames"]
	var best := 0.0
	var best_t := 0.0
	var win := 0
	for i in mini(fs.size(), fc.size()):
		var dsep: float = Vector2(fc[i]["kai"][0] - fc[i]["d1"][0], fc[i]["kai"][1] - fc[i]["d1"][1]).length() - Vector2(fs[i]["kai"][0] - fs[i]["d1"][0], fs[i]["kai"][1] - fs[i]["d1"][1]).length()
		if dsep > best:
			best = dsep
			best_t = fc[i]["t"]
		if float(fs[i]["contest"]) - float(fc[i]["contest"]) >= 0.2:
			win += 1
	var bi := int(round(best_t * 60.0)) - 1
	print("  máximo: +%.2f m de separación a los %.2f s (presión si tira ahí: %.2f sin pantalla, %.2f con ella)" % [best, best_t, fs[bi]["contest"], fc[bi]["contest"]])
	print("  ventana con al menos 0,2 menos de presión: %.2f s · choque: %s" % [win / 60.0, str(res["con"]["hit"])])
	res["peak"] = {"gain": best, "t": best_t, "window": win / 60.0}
	print("DIFERENCIA (%s): el base gana %.2f m de separación; el defensor pierde %.2f m respecto a su sitio" % [tag,
		res["con"]["sep"] - res["sin"]["sep"], res["con"]["lag"] - res["sin"]["lag"]])
	var f := FileAccess.open("%s/pantalla_%s.json" % [out, tag], FileAccess.WRITE)
	f.store_string(JSON.stringify(res))
	f.close()
	get_tree().quit()
