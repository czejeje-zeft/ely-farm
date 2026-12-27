shader_type spatial;
render_mode cull_back;
uniform sampler2D lawn_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D lawn_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D lawn_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D soil_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D soil_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D soil_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D dry_albedo : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 world_pos;

float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float value_noise(vec2 p){
    vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    float soil=smoothstep(0.35,1.05,world_pos.x);
    VERTEX.y+=(value_noise(world_pos.xz*3.2)-0.5)*mix(0.012,0.025,soil);
}
void fragment(){
    vec2 pos=world_pos.xz;
    float edge=0.7+0.6*(value_noise(pos*1.5)-0.5)+0.16*(value_noise(pos*7.0)-0.5);
    float grass=1.0-smoothstep(edge-0.35,edge+0.4,pos.x);
    float n=value_noise(pos*0.52);
    float dry=smoothstep(0.48,0.89,value_noise(pos*1.35))*0.25;
    vec2 uv=pos*0.85;
    vec3 g=texture(lawn_albedo,uv).rgb;
    vec3 d=texture(dry_albedo,pos*0.55).rgb;
    g=mix(g,d,dry)*mix(0.80,1.05,n);
    float lum=dot(g,vec3(0.2126,0.7152,0.0722));
    g=mix(g,vec3(lum),0.17)*vec3(0.48,0.57,0.54);
    vec3 soil=texture(soil_albedo,pos*0.78).rgb*mix(0.64,0.90,n);
    ALBEDO=mix(soil,g,grass);
    NORMAL_MAP=mix(texture(soil_normal,pos*0.78).rgb,texture(lawn_normal,uv).rgb,grass);
    NORMAL_MAP_DEPTH=mix(1.0,0.65,grass);
    ROUGHNESS=mix(texture(soil_rough,pos*0.78).r,texture(lawn_rough,uv).r,grass);
    SPECULAR=0.24;
}

