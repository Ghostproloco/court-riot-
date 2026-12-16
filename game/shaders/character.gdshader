// COURT RIOT · personajes: color por vértice (horneado en Blender) + colores del equipo.
// Alfa del color de vértice: 1 = color propio, 0 = color principal del equipo, 0.5 = secundario.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 team_primary : source_color = vec3(1.0, 0.416, 0.102);
uniform vec3 team_secondary : source_color = vec3(0.114, 0.122, 0.141);
uniform float rim_amount = 0.35;
uniform float flash = 0.0;

void fragment() {
	vec3 c = COLOR.rgb;
	float a = COLOR.a;
	if (a < 0.25) {
		c = team_primary;
	} else if (a < 0.75) {
		c = team_secondary;
	}
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	RIM = rim_amount;
	RIM_TINT = 0.45;
}
