shader_type spatial;
render_mode cull_back;
uniform bool natural_surface=false;
uniform sampler2D lawn_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D lawn_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D lawn_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D soil_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D soil_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D soil_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D dry_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sparse_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sparse_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D sparse_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D lawn_height : repeat_enable, filter_linear_mipmap;
uniform sampler2D sparse_height : repeat_enable, filter_linear_mipmap;
uniform sampler2D soil_height : repeat_enable, filter_linear_mipmap;
varying vec3 world_pos;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float value_noise(vec2 p){
    vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
vec3 weights(vec2 pos){
    float edge=.45+.7*(value_noise(pos*1.1)-.5)+.18*(value_noise(pos*5.0)-.5);
    float g=1.0-smoothstep(edge-.85,edge+.10,pos.x);
    float t=smoothstep(edge-.85,edge+.1,pos.x)*(1.0-smoothstep(edge+.25,edge+1.35,pos.x));
    return vec3(g,t,max(0.0,1.0-g-t));
}
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    vec2 pos=world_pos.xz;vec3 w=weights(pos);
    float hg=natural_surface?textureLod(lawn_height,pos/2.0,0.0).r:value_noise(pos*3.4);
    float ht=textureLod(sparse_height,pos/2.0,0.0).r;
    float hs=natural_surface?textureLod(soil_height,pos/2.3,0.0).r:value_noise(pos*3.2);
    VERTEX.y+=dot(w,vec3((hg-.5)*.018,(ht-.5)*.026,(hs-.5)*.036));
}
void fragment(){
    vec2 pos=world_pos.xz;vec3 w=weights(pos);
    vec2 guv=natural_surface?pos/2.0:pos*.85;
    vec2 suv=natural_surface?pos/2.3:pos*.78;
    float n=value_noise(pos*.52),dry=smoothstep(.48,.89,value_noise(pos*1.35))*.20;
    vec3 g=texture(lawn_albedo,guv).rgb;
    if(!natural_surface){g=mix(g,texture(dry_albedo,pos*.55).rgb,dry);float lum=dot(g,vec3(.2126,.7152,.0722));g=mix(g,vec3(lum),.12)*vec3(.67,.74,.65);}else{g*=vec3(.52,.61,.55);}
    vec3 transition=texture(sparse_albedo,pos/2.0).rgb*vec3(.76,.88,.78);
    vec3 soil=texture(soil_albedo,suv).rgb;
    ALBEDO=(g*w.x+transition*w.y+soil*w.z)*mix(.84,1.02,n);
    NORMAL_MAP=texture(lawn_normal,guv).rgb*w.x+texture(sparse_normal,pos/2.0).rgb*w.y+texture(soil_normal,suv).rgb*w.z;
    NORMAL_MAP_DEPTH=0.82;
    ROUGHNESS=dot(w,vec3(texture(lawn_rough,guv).r,texture(sparse_rough,pos/2.0).r,texture(soil_rough,suv).r));
    SPECULAR=0.24;
}

