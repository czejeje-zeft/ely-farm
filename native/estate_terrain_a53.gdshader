shader_type spatial;
render_mode cull_back;
uniform sampler2D ground_macro : source_color, filter_linear_mipmap;
uniform sampler2D grass_detail : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_normal : hint_normal, repeat_enable, filter_linear_mipmap;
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
    float d=distance(world_pos,CAMERA_POSITION_WORLD);
    float broadpatch=n2(p*.105)*.57+n2(p*.29)*.31+n2(p*.88)*.12;
    float micro_patch=n2(p*.71);
    vec2 lawn_uv=p*.7142857;
    // Photographic turf stays visible at distance instead of fading to a
    // flat green plan raster. Broad irregular vegetation patches are stable
    // in metres and blended before lighting, not baked fake shadows.
    vec3 lawn=texture(grass_detail,lawn_uv).rgb;
    vec3 leafy=texture(leafy_detail,p*.46).rgb;
    vec3 sparse=texture(sparse_detail,p*.53).rgb;
    float bare=smoothstep(.66,.88,broadpatch)*.48;
    float patch=smoothstep(.20,.72,broadpatch);
    vec3 turf=mix(lawn,leafy,.12+patch*.26);
    turf=mix(turf,sparse,bare);
    float shade=texture(shade_map,uv).r;
    float moss_mix=clamp(smoothstep(.12,.56,shade)*.6+smoothstep(.78,.95,broadpatch)*.14,0.,.68)*(1.-planted_bed);
    turf=mix(turf,texture(moss_detail,p/2.1).rgb,moss_mix);
    turf*=mix(vec3(.73,.79,.68),vec3(.97,1.01,.91),broadpatch);
    vec3 earth=texture(earth_detail,p/2.3).rgb;
    float furrow=.5+.5*cos((pond_pos.y+.08*micro_patch)*3.14159265);
    earth*=mix(1.,.69+furrow*.26,cultivated);
    vec3 micro=mix(earth,turf,green);
    float shade_contact=texture(contact_map,uv).r*contact_strength;
    float detail=1.-smoothstep(85.,240.,d);
    vec3 macro_turf=mix(vec3(.075,.115,.043),vec3(.22,.30,.12),broadpatch);
    if(OUTPUT_IS_SRGB){macro_turf=pow(macro_turf,vec3(1./2.2));}
    vec3 base=mix(earth,macro_turf,green);
    ALBEDO=mix(base,micro,detail)*(1.-shade*.40)*(1.-shade_contact);
    // Skip costly close normals at a distance instead of sampling all maps
    // for every pixel. Keep physically scaled PBR scan normals close up.
    vec3 gn=vec3(.5,.5,1.);
    if(d<65.){
      gn=mix(texture(grass_normal,lawn_uv).rgb,texture(sparse_normal,p*.53).rgb,bare);
      gn=mix(gn,texture(moss_normal,p/2.1).rgb,moss_mix);
      gn=mix(texture(earth_normal,p/2.3).rgb,gn,green);
    }
    NORMAL_MAP=mix(vec3(.5,.5,1.),gn,1.-smoothstep(35.,65.,d));NORMAL_MAP_DEPTH=.8;
    ROUGHNESS=mix(texture(earth_rough,p/2.3).r,.88,green);
    ALBEDO *= mix(1.0,.72,wetness);
    ROUGHNESS=mix(ROUGHNESS,max(.33,ROUGHNESS*.54),wetness);
    SPECULAR=mix(.12,.28,wetness);
}
