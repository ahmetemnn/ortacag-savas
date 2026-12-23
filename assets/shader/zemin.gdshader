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
// Düşük kalite: kabartma dokuları tek ölçekte okunur
uniform bool hafif = false;

varying vec3 dp;
varying float egim;
varying vec2 genis;

// Dalga boyu 90-260 m olan ton haritası köşede hesaplanır: doku okuması yok.
// x: kuruluk (-1 nemli, 1 sararmış), y: açıklık
vec2 genis_ton(vec2 p) {
	float a = sin(p.x * 0.031 + 1.7 * sin(p.y * 0.024 + 0.8)) * sin(p.y * 0.037 + 1.3 * sin(p.x * 0.019));
	float b = sin((p.x + p.y) * 0.052 + 2.1 * sin((p.x - p.y) * 0.027)) * 0.5 + 0.5 * sin(p.y * 0.066 - p.x * 0.041);
	return vec2(a, b);
}

void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	egim = 1.0 - (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
	genis = genis_ton(dp.xz);
}

vec4 iki(sampler2D t, vec2 uv, float k) {
	// İkinci ölçek 37 derece döndürülür: iki ızgara üst üste binip tekrar deseni vermez
	return mix(texture(t, uv), texture(t, mat2(vec2(0.216, 0.162), vec2(-0.162, 0.216)) * uv + vec2(0.37, 0.11)), k);
}

vec3 kabartma(sampler2D t, vec2 uv, float k) {
	return hafif ? texture(t, uv).rgb : iki(t, uv, k).rgb;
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
	vec3 n = kabartma(cimen_n, uv, k);
	a = mix(a, iki(yaprak_a, uv * 1.1, k).rgb, w_yaprak);
	n = mix(n, kabartma(yaprak_n, uv * 1.1, k), w_yaprak);
	a = mix(a, iki(toprak_a, uv * 0.9, k).rgb * vec3(1.5, 1.55, 1.75), w_toprak);  // çamur dokusu çok koyu
	n = mix(n, kabartma(toprak_n, uv * 0.9, k), w_toprak);
	a = mix(a, texture(patika_a, uv * 0.6).rgb, w_patika);
	n = mix(n, texture(patika_n, uv * 0.6).rgb, w_patika);
	// Büyük ölçekli renk dalgalanması
	a *= mix(0.85, 1.1, m.g) * renk_ayar * vec3(0.84, 0.94, 0.8);
	// Geniş ölçek: yer yer sararmış, yer yer nemli ve koyu
	vec3 ton = (1.0 + 0.09 * genis.y) * mix(vec3(0.88, 0.97, 0.92), vec3(1.15, 1.03, 0.82), genis.x * 0.5 + 0.5);
	a *= ton;  // bölge renginden önce: kar ve kül sararmasın
	float parlak = dot(a, vec3(0.333)) * 2.6;
	a = mix(a, bolge_renk * mix(0.75, 1.1, parlak), bolge_karisim);
	ALBEDO = a;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = 0.96;
	SPECULAR = 0.25;
}
