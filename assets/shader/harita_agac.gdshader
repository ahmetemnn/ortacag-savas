shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Harita ağaçları: köşe rengi × örnek rengi, üstüne yaprak fotoğrafından desen; rüzgârda hafif salınım.

uniform sampler2D yaprak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 dp;
varying vec3 dn;

void vertex() {
	dp = VERTEX;
	dn = NORMAL;
	vec3 kok = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = TIME * 0.7 + kok.x * 0.13 + kok.z * 0.11;
	float d = max(VERTEX.y - 0.9, 0.0) * 0.035;
	VERTEX.x += sin(t) * d;
	VERTEX.z += cos(t * 0.8) * d;
}

void fragment() {
	// Üç yönden yansıtılan yaprak dokusu: UV'siz örgüde dikiş olmadan desen
	vec3 w = pow(abs(dn), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = dp * 1.6;
	vec3 y = texture(yaprak, p.zy).rgb * w.x + texture(yaprak, p.xz).rgb * w.y + texture(yaprak, p.xy).rgb * w.z;
	float l = dot(y, vec3(0.333)) / 0.3;
	bool govde = COLOR.r > COLOR.g;  // gövde kahverengi
	float desen = govde ? 1.0 : clamp(mix(1.0, l, 0.75), 0.45, 1.5);
	ALBEDO = COLOR.rgb * desen * 0.85;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	BACKLIGHT = govde ? vec3(0.0) : COLOR.rgb * 0.15;
}
