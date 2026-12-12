shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float bend = UV.x;
	VERTEX.x += sin(TIME*1.2 + VERTEX.z*.67 + VERTEX.x*.27)*.105*bend;
	VERTEX.y += sin(TIME*1.54 + VERTEX.x*.91)*.082*bend;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.89;
}
