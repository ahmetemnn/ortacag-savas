shader_type spatial;
render_mode cull_disabled;
// Saç ve sakal telleri: düz renk yerine ince tel dokusu ve hafif parlaklık.
uniform vec4 renk : source_color = vec4(0.3, 0.2, 0.12, 1.0);
uniform float sik = 380.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float tel = sin(UV.x * sik + sin(UV.y * 23.0) * 2.5) * 0.5 + 0.5;
	float kume = h(floor(UV * vec2(sik * 0.25, 6.0)));
	// Uçlar düz kesik durmasın: tutam tutam düzensiz biter
	if (UV.y > 0.82 + 0.18 * h(vec2(floor(UV.x * sik * 0.12), 1.0))) discard;
	float k = 0.62 + tel * 0.28 + kume * 0.18;
	ALBEDO = renk.rgb * k;
	ROUGHNESS = 0.72 + (1.0 - tel) * 0.2;
	SPECULAR = 0.12;
}
