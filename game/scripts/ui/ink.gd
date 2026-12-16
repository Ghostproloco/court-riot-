## Botón «de tinta» (v0.8): paralelogramo con relleno, contorno grueso oscuro y sombra desplazada, estilo
## cómic propio de COURT RIOT. Opcional: icono dibujado (ver Glyph), retrato que sobresale y subtítulo.
class_name InkButton
extends Button

const INK := Color("#15161a")

var fill := Color("#ff6a1a")
var fill2 := Color()            # degradado hacia abajo (si alfa > 0)
var skew := 0.14                # inclinación del paralelogramo (fracción del alto)
var outline := 4.0
var shadow := Vector2(6, 7)
var title := ""
var subtitle := ""
var title_size := 44
var sub_size := 20
var font_big: Font
var font_sub: Font
var glyph := ""                 # icono dibujado (Glyph.draw_glyph)
var glyph_col := Color.WHITE
var portrait: Texture2D         # retrato que sobresale por arriba
var portrait_rect := Rect2()    # relativo al botón
var text_left := 0.0            # margen del texto (fracción del ancho)
var round_shape := false        # botón redondo (barra inferior)
var badge := ""                 # globo pequeño (p. ej. «NUEVO»)

func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func _shape(off := Vector2.ZERO, grow := 0.0) -> PackedVector2Array:
	var s := size
	var k := skew * s.y
	return PackedVector2Array([Vector2(k - grow, -grow) + off, Vector2(s.x + grow, -grow) + off,
		Vector2(s.x - k + grow, s.y + grow) + off, Vector2(-grow, s.y + grow) + off])

func _draw() -> void:
	var pressed := is_pressed() and not disabled
	var push := Vector2(3, 4) if pressed else Vector2.ZERO
	var c := fill
	if disabled:
		c = c.darkened(0.45)
	elif is_hovered() and not pressed:
		c = c.lightened(0.08)
	if round_shape:
		var r := minf(size.x, size.y) * 0.5
		var cen := Vector2(size.x * 0.5, r)
		draw_circle(cen + shadow * 0.6, r, Color(INK, 0.55))
		draw_circle(cen + push, r, INK)
		draw_circle(cen + push, r - outline, c)
		draw_circle(cen + push + Vector2(-r * 0.25, -r * 0.3), r * 0.35, Color(1, 1, 1, 0.12))
		if glyph != "":
			Glyph.draw_glyph(self, glyph, cen + push, r * 0.55, glyph_col)
		if title != "" and font_big != null:
			_text(title, Vector2(size.x * 0.5, size.y - 4) + push, title_size, HORIZONTAL_ALIGNMENT_CENTER)
		_badge(Vector2(size.x * 0.5 + r * 0.7, r * 0.25))
		return
	draw_colored_polygon(_shape(shadow), Color(INK, 0.6))
	draw_colored_polygon(_shape(push, outline), INK)
	var poly := _shape(push)
	if fill2.a > 0.0:
		var cols := PackedColorArray([c, c, fill2, fill2])
		draw_polygon(poly, cols)
	else:
		draw_colored_polygon(poly, c)
	# brillo superior y trazos de «pincel»
	var k := skew * size.y
	draw_colored_polygon(PackedVector2Array([Vector2(k, 0), Vector2(size.x, 0), Vector2(size.x - k * 0.25, size.y * 0.18),
		Vector2(k * 0.82, size.y * 0.18)]) * Transform2D(0, -push), Color(1, 1, 1, 0.16))
	for i in 3:
		var y := size.y * (0.62 + 0.11 * i)
		draw_line(Vector2(size.x * 0.06 + i * 9, y) + push, Vector2(size.x * (0.22 + 0.05 * i), y) + push, Color(INK, 0.16), 3.0)
	if portrait != null:
		# mantiene la proporción: ocupa toda la altura del rectángulo, alineado abajo y centrado
		var ps := portrait.get_size()
		var pk := minf(portrait_rect.size.y / ps.y, portrait_rect.size.x / ps.x) if ps.y > 0.0 else 1.0
		var sz := ps * pk
		var pos := portrait_rect.position + Vector2((portrait_rect.size.x - sz.x) * 0.5, portrait_rect.size.y - sz.y)
		draw_texture_rect(portrait, Rect2(pos + push, sz), false)
	if glyph != "":
		var gs := size.y * 0.32
		Glyph.draw_glyph(self, glyph, Vector2(size.x * 0.17, size.y * 0.5) + push, gs, glyph_col)
	if font_big != null and title != "":
		var x := size.x * text_left
		var al := HORIZONTAL_ALIGNMENT_LEFT if text_left > 0.0 else HORIZONTAL_ALIGNMENT_CENTER
		var tx := x if text_left > 0.0 else size.x * 0.5
		var ty := size.y * (0.58 if subtitle == "" else 0.5)
		_text(title, Vector2(tx, ty) + push, title_size, al)
		if subtitle != "" and font_sub != null:
			_text(subtitle, Vector2(tx, ty + sub_size + 6) + push, sub_size, al, font_sub)
	_badge(Vector2(size.x - 18, 6))

func _badge(at: Vector2) -> void:
	if badge == "" or font_sub == null:
		return
	var w := font_sub.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16
	var r := Rect2(at - Vector2(w * 0.5, 10), Vector2(w, 22))
	draw_rect(Rect2(r.position + Vector2(2, 2), r.size), Color(INK, 0.6))
	draw_rect(r, Color("#ff3b3b"))
	draw_string(font_sub, r.position + Vector2(8, 17), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

## Texto con contorno grueso (legible sobre cualquier color).
func _text(t: String, at: Vector2, fs: int, al: int, f: Font = null) -> void:
	var fo := f if f != null else font_big
	var w := fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at
	if al == HORIZONTAL_ALIGNMENT_CENTER:
		p.x -= w * 0.5
	draw_string_outline(fo, p + Vector2(2, 3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(4, fs / 7), Color(INK, 0.7))
	draw_string_outline(fo, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(4, fs / 7), INK)
	draw_string(fo, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#fffaf0"))
