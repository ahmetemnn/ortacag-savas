shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Çam iğnesi kartları: alfa kesmeli, hafif rüzgâr salınımlı.

uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 renk : source_color = vec3(1.0);

void vertex() {
	vec3 kok = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = TIME * 0.9 + kok.x * 0.2 + kok.z * 0.15;
	float d = UV.x * max(VERTEX.y, 0.0) * 0.015;
	VERTEX.x += sin(t) * d;
	VERTEX.z += cos(t * 0.7) * d;
}

void fragment() {
	vec4 c = texture(doku, UV);
	// Uzakta mipmap alfası incelir; kapsamayı koru ki ağaçlar seyrelmesin.
	vec2 dx = dFdx(UV * vec2(256.0, 128.0));
	vec2 dy = dFdy(UV * vec2(256.0, 128.0));
	float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	c.a *= 1.0 + lod * 0.45;
	if (c.a < 0.5) discard;
	ALBEDO = c.rgb * renk * COLOR.rgb;
	ROUGHNESS = 0.85;
	BACKLIGHT = vec3(0.12, 0.16, 0.08);
}
