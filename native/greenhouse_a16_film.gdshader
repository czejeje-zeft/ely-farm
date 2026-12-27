shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
// Meter-scaled translucent polyethylene film; subtle extrusion texture, no fabricated mirror.
uniform vec4 film_tint : source_color=vec4(.86,.91,.87,1.0);
uniform float opacity:hint_range(0.01,0.8)=.26;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 float stripe=sin(wp.x*220.0)*sin(wp.z*3.0+wp.x*13.0);
 float f=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),3.0);
 ALBEDO=film_tint.rgb*(.985+stripe*.009);
 ROUGHNESS=.36;METALLIC=0.0;SPECULAR=.3;
 ALPHA=clamp(opacity+f*.36+stripe*.012,0.0,.69);
}
