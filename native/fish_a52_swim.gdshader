shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D color_map:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normal_map:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 base_color:source_color=vec4(1.);
uniform bool has_texture=false;
uniform bool has_normal=false;
uniform float length_m=.3;
uniform float roughness_value=.5;
void vertex(){
 float t=clamp(.43-VERTEX.z/length_m,0.,1.);float phase=INSTANCE_CUSTOM.r*6.2831853;
 float a=length_m*.060*pow(t,2.4);float wave=sin(phase-t*7.3);VERTEX.x+=a*wave;
 float derivative=.060*(2.4*pow(t,1.4)*wave-7.3*pow(t,2.4)*cos(phase-t*7.3));NORMAL.z+=derivative*NORMAL.x;NORMAL=normalize(NORMAL);
}
void fragment(){vec4 src=has_texture?texture(color_map,UV):vec4(1.);ALBEDO=src.rgb*base_color.rgb;ROUGHNESS=roughness_value;SPECULAR=.32;if(has_normal){NORMAL_MAP=texture(normal_map,UV).rgb;NORMAL_MAP_DEPTH=.30;}}
