shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
uniform sampler2D water_normal_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D coast_distance : repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 bounds = vec4(-148.0,-90.0,291.0,169.0);
uniform float wind_strength = 0.34;
uniform float tide_height = 0.0;
varying vec3 world_pos;
varying float crest;
varying float coast_mask;
varying float breaker;
uniform float u_time = 0.0;
uniform float wave_height = 0.16;
uniform float wind_direction = 0.0;
uniform float foam_density = 0.4;
vec3 wave(vec2 p, vec2 dir, float a, float k, float speed, inout vec3 tx, inout vec3 tz){
 float phase=dot(p,dir)*k-u_time*speed+0.28*sin(dot(p,vec2(-dir.y,dir.x))*0.045+u_time*0.11);
 float sn=sin(phase);
 float cs=cos(phase);
 float q=0.12;
 tx+=vec3(-q*a*k*dir.x*dir.x*sn,a*k*dir.x*cs,-q*a*k*dir.x*dir.y*sn);
 tz+=vec3(-q*a*k*dir.x*dir.y*sn,a*k*dir.y*cs,-q*a*k*dir.y*dir.y*sn);
 return vec3(q*a*dir.x*cs,a*sn,q*a*dir.y*cs);
}
void vertex(){
 vec2 p=VERTEX.xz;
 vec3 tx=vec3(1,0,0);
 vec3 tz=vec3(0,0,1);
 vec3 offset=vec3(0);
 offset+=wave(p,vec2(0.866,0.5),wave_height*0.42*(1.0+0.2*cos(wind_direction-0.52)),0.15,1.2,tx,tz);
 offset+=wave(p,vec2(-0.5,0.866),wave_height*0.25*(1.0+0.2*cos(wind_direction-2.09)),0.25,1.5,tx,tz);
 offset+=wave(p,vec2(0.8,-0.6),wave_height*0.15,0.4,2.1,tx,tz);
 offset+=wave(p,vec2(0.6,0.8),wave_height*0.08,0.7,3.0,tx,tz);
 vec2 uv=(p-bounds.xy+vec2(0.25))/bounds.zw;
 coast_mask=0.0;
 breaker=0.0;
 if(all(greaterThanEqual(uv,vec2(0.0))) && all(lessThanEqual(uv,vec2(1.0)))){
 float dist=textureLod(coast_distance,uv,0.0).r*16.0;
 vec2 edge=min(uv,1.0-uv);
 coast_mask=(1.0-smoothstep(2.0,9.0,dist))*smoothstep(0.0,0.025,min(edge.x,edge.y));
 float phase=dist*0.85+u_time*1.45+0.9*sin(p.x*0.07+p.y*0.04);
 float pulse=pow(max(sin(phase),0.0),5.0);
 breaker=pulse*coast_mask;
 offset.y+=wave_height*0.08*sin(phase)*coast_mask;
 offset *= 1.0-0.85*coast_mask;
 }
 VERTEX+=offset;
 VERTEX.y+=tide_height;
 NORMAL=normalize(cross(tz,tx));
 TANGENT=normalize(tx);
 BINORMAL=normalize(cross(NORMAL,TANGENT));
 crest=offset.y;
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
 vec3 scene_world=(INV_VIEW_MATRIX*vec4(v.xyz/max(v.w,0.00001),1.0)).xyz;
 float signed_depth=world_pos.y-scene_world.y;
 if(signed_depth < 0.035 && raw > 0.00001){ discard; }
 float depth=max(signed_depth,0.0);
 float d=1.0-exp(-depth*0.32);
 vec2 a=texture(water_normal_tex,world_pos.xz*0.038+u_time*vec2(0.018,0.012)).rg*2.0-1.0;
 vec2 b=texture(water_normal_tex,world_pos.xz*0.05016+u_time*vec2(-0.015,0.020)).rg*2.0-1.0;
 vec2 xy=(a+b*0.8)/1.8;
 vec3 n=normalize(vec3(xy,sqrt(max(1.0-dot(xy,xy),0.001))));
 NORMAL_MAP=n*0.5+0.5;
 NORMAL_MAP_DEPTH=mix(0.12,0.32,wind_strength);
 float proximity=(1.0-smoothstep(0.08,0.65,depth))*coast_mask;
 float f1=texture(foam_tex,world_pos.xz*0.37+u_time*vec2(0.015,-0.02)).r;
 float f2=texture(foam_tex,vec2(world_pos.z,-world_pos.x)*0.61-u_time*0.023).r;
 float pattern=smoothstep(0.38,0.78,mix(f1,f2,0.45));
 float foam=clamp((proximity*0.22+breaker*0.75)*pattern+smoothstep(wave_height*0.65,wave_height*0.95,crest)*pattern*wind_strength*0.35,0.0,1.0);
 foam*=mix(0.55,1.0,foam_density);
 ALBEDO=mix(mix(vec3(0.075,0.19,0.18),vec3(0.018,0.065,0.09),d),vec3(0.76,0.82,0.80),foam*0.85);
 ROUGHNESS=mix(0.17,0.68,foam);
 METALLIC=0.0;
 SPECULAR=0.5;
 ALPHA=clamp(mix(0.08,1.0,smoothstep(0.0,2.8,depth))+foam*0.7,0.0,1.0);
 if(CAMERA_POSITION_WORLD.y<world_pos.y){
 ALBEDO=mix(vec3(0.056,0.266,0.308),vec3(0.015,0.16,0.22),1.0-exp(-length(VERTEX)*0.075));
 ROUGHNESS=0.45;
 ALPHA=0.85;
 }
}
