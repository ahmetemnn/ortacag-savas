shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_draw_opaque;
// Turnuva arenası zemini: dokulu, ayak izli kum; dış kenarı çimene yumuşakça karışır.

uniform sampler2D toprak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D toprak_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaya : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 kum_renk : source_color = vec3(0.6, 0.5, 0.37);
uniform float yaricap = 12.5;
uniform float kenar = 3.0;

varying vec3 dp;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gurultu(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	dp = VERTEX;
}

void fragment() {
	vec2 wp = (MODEL_MATRIX * vec4(dp, 1.0)).xz;
	float r = length(dp.xz);
	vec2 uv = wp * 0.22;
	vec3 t = texture(toprak, uv).rgb;
	vec3 k = texture(kaya, uv * 0.6).rgb;
	float lt = dot(t, vec3(0.333));
	// Kum: dokunun parlaklığını kum rengine uygula, büyük lekelerle tonu oynat
	float leke = gurultu(wp * 0.15) * 0.6 + gurultu(wp * 0.6) * 0.4;
	vec3 renk = kum_renk * (0.55 + lt * 1.35) * mix(0.86, 1.1, leke);
	// Ortada çok çiğnenmiş koyu, sıkışmış kum; kenarda çakıl
	float orta = 1.0 - smoothstep(0.0, yaricap * 0.75, r);
	renk *= mix(1.0, 0.85, orta * gurultu(wp * 1.3));
	renk = mix(renk, renk * (0.6 + dot(k, vec3(0.333)) * 0.9), smoothstep(yaricap - 2.0, yaricap, r) * 0.5);
	ALBEDO = renk;
	NORMAL_MAP = texture(toprak_n, uv).rgb;
	NORMAL_MAP_DEPTH = 1.3;
	ROUGHNESS = 0.97;
	SPECULAR = 0.2;
	// Çitin dışında çimene karışarak kaybolur
	float a = 1.0 - smoothstep(yaricap + 0.3, yaricap + kenar, r + (gurultu(wp * 0.8) - 0.5) * 1.6);
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
