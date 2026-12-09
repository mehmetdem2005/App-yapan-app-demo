shader_type spatial;

uniform sampler2D sand_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D terrain_paint : filter_linear_mipmap, repeat_disable;
uniform vec4 paint_bounds;

varying vec2 terrain_xz;
varying vec3 local_east_view;

void vertex() {
	terrain_xz = VERTEX.xz;
	local_east_view = mat3(MODELVIEW_MATRIX) * vec3(1.0, 0.0, 0.0);
}

void fragment() {
	vec2 paint_uv = (terrain_xz - paint_bounds.xy + vec2(0.5)) / paint_bounds.zw;
	vec3 weights = texture(terrain_paint, paint_uv).rgb;
	float rock = max(0.0, 1.0 - dot(weights, vec3(1.0)));
	vec2 rock_uv = terrain_xz / 5.3;
	ALBEDO = texture(sand_albedo, terrain_xz / 4.0).rgb * weights.r
		+ texture(soil_albedo, terrain_xz / 4.7).rgb * weights.g
		+ texture(grass_albedo, terrain_xz / 3.8).rgb * weights.b
		+ texture(rock_albedo, rock_uv).rgb * rock;
	ROUGHNESS = dot(weights, vec3(0.95, 0.96, 0.94)) + rock * 0.88;

	vec2 rock_du = dFdx(rock_uv);
	vec2 rock_dv = dFdy(rock_uv);
	float range_squared = dot(VERTEX, VERTEX);
	if (rock > 0.04 && range_squared < 1024.0) {
		vec2 detail = textureGrad(rock_normal, rock_uv, rock_du, rock_dv).rg * 2.0 - 1.0;
		NORMAL = normalize(NORMAL);
		vec3 east = normalize(local_east_view);
		vec3 tangent = east - NORMAL * dot(east, NORMAL);
		float tangent_length = length(tangent);
		if (tangent_length > 0.1) {
			tangent /= tangent_length;
			vec3 south = normalize(cross(tangent, NORMAL));
			float amount = rock * (1.0 - smoothstep(144.0, 1024.0, range_squared));
			NORMAL = normalize(NORMAL + amount * (tangent * detail.x + south * detail.y));
		}
	}
}
