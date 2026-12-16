// Público: color por vértice y un balanceo barato en el vértice (sin huesos).
shader_type spatial;
uniform float excitement = 0.2;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float seed = fract(sin(dot(floor(w.xz * 1.3), vec2(12.9898, 78.233))) * 43758.5453);
	float k = clamp(VERTEX.y - 0.4, 0.0, 2.0);
	VERTEX.y += (0.04 + 0.12 * excitement) * k * max(0.0, sin(TIME * (3.0 + 4.0 * seed) + seed * 6.28));
	VERTEX.x += 0.03 * k * sin(TIME * 1.7 + seed * 10.0);
}

void fragment() {
	ALBEDO = COLOR.rgb * 0.85;
	ROUGHNESS = 0.9;
}
