shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

void fragment() {
	float dalga = sin(UV.y * 2.25 - TIME * 1.5 + sin(UV.x * 2.0)) * 0.5 + 0.5;
	float ince = sin(UV.x * 3.5 + UV.y * 0.55 + TIME * 0.9) * 0.5 + 0.5;
	ALBEDO = mix(vec3(0.095, 0.22, 0.23), vec3(0.19, 0.39, 0.40), dalga * 0.45 + ince * 0.25);
	NORMAL_MAP = vec3(0.5 + (dalga - 0.5) * 0.12, 0.5 + (ince - 0.5) * 0.12, 1.0);
	ROUGHNESS = 0.38;
	SPECULAR = 0.55;
}
