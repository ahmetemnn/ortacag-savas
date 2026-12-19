shader_type spatial;
// Oyuncu karakteri: model dokusunda yalnızca yüz bölgesindeki ten ve kıl renklerini değiştirir.
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_doku : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool normal_var = false;
uniform vec4 boya : source_color = vec4(1.0);
uniform vec4 bolge = vec4(0.0); // yüz bölgesi: x0, y0, x1, y1 (UV)
uniform vec3 ten = vec3(1.0);   // ten çarpanı (sRGB)
uniform vec3 kil = vec3(0.3, 0.2, 0.12);
uniform float kil_guc = 0.0;
uniform float metal = 0.0;
uniform float puruz = 0.85;

void fragment() {
	vec4 t = texture(doku, UV);
	vec3 c = pow(max(t.rgb, vec3(0.0)), vec3(1.0 / 2.2)); // algı (sRGB) uzayında maske
	if (UV.x >= bolge.x && UV.x <= bolge.z && UV.y >= bolge.y && UV.y <= bolge.w) {
		float mx = max(c.r, max(c.g, c.b));
		float mn = min(c.r, min(c.g, c.b));
		float sat = (mx - mn) / max(mx, 0.0001);
		float deri = step(c.b, c.g + 0.02) * step(c.g, c.r + 0.02) * smoothstep(0.25, 0.4, mx)
			* smoothstep(0.05, 0.14, sat) * (1.0 - smoothstep(0.55, 0.7, sat));
		c = mix(c, clamp(c * ten, 0.0, 1.0), deri);
		float kilmi = (1.0 - smoothstep(0.3, 0.5, mx)) * (1.0 - deri * 0.8) * kil_guc;
		c = mix(c, clamp(kil * (0.45 + mx * 1.4), 0.0, 1.0), kilmi);
	}
	ALBEDO = pow(c, vec3(2.2)) * boya.rgb;
	METALLIC = metal;
	ROUGHNESS = puruz;
	if (normal_var) {
		NORMAL_MAP = texture(normal_doku, UV).rgb;
	}
}
