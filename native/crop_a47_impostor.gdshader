shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D color_map:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float climate_light=1.;
uniform float wind_strength=.50;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX.x+=sin(p.x*.8+p.z*.45+TIME*1.7)*.018*wind_strength*pow(1.-UV.y,2.);
}
void fragment(){
 vec4 c=texture(color_map,UV);
 ALPHA=c.a;ALPHA_SCISSOR_THRESHOLD=.38;vec3 base=mix(vec3(dot(c.rgb,vec3(.2126,.7152,.0722))),c.rgb,.70);ALBEDO=base*climate_light*.77;
}
