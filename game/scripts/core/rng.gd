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
	state = seed & 0xffffffff
	if state == 0:
		state = 0x9e3779b9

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
