shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D green : source_color, filter_linear_mipmap;
uniform sampler2D dry : source_color, filter_linear_mipmap;
varying float yellow;
uniform vec3 walker;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float fade = 1.0 - smoothstep(12.0, 23.0, distance(base, CAMERA_POSITION_WORLD));
	VERTEX *= fade;
	vec2 step_offset = base.xz - walker.xz;
	float contact = (1.0 - smoothstep(0.12, 0.76, length(step_offset))) * (1.0 - smoothstep(0.15,0.7,abs(base.y-walker.y)));
	vec3 flex = vec3(step_offset.x,0,step_offset.y)*contact*.95;
	flex.x += .042*sin(TIME*1.8 + base.x*.37 + base.z*.56);
	flex.z += .024*sin(TIME*1.4 + base.z*.38);
	VERTEX += (transpose(mat3(MODEL_MATRIX)) * flex) * pow(1.0-UV.y,2.0)*fade;
	yellow = COLOR.a;
}
void fragment() {
	vec4 blade = yellow > 0.5 ? texture(dry,UV) : texture(green,UV);
	ALBEDO = blade.rgb * mix(1.0,0.54,UV.y);
	ALPHA = blade.a;
	ALPHA_SCISSOR_THRESHOLD = 0.34;
}
