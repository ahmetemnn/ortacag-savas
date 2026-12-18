shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, shadows_disabled;
// Rüzgârda sallanan çimen öbekleri (MultiMesh). Uzaklaştıkça kısalıp kaybolur.

uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D makro : filter_linear_mipmap, repeat_enable;
uniform vec3 renk_alt : source_color = vec3(0.2, 0.22, 0.1);
uniform vec3 renk_ust : source_color = vec3(0.62, 0.62, 0.36);
uniform float bitis = 34.0;
uniform float ruzgar = 1.0;

varying float tepe;
varying vec3 dp;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 kok = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float uz = length(kok - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	float boy = 1.0 - smoothstep(bitis * 0.6, bitis, uz);
	tepe = 1.0 - UV.y;
	float d = tepe * tepe;
	float t = TIME * 1.6 + kok.x * 0.35 + kok.z * 0.27;
	VERTEX.y *= boy;
	VERTEX.x += (sin(t) * 0.07 + sin(t * 2.3) * 0.025) * d * ruzgar;
	VERTEX.z += cos(t * 0.8) * 0.04 * d * ruzgar;
	NORMAL = vec3(0.0, 1.0, 0.0);
	dp = kok;
}

void fragment() {
	vec4 c = texture(doku, UV);
	if (c.a < 0.5) discard;
	vec4 m = texture(makro, dp.xz / 70.0);
	vec3 ust = renk_ust * mix(0.8, 1.15, m.g);
	ALBEDO = mix(renk_alt, ust, tepe) * c.rgb * 1.75;
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.25, 0.3, 0.12);
}
