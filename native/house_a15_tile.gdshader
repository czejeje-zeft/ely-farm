shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D stone_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    vec2 p=world_pos.xz;
    vec2 f=fract(p/.60);
    vec2 edge=min(f,vec2(1.0)-f);
    float joint=1.0-smoothstep(.006,.014,min(edge.x,edge.y));
    vec3 original=texture(stone_color,p/1.5).rgb;
    float lum=dot(original,vec3(.2126,.7152,.0722));
    vec3 c=vec3(.64,.62,.56)*(.91+lum*.13);
    ALBEDO=mix(c,vec3(.32,.32,.30),joint*.87);
    NORMAL_MAP=texture(stone_normal,p/1.5).rgb;
    NORMAL_MAP_DEPTH=.11;
    ROUGHNESS=mix(.62,.95,joint);
    SPECULAR=.28;
}
