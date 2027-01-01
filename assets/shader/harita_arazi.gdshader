shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Kampanya haritası arazisi: köşe rengi (bölge) × fotoğraf dokunun parlaklık deseni.
// Dik yamaçlarda kaya dokusu.

uniform sampler2D cimen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaya : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cimen_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaya_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D camur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float olcek = 7.0;
uniform sampler2D yol_izi : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec2 harita_boyu = vec2(1.0);

varying vec3 dp;
varying float egim;
varying vec2 genis;

// Dalga boyu 90-260 birim olan ton haritası köşede hesaplanır: doku okuması yok.
// x: kuruluk (-1 nemli, 1 sararmış), y: açıklık
vec2 genis_ton(vec2 p) {
	float a = sin(p.x * 0.031 + 1.7 * sin(p.y * 0.024 + 0.8)) * sin(p.y * 0.037 + 1.3 * sin(p.x * 0.019));
	float b = sin((p.x + p.y) * 0.052 + 2.1 * sin((p.x - p.y) * 0.027)) * 0.5 + 0.5 * sin(p.y * 0.066 - p.x * 0.041);
	return vec2(a, b);
}

void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	egim = 1.0 - NORMAL.y;
	genis = genis_ton(dp.xz * 1.4);
}

float parlak(vec3 c) { return dot(c, vec3(0.333)); }

void fragment() {
	vec2 uv = dp.xz / olcek;
	float c1 = parlak(texture(cimen, uv).rgb) / 0.32;
	float c2 = parlak(texture(cimen, mat2(vec2(0.184, 0.138), vec2(-0.138, 0.184)) * uv + 0.4).rgb) / 0.32;
	float k = parlak(texture(kaya, uv * 0.7).rgb) / 0.4;
	float d = mix(c1, c2, 0.45);
	d = mix(d, k, smoothstep(0.12, 0.35, egim));
	vec3 renk = COLOR.rgb * 1.5 * clamp(mix(1.0, d, 0.75), 0.45, 1.5);
	// Dokunun kendi renk oynaması ve çıplak toprak lekeleri: düz boya görüntüsü kırılır
	vec3 ton = texture(cimen, mat2(vec2(0.29, -0.29), vec2(0.29, 0.29)) * uv + 0.2).rgb / vec3(0.311, 0.229, 0.101);
	renk *= mix(vec3(1.0), clamp(ton, 0.4, 1.7), 0.35);
	vec3 t = texture(camur, uv * 0.35).rgb;
	float leke = smoothstep(0.5, 0.95, c2 * 0.6 + parlak(t) * 4.0 - 0.35) * (1.0 - smoothstep(0.12, 0.35, egim));
	renk = mix(renk, dot(renk, vec3(0.333)) * vec3(1.35, 1.05, 0.72), leke * 0.4);
	// İz doğrudan araziye karışır. Yamaçta havada asılı kalmaz, su altında görünmez.
	float yol = texture(yol_izi, dp.xz / harita_boyu + 0.5).r * smoothstep(0.05, 0.42, dp.y);
	vec3 toprak = vec3(0.43, 0.285, 0.148) * clamp(0.66 + k * 0.32, 0.6, 1.28);
	renk = mix(renk, toprak, smoothstep(0.07, 0.92, yol) * 0.88);
	ALBEDO = mix(vec3(dot(renk, vec3(0.3, 0.59, 0.11))), renk, 0.88);
	ALBEDO *= (1.0 + 0.08 * genis.y) * mix(vec3(0.9, 0.98, 0.95), vec3(1.13, 1.03, 0.85), genis.x * 0.5 + 0.5);
	// Kabartma: çimen ve kaya normal dokuları, yamaçta kaya
	vec3 nc = texture(cimen_n, uv).rgb;
	vec3 nk = texture(kaya_n, uv * 0.7).rgb;
	NORMAL_MAP = mix(nc, nk, smoothstep(0.12, 0.35, egim));
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = mix(0.95, 0.85, smoothstep(0.12, 0.35, egim));
	SPECULAR = 0.2;
}
