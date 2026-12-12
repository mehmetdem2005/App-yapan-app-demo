shader_type spatial;
uniform sampler2D coast_distance : filter_linear, repeat_disable;
uniform sampler2D dry_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wet_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 bounds;
varying vec3 point;
varying float grade;
varying vec2 sand_uv;
varying float shelter;

void vertex() {
	point = VERTEX;
	grade = length(NORMAL.xz);
	sand_uv = point.xz + 0.46 * sin(point.zx * 0.53 + point.xz * 0.21);
	// İç koyda biriken kum batı burnuna ve doğu sırtına doğru azalır.
	vec2 bay = (point.xz - vec2(-38.0, 19.0)) / vec2(52.0, 21.0);
	shelter = 1.0 - smoothstep(0.52, 1.08, length(bay));
}

void fragment() {
	vec2 uv = (point.xz - bounds.xy + vec2(0.25)) / bounds.zw;
	float meters = texture(coast_distance, uv).r * 16.0;
	vec3 fine = texture(dry_sand, sand_uv / 1.5).rgb;
	vec2 rotated = vec2(0.8 * point.x + 0.6 * point.z, 0.8 * point.z - 0.6 * point.x);
	vec3 coarse = texture(dry_sand, rotated / 5.7).rgb;
	vec3 wet = texture(wet_sand, sand_uv / 2.0).rgb;
	float openness = smoothstep(0.08, 0.30, grade);
	float grain = clamp((coarse.g - 0.63) * 5.0, -0.5, 0.5);
	float width = mix(4.0, 11.0, shelter) * (1.0 - 0.45 * openness);
	float edge = meters + grain * 2.4;
	float cover = (1.0 - smoothstep(width * 0.55, width, edge))
		* (1.0 - smoothstep(0.85, 1.4, point.y + grain * 0.09))
		* (1.0 - smoothstep(0.19, 0.34, grade))
		* shelter;
	float moisture = 1.0 - smoothstep(0.38, 2.55, meters + grain * 0.75 + point.y * 1.3);
	vec3 dry = mix(fine, coarse, 0.45) * vec3(0.78, 0.76, 0.74);
	vec3 sand = mix(dry, wet * vec3(0.81, 0.84, 0.86), moisture);
	ALBEDO = mix(vec3(0.34,0.285,0.19), sand, cover);
	ROUGHNESS = 0.98;
}
