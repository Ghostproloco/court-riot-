// COURT RIOT · personajes: color por vértice (horneado en Blender) + colores del equipo.
// Alfa del color de vértice: 1 = color propio, 0 = color principal del equipo, 0.5 = secundario.
// (v0.8) Personajes anime: la cara viene de un atlas de textura (<id>_atlas.png); el resto del cuerpo usa un
// rincón blanco del atlas, así que el color sigue saliendo del vértice. Sombreado «toon» en dos tonos.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 team_primary : source_color = vec3(1.0, 0.416, 0.102);
uniform vec3 team_secondary : source_color = vec3(0.114, 0.122, 0.141);
uniform float rim_amount = 0.35;
uniform float flash = 0.0;
uniform bool use_atlas = false;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float toon = 0.0;           // 0 = sombreado suave de antes; 1 = dos tonos (anime)
uniform vec3 shade_tint : source_color = vec3(0.62, 0.55, 0.68);   // color de la sombra (toon)
// (v0.13) aspecto anime: el sol, el relleno, la luz de jugadores y el cielo se sumaban y quemaban la piel
// clara casi a blanco. diffuse_k / ambient_k bajan esa suma solo en los personajes. La cara (lo que usa el
// atlas, no el rincón blanco) se sombrea más plana y sin brillo de contorno, como en el anime.
uniform float diffuse_k = 1.0;
uniform float ambient_k = 1.0;
uniform float face_flat = 0.0;
varying float v_face;

void vertex() {
	// rincón blanco del atlas = (0.97, 0.03) en Blender; el glTF invierte la v
	float d = min(distance(UV, vec2(0.97, 0.03)), distance(UV, vec2(0.97, 0.97)));
	v_face = use_atlas && d > 0.02 ? 1.0 : 0.0;
}

// Los colores de vértice ya vienen en lineal desde Blender, pero el renderizador los vuelve a pasar de
// sRGB a lineal: sin deshacerlo, cada color queda elevado a ~2,2 (una piel #5b3926 se veía casi negra).
// Comprobado midiendo píxeles en capturas: ver docs/GAMEPLAY.md, «Iluminación».
vec3 undo_srgb_decode(vec3 x) {
	vec3 lo = x * 12.92;
	vec3 hi = 1.055 * pow(x, vec3(1.0 / 2.4)) - 0.055;
	return mix(hi, lo, vec3(lessThanEqual(x, vec3(0.0031308))));
}

void fragment() {
	vec3 c = undo_srgb_decode(COLOR.rgb);
	float a = COLOR.a;
	if (a < 0.25) {
		c = team_primary;
	} else if (a < 0.75) {
		c = team_secondary;
	}
	if (use_atlas) {
		vec4 t = texture(atlas, UV);
		if (t.a < 0.5) {
			discard;
		}
		c *= t.rgb;
	}
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	RIM = rim_amount;
	RIM_TINT = 0.45;
	AO = ambient_k;
	AO_LIGHT_AFFECT = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float soft = clamp(ndl, 0.0, 1.0);
	// dos tonos: luz plena o sombra teñida, con un borde corto
	float band = smoothstep(-0.02, 0.06, ndl) * ATTENUATION;
	vec3 shade = mix(shade_tint * 0.42, vec3(0.78), 0.5 * v_face * face_flat);
	vec3 toon_d = mix(shade, vec3(0.78), band);
	vec3 d = mix(vec3(soft * ATTENUATION), toon_d, toon);
	DIFFUSE_LIGHT += d * LIGHT_COLOR / PI * diffuse_k;
	// brillo y luz de contorno (en toon: borde nítido en el lado iluminado)
	vec3 h = normalize(LIGHT + VIEW);
	float spec = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 48.0) * soft * ATTENUATION;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim_t = mix(pow(rim, 3.0) * soft, smoothstep(0.62, 0.7, rim) * band, toon);
	SPECULAR_LIGHT += (spec * mix(0.25, 0.12, toon) * (1.0 - v_face * face_flat) + rim_t * rim_amount * 0.5 * (1.0 - v_face * face_flat)) * LIGHT_COLOR / PI;
}
