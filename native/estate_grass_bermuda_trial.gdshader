shader_type spatial;
render_mode cull_disabled, diffuse_burley, alpha_to_coverage;
uniform sampler2D original_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D original_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wind_strength=1.0;
uniform float climate_light=1.0;
varying float blade_fraction;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    blade_fraction=clamp(VERTEX.y/.13,0.0,1.0);
    float sw=(sin(p.x*.78+p.z*.62+TIME*1.9)*.011+sin(p.x*1.69-p.z*.74+TIME*2.9)*.006)*wind_strength;
    VERTEX.x+=sw*blade_fraction*blade_fraction;
    VERTEX.z+=sw*.52*blade_fraction*blade_fraction;
}
void fragment(){
    vec4 tex=texture(original_color,UV);
    vec3 c=tex.rgb;
    ALPHA=tex.a;
    ALPHA_SCISSOR_THRESHOLD=.24;
    ALPHA_ANTIALIASING_EDGE=.18;
    ALBEDO=c*1.24*climate_light;
    // Thin leaf diffuse/transmission compensation, not measured material SSS.
    NORMAL=normalize(mix(NORMAL,normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz),.38));
    EMISSION=c*.11*climate_light;
    NORMAL_MAP=texture(original_normal,UV).rgb;
    NORMAL_MAP_DEPTH=.18;
    ROUGHNESS=.80;
    SPECULAR=.16;
    BACKLIGHT=c*.72*climate_light;
}
