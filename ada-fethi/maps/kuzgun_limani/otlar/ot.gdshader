shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D green : source_color, filter_linear_mipmap;
uniform sampler2D dry : source_color, filter_linear_mipmap;
varying float yellow;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float fade = 1.0 - smoothstep(12.0, 23.0, distance(base, CAMERA_POSITION_WORLD));
	VERTEX *= fade;
	yellow = COLOR.a;
}
void fragment() {
	vec4 blade = yellow > 0.5 ? texture(dry,UV) : texture(green,UV);
	ALBEDO = blade.rgb * mix(1.0,0.54,UV.y);
	ALPHA = blade.a;
	ALPHA_SCISSOR_THRESHOLD = 0.34;
}
