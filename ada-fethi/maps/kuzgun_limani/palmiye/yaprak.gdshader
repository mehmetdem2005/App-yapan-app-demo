shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
void vertex() {
	float bend = COLOR.a;
	VERTEX.x += sin(TIME*1.2 + VERTEX.z*.67 + VERTEX.x*.27)*.105*bend;
	VERTEX.y += sin(TIME*1.54 + VERTEX.x*.91)*.082*bend;
}
void fragment() {
	vec4 leaf = texture(atlas,UV);
	ALBEDO = leaf.rgb * COLOR.rgb * vec3(1.21,1.26,.86);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .38;
	ROUGHNESS = .88;
}
