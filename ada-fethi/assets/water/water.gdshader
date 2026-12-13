shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform sampler2D water_normal_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D coast_distance : repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 bounds = vec4(-148.0,-90.0,291.0,169.0);
uniform float wind_strength = 0.34;
uniform float tide_height = 0.0;
varying vec3 world_pos;
varying float crest;
float height_at(vec2 p,float shore){
 float t=TIME;
 float a=0.12+wind_strength*0.85;
 return tide_height+a*(0.48*sin(dot(p,vec2(0.21,0.12))-t*1.4)+0.28*sin(dot(p,vec2(-0.17,0.31))-t*1.91)+0.15*sin(dot(p,vec2(0.39,-0.23))-t*2.37)+0.09*sin(dot(p,vec2(0.53,0.31))-t*2.83))*(0.85+0.15*sin(t*0.17+p.x*0.025))+shore*a*0.35*sin(t*1.7+p.z*0.13);
}
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 vec2 uv=(p.xz-bounds.xy+vec2(0.25))/bounds.zw;
 float shore=0.0;
 if(all(greaterThanEqual(uv,vec2(0.0))) && all(lessThanEqual(uv,vec2(1.0)))){
 shore=1.0-smoothstep(0.0,0.5,textureLod(coast_distance,uv,0.0).r);
 }
 float h=height_at(p.xz,shore);
 VERTEX.y+=h;
 float dx=(height_at(p.xz+vec2(0.3,0.0),shore)-h)/0.3;
 float dz=(height_at(p.xz+vec2(0.0,0.3),shore)-h)/0.3;
 NORMAL=normalize(vec3(-dx,1.0,-dz));
 TANGENT=normalize(vec3(1.0,dx,0.0));
 BINORMAL=normalize(cross(NORMAL,TANGENT));
 crest=h-tide_height;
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
 float band=0.5+wind_strength*2.0+0.3*sin(TIME*1.15+world_pos.x*0.07+sin(world_pos.z*0.12));
 float proximity=1.0-clamp(depth/band,0.0,1.0);
 float f1=texture(foam_tex,world_pos.xz*0.28+TIME*vec2(0.015,-0.02)).r;
 float f2=texture(foam_tex,vec2(world_pos.z,-world_pos.x)*0.43-TIME*0.023).r;
 float pattern=mix(f1,f2,0.4);
 float pulse=0.45+0.55*smoothstep(-0.15,0.25,crest);
 float foam=clamp(proximity*smoothstep(0.25,0.75,pattern)*pulse+smoothstep(0.25,0.65,crest)*pattern*wind_strength,0.0,1.0);
 ALBEDO=mix(mix(vec3(0.08,0.38,0.44),vec3(0.012,0.07,0.15),d),vec3(0.88,0.94,0.96),foam*0.9);
 ROUGHNESS=mix(0.08,0.65,foam);
 METALLIC=0.0;
 SPECULAR=0.5;
 ALPHA=clamp(0.25+d*0.75+foam*0.65,0.0,1.0);
 if(CAMERA_POSITION_WORLD.y<world_pos.y){
 ALBEDO=mix(vec3(0.056,0.266,0.308),vec3(0.015,0.16,0.22),1.0-exp(-length(VERTEX)*0.075));
 ROUGHNESS=0.45;
 ALPHA=0.85;
 }
}
