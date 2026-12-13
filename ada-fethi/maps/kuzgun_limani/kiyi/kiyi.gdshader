shader_type spatial;
uniform sampler2D needles : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D meadow : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D canopy : filter_linear, repeat_disable;
uniform sampler2D coast_distance : filter_linear, repeat_disable;
uniform sampler2D beach_sand : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 bounds;
uniform float tide_level = 0.0;
uniform float wave_reach = 0.0;
varying vec3 point;
varying float grade;
varying vec2 sand_uv;
varying float shelter;

varying float outcrop;

// terrain.json içindeki üç sırtın doğrultusu ve genişliği.
float ridge(vec2 delta, vec2 span) {
	vec2 axis = vec2(delta.x + 0.55 * delta.y, delta.y - 0.25 * delta.x);
	return 1.0 - smoothstep(0.12, 1.0, length(axis / span));
}

void vertex() {
	point = VERTEX;
	outcrop = max(ridge(point.xz - vec2(37,-21), vec2(19,10)),
		max(ridge(point.xz - vec2(66,12), vec2(14,9)),
			ridge(point.xz - vec2(-63,-39), vec2(12,8))));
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
	float width = mix(6.5, 11.0, shelter) * (1.0 - 0.45 * openness);
	float edge = meters + grain * 2.4;
	float cover = (1.0 - smoothstep(width * 0.55, width, edge))
		* (1.0 - smoothstep(0.85, 1.4, point.y + grain * 0.09))
		* (1.0 - smoothstep(0.19, 0.34, grade))
		* mix(1.0 - smoothstep(0.13, 0.33, grade), 1.0, shelter);
	float moisture = 1.0 - smoothstep(0.38, 2.55, meters + grain * 0.75 + (point.y-tide_level)*1.3-wave_reach);
	// Aynı kıyı taneleri nem sınırında da kesintisiz devam eder.
	vec3 beach = mix(fine, coarse, 0.24);
	vec3 sand = beach * mix(vec3(1.28,1.30,1.29), vec3(0.82,0.85,0.88), moisture);
	vec3 earth = texture(soil, rotated * 0.5).rgb;
	vec3 ground = earth * vec3(1.09,1.23,1.28);
	float density = 0.0;
	if (point.y > 0.35) {
		density = texture(canopy, (point.xz + vec2(99.0,60.0)) / vec2(224.0,96.0)).r;
		// Açık düzlükler ve sırtlar aynı örtüyü paylaşır.
		// Kuru parçalar, eğim ve mevcut çam örtüsü sınırı belirler.
		if (grade < 0.48 && density < 0.85) {
			vec3 patch = texture(meadow, (rotated + 1.7 * (sand_uv - point.xz)) / 18.0).rgb;
			float vigor = smoothstep(0.26, 0.47, patch.g);
			float grass = smoothstep(0.35, 1.36, point.y)
				* smoothstep(4.0, 10.5, meters + 3.0 * vigor)
				* (1.0 - smoothstep(0.12, 0.39, grade - 0.09 * vigor));
			vec3 turf = texture(meadow, sand_uv / 2.51).rgb;
			float dry = smoothstep(.12,.80,grade*1.25 + .24*sin(point.x*.085+sin(point.z*.15)) + .37*(1.0-vigor));
			vec3 field = mix(turf, patch, 0.34) * mix(vec3(.85,1.05,.80),vec3(1.07,1.02,.76),dry);
			ground = mix(ground, field, grass * mix(0.56, 1.0, vigor));
		}
		if (density > 0.0 && point.y > 1.45) {
			float blend = smoothstep(0.0, 0.85, density + grain * density * (1.0-density));
			vec3 litter = texture(needles, (rotated + 0.32 * (sand_uv - point.xz)) / 2.0).rgb;
			float mat = smoothstep(0.12, 1.0, density + 0.32 * grain);
			vec3 floor_color = mix(earth * vec3(0.88,1.01,1.12), litter * vec3(0.70,0.72,0.74), 0.70 * mat);
			ground = mix(ground, floor_color, blend * smoothstep(1.45,1.8,point.y));
		}
	}
	// Açık kıyıda dalga aşındırması, iç kesimde eğim ve sırtlar.
	float shore = (1.0 - shelter) * (1.0 - smoothstep(0.4, 5.0, meters))
		* smoothstep(0.07, 0.26, grade);
	float exposed = max(shore, max(outcrop, smoothstep(0.22, 0.46, grade)));
	if (exposed > 0.0) {
		float far_mix = smoothstep(4.0, 26.0, length(VERTEX));
		vec3 detail = texture(rock, (sand_uv + 0.55*sin(point.zx*.16)) / 2.7, far_mix * 3.0).rgb;
		vec3 strata = texture(rock, (rotated + 2.5 * (sand_uv - point.xz)) / 11.7).rgb;
		vec3 stone = mix(detail, strata, 0.27 + 0.25 * far_mix);
		float fissure = clamp((stone.g - 0.35) * 0.85, -0.18, 0.18);
		float weight = smoothstep(0.24, 0.93, exposed + (fissure + 0.23 * grain) * smoothstep(0.0, 0.35, exposed));
		ground = mix(ground, stone * vec3(0.84,0.94,1.04), weight * (1.0-density));
	}
	ground *= mix(0.76, 1.0, smoothstep(0.0, 1.4, meters));
	ALBEDO = mix(ground, sand, cover);
	ROUGHNESS = 0.98;
}
