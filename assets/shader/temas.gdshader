shader_type spatial;
render_mode unshaded, skip_vertex_transform, depth_draw_never, cull_disabled, shadows_disabled;
// Temas gölgesi: köşe renginin alfası koyuluktur. Lekelerde UV merkezden kenara söner;
// bina diplerinde sönme köşe alfasından gelir (UV hep 0,5).

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX -= normalize(VERTEX) * 0.09;  // zeminle titreşmesin diye göze biraz yakın
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.02, 0.018, 0.015);
	ALPHA = COLOR.a * (1.0 - smoothstep(0.15, 1.0, r));
}
