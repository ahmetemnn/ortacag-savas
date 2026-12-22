shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Fotoğraf dokulu zemin: çimen, yapraklı çimen, orman toprağı ve patika
// dünya konumundaki gürültüye ve eğime göre karıştırılır. Tekrar desenini kırmak için
// her doku iki ölçekte örneklenir.

uniform sampler2D cimen_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cimen_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D yaprak_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D yaprak_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D toprak_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D toprak_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patika_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patika_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D makro : filter_linear_mipmap, repeat_enable;
uniform float doku_olcek = 3.2;
uniform vec3 renk_ayar = vec3(1.0);
// Bölge (kampanyada çöl, kar, kül...): dokuyu bu renge boyar.
uniform vec3 bolge_renk = vec3(1.0);
uniform float bolge_karisim = 0.0;
uniform bool patika_aktif = false;

varying vec3 dp;
varying float egim;

void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	egim = 1.0 - (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}

vec4 iki(sampler2D t, vec2 uv, float k) {
	return mix(texture(t, uv), texture(t, uv * 0.27 + vec2(0.37, 0.11)), k);
}

void fragment() {
	vec2 uv = dp.xz / doku_olcek;
	vec4 m = texture(makro, dp.xz / 70.0);
	vec4 m2 = texture(makro, dp.xz / 13.0 + 0.5);
	float k = smoothstep(0.3, 0.7, m2.r);
	// Ağırlıklar
	float w_yaprak = smoothstep(0.42, 0.25, m.r);
	float w_toprak = smoothstep(0.62, 0.75, m.r + (m2.g - 0.5) * 0.25);
	// Savaş alanının ortası çiğnenmiş: daha çok toprak
	float merkez = 1.0 - smoothstep(12.0, 40.0, length(dp.xz * vec2(0.8, 1.0)));
	w_toprak = max(w_toprak, merkez * smoothstep(0.36, 0.6, m2.b * 0.75 + m.b * 0.25) * 0.92);
	float w_patika = smoothstep(0.25, 0.45, egim);
	if (patika_aktif) {
		float yol_z = sin(dp.x * 0.085) * 1.5 * smoothstep(8.0, 25.0, 48.0 - abs(dp.x));
		float yol = (1.0 - smoothstep(0.8, 2.0, abs(dp.z - yol_z))) * (1.0 - smoothstep(45.0, 52.0, abs(dp.x)));
		w_patika = max(w_patika, yol);
	}
	vec3 a = iki(cimen_a, uv, k).rgb;
	vec3 n = iki(cimen_n, uv, k).rgb;
	a = mix(a, iki(yaprak_a, uv * 1.1, k).rgb, w_yaprak);
	n = mix(n, iki(yaprak_n, uv * 1.1, k).rgb, w_yaprak);
	a = mix(a, iki(toprak_a, uv * 0.9, k).rgb * vec3(1.5, 1.55, 1.75), w_toprak);  // çamur dokusu çok koyu
	n = mix(n, iki(toprak_n, uv * 0.9, k).rgb, w_toprak);
	a = mix(a, texture(patika_a, uv * 0.6).rgb, w_patika);
	n = mix(n, texture(patika_n, uv * 0.6).rgb, w_patika);
	// Büyük ölçekli renk dalgalanması
	a *= mix(0.85, 1.1, m.g) * renk_ayar * vec3(0.84, 0.94, 0.8);
	float parlak = dot(a, vec3(0.333)) * 2.6;
	a = mix(a, bolge_renk * mix(0.75, 1.1, parlak), bolge_karisim);
	ALBEDO = a;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = 0.96;
	SPECULAR = 0.25;
}
