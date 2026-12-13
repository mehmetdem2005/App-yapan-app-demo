shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform sampler2D water_normal_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D coast_distance : repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 bounds = vec4(-148.0,-90.0,291.0,169.0);
varying vec3 world_pos;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 vec2 uv=(p.xz-bounds.xy+vec2(0.25))/bounds.zw;
 float shore=0.0;
 if(all(greaterThanEqual(uv,vec2(0.0))) && all(lessThanEqual(uv,vec2(1.0)))){
 shore=1.0-smoothstep(0.0,0.5,textureLod(coast_distance,uv,0.0).r);
 }
 VERTEX.y+=sin(p.x*0.04+TIME*0.7)*cos(p.z*0.04+TIME*0.6)*0.06+shore*sin(p.z*0.12-TIME*1.15)*0.12;
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 float raw=texture(depth_tex,SCREEN_UV).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 vec3 ndc=vec3(SCREEN_UV*2.0-1.0,raw*2.0-1.0);
 #else
 vec3 ndc=vec3(SCREEN_UV*2.0-1.0,raw);
 #endif
 vec4 v=INV_PROJECTION_MATRIX*vec4(ndc,1.0);
 float depth=max(VERTEX.z-v.z/max(v.w,0.00001),0.0);
 float d=clamp(depth/18.0,0.0,1.0);
 vec2 a=texture(water_normal_tex,world_pos.xz*0.038+TIME*vec2(0.018,0.012)).rg*2.0-1.0;
 vec2 b=texture(water_normal_tex,world_pos.xz*0.05016+TIME*vec2(-0.015,0.020)).rg*2.0-1.0;
 vec2 xy=(a+b*0.8)/1.8;
 vec3 n=normalize(vec3(xy,sqrt(max(1.0-dot(xy,xy),0.001))));
 NORMAL_MAP=n*0.5+0.5;
 NORMAL_MAP_DEPTH=0.65;
 float band=1.5+0.4*sin(TIME*1.15+world_pos.x*0.07);
 float proximity=1.0-clamp(depth/band,0.0,1.0);
 float foam=smoothstep(0.45,0.65,proximity*(0.4+0.8*texture(foam_tex,world_pos.xz*0.28+TIME*vec2(0.015,-0.02)).r));
 ALBEDO=mix(mix(vec3(0.08,0.38,0.44),vec3(0.012,0.07,0.15),d),vec3(0.88,0.94,0.96),foam*0.9);
 ROUGHNESS=mix(0.08,0.65,foam);
 METALLIC=0.0;
 SPECULAR=0.5;
 ALPHA=clamp(0.85+d*0.15+foam*0.15,0.0,1.0);
 if(CAMERA_POSITION_WORLD.y<world_pos.y){
 ALBEDO=mix(vec3(0.056,0.266,0.308),vec3(0.015,0.16,0.22),1.0-exp(-length(VERTEX)*0.075));
 ROUGHNESS=0.45;
 ALPHA=0.85;
 }
}
