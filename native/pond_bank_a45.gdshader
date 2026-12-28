shader_type spatial;
render_mode cull_disabled;
uniform sampler2D mud_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mud_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mud_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D moss_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    vec2 p=world_pos.xz+world_pos.y*vec2(.25,.60);
    vec3 mud=texture(mud_color,p/1.25).rgb;
    vec3 moss=texture(moss_color,p/.9).rgb;
    vec3 grass=texture(grass_color,p/.7).rgb;
    float wet=1.0-smoothstep(-.4,-.12,world_pos.y);
    float top=smoothstep(-.22,.045,world_pos.y);
    float patch=.5+.5*sin(p.x*3.8+cos(p.y*2.1))*sin(p.y*5.4);
    ALBEDO=mix(mud,moss,top*(.45+.15*patch));
    ALBEDO=mix(ALBEDO,grass,top*top*.34)*mix(1.0,.57,wet)*vec3(.86,.86,.81);
    NORMAL_MAP=texture(mud_normal,p/1.25).rgb;
    NORMAL_MAP_DEPTH=.68;
    ROUGHNESS=mix(texture(mud_rough,p/1.25).r,.38,wet);
    SPECULAR=mix(.10,.28,wet);
}
