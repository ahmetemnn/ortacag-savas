shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Harita denizi: hafif dalgalı, kıyıya yakın daha açık.

uniform vec3 derin = vec3(0.07, 0.2, 0.3);
uniform vec3 sig = vec3(0.16, 0.36, 0.42);

varying vec3 dp;

float h(vec2 p) {
	return sin(p.x * 0.35 + TIME * 0.8) * 0.5 + sin(p.y * 0.42 - TIME * 0.6) * 0.5 + sin((p.x + p.y) * 0.9 + TIME * 1.3) * 0.25;
}

void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = dp.xz;
	float e = 0.5;
	vec3 n = normalize(vec3(h(p + vec2(e, 0.0)) - h(p - vec2(e, 0.0)), 6.0, h(p + vec2(0.0, e)) - h(p - vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float uzak = smoothstep(150.0, 320.0, length(p));
	float fres = pow(1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0), 4.0);
	vec3 su = mix(sig, derin, 0.6 + uzak * 0.4);
	ALBEDO = mix(su, vec3(0.55, 0.66, 0.74), fres * 0.6);
	ROUGHNESS = 0.08;
	SPECULAR = 0.75;
	METALLIC = 0.05;
}
