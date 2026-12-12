shader_type spatial;
uniform sampler2D meadow : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D canopy : filter_linear, repeat_disable;
uniform sampler2D coast_distance : filter_linear, repeat_disable;
uniform sampler2D beach_sand : source_color, filter_linear_mipmap, repeat_enable;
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
	vec3 fine = texture(beach_sand, sand_uv / 2.0).rgb;
	vec2 rotated = vec2(0.8 * point.x + 0.6 * point.z, 0.8 * point.z - 0.6 * point.x);
	vec3 coarse = texture(beach_sand, rotated / 5.7).rgb;
	float openness = smoothstep(0.08, 0.30, grade);
	float grain = clamp((coarse.g - 0.39) * 7.0, -0.5, 0.5);
	float width = mix(4.0, 11.0, shelter) * (1.0 - 0.45 * openness);
	float edge = meters + grain * 2.4;
	float cover = (1.0 - smoothstep(width * 0.55, width, edge))
		* (1.0 - smoothstep(0.85, 1.4, point.y + grain * 0.09))
		* (1.0 - smoothstep(0.19, 0.34, grade))
		* shelter;
	float moisture = 1.0 - smoothstep(0.38, 2.55, meters + grain * 0.75 + point.y * 1.3);
	// Aynı kıyı taneleri nem sınırında da kesintisiz devam eder.
	vec3 beach = mix(fine, coarse, 0.24);
	vec3 sand = beach * mix(vec3(1.28,1.30,1.29), vec3(0.82,0.85,0.88), moisture);
	vec3 ground = vec3(0.34,0.285,0.19);
	if (point.y > 1.45) {
		float density = texture(canopy, (point.xz + vec2(99.0,60.0)) / vec2(100.0,72.0)).r;
		// Koyun arkasındaki açık seki. Çam örtüsü ve dik yamaçlarda söner.
		float terrace = 1.0 - smoothstep(0.32, 1.0, length((point.xz - vec2(-32.0,-1.0)) / vec2(36.0,25.0)));
		float grass = terrace * smoothstep(1.45, 1.85, point.y)
			* (1.0 - smoothstep(3.2, 5.8, point.y))
			* (1.0 - smoothstep(0.12, 0.31, grade))
			* (1.0 - smoothstep(0.0, 0.5, density));
		if (grass > 0.0) {
			vec3 turf = texture(meadow, sand_uv / 2.51).rgb;
			vec3 patch = texture(meadow, rotated / 12.0).rgb;
			vec3 field = mix(turf, patch, 0.34) * vec3(0.85,1.05,0.80);
			float growth = smoothstep(0.18, 0.55, patch.g);
			ground = mix(ground, field, grass * mix(0.70, 1.0, growth));
		}
		if (density > 0.0) {
			vec3 earth = texture(soil, rotated * 0.5).rgb;
			float blend = smoothstep(0.0, 0.85, density + grain * density * (1.0-density));
			ground = mix(ground, earth * vec3(0.88,1.01,1.12), blend * smoothstep(1.45,1.8,point.y));
		}
	}
	ALBEDO = mix(ground, sand, cover);
	ROUGHNESS = 0.98;
}
