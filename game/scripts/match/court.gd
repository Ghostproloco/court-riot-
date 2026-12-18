## Medidas de la cancha (desde data/court.json) y consultas geométricas.
## La canasta está en el origen; la pista va de z = línea de fondo (-1.575) a z = medio campo (12.425).
class_name Court
extends RefCounted

static func rim() -> Vector3:
	var c = Db.court["rim"]["center"]
	return Vector3(c[0], c[1], c[2])

static func rim_radius() -> float:
	return float(Db.court["rim"]["radius"])

static func floor_dist_to_rim(p: Vector3) -> float:
	return Vector2(p.x, p.z).length()

## Triple: fuera del arco de 6,75 m o en las esquinas (|x| >= 6,6).
static func is_three(p: Vector3) -> bool:
	var c: Dictionary = Db.court["court"]
	return floor_dist_to_rim(p) > float(c["three_radius"]) or absf(p.x) >= float(c["three_corner_x"])

## Para la regla de sacar el balón: completamente fuera de la línea de 3 (con margen).
static func outside_arc(p: Vector3, margin := 0.15) -> bool:
	var c: Dictionary = Db.court["court"]
	return floor_dist_to_rim(p) > float(c["three_radius"]) + margin or absf(p.x) >= float(c["three_corner_x"]) + margin

static func in_court(p: Vector3, margin := 0.0) -> bool:
	var c: Dictionary = Db.court["court"]
	return absf(p.x) <= float(c["half_width"]) - margin and p.z >= float(c["baseline_z"]) + margin and p.z <= float(c["halfcourt_z"]) - margin

## Límites por los que pueden moverse los jugadores (algo más que la pista).
static func clamp_player(p: Vector3) -> Vector3:
	var b: Dictionary = Db.court["bounds"]
	p.x = clampf(p.x, float(b["x"][0]), float(b["x"][1]))
	p.z = clampf(p.z, float(b["z"][0]), minf(float(b["z"][1]), 13.4))
	# poste de la canasta
	var pole := Vector2(0, Db.court["pole"]["center"][2])
	var d := Vector2(p.x, p.z) - pole
	if d.length() < 0.55:
		d = d.normalized() * 0.55 if d.length() > 0.001 else Vector2(0, 0.55)
		p.x = pole.x + d.x
		p.z = pole.y + d.y
	return p

## (v0.23) Con el balón no se sale de la pista: el jugador se queda en las líneas (antes podía irse detrás del
## tablero, a 3,7 m de la línea de fondo, y tirar triples desde ahí que daban en la parte de atrás del tablero).
static func clamp_in_court(p: Vector3, margin := 0.05) -> Vector3:
	var c: Dictionary = Db.court["court"]
	var hw := float(c["half_width"]) - margin
	p.x = clampf(p.x, -hw, hw)
	p.z = clampf(p.z, float(c["baseline_z"]) + margin, float(c["halfcourt_z"]) - margin)
	return p

static func check_spot() -> Vector3:
	return Vector3(0, 0, 8.3)

static func baseline_z() -> float:
	return float(Db.court["court"]["baseline_z"])

static func halfcourt_z() -> float:
	return float(Db.court["court"]["halfcourt_z"])
