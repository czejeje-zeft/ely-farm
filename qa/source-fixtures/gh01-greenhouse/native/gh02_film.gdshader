shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
// Thin PE film approximation in Compatibility. No mirror, glass thickness, or fabricated scene reflection.
// Actual 27 mm sag remains in the original A16 mesh.
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 float edge=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),5.0);
 // Weak, metre-scaled tension variation only. No high frequency painted stripe.
 float tension=sin(wp.z*6.28318/2.5)*sin(wp.x*1.5);
 ALBEDO=vec3(.88,.91,.89)*(1.0+tension*.014);
 ROUGHNESS=.48;METALLIC=0.0;SPECULAR=.27;
 ALPHA=clamp(.18+edge*.25+tension*.009,.15,.45);
}
