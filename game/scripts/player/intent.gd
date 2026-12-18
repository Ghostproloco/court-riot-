## Lo que un jugador quiere hacer este fotograma. Lo rellenan HumanInput o la IA (mismas reglas para ambos).
## Los campos son ACCIONES, no botones: HumanInput traduce cada botón según la situación (ver HumanInput.context).
class_name Intent
extends RefCounted

var move := Vector2.ZERO      # dirección en el suelo (x, z del mundo), longitud 0..1
var sprint := false
var shoot_down := false       # TIRAR con balón / SALTAR (tapón o rebote) sin balón
var shoot_up := false         # acaba de soltar TIRAR (toque breve = finta)
var shoot_held := false
var pass_down := false        # PASAR (con balón)
var action_down := false      # REGATE / GIRO / ESPALDAS (con balón) · ROBAR (en defensa)
var call_down := false        # PEDIR el balón (sin balón, en ataque)
var screen_down := false      # poner PANTALLA (sin balón, en ataque)
var cut_down := false         # CORTE hacia el aro (sin balón, en ataque)
var guard_held := false       # DEFENSA intensa: pegarse a tu marca (en defensa, mantener)
var box_held := false         # (v0.16) BLOQUEAR el rebote (balón en el aire, mantener)
var switch_down := false      # CAMBIAR de jugador (solo en el modo de control de equipo)
var skill_down := false       # (v0.9) lanzar la habilidad activa equipada
var power_down := false       # (v0.28) lanzar el RIOT POWER (barra llena)
var pass_dir := Vector2.ZERO  # dirección preferida para el pase
var drib_dir := Vector2.ZERO  # joystick en el momento de pulsar REGATE (elige el regate; v0.5)
var face := Vector2.ZERO      # hacia dónde mirar si no se mueve (defensa)
var release_bias := 0.0       # solo IA: segundos de error al soltar el tiro
var press_id := -1            # pulsación humana que provocó la acción de este paso (registro)
var tap_dur := -1.0           # duración real del toque de TIRAR al soltarlo (s); -1 = desconocida

func clear() -> void:
	move = Vector2.ZERO
	sprint = false
	shoot_down = false
	shoot_up = false
	shoot_held = false
	pass_down = false
	action_down = false
	call_down = false
	screen_down = false
	cut_down = false
	guard_held = false
	box_held = false
	switch_down = false
	skill_down = false
	power_down = false
	pass_dir = Vector2.ZERO
	drib_dir = Vector2.ZERO
	face = Vector2.ZERO
	press_id = -1
	tap_dur = -1.0
