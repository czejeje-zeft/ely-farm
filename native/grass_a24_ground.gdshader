shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grass_dark:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass_mix:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normal_dark:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normal_mix:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 wp;
float noise1(vec2 x){return sin(x.x*.67+x.y*.4)*sin(x.y*.33-x.x*.21)*.5+.5;}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=wp.xz/1.4;float t=noise1(wp.xz)*.75+.15;
 vec3 c=mix(texture(grass_dark,uv).rgb,texture(grass_mix,uv*1.12).rgb,t);
 ALBEDO=c*vec3(.64,.68,.58);NORMAL_MAP=mix(texture(normal_dark,uv).rgb,texture(normal_mix,uv*1.12).rgb,t);NORMAL_MAP_DEPTH=.65;
 ROUGHNESS=.91;SPECULAR=.15;
}
