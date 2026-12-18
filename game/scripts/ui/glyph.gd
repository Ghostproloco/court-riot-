## Iconos dibujados a mano en código (v0.8): diseño propio, sin imágenes de otros juegos.
## draw_glyph(canvas, tipo, centro, radio, color)
class_name Glyph
extends RefCounted

const INK := Color("#15161a")

static func draw_glyph(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color) -> void:
	var w := maxf(2.0, r * 0.16)
	match kind:
		"person":
			ci.draw_circle(c + Vector2(0, -r * 0.45), r * 0.32, col)
			ci.draw_colored_polygon(_arc_poly(c + Vector2(0, r * 0.62), r * 0.7, PI, TAU), col)
		"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.15, -r), c + Vector2(-r * 0.55, r * 0.12), c + Vector2(-r * 0.02, r * 0.12),
				c + Vector2(-r * 0.2, r), c + Vector2(r * 0.55, -r * 0.18), c + Vector2(r * 0.02, -r * 0.18)]), col)
		"shirt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, -r * 0.8), c + Vector2(-r * 0.12, -r * 0.62), c + Vector2(r * 0.12, -r * 0.62),
				c + Vector2(r * 0.35, -r * 0.8), c + Vector2(r * 0.9, -r * 0.45), c + Vector2(r * 0.62, -r * 0.08), c + Vector2(r * 0.45, -r * 0.2),
				c + Vector2(r * 0.45, r * 0.85), c + Vector2(-r * 0.45, r * 0.85), c + Vector2(-r * 0.45, -r * 0.2), c + Vector2(-r * 0.62, -r * 0.08),
				c + Vector2(-r * 0.9, -r * 0.45)]), col)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2 + i * PI / 5
				pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
			ci.draw_colored_polygon(pts, col)
		"trophy":
			ci.draw_colored_polygon(_arc_poly(c + Vector2(0, -r * 0.55), r * 0.62, 0, PI), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.75), Vector2(r * 1.24, r * 0.22)), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.1, -r * 0.05), Vector2(r * 0.2, r * 0.5)), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.45, r * 0.45), Vector2(r * 0.9, r * 0.25)), col)
			ci.draw_arc(c + Vector2(-r * 0.62, -r * 0.42), r * 0.28, PI * 0.5, PI * 1.5, 10, col, w)
			ci.draw_arc(c + Vector2(r * 0.62, -r * 0.42), r * 0.28, -PI * 0.5, PI * 0.5, 10, col, w)
		"medal":   # (v0.11) misiones y logros
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r), c + Vector2(-r * 0.2, -r), c + Vector2(r * 0.05, -r * 0.2), c + Vector2(-r * 0.25, -r * 0.1)]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.55, -r), c + Vector2(r * 0.2, -r), c + Vector2(-r * 0.05, -r * 0.2), c + Vector2(r * 0.25, -r * 0.1)]), col)
			ci.draw_circle(c + Vector2(0, r * 0.3), r * 0.62, col)
			var sp := PackedVector2Array()
			for i in 10:
				var a := -PI / 2 + i * PI / 5
				sp.append(c + Vector2(0, r * 0.3) + Vector2(cos(a), sin(a)) * (r * 0.4 if i % 2 == 0 else r * 0.17))
			ci.draw_colored_polygon(sp, Color(INK, 0.55))
		"cone":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.95), c + Vector2(r * 0.55, r * 0.6), c + Vector2(-r * 0.55, r * 0.6)]), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.85, r * 0.6), Vector2(r * 1.7, r * 0.25)), col)
			ci.draw_line(c + Vector2(-r * 0.32, -r * 0.05), c + Vector2(r * 0.32, -r * 0.05), Color(INK, 0.55), w)
		"gear":
			for i in 8:
				var a := i * TAU / 8
				ci.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.5, c + Vector2(cos(a), sin(a)) * r * 0.95, col, r * 0.32)
			ci.draw_circle(c, r * 0.62, col)
			ci.draw_circle(c, r * 0.26, Color(INK, 0.85))
		"news":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.75, -r * 0.8), Vector2(r * 1.5, r * 1.6)), col)
			for i in 4:
				ci.draw_line(c + Vector2(-r * 0.5, -r * 0.45 + i * r * 0.32), c + Vector2(r * (0.5 if i else 0.1), -r * 0.45 + i * r * 0.32), Color(INK, 0.7), w)
		"whistle":
			ci.draw_circle(c + Vector2(-r * 0.15, r * 0.15), r * 0.55, col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.15, -r * 0.4), Vector2(r * 1.0, r * 0.38)), col)
			ci.draw_circle(c + Vector2(-r * 0.15, r * 0.15), r * 0.18, Color(INK, 0.7))
			ci.draw_arc(c + Vector2(-r * 0.6, -r * 0.4), r * 0.35, PI, PI * 1.8, 8, col, w)
		"ball":
			ci.draw_circle(c, r * 0.9, col)
			ci.draw_arc(c, r * 0.9, 0, TAU, 24, Color(INK, 0.8), w)
			ci.draw_line(c + Vector2(-r * 0.9, 0), c + Vector2(r * 0.9, 0), Color(INK, 0.8), w)
			ci.draw_line(c + Vector2(0, -r * 0.9), c + Vector2(0, r * 0.9), Color(INK, 0.8), w)
			ci.draw_arc(c + Vector2(-r * 1.15, 0), r * 0.75, -0.9, 0.9, 10, Color(INK, 0.8), w)
			ci.draw_arc(c + Vector2(r * 1.15, 0), r * 0.75, PI - 0.9, PI + 0.9, 10, Color(INK, 0.8), w)
		"info":
			ci.draw_circle(c, r * 0.9, col)
			ci.draw_circle(c + Vector2(0, -r * 0.45), r * 0.13, Color(INK, 0.85))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.11, -r * 0.18), Vector2(r * 0.22, r * 0.75)), Color(INK, 0.85))
		"coin":
			ci.draw_circle(c, r, Color("#ffb627"))
			ci.draw_circle(c, r * 0.78, Color("#ffd35c"))
			ci.draw_arc(c, r * 0.78, 0, TAU, 24, Color("#c9821a"), maxf(1.5, r * 0.1))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.45), c + Vector2(r * 0.15, -r * 0.45), c + Vector2(r * 0.3, -r * 0.1),
				c + Vector2(-r * 0.05, r * 0.05), c + Vector2(r * 0.3, r * 0.45), c + Vector2(r * 0.05, r * 0.45), c + Vector2(-r * 0.12, r * 0.1),
				c + Vector2(-r * 0.12, r * 0.45), c + Vector2(-r * 0.3, r * 0.45)]), Color("#b0650f"))
		"gem":     # (v0.13) gema: diamante tallado de diseño propio
			var top := PackedVector2Array([c + Vector2(-r * 0.9, -r * 0.25), c + Vector2(-r * 0.45, -r * 0.8), c + Vector2(r * 0.45, -r * 0.8), c + Vector2(r * 0.9, -r * 0.25)])
			ci.draw_colored_polygon(PackedVector2Array([top[0], top[1], top[2], top[3], c + Vector2(0, r * 0.95)]), Color("#2fd6ff"))
			ci.draw_colored_polygon(PackedVector2Array([top[1], top[2], c + Vector2(r * 0.25, -r * 0.25), c + Vector2(-r * 0.25, -r * 0.25)]), Color("#b9f3ff"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.25, -r * 0.25), c + Vector2(r * 0.25, -r * 0.25), c + Vector2(0, r * 0.95)]), Color("#7fe6ff"))
			ci.draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], c + Vector2(0, r * 0.95), top[0]]), Color("#0b6e8c"), maxf(1.5, r * 0.09))
		"pen":     # (v0.13) FICHAR: contrato con pluma
			ci.draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.8), Vector2(r * 1.05, r * 1.5)), col)
			for i in 3:
				ci.draw_line(c + Vector2(-r * 0.45, -r * 0.45 + i * r * 0.32), c + Vector2(r * 0.25, -r * 0.45 + i * r * 0.32), Color(INK, 0.7), w * 0.7)
			ci.draw_line(c + Vector2(r * 0.85, -r * 0.55), c + Vector2(-r * 0.05, r * 0.65), Color("#ffb21a"), w * 1.6)
		"cart":    # (v0.13) TIENDA
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.95, -r * 0.6), c + Vector2(-r * 0.6, -r * 0.6), c + Vector2(-r * 0.35, r * 0.35), c + Vector2(r * 0.7, r * 0.35), c + Vector2(r * 0.9, -r * 0.35), c + Vector2(-r * 0.5, -r * 0.35)]), col, w)
			ci.draw_circle(c + Vector2(-r * 0.2, r * 0.7), r * 0.16, col)
			ci.draw_circle(c + Vector2(r * 0.55, r * 0.7), r * 0.16, col)
		"bag":     # (v0.17) INVENTARIO: mochila
			ci.draw_rect(Rect2(c + Vector2(-r * 0.7, -r * 0.45), Vector2(r * 1.4, r * 1.35)), col)
			ci.draw_arc(c + Vector2(0, -r * 0.45), r * 0.38, PI, TAU, 12, col, w)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.45, r * 0.1), Vector2(r * 0.9, r * 0.5)), Color(INK, 0.55), false, w * 0.7)
		"ticket":  # (v0.22) RIOT PASS: entrada con muescas y una estrella
			var pts := PackedVector2Array()
			var hw := r * 0.95
			var hh := r * 0.6
			pts.append(c + Vector2(-hw, -hh)); pts.append(c + Vector2(hw, -hh))
			pts.append(c + Vector2(hw, -r * 0.18)); pts.append(c + Vector2(hw - r * 0.2, 0)); pts.append(c + Vector2(hw, r * 0.18))
			pts.append(c + Vector2(hw, hh)); pts.append(c + Vector2(-hw, hh))
			pts.append(c + Vector2(-hw, r * 0.18)); pts.append(c + Vector2(-hw + r * 0.2, 0)); pts.append(c + Vector2(-hw, -r * 0.18))
			ci.draw_colored_polygon(pts, col)
			draw_glyph(ci, "star", c, r * 0.42, Color(INK, 0.75))
		"arrow_l":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.35, -r * 0.6), c + Vector2(-r * 0.35, 0), c + Vector2(r * 0.35, r * 0.6)]), col)
		"arrow_r":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, -r * 0.6), c + Vector2(r * 0.35, 0), c + Vector2(-r * 0.35, r * 0.6)]), col)

static func _arc_poly(c: Vector2, r: float, a0: float, a1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 17:
		var a := a0 + (a1 - a0) * i / 16.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts
