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

varying vec3 dp;
varying float egim;

void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	egim = 1.0 - NORMAL.y;
}

float parlak(vec3 c) { return dot(c, vec3(0.333)); }

void fragment() {
	vec2 uv = dp.xz / olcek;
	float c1 = parlak(texture(cimen, uv).rgb) / 0.32;
	float c2 = parlak(texture(cimen, uv * 0.23 + 0.4).rgb) / 0.32;
	float k = parlak(texture(kaya, uv * 0.7).rgb) / 0.4;
	float d = mix(c1, c2, 0.45);
	d = mix(d, k, smoothstep(0.12, 0.35, egim));
	vec3 renk = COLOR.rgb * 1.5 * clamp(mix(1.0, d, 0.75), 0.45, 1.5);
	// Dokunun kendi renk oynaması ve çıplak toprak lekeleri: düz boya görüntüsü kırılır
	vec3 ton = texture(cimen, uv * 0.41 + 0.2).rgb / vec3(0.311, 0.229, 0.101);
	renk *= mix(vec3(1.0), clamp(ton, 0.4, 1.7), 0.35);
	vec3 t = texture(camur, uv * 0.35).rgb;
	float leke = smoothstep(0.5, 0.95, c2 * 0.6 + parlak(t) * 4.0 - 0.35) * (1.0 - smoothstep(0.12, 0.35, egim));
	renk = mix(renk, dot(renk, vec3(0.333)) * vec3(1.35, 1.05, 0.72), leke * 0.4);
	ALBEDO = mix(vec3(dot(renk, vec3(0.3, 0.59, 0.11))), renk, 0.88);
	// Kabartma: çimen ve kaya normal dokuları, yamaçta kaya
	vec3 nc = texture(cimen_n, uv).rgb;
	vec3 nk = texture(kaya_n, uv * 0.7).rgb;
	NORMAL_MAP = mix(nc, nk, smoothstep(0.12, 0.35, egim));
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = mix(0.95, 0.85, smoothstep(0.12, 0.35, egim));
	SPECULAR = 0.2;
}
