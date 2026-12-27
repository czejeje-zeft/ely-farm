shader_type spatial;
render_mode cull_back;
uniform sampler2D ground_macro : source_color, filter_linear_mipmap;
uniform sampler2D grass_detail : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D earth_detail : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D earth_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D earth_rough : repeat_enable, filter_linear_mipmap;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    vec2 pos=world_pos.xz;
    vec2 uv=clamp((pos+vec2(200.0,125.0))/vec2(400.0,250.0),vec2(0.0),vec2(1.0));
    vec3 m=texture(ground_macro,uv).rgb;
    float green=smoothstep(-.015,.055,m.g-m.r);
    float near=1.0-smoothstep(16.0,65.0,distance(world_pos,CAMERA_POSITION_WORLD));
    vec3 gr=texture(grass_detail,pos*.8).rgb*vec3(.61,.64,.50);
    vec3 earth=texture(earth_detail,pos*.50).rgb;
    float lum=dot(m,vec3(.2126,.7152,.0722));
    vec3 micro=mix(earth,gr,green)*clamp(lum/.18,.70,1.20);
    // Do not overwrite Rev07 roads, property lines or the plot raster.
    float mix_strength=near*mix(.48,.75,green);
    vec3 base=mix(m,m*vec3(.53,.53,.48),green*.62);
    ALBEDO=mix(base,micro,mix_strength);
    NORMAL_MAP=mix(vec3(.5,.5,1.0),mix(texture(earth_normal,pos*.50).rgb,texture(grass_normal,pos*.7).rgb,green),near*.65);
    NORMAL_MAP_DEPTH=.8;
    ROUGHNESS=mix(.91,texture(earth_rough,pos*.5).r,near*(1.0-green));
    SPECULAR=.13;
}

