shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
uniform sampler2D albedo_atlas:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D normal_atlas:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D arm_height:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D coarse_height:filter_nearest,repeat_disable;
uniform sampler2D detail_control:filter_linear_mipmap,repeat_disable;
uniform sampler2D detail_lawn_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail_lawn_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail_path_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail_path_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec2 estate_origin_world;
uniform vec2 control_corner=vec2(-17.5,-17.);
uniform vec2 control_size=vec2(31.,31.5);
uniform vec4 outer_rect=vec4(0.);
uniform vec4 inner_rect=vec4(0.);
uniform bool clip_enabled=false;
uniform bool micro_patch=false;
uniform bool medium_ring=false;
uniform bool clay=false;
uniform float surface_wetness=0.;
uniform float micro_amplitude=.058;
varying vec3 local_pos;
float rect_dist(vec2 a,vec4 r){vec2 d=min(a-r.xy,r.xy+r.zw-a);return min(d.x,d.y);}
vec2 atlas_uv(vec2 p){return clamp((p-control_corner)/control_size,vec2(0.),vec2(1.));}
float coarse_at(vec2 p){ivec2 dims=textureSize(coarse_height,0);vec2 q=atlas_uv(p)*vec2(dims-ivec2(1));ivec2 c=clamp(ivec2(floor(q)),ivec2(0),dims-ivec2(2));vec2 f=q-vec2(c);float a=texelFetch(coarse_height,c,0).r;float b=texelFetch(coarse_height,c+ivec2(1,0),0).r;float k=texelFetch(coarse_height,c+ivec2(0,1),0).r;float d=texelFetch(coarse_height,c+ivec2(1,1),0).r;return f.x+f.y<=1.?a+(b-a)*f.x+(k-a)*f.y:d+(k-d)*(1.-f.x)+(b-d)*(1.-f.y);}
float micro_h(vec2 p){float envelope=smoothstep(0.,.30,rect_dist(p,outer_rect))*smoothstep(0.,.25,abs(rect_dist(p,inner_rect)));float a=textureLod(arm_height,atlas_uv(p),0.).b;return max(.001,coarse_at(p)+(a-.5)*micro_amplitude*envelope);}
void vertex(){vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;local_pos=vec3(wp.x-estate_origin_world.x,wp.y,wp.z-estate_origin_world.y);if(micro_patch){vec2 p=local_pos.xz;float envelope=smoothstep(0.,.30,rect_dist(p,outer_rect))*smoothstep(0.,.25,abs(rect_dist(p,inner_rect)));float a=textureLod(arm_height,atlas_uv(p),0.).b;VERTEX.y=max(.001,coarse_at(p)+(a-.5)*micro_amplitude*envelope);float dx=(textureLod(arm_height,atlas_uv(p+vec2(.017,0.)),0.).b-textureLod(arm_height,atlas_uv(p-vec2(.017,0.)),0.).b)*micro_amplitude*envelope/.034;float dz=(textureLod(arm_height,atlas_uv(p+vec2(0.,.017)),0.).b-textureLod(arm_height,atlas_uv(p-vec2(0.,.017)),0.).b)*micro_amplitude*envelope/.034;NORMAL=normalize(vec3(-dx,1.,-dz));TANGENT=normalize(vec3(1.,dx,0.));BINORMAL=normalize(cross(NORMAL,TANGENT));}}
void fragment(){vec2 p=local_pos.xz;vec2 uv=atlas_uv(p);if(rect_dist(p,vec4(control_corner,control_size))<0.)discard;if(clip_enabled&&!micro_patch&&rect_dist(p,outer_rect)>=0.)discard;if(micro_patch&&medium_ring&&rect_dist(p,inner_rect)>0.)discard;vec3 arm=texture(arm_height,uv).rgb;vec3 baked=texture(albedo_atlas,uv).rgb;vec3 calibration=OUTPUT_IS_SRGB?vec3(.72,.75,.70):vec3(.52,.56,.49);ALBEDO=clay?vec3(.53):baked*calibration*mix(1.,.68,surface_wetness);NORMAL_MAP=clay?vec3(.5,.5,1.):texture(normal_atlas,uv).rgb;NORMAL_MAP_DEPTH=clay?0.:.65;ROUGHNESS=clay?.92:mix(arm.g,.44,surface_wetness*.72);AO=clay?1.:arm.r;AO_LIGHT_AFFECT=.20;SPECULAR=mix(.14,.27,surface_wetness);
 // Retain original high-resolution photographic detail inside the fine patch,
 // rather than blowing up a 2K full-garden atlas into a blurry sticker.
 if(!clay){float distance_to_eye=distance(vec3(local_pos.x+estate_origin_world.x,local_pos.y,local_pos.z+estate_origin_world.y),CAMERA_POSITION_WORLD);float detail=1.-smoothstep(4.5,10.,distance_to_eye);if(detail>.015){vec4 ctl=texture(detail_control,uv);float pathmix=max(ctl.b*.97,ctl.r*.28);vec3 near_color=mix(texture(detail_lawn_color,p*.95).rgb,texture(detail_path_color,p).rgb,pathmix);vec3 near_normal=mix(texture(detail_lawn_normal,p*.95).rgb,texture(detail_path_normal,p).rgb,pathmix);ALBEDO=mix(ALBEDO,near_color*calibration*mix(1.,.68,surface_wetness),detail*.85);NORMAL_MAP=mix(NORMAL_MAP,near_normal,detail*.80);NORMAL_MAP_DEPTH=.79;AO_LIGHT_AFFECT=.52;}}
}
