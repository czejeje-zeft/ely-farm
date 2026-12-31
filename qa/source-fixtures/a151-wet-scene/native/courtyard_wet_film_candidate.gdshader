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
// A74 material-only continuity; actual A59 vertex/clip contract is unchanged.
uniform sampler2D detail_soil_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail_soil_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D slab_contact:filter_linear_mipmap,repeat_disable;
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

// A125 local coverage from exact permitted canonical geometry sites. The
// R channel is an unfiltered eligibility gate; G is local density only.
// Both owners share the same existing 1 m-class Grass001 scanned PBR UV.
uniform sampler2D lawn_coverage125:filter_linear,repeat_disable;
uniform sampler2D lawn_pbr125:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec2 lawn_mask_corner125;
uniform vec2 lawn_mask_size125=vec2(80.);
uniform vec2 lawn_origin125;
uniform bool lawn_enabled125=false;
float lawn_weight125(vec2 wp,vec2 camera_xz){
 if(!lawn_enabled125)return 0.;
 vec2 u=(wp-lawn_mask_corner125)/lawn_mask_size125;
 if(any(lessThan(u,vec2(0.)))||any(greaterThanEqual(u,vec2(1.))))return 0.;
 ivec2 dims=textureSize(lawn_coverage125,0);
 ivec2 px=clamp(ivec2(floor(u*vec2(dims))),ivec2(0),dims-ivec2(1));
 float allowed=texelFetch(lawn_coverage125,px,0).r;
 if(allowed<.5)return 0.;
 float density=textureLod(lawn_coverage125,u,0.).g;
 vec2 edge=min(wp-lawn_mask_corner125,lawn_mask_corner125+lawn_mask_size125-wp);
 float region=smoothstep(0.,2.,min(edge.x,edge.y));
 float d=length(wp-camera_xz);
 // No change directly under the near 3D blades. Replace old bald ground
 // as the original source geometry fades; full weight at 15.8m onward.
 return smoothstep(8.,15.8,d)*region*mix(.52,1.,density);
}
vec2 lawn_uv125(vec2 wp){return (wp-lawn_origin125)*.95;}
vec3 lawn_calibration125(bool srgb){return srgb?vec3(.72,.75,.70):vec3(.52,.56,.49);}
float lawn_luma125(vec3 c){return dot(c,vec3(.2126,.7152,.0722));}
float lawn_photo_variation125(vec3 source_macro,bool srgb){
 // Exact measured mean of existing 1024² Grass001 source, not an RGB tint.
 // LOD3 source photo luminance has genuine ~7% sRGB macro variation.
 float mean=srgb?0.324908167:0.092491679;
 return clamp(lawn_luma125(source_macro)/mean,srgb?.82:.70,srgb?1.18:1.27);
}
float lawn_mismatch125(vec3 legacy,vec3 scanned){
 // Change only excessively bright source ground. Already-correct shade stays.
 return smoothstep(1.02,1.25,lawn_luma125(legacy)/max(.001,lawn_luma125(scanned)));
}
vec3 lawn_calibrated125(vec3 legacy,vec3 scanned,float photo_macro){
 // Relative luminance remap retaining more than half the original source
 // contrast. Weights chosen from actual before/after stripe/adjacent ROI.
 // Hue remains the existing photographic Grass001 scan, and all lighting
 // is still the original physical renderer, no emission or baked sunlight.
 float y=lawn_luma125(scanned);
 float target=(.54*lawn_luma125(legacy)+.18*y)*photo_macro;
 return scanned*clamp(target/max(.001,y),.90,1.90);
}
vec3 lawn_normal125(vec4 data){
 vec2 xy=data.rg*2.-1.;
 return normalize(vec3(xy,sqrt(max(.001,1.-dot(xy,xy)))))*.5+.5;
}

float rect_dist(vec2 a,vec4 r){vec2 d=min(a-r.xy,r.xy+r.zw-a);return min(d.x,d.y);}
vec2 atlas_uv(vec2 p){return clamp((p-control_corner)/control_size,vec2(0.),vec2(1.));}
float coarse_at(vec2 p){ivec2 dims=textureSize(coarse_height,0);vec2 q=atlas_uv(p)*vec2(dims-ivec2(1));ivec2 c=clamp(ivec2(floor(q)),ivec2(0),dims-ivec2(2));vec2 f=q-vec2(c);float a=texelFetch(coarse_height,c,0).r;float b=texelFetch(coarse_height,c+ivec2(1,0),0).r;float k=texelFetch(coarse_height,c+ivec2(0,1),0).r;float d=texelFetch(coarse_height,c+ivec2(1,1),0).r;return f.x+f.y<=1.?a+(b-a)*f.x+(k-a)*f.y:d+(k-d)*(1.-f.x)+(b-d)*(1.-f.y);}
float micro_h(vec2 p){float envelope=smoothstep(0.,.30,rect_dist(p,outer_rect))*smoothstep(0.,.25,abs(rect_dist(p,inner_rect)));float a=textureLod(arm_height,atlas_uv(p),0.).b;return max(.001,coarse_at(p)+(a-.5)*micro_amplitude*envelope);}
void vertex(){vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;local_pos=vec3(wp.x-estate_origin_world.x,wp.y,wp.z-estate_origin_world.y);if(micro_patch){vec2 p=local_pos.xz;float envelope=smoothstep(0.,.30,rect_dist(p,outer_rect))*smoothstep(0.,.25,abs(rect_dist(p,inner_rect)));float a=textureLod(arm_height,atlas_uv(p),0.).b;VERTEX.y=max(.001,coarse_at(p)+(a-.5)*micro_amplitude*envelope);float dx=(textureLod(arm_height,atlas_uv(p+vec2(.017,0.)),0.).b-textureLod(arm_height,atlas_uv(p-vec2(.017,0.)),0.).b)*micro_amplitude*envelope/.034;float dz=(textureLod(arm_height,atlas_uv(p+vec2(0.,.017)),0.).b-textureLod(arm_height,atlas_uv(p-vec2(0.,.017)),0.).b)*micro_amplitude*envelope/.034;NORMAL=normalize(vec3(-dx,1.,-dz));TANGENT=normalize(vec3(1.,dx,0.));BINORMAL=normalize(cross(NORMAL,TANGENT));}}
 // Wet microfilm approximation, physically scaled to existing source displacement.
 // The packed source atlas and world UV are identical on base and both rings.
 // Bulk porous terrain remains rough; only recessed exposed surface retains a
 // smoother dielectric film. Existing wet diffuse absorption stays identical.
 float wet_microfilm125(vec2 uv,float source_height,float wet){
  if(wet<=0.)return 0.;
  vec2 d=vec2(.075)/control_size;
  float mean_height=(texture(arm_height,clamp(uv+vec2(d.x,0.),vec2(0.),vec2(1.))).b
                    +texture(arm_height,clamp(uv-vec2(d.x,0.),vec2(0.),vec2(1.))).b
                    +texture(arm_height,clamp(uv+vec2(0.,d.y),vec2(0.),vec2(1.))).b
                    +texture(arm_height,clamp(uv-vec2(0.,d.y),vec2(0.),vec2(1.))).b)*.25;
  float recess_m=max(0.,(mean_height-source_height)*micro_amplitude);
  vec4 ctl=texture(detail_control,uv);
  float exposed=clamp(max(max(ctl.r,ctl.g),ctl.b),0.,1.);
  return clamp(wet,0.,1.)*smoothstep(.001,.005,recess_m)*mix(.08,1.,exposed);
 }
void fragment(){
 vec2 p=local_pos.xz;vec2 uv=atlas_uv(p);
 if(rect_dist(p,vec4(control_corner,control_size))<0.)discard;
 if(clip_enabled&&!micro_patch&&rect_dist(p,outer_rect)>=0.)discard;
 if(micro_patch&&medium_ring&&rect_dist(p,inner_rect)>0.)discard;
 vec3 arm=texture(arm_height,uv).rgb;
 vec3 baked=texture(albedo_atlas,uv).rgb;
 vec3 calibration=OUTPUT_IS_SRGB?vec3(.72,.75,.70):vec3(.52,.56,.49);
 vec3 color=baked*calibration;
 vec3 normal=texture(normal_atlas,uv).rgb;
 float near_air=distance(vec3(local_pos.x+estate_origin_world.x,local_pos.y,local_pos.z+estate_origin_world.y),CAMERA_POSITION_WORLD);
 // Actual photo scans at their own fixed meter tiling, including the real bed soil.
 // The previous near shader substituted grass-path photo in garden beds.
 float near_detail=1.-smoothstep(6.,13.,near_air);
 if(!clay&&near_detail>.01){
  vec4 ctl=texture(detail_control,uv);
  float path=ctl.b;
  float bed=max(ctl.r,ctl.g*.60);
  float lowfreq=.50+.32*sin(p.x*1.48+sin(p.y*.94)*1.3)+.18*cos(p.y*1.68+p.x*.47);
  float diffuse_break=.5+.5*sin(p.x*13.3+sin(p.y*15.5)*1.1);
  path=smoothstep(.12,.89,path+(.19*(diffuse_break-.5))*(1.-path));
  float soil=max(bed*.91,path*.39);
  vec3 turf=texture(detail_lawn_color,p*.95).rgb;
  vec3 path_scan=texture(detail_path_color,p).rgb;
  vec3 soil_scan=texture(detail_soil_color,p*.80).rgb;
  // Match darker damp earth and straw/grass path to the natural lawn, instead of a pale continuous strip.
  vec3 grass_path=mix(turf,path_scan*.83,path*.82);
  vec3 near_color=mix(grass_path,soil_scan,soil)*mix(.93,1.07,lowfreq);
  vec3 turf_n=texture(detail_lawn_normal,p*.95).rgb;
  vec3 path_n=texture(detail_path_normal,p).rgb;
  vec3 soil_n=texture(detail_soil_normal,p*.80).rgb;
  vec3 near_normal=mix(mix(turf_n,path_n,path*.82),soil_n,soil);
  color=mix(color,near_color*calibration,near_detail*.92);
  normal=mix(normal,near_normal,near_detail*.90);
 }
 // Baked geometric proximity only: all 19 actual A60 meshes and orientations.
 // AO is deliberately local (0.12 m) and bounded, never a painted black halo.
 float contact=texture(slab_contact,uv).r;
 float contact_strength=.28*contact;
 ALBEDO=clay?vec3(.53):color*(1.-contact_strength)*mix(1.,.68,surface_wetness);
 NORMAL_MAP=clay?vec3(.5,.5,1.):normal;
 NORMAL_MAP_DEPTH=clay?0.:mix(.68,.88,near_detail);
 float microfilm=clay?0.:wet_microfilm125(uv,arm.b,surface_wetness);
 ROUGHNESS=clay?.92:mix(clamp(arm.g,.64,.96),.57,microfilm*.72);
 AO=clay?1.:max(.68,arm.r*(1.-contact*.24));
 AO_LIGHT_AFFECT=clay?0.:.29;SPECULAR=clay?mix(.14,.27,surface_wetness):mix(.14,.27,microfilm);
 // Independently preserve original clay, bed, path and actual stone proximity.
 vec2 wp=p+estate_origin_world;
 float lw=clay?0.:lawn_weight125(wp,CAMERA_POSITION_WORLD.xz);
 if(lw>.001){
  vec4 ctl=texture(detail_control,uv);
  lw*=1.-max(smoothstep(.25,.70,max(ctl.r,ctl.g*.60)),smoothstep(.12,.63,ctl.b));
  vec2 suv=lawn_uv125(wp);
  vec4 pack=texture(lawn_pbr125,suv);
  vec3 turf=texture(detail_lawn_color,suv).rgb*lawn_calibration125(OUTPUT_IS_SRGB)*(1.-contact_strength)*mix(1.,.68,surface_wetness);
  float photo_macro=lawn_photo_variation125(textureLod(detail_lawn_color,(wp-lawn_origin125)*.19,3.).rgb,OUTPUT_IS_SRGB);
  lw*=lawn_mismatch125(ALBEDO,turf);
  ALBEDO=mix(ALBEDO,lawn_calibrated125(ALBEDO,turf,photo_macro),lw);
  NORMAL_MAP=mix(NORMAL_MAP,lawn_normal125(pack),lw);
  NORMAL_MAP_DEPTH=mix(NORMAL_MAP_DEPTH,.88,lw);
  ROUGHNESS=mix(ROUGHNESS,mix(clamp(pack.b,.50,.96),.57,microfilm*.72),lw);
  AO=mix(AO,max(.68,pack.a*(1.-contact*.24)),lw);
 }

}
