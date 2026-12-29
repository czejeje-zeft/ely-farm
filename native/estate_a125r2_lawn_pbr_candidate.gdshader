shader_type spatial;
render_mode cull_back;
uniform sampler2D ground_macro : source_color, filter_linear_mipmap;
uniform sampler2D grass_detail : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_ao : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D road_color:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D road_normal:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D road_rough:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D road_ao:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D road_height:repeat_enable,filter_linear_mipmap;
uniform bool global_clip=false;
uniform bool global_micro=false;
uniform bool global_medium=false;
uniform bool global_clay=false;
uniform vec4 global_outer=vec4(0.);
uniform vec4 global_inner=vec4(0.);
uniform sampler2D earth_detail : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sparse_detail : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sparse_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leafy_detail : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shade_map : filter_linear_mipmap;
uniform sampler2D bed_mask : filter_linear_mipmap;
uniform sampler2D cultivated_mask : filter_linear_mipmap;
uniform bool cultivated_enabled=false;
uniform sampler2D contact_map : filter_linear_mipmap;
uniform float contact_strength=0.0;
uniform float wetness=0.0;
uniform bool hydro_trial=false;
uniform sampler2D moss_detail : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_height : repeat_enable, filter_linear_mipmap;
uniform sampler2D earth_height : repeat_enable, filter_linear_mipmap;
uniform vec2 relief_center=vec2(0.0);
uniform vec2 relief_half_size=vec2(1.0);
uniform float relief_strength=0.0;
varying vec3 world_pos;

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

float grdist(vec2 p,vec4 r){vec2 d=min(p-r.xy,r.xy+r.zw-p);return min(d.x,d.y);}
vec4 road_find(vec2 p){if(grdist(p,vec4(5.,120.,390.,6.))>=0.)return vec4(5.,120.,390.,6.);if(grdist(p,vec4(135.,60.,5.,60.))>=0.)return vec4(135.,60.,5.,60.);if(grdist(p,vec4(340.,55.,6.,65.))>=0.)return vec4(340.,55.,6.,65.);return vec4(0.);}
float road_h(vec2 p,vec4 r){bool hor=r.z>r.w;float across=hor?(p.y-r.y)/r.w:(p.x-r.x)/r.z;float edge=min(across,1.-across);float r0=(across-.28)/.065;float r1=(across-.72)/.065;float tire=exp(-r0*r0)+exp(-r1*r1);ivec2 dims=textureSize(road_height,0);float scan=texelFetch(road_height,clamp(ivec2(fract(p*.5)*vec2(dims)),ivec2(0),dims-ivec2(1)),0).r;float crown=.018*sin(3.14159265*across);float relief=.004+.014*scan+crown-.012*tire+.002*sin(p.x*1.4+p.y*.7);return .002+max(.002,relief)*smoothstep(0.,.065,edge);}
float road_coarse(vec2 p,vec4 r){bool hor=r.z>r.w;float len=hor?r.z:r.w;float step=len/ceil(len/18.);float along=hor?p.x-r.x:p.y-r.y;float chunk=clamp(floor(along/step),0.,ceil(len/18.)-1.);vec2 start=r.xy+(hor?vec2(chunk*step,0):vec2(0,chunk*step));vec2 size=hor?vec2(step,r.w):vec2(r.z,step);vec2 n=ceil(size/.23);vec2 ds=size/n;vec2 q=clamp((p-start)/ds,vec2(0.),n);vec2 c=clamp(floor(q),vec2(0.),n-1.);vec2 f=q-c;vec2 a=start+c*ds;float ha=road_h(a,r);float hb=road_h(a+vec2(ds.x,0),r);float hc=road_h(a+vec2(0,ds.y),r);float hd=road_h(a+ds,r);return f.x+f.y<=1.?ha+(hb-ha)*f.x+(hc-ha)*f.y:hd+(hc-hd)*(1.-f.x)+(hb-hd)*(1.-f.y);}
float global_height(vec2 world){vec2 p=world+vec2(200.,125.);float env=smoothstep(0.,.30,grdist(world,global_outer))*smoothstep(0.,.22,abs(grdist(world,global_inner)));vec4 r=road_find(p);if(r.z>0.)return mix(road_coarse(p,r),road_h(p,r)+.024*(textureLod(road_height,world*.5,0.).r-.5),env);vec2 uv=clamp(p/vec2(400.,250.),vec2(0.),vec2(1.));vec3 macro=textureLod(ground_macro,uv,0.).rgb;float bed=max(textureLod(bed_mask,uv,0.).r,cultivated_enabled?textureLod(cultivated_mask,uv,0.).r:0.);float green=smoothstep(-.015,.043,macro.g-macro.r)*(1.-bed);float raw=mix(textureLod(earth_height,world/2.3,0.).r,textureLod(grass_height,world*.95,0.).r,green);return .001+max(0.,raw*.032-.005)*env;}
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    if(global_micro){vec2 p=world_pos.xz;VERTEX.y=global_height(p);vec2 pos=p+vec2(200.,125.);vec4 rr=road_find(pos);float dx=0.;float dz=0.;if(rr.z>0.){dx=(global_height(p+vec2(.02,0.))-global_height(p-vec2(.02,0.)))/.04;dz=(global_height(p+vec2(0.,.02))-global_height(p-vec2(0.,.02)))/.04;}else{vec2 uv=clamp(pos/vec2(400.,250.),vec2(0.),vec2(1.));vec3 mac=textureLod(ground_macro,uv,0.).rgb;float bed=max(textureLod(bed_mask,uv,0.).r,cultivated_enabled?textureLod(cultivated_mask,uv,0.).r:0.);float green=smoothstep(-.015,.043,mac.g-mac.r)*(1.-bed);float sx=(textureLod(earth_height,(p+vec2(.025,0.))/2.3,0.).r-textureLod(earth_height,(p-vec2(.025,0.))/2.3,0.).r)*.032/.05;float gx=(textureLod(grass_height,(p+vec2(.025,0.))*.95,0.).r-textureLod(grass_height,(p-vec2(.025,0.))*.95,0.).r)*.032/.05;float sz=(textureLod(earth_height,(p+vec2(0.,.025))/2.3,0.).r-textureLod(earth_height,(p-vec2(0.,.025))/2.3,0.).r)*.032/.05;float gz=(textureLod(grass_height,(p+vec2(0.,.025))*.95,0.).r-textureLod(grass_height,(p-vec2(0.,.025))*.95,0.).r)*.032/.05;dx=mix(sx,gx,green);dz=mix(sz,gz,green);}NORMAL=normalize(vec3(-dx,1.,-dz));TANGENT=normalize(vec3(1.,dx,0.));BINORMAL=normalize(cross(NORMAL,TANGENT));world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
    else if(relief_strength>0.0){
        vec2 p=world_pos.xz;vec2 uv=clamp((p+vec2(200.,125.))/vec2(400.,250.),vec2(0.),vec2(1.));vec3 macro=textureLod(ground_macro,uv,0.).rgb;float vegetation=smoothstep(-.015,.043,macro.g-macro.r)*(1.-textureLod(bed_mask,uv,0.).r);float h=mix(textureLod(earth_height,p/2.3,0.).r,textureLod(grass_height,p*.7142857,0.).r,vegetation);vec2 edge=relief_half_size-abs(p-relief_center);float taper=smoothstep(0.,1.3,min(edge.x,edge.y));VERTEX.y+=h*relief_strength*taper;world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    }
}

float n2(vec2 p){
    vec2 i=floor(p), f=fract(p);f=f*f*(3.0-2.0*f);
    float a=fract(sin(dot(i,vec2(127.1,311.7)))*43758.5453);
    float b=fract(sin(dot(i+vec2(1,0),vec2(127.1,311.7)))*43758.5453);
    float c=fract(sin(dot(i+vec2(0,1),vec2(127.1,311.7)))*43758.5453);
    float d=fract(sin(dot(i+vec2(1,1),vec2(127.1,311.7)))*43758.5453);
    return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
float road_rect(vec2 p,vec4 r){vec2 lo=p-r.xy,hi=r.xy+r.zw-p;float d=min(min(lo.x,hi.x),min(lo.y,hi.y));return smoothstep(0.,.42,d+.035*sin(p.x*13.1+p.y*8.7)*smoothstep(0.,.2,d));}
void fragment(){
    vec2 p=world_pos.xz;if(global_clip&&!global_micro&&grdist(p,global_outer)>=0.)discard;if(global_micro&&global_medium&&grdist(p,global_inner)>0.)discard;
    vec2 pond_pos=p+vec2(200.0,125.0);
    if((pond_pos.x>290.0&&pond_pos.x<302.0&&pond_pos.y>202.0&&pond_pos.y<212.0)||(pond_pos.x>330.0&&pond_pos.x<340.0&&pond_pos.y>203.0&&pond_pos.y<211.0))discard;
    if(hydro_trial){
        vec2 q=p+vec2(200.0,125.0);
        bool edge_x=q.x>1.0&&q.x<399.0&&(q.y>1.0&&q.y<3.0||q.y>247.0&&q.y<249.0);
        bool edge_w=q.x>1.0&&q.x<3.0&&q.y>3.0&&q.y<247.0;
        bool edge_e=q.x>397.0&&q.x<399.0&&(q.y>3.0&&q.y<120.0||q.y>126.0&&q.y<247.0);
        if(edge_x||edge_w||edge_e)discard;
    }
    vec2 uv=clamp((p+vec2(200.0,125.0))/vec2(400.0,250.0),vec2(0.0),vec2(1.0));
    vec3 macro=texture(ground_macro,uv).rgb;
    // Preserve the brown road/plot boundaries but replace the colored raster
    // as the close surface with physically scaled photographic scans.
    float planted_bed=texture(bed_mask,uv).r;
    float cultivated=cultivated_enabled?texture(cultivated_mask,uv).r:0.0;
    planted_bed=max(planted_bed,cultivated);
    bool old_pond=((pond_pos.x>288.0&&pond_pos.x<312.0&&pond_pos.y>201.0&&pond_pos.y<213.0)||(pond_pos.x>329.0&&pond_pos.x<346.0&&pond_pos.y>201.0&&pond_pos.y<213.0));
    if(old_pond){macro=texture(grass_detail,p*.7142857).rgb;planted_bed=0.0;}
    float green=old_pond?1.0:smoothstep(-.015,.043,macro.g-macro.r)*(1.0-planted_bed);
    float blend=1.0-smoothstep(85.0,210.0,distance(world_pos,CAMERA_POSITION_WORLD));
    float patch=n2(p*.19)*.67+n2(p*.57)*.23+n2(p*1.7)*.10;
    vec3 grass=texture(leafy_detail,p*.5).rgb;
    vec3 sparse=texture(sparse_detail,p*.5).rgb;
    vec3 lawn=texture(grass_detail,p*.7142857).rgb;
    vec3 turf=mix(lawn,grass,smoothstep(.55,.88,patch)*.34+.10);
    turf=mix(turf,sparse,smoothstep(.78,.99,patch)*.15);
    turf*=vec3(.80,.82,.76)*(.77+patch*.38);
    float neutral=dot(turf,vec3(.2126,.7152,.0722));
    turf=mix(turf,vec3(neutral),.25);
    float shade=texture(shade_map,uv).r;
    float moss_mix=(smoothstep(.08,.45,shade)*.66 + smoothstep(.76,.97,patch)*.17)*(1.0-planted_bed);
    vec3 moss=texture(moss_detail,p/2.1).rgb;
    turf=mix(turf,moss,clamp(moss_mix,0.0,.76));
    vec3 earth=texture(earth_detail,p/2.3).rgb;
    float furrow=0.5+0.5*cos((pond_pos.y+0.08*n2(p*.8))*3.14159265);
    earth*=mix(1.0,0.69+furrow*.26,cultivated);
    vec3 micro=mix(earth,turf,green);
    float broad=clamp(dot(macro,vec3(.2126,.7152,.0722))/.15,.78,1.12);
    vec3 base=mix(macro,mix(turf,macro,.25),green);
    base=mix(base,earth,planted_bed*.97);
    float canopy=texture(shade_map,uv).r;
    ALBEDO=mix(base,micro*broad,blend*.98)*(1.0-canopy*.46)*(1.0-texture(contact_map,uv).r*contact_strength);
    vec3 gn=mix(texture(grass_normal,p*.7142857).rgb,texture(sparse_normal,p*.5).rgb,patch*.5);
    gn=mix(gn,texture(moss_normal,p/2.1).rgb,clamp(moss_mix,0.0,.76));
    NORMAL_MAP=mix(vec3(.5,.5,1.0),mix(texture(earth_normal,p/2.3).rgb,gn,green),blend*.72);
    NORMAL_MAP_DEPTH=.90;
    AO=max(.68,mix(.91,texture(grass_ao,p*.7142857).r,green*blend));AO_LIGHT_AFFECT=.27;
    ROUGHNESS=mix(mix(texture(grass_rough,p*.7142857).r,texture(moss_rough,p/2.1).r,moss_mix*green),texture(earth_rough,p/2.3).r,blend*(1.0-green));
    ALBEDO *= mix(1.0,.72,wetness);
    ROUGHNESS=mix(ROUGHNESS,max(.33,ROUGHNESS*.54),wetness);
    SPECULAR=mix(.12,.28,wetness);
    // Exact permitted local source coverage only. Existing road branch below
    // retains authority. Cultivated/soil and pond masks remain independent.
    float lw=lawn_weight125(p,CAMERA_POSITION_WORLD.xz)*(1.-smoothstep(.05,.30,planted_bed));
    if(lw>.001){
      vec2 suv=lawn_uv125(p);
      vec4 pack=texture(lawn_pbr125,suv);
      vec3 turf_shared=texture(grass_detail,suv).rgb*lawn_calibration125(OUTPUT_IS_SRGB);
      turf_shared*= (1.-canopy*.46)*(1.-texture(contact_map,uv).r*contact_strength)*mix(1.,.72,wetness);
      float photo_macro=lawn_photo_variation125(textureLod(grass_detail,(p-lawn_origin125)*.19,3.).rgb,OUTPUT_IS_SRGB);
      lw*=lawn_mismatch125(ALBEDO,turf_shared);
      ALBEDO=mix(ALBEDO,lawn_calibrated125(ALBEDO,turf_shared,photo_macro),lw);
      NORMAL_MAP=mix(NORMAL_MAP,lawn_normal125(pack),lw);
      NORMAL_MAP_DEPTH=mix(NORMAL_MAP_DEPTH,.88,lw);
      ROUGHNESS=mix(ROUGHNESS,mix(clamp(pack.b,.50,.96),max(.33,pack.b*.54),wetness),lw);
      AO=mix(AO,max(.68,pack.a),lw);
    }

    // Exact three original road footprints, not a new farm layout. Physically
    // scanned 2m gravel texture replaces the generic forest mud on the track.
    float m0=road_rect(pond_pos,vec4(5.,120.,390.,6.));float m1=road_rect(pond_pos,vec4(135.,60.,5.,60.));float m2=road_rect(pond_pos,vec4(340.,55.,6.,65.));float road=max(m0,max(m1,m2));if(road>.001){float across=m0>0.?clamp((pond_pos.y-120.)/6.,0.,1.):m1>0.?clamp((pond_pos.x-135.)/5.,0.,1.):clamp((pond_pos.x-340.)/6.,0.,1.);float r0=(across-.28)/.071;float r1=(across-.72)/.071;float rut=exp(-r0*r0)+exp(-r1*r1);vec2 roaduv=p*.5;vec3 gravel=texture(road_color,roaduv).rgb;gravel=mix(gravel,vec3(dot(gravel,vec3(.2126,.7152,.0722))),.22);gravel*=mix(.89,1.03,n2(p*.39))*(1.-rut*.17)*mix(1.,.74,wetness);ALBEDO=mix(ALBEDO,gravel,road);NORMAL_MAP=mix(NORMAL_MAP,texture(road_normal,roaduv).rgb,road);NORMAL_MAP_DEPTH=mix(NORMAL_MAP_DEPTH,.89,road);ROUGHNESS=mix(ROUGHNESS,mix(texture(road_rough,roaduv).r,.46,wetness),road);AO=mix(AO,texture(road_ao,roaduv).r,road); }

    if(global_clay){ALBEDO=vec3(.45);NORMAL_MAP=vec3(.5,.5,1.);NORMAL_MAP_DEPTH=0.;ROUGHNESS=.94;AO=1.;}
}
