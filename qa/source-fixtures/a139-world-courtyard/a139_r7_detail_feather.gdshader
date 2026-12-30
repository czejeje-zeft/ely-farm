shader_type spatial;
render_mode cull_back,depth_prepass_alpha,diffuse_burley,specular_schlick_ggx;
uniform sampler2D earth_albedo_height : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_albedo_height : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
    vec2 euv=UV/2.3;
    vec2 guv=UV*.7142857;
    float w=clamp(COLOR.r,0.0,1.0);
    vec4 e=texture(earth_albedo_height,euv);
    vec4 g=texture(grass_albedo_height,guv);
    vec4 en=texture(earth_normal_roughness,euv);
    vec4 gn=texture(grass_normal_roughness,guv);
    vec3 n=normalize(mix(en.rgb*2.0-1.0,gn.rgb*2.0-1.0,w));
    ALBEDO=mix(e.rgb,g.rgb,w)*clamp(COLOR.g,0.0,1.0);
    NORMAL_MAP=n*.5+.5;
    NORMAL_MAP_DEPTH=.9;
    ROUGHNESS=clamp(mix(en.a,gn.a,w),.04,1.0);
    METALLIC=0.0;
    ALPHA=clamp(COLOR.b,0.0,1.0);
    ALPHA_SCISSOR_THRESHOLD=.02;
}
