shader_type spatial;
render_mode cull_disabled,blend_mix,diffuse_burley;
uniform sampler2D color_map:source_color,filter_linear_mipmap_anisotropic;
uniform vec4 base_color:source_color=vec4(1.);
uniform bool has_texture=true;
uniform float length_m=.3;
void vertex(){float t=clamp(.43-VERTEX.z/length_m,0.,1.);float phase=INSTANCE_CUSTOM.r*6.2831853;VERTEX.x+=length_m*.060*pow(t,2.4)*sin(phase-t*7.3);}
void fragment(){vec4 src=has_texture?texture(color_map,UV):vec4(1.);ALBEDO=src.rgb*base_color.rgb;ALPHA=src.a*base_color.a;ROUGHNESS=.61;SPECULAR=.17;BACKLIGHT=ALBEDO*.16;}
