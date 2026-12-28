shader_type spatial;
render_mode cull_back;
uniform sampler2D ground_macro : source_color, filter_linear_mipmap;
uniform sampler2D grass_detail : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_ao : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D road_color:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D road_normal:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D road_rough:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D road_ao:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D earth_detail : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D earth_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D earth_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D sparse_detail : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sparse_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D leafy_detail : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D shade_map : filter_linear_mipmap;
uniform sampler2D bed_mask : filter_linear_mipmap;
uniform sampler2D cultivated_mask : filter_linear_mipmap;
uniform bool cultivated_enabled=false;
uniform sampler2D contact_map : filter_linear_mipmap;
uniform float contact_strength=0.0;
uniform float wetness=0.0;
uniform bool hydro_trial=false;
uniform sampler2D moss_detail : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D moss_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D moss_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_height : repeat_enable, filter_linear_mipmap;
uniform sampler2D earth_height : repeat_enable, filter_linear_mipmap;
uniform vec2 relief_center=vec2(0.0);
uniform vec2 relief_half_size=vec2(1.0);
uniform float relief_strength=0.0;
varying vec3 world_pos;
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    if(relief_strength>0.0){
        vec2 p=world_pos.xz;
        vec2 uv=clamp((p+vec2(200.0,125.0))/vec2(400.0,250.0),vec2(0.0),vec2(1.0));
        vec3 macro=textureLod(ground_macro,uv,0.0).rgb;
        float vegetation=smoothstep(-.015,.043,macro.g-macro.r)*(1.0-textureLod(bed_mask,uv,0.0).r);
        float h=mix(textureLod(earth_height,p/2.3,0.0).r,textureLod(grass_height,p*.7142857,0.0).r,vegetation);
        vec2 edge=relief_half_size-abs(p-relief_center);
        float taper=smoothstep(0.0,1.3,min(edge.x,edge.y));
        VERTEX.y += h*relief_strength*taper;
        world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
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
float road_rect(vec2 p,vec4 r){vec2 lo=p-r.xy,hi=r.xy+r.zw-p;return smoothstep(0.,.28,min(min(lo.x,hi.x),min(lo.y,hi.y)));}
void fragment(){
    vec2 p=world_pos.xz;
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
    ALBEDO=mix(base,micro*broad,blend*.98)*(1.0-canopy*.53)*(1.0-texture(contact_map,uv).r*contact_strength);
    vec3 gn=mix(texture(grass_normal,p*.7142857).rgb,texture(sparse_normal,p*.5).rgb,patch*.5);
    gn=mix(gn,texture(moss_normal,p/2.1).rgb,clamp(moss_mix,0.0,.76));
    NORMAL_MAP=mix(vec3(.5,.5,1.0),mix(texture(earth_normal,p/2.3).rgb,gn,green),blend*.72);
    NORMAL_MAP_DEPTH=.90;
    AO=mix(.91,texture(grass_ao,p*.7142857).r,green*blend);AO_LIGHT_AFFECT=.22;
    ROUGHNESS=mix(mix(texture(grass_rough,p*.7142857).r,texture(moss_rough,p/2.1).r,moss_mix*green),texture(earth_rough,p/2.3).r,blend*(1.0-green));
    ALBEDO *= mix(1.0,.72,wetness);
    ROUGHNESS=mix(ROUGHNESS,max(.33,ROUGHNESS*.54),wetness);
    SPECULAR=mix(.12,.28,wetness);
    // Exact three original road footprints, not a new farm layout. Physically
    // scanned 2m gravel texture replaces the generic forest mud on the track.
    float m0=road_rect(pond_pos,vec4(5.,120.,390.,6.));float m1=road_rect(pond_pos,vec4(135.,60.,5.,60.));float m2=road_rect(pond_pos,vec4(340.,55.,6.,65.));float road=max(m0,max(m1,m2));if(road>.001){float across=m0>0.?clamp((pond_pos.y-120.)/6.,0.,1.):m1>0.?clamp((pond_pos.x-135.)/5.,0.,1.):clamp((pond_pos.x-340.)/6.,0.,1.);float r0=(across-.28)/.071;float r1=(across-.72)/.071;float rut=exp(-r0*r0)+exp(-r1*r1);vec2 roaduv=p*.5;vec3 gravel=texture(road_color,roaduv).rgb;gravel=mix(gravel,vec3(dot(gravel,vec3(.2126,.7152,.0722))),.22);gravel*=mix(.83,1.02,n2(p*.39))*(1.-rut*.21)*mix(1.,.74,wetness);ALBEDO=mix(ALBEDO,gravel,road);NORMAL_MAP=mix(NORMAL_MAP,texture(road_normal,roaduv).rgb,road);NORMAL_MAP_DEPTH=mix(NORMAL_MAP_DEPTH,.89,road);ROUGHNESS=mix(ROUGHNESS,mix(texture(road_rough,roaduv).r,.46,wetness),road);AO=mix(AO,texture(road_ao,roaduv).r,road); }

}
