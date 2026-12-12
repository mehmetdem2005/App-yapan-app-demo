shader_type spatial;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
void vertex() {
	VERTEX.xz *= 1.0 - .13*VERTEX.y/.125;
}
void fragment() {
	float u = abs(fract(UV.x*1.5)*2.0-1.0);
	vec2 p = vec2(.13+.72*u,.08+.83*UV.y);
	vec3 a = texture(atlas,vec2(p.x/3.,p.y)).rgb;
	vec3 b = texture(atlas,vec2((1.+p.x)/3.,p.y)).rgb;
	vec3 cap = texture(atlas,vec2((2.+.54+.42*cos(UV.x*6.283)*UV.y*5.)/3.,.5+.42*sin(UV.x*6.283)*UV.y*5.)).rgb;
	vec3 skin = mix(a,b,smoothstep(.2,.8,u));
	ALBEDO = mix(cap,skin,smoothstep(.10,.19,UV.y))*vec3(.83,.77,.46);
	ROUGHNESS = .81;
}
