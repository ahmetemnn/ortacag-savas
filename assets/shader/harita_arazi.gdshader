shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Kampanya haritası arazisi: köşe rengi (bölge) × fotoğraf dokunun parlaklık deseni.
// Dik yamaçlarda kaya dokusu.

uniform sampler2D cimen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaya : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cimen_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaya_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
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
	ALBEDO = COLOR.rgb * 1.5 * clamp(mix(1.0, d, 0.6), 0.5, 1.4);
	// Kabartma: çimen ve kaya normal dokuları, yamaçta kaya
	vec3 nc = texture(cimen_n, uv).rgb;
	vec3 nk = texture(kaya_n, uv * 0.7).rgb;
	NORMAL_MAP = mix(nc, nk, smoothstep(0.12, 0.35, egim));
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = mix(0.95, 0.85, smoothstep(0.12, 0.35, egim));
	SPECULAR = 0.2;
}
