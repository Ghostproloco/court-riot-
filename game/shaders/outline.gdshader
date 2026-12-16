// COURT RIOT · contorno de los personajes anime (v0.8): casco invertido. Segunda pasada del material.
// No se dibuja en los rasgos de la cara (ojos, cejas, boca), que son capas finas sobre la piel.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform float width = 0.0065;
uniform vec3 color : source_color = vec3(0.09, 0.06, 0.08);
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform bool use_atlas = false;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	// rasgos de la cara: fuera de la piel de la cara (cuadrante superior izquierdo) y del rincón blanco
	bool face_skin = UV.x < 0.5 && UV.y < 0.5;
	bool white = UV.x > 0.75 && UV.y > 0.875;
	if (use_atlas && !face_skin && !white) {
		discard;
	}
	ALBEDO = color;
}
