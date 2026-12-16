## Entrada de botones (táctil, teclado y mando) con pulsaciones identificadas.
## Cada pulsación recibe un número (id), la SITUACIÓN en la que empezó (lo que decía el botón al tocarlo) y la
## hora real del evento. Así la acción queda ligada a esa pulsación aunque cambie la situación antes del
## siguiente paso de física (p. ej. pulsas PEDIR y el balón llega: esa pulsación sigue siendo PEDIR, no TIRAR).
## Los eventos se guardan y se entregan en el SIGUIENTE paso de física (este autoload procesa antes que el
## partido), así nunca se pierde un toque rápido aunque los FPS sean bajos.
extends Node

const BUTTONS := ["shoot", "pass", "action", "sprint"]

var stick := Vector2.ZERO           # -1..1, ya con zona muerta aplicada
var held := {}                      # botón -> bool
var active := false                 # hay controles táctiles en pantalla
var ctx_provider: Callable          # devuelve la situación actual (lo pone el partido)
var _next_id := 1
var _cur := {}                      # botón -> pulsación en curso {id, btn, ctx, t0, t1, src}
var _pending: Array = []            # eventos aún no entregados
var events: Array = []              # eventos de ESTE paso de física: {type: "down"/"up", press}

func _ready() -> void:
	process_physics_priority = -100
	if OS.has_feature("web"):
		_install_web_timing()

# ------------------------------------------------------------------ hora real del toque en la web
# Godot procesa los eventos táctiles una vez por fotograma: a 6 FPS un toque de 60 ms se mediría como
# ~330 ms (pulsar en un fotograma y soltar en el siguiente) y una finta acabaría en tiro. En la web, el
# navegador sabe la hora exacta de cada toque (event.timeStamp): la guardamos en JavaScript y, al soltar,
# usamos esa duración. Fuera de la web no hace falta (el sistema entrega los eventos sin ese retraso).
const WEB_JS := """
(function () {
	if (window.crTouch) return;
	var T = window.crTouch = {start: {}, ended: []};
	function norm(c) {
		var cv = document.querySelector('canvas');
		var r = cv ? cv.getBoundingClientRect() : {left: 0, top: 0, width: window.innerWidth, height: window.innerHeight};
		return [(c.clientX - r.left) / Math.max(1, r.width), (c.clientY - r.top) / Math.max(1, r.height)];
	}
	function down(e) { for (var i = 0; i < e.changedTouches.length; i++) T.start[e.changedTouches[i].identifier] = e.timeStamp; }
	function up(e) {
		for (var i = 0; i < e.changedTouches.length; i++) {
			var c = e.changedTouches[i], t0 = T.start[c.identifier];
			if (t0 === undefined) continue;
			delete T.start[c.identifier];
			var p = norm(c);
			T.ended.push({id: c.identifier, ms: e.timeStamp - t0, x: p[0], y: p[1], t: e.timeStamp});
			if (T.ended.length > 32) T.ended.shift();
		}
	}
	window.addEventListener('touchstart', down, {capture: true, passive: true});
	window.addEventListener('touchend', up, {capture: true, passive: true});
	window.addEventListener('touchcancel', up, {capture: true, passive: true});
	// duración (ms) del toque que acaba de terminar: por identificador o, si no coincide, el más cercano
	window.crTouchMs = function (id, x, y) {
		// los toques que el juego no ha recogido (menús, pausa...) caducan: si no, se emparejarían mal
		var now = performance.now();
		T.ended = T.ended.filter(function (e) { return now - e.t < 1500; });
		var best = -1, bd = 0.08;
		for (var i = 0; i < T.ended.length; i++) {
			var e = T.ended[i];
			if (e.id === id) { best = i; break; }
			var d = Math.hypot(e.x - x, e.y - y);
			if (d < bd) { bd = d; best = i; }
		}
		if (best < 0) return -1;
		var ms = T.ended[best].ms;
		T.ended.splice(best, 1);
		return ms;
	};
})();
"""
var _web_timing := false

func _install_web_timing() -> void:
	JavaScriptBridge.eval(WEB_JS, true)
	_web_timing = true

## Duración real (ms) de un toque que acaba de soltarse, medida por el navegador; -1 si no se sabe.
## pos_norm: posición del toque en la pantalla (0..1), para emparejarlo si el identificador no coincide.
func web_touch_ms(idx: int, pos_norm: Vector2) -> float:
	if not _web_timing:
		return -1.0
	var v = JavaScriptBridge.eval("window.crTouchMs ? window.crTouchMs(%d, %f, %f) : -1" % [idx, pos_norm.x, pos_norm.y], true)
	return float(v) if v != null else -1.0

func _physics_process(_dt: float) -> void:
	events = _pending
	_pending = []

## Teclado y mando: las mismas acciones, con su hora real.
func _input(e: InputEvent) -> void:
	if not (e is InputEventKey or e is InputEventJoypadButton):
		return
	if e is InputEventKey and (e as InputEventKey).echo:
		return
	for b in BUTTONS:
		if e.is_action(b):
			if e.is_pressed():
				press(b, "", "key")
			else:
				release(b)

func _ctx_now() -> String:
	return ctx_provider.call() if ctx_provider.is_valid() else ""

## ctx: situación en la que se tocó ("" = la que haya ahora).
func press(btn: String, ctx := "", src := "touch") -> int:
	if held.get(btn, false):
		return -1
	held[btn] = true
	var pr := {"id": _next_id, "btn": btn, "ctx": ctx if ctx != "" else _ctx_now(), "t0": Time.get_ticks_usec(), "t1": -1, "src": src}
	_next_id += 1
	_cur[btn] = pr
	_pending.append({"type": "down", "press": pr})
	return pr["id"]

## real_ms: duración medida fuera del motor (navegador); si no se sabe (-1), se usa la hora de ahora.
func release(btn: String, real_ms := -1.0) -> void:
	if not held.get(btn, false):
		return
	held[btn] = false
	var pr: Dictionary = _cur.get(btn, {})
	if pr.is_empty():
		return
	pr["t1"] = Time.get_ticks_usec()
	pr["ms_engine"] = int((int(pr["t1"]) - int(pr["t0"])) / 1000)   # lo que mide el motor (para comparar)
	if real_ms >= 0.0:
		pr["t1"] = int(pr["t0"]) + int(real_ms * 1000.0)
		pr["src"] = "touch_web"
	_cur.erase(btn)
	_pending.append({"type": "up", "press": pr})

func is_held(btn: String) -> bool:
	return held.get(btn, false)

## Compatibilidad (pruebas y código antiguo): ¿se pulsó / soltó en este paso?
func just_pressed(btn: String) -> bool:
	for e in events:
		if e["type"] == "down" and e["press"]["btn"] == btn:
			return true
	return false

func just_released(btn: String) -> bool:
	for e in events:
		if e["type"] == "up" and e["press"]["btn"] == btn:
			return true
	return false

func clear() -> void:
	stick = Vector2.ZERO
	for a in held.keys():
		held[a] = false
	_cur = {}
	_pending = []
	events = []
