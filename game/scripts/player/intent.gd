## Lo que un jugador quiere hacer este fotograma. Lo rellenan HumanInput o la IA (mismas reglas para ambos).
class_name Intent
extends RefCounted

var move := Vector2.ZERO      # dirección en el suelo (x, z del mundo), longitud 0..1
var sprint := false
var shoot_down := false       # acaba de pulsar TIRAR / TAPÓN
var shoot_up := false         # acaba de soltar TIRAR
var shoot_held := false
var pass_down := false        # PASAR (con balón) / PEDIR (sin balón)
var action_down := false      # REGATE (con balón) / ROBAR (sin balón)
var switch_down := false      # CAMBIAR de jugador (defensa)
var pass_dir := Vector2.ZERO  # dirección preferida para el pase
var face := Vector2.ZERO      # hacia dónde mirar si no se mueve (defensa)
var release_bias := 0.0       # solo IA: segundos de error al soltar el tiro

func clear() -> void:
	move = Vector2.ZERO
	sprint = false
	shoot_down = false
	shoot_up = false
	shoot_held = false
	pass_down = false
	action_down = false
	switch_down = false
	pass_dir = Vector2.ZERO
	face = Vector2.ZERO
