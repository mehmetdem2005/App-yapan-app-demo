shader_type spatial;
uniform sampler2D coast_distance : filter_linear, repeat_disable;
uniform sampler2D dry_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wet_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 bounds;
varying vec3 point;
varying float grade;
varying vec2 sand_uv;

void vertex() {
	point = VERTEX;
	// Dalga izlerinin yönü kıyı boyunca hafifçe değişir.
	sand_uv = point.xz + 0.46 * sin(point.zx * 0.53 + point.xz * 0.21);
	grade = length(NORMAL.xz);
}

void fragment() {
	vec2 uv = (point.xz - bounds.xy + vec2(0.25)) / bounds.zw;
	float meters = texture(coast_distance, uv).r * 16.0;
	float slope = smoothstep(0.10, 0.32, grade);
	float width = mix(12.0, 5.0, slope);
	float coverage = 1.0 - smoothstep(width - 1.5, width + 1.5, meters);
	coverage *= (1.0 - smoothstep(1.05, 1.40, point.y)) * (1.0 - smoothstep(0.26, 0.35, grade));
	vec3 dry = texture(dry_sand, sand_uv / 1.5).rgb;
	vec3 wet = texture(wet_sand, sand_uv / 2.0).rgb;
	float wetness = (1.0 - smoothstep(1.0, 2.0, meters)) * (1.0 - smoothstep(0.20, 0.44, point.y));
	ALBEDO = mix(vec3(0.34,0.285,0.19), mix(dry, wet, wetness), coverage);
	ROUGHNESS = 0.98;
}
