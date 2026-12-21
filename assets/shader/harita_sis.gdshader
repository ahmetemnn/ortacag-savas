shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Keşfedilmemiş toprakların üstünde yavaşça kayan ince sis.

uniform sampler2D bilinen : filter_linear, repeat_disable;
uniform float isik = 1.0;  // gece sis de kararır
uniform vec3 renk : source_color = vec3(0.62, 0.66, 0.69);

void fragment() {
	float b = texture(bilinen, UV).r;
	vec2 p = UV * vec2(44.0, 32.0);
	float dalga = 0.5 + 0.25 * sin(p.x * 1.3 + TIME * 0.15) + 0.25 * sin(p.y * 1.7 - TIME * 0.11 + p.x * 0.6);
	ALBEDO = renk * isik * (0.86 + 0.14 * dalga);
	ALPHA = (1.0 - smoothstep(0.15, 0.85, b)) * (0.62 + 0.14 * dalga);
	// Harita sınırında düz çizgi yerine erir
	vec2 k = min(UV, 1.0 - UV);
	ALPHA *= smoothstep(0.0, 0.05, k.x) * smoothstep(0.0, 0.07, k.y);
}
