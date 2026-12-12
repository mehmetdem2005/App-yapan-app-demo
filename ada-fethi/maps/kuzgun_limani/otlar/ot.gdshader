shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 tint;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float fade = 1.0 - smoothstep(12.0, 23.0, distance(base, CAMERA_POSITION_WORLD));
	VERTEX *= fade;
	tint = COLOR.rgb * mix(vec3(0.245,0.25,0.135),vec3(0.49,0.51,0.29),UV.y);
}
void fragment() {
	ALBEDO = tint;
}
