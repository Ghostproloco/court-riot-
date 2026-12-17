## Reglas arcade de COURT RIOT (lógica pura, sin nodos: se prueba en tests/test_rules.gd).
## - Interior 2 puntos, exterior 3. Gana quien llegue a `target` (21).
## - Tiempo máximo configurable (3 min). Empate al acabar: prórroga, gana la siguiente canasta.
## - Reloj de posesión de 12 s. Tras robo o rebote defensivo hay que sacar el balón fuera del arco.
## - Una canasta sin haber sacado el balón no vale y la posesión cambia.
class_name MatchRules
extends RefCounted

signal event(kind: String, info: Dictionary)

var target := 21
var time_limit := 180.0
var shot_clock_max := 12.0

var score := [0, 0]
var time_left := 180.0
var shot_clock := 12.0
var possession := 0
var need_clear := false
var overtime := false
var over := false
var winner := -1
var running := false          # el reloj corre solo con balón vivo
var shot_clock_on := true     # se para con el balón en el aire tras un tiro
var training := false
var no_overtime := false      # desafíos: al acabar el tiempo termina aunque haya empate (winner -1)
# (v0.18) canasta sobre la bocina: si el tiempo se acaba con un tiro en el aire, se espera a ver si entra
var shot_air := false
var await_buzzer := false

func setup(cfg: Dictionary) -> void:
	target = int(cfg.get("target", 21))
	time_limit = float(cfg.get("time_limit", 180.0))
	shot_clock_max = float(cfg.get("shot_clock", 12.0))
	training = bool(cfg.get("training", false))
	no_overtime = bool(cfg.get("no_overtime", false))
	score = [0, 0]
	time_left = time_limit
	shot_clock = shot_clock_max
	possession = int(cfg.get("first", 0))
	# (v0.18) LAST SHOT: marcador inicial
	var s0 = cfg.get("score", [0, 0])
	if s0 is Array and s0.size() == 2:
		score = [int(s0[0]), int(s0[1])]
	shot_air = false
	await_buzzer = false
	need_clear = false
	overtime = false
	over = false
	winner = -1
	running = false
	shot_clock_on = true

func tick(dt: float) -> void:
	if over or not running or training:
		return
	if time_left > 0.0 and not overtime:
		time_left = maxf(0.0, time_left - dt)
		if time_left <= 0.0:
			if shot_air:
				# (v0.18) tiro en el aire: decide el tiro (shot_over o basket)
				await_buzzer = true
				running = false
				event.emit("buzzer_wait", {})
			else:
				_time_up()
			return
	if shot_clock_on:
		shot_clock -= dt
		if shot_clock <= 0.0:
			shot_clock = 0.0
			running = false
			event.emit("shot_clock", {"team": possession})

func _time_up() -> void:
	running = false
	if score[0] == score[1] and no_overtime:
		_finish(-1)
	elif score[0] == score[1]:
		overtime = true
		event.emit("overtime", {})
	else:
		_finish(0 if score[0] > score[1] else 1)

func _finish(w: int) -> void:
	over = true
	winner = w
	running = false
	event.emit("game_over", {"winner": w})

## Una canasta entra. `cleared`: si el equipo había sacado el balón cuando tiró.
## Devuelve {counted, points, reason}.
func basket(team: int, points: int, cleared: bool) -> Dictionary:
	if over:
		return {"counted": false, "points": 0, "reason": "over"}
	if not cleared:
		event.emit("no_clear", {"team": team})
		change_possession(1 - team, false)
		return {"counted": false, "points": 0, "reason": "no_clear"}
	score[team] += points
	event.emit("score", {"team": team, "points": points})
	shot_air = false
	if await_buzzer:
		await_buzzer = false
		_time_up()
		return {"counted": true, "points": points, "reason": "buzzer"}
	if training:
		change_possession(team, false)
	elif overtime or score[team] >= target:
		_finish(team)
	else:
		change_possession(1 - team, false)
	return {"counted": true, "points": points, "reason": ""}

## Cambio de posesión. `must_clear`: true tras robo o rebote defensivo.
func change_possession(team: int, must_clear: bool) -> void:
	var changed := team != possession
	possession = team
	need_clear = must_clear and changed
	reset_shot_clock()
	if changed:
		event.emit("possession", {"team": team, "clear": need_clear})

func reset_shot_clock() -> void:
	shot_clock = shot_clock_max
	shot_clock_on = true

func shot_released() -> void:
	shot_clock_on = false
	shot_air = true

## (v0.18) El tiro ya no puede entrar (rebote, fuera, tapón...). Si se esperaba a la bocina, acaba el tiempo.
func shot_over() -> void:
	shot_air = false
	if await_buzzer and not over:
		await_buzzer = false
		_time_up()

## El balón toca el aro: el reloj de posesión se reinicia para quien lo recupere.
func rim_touched() -> void:
	shot_clock = shot_clock_max
	shot_clock_on = false

func cleared() -> void:
	if need_clear:
		need_clear = false
		event.emit("cleared", {"team": possession})
