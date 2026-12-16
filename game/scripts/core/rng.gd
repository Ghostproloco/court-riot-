## Aleatoriedad reproducible (xorshift32). Cada partido usa una semilla conocida para poder depurar:
## la misma semilla y las mismas entradas dan las mismas tiradas.
class_name Rng
extends RefCounted

var state: int = 1
var seed_value: int = 1

func _init(seed: int = 1) -> void:
	reseed(seed)

func reseed(seed: int) -> void:
	seed_value = seed
	# (v0.7) la semilla se mezcla (hash de 32 bits) y se descartan 8 tiradas: con xorshift32 y una semilla
	# pequeña (3, 5, 7…) las primeras tiradas salían casi 0 (media 0,003 en las semillas 1-100), y lo que se
	# decidía al empezar un partido o un ejercicio salía casi siempre igual.
	var x := (seed * 0x9E3779B1 + 0x7F4A7C15) & 0xffffffff
	x ^= x >> 16
	x = (x * 0x85EBCA6B) & 0xffffffff
	x ^= x >> 13
	x = (x * 0xC2B2AE35) & 0xffffffff
	x ^= x >> 16
	state = x
	if state == 0:
		state = 0x9e3779b9
	for i in 8:
		next_u32()

func next_u32() -> int:
	var x := state
	x ^= (x << 13) & 0xffffffff
	x ^= (x >> 17)
	x ^= (x << 5) & 0xffffffff
	state = x & 0xffffffff
	return state

## Número en [0, 1).
func f() -> float:
	return float(next_u32()) / 4294967296.0

func range_f(a: float, b: float) -> float:
	return a + (b - a) * f()

func chance(p: float) -> bool:
	return f() < p
