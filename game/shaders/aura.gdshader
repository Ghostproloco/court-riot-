// COURT RIOT · aura de la portada (v0.8): llamas suaves detrás del personaje. Plano que mira a la cámara,
// mezcla aditiva, sin texturas (ruido por cálculo).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.48, 0.1, 1.0);
uniform float strength = 1.0;
uniform float hollow = 0.0;      // (v0.28) 1 = hueco en el centro, para que se vea el jugador dentro del aura

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	// siempre de cara a la cámara (solo gira en vertical)
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, MODEL_MATRIX[1].xyz)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;          // -1..1, y hacia abajo
	float t = TIME;
	float n = noise(vec2(uv.x * 3.0, uv.y * 2.5 + t * 1.6)) * 0.6 + noise(vec2(uv.x * 7.0, uv.y * 6.0 + t * 2.7)) * 0.4;
	// silueta alargada hacia arriba, más ancha abajo, lenguas de fuego por el ruido
	float w = 0.55 + 0.25 * (uv.y * 0.5 + 0.5);
	float d = length(vec2(uv.x / w, uv.y * 0.85));
	float body = smoothstep(1.0, 0.35, d + (n - 0.5) * 0.7 * (0.6 - uv.y * 0.4));
	body *= smoothstep(-1.0, -0.55, uv.y) * smoothstep(1.0, 0.75, uv.y) * smoothstep(1.0, 0.7, abs(uv.x));
	float core = smoothstep(0.75, 0.1, d);
	vec3 col = tint.rgb * body * 1.3 + vec3(1.0, 0.85, 0.55) * core * 0.35 * body;
	float flick = 0.85 + 0.15 * sin(t * 7.0 + uv.y * 4.0);
	col *= mix(1.0, smoothstep(0.18, 0.72, d) , hollow);
	ALBEDO = col * strength * flick;
}
