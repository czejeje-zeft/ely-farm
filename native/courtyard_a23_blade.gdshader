shader_type spatial;
render_mode cull_disabled,diffuse_burley,alpha_to_coverage;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D atlas_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float tuft_height=.16;
uniform float wind_strength=.75;
uniform float alpha_cut=.42;
uniform bool distant_card=false;
varying float h;
void vertex(){
 vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;h=clamp(VERTEX.y/max(.025,tuft_height),0.,1.);
 float gust=(sin(wp.x*.69+wp.z*.51+TIME*1.65)*.013+sin(wp.x*1.41-wp.z*.75+TIME*2.51)*.005)*wind_strength;
 VERTEX.x+=gust*h*h;VERTEX.z+=gust*.57*h*h;
}
void fragment(){
 vec4 c=texture(atlas,UV);ALPHA=c.a;ALPHA_SCISSOR_THRESHOLD=alpha_cut;ALPHA_ANTIALIASING_EDGE=.15;ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(atlas,0));
 vec3 base=c.rgb*mix(vec3(.94),COLOR.rgb,.50)*mix(.90,1.08,smoothstep(.0,.72,h));
 NORMAL=normalize(mix(FRONT_FACING?NORMAL:-NORMAL,normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz),.78));
 ALBEDO=base;ROUGHNESS=.89;SPECULAR=.14;NORMAL_MAP=texture(atlas_normal,UV).rgb;NORMAL_MAP_DEPTH=.07;
 EMISSION=base*.08;BACKLIGHT=base*.48;AO=mix(.92,1.,smoothstep(0.,.45,h));AO_LIGHT_AFFECT=.10;
}
