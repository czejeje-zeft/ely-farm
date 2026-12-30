shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, shadows_disabled, depth_draw_never;
uniform float seam_contact_alpha=.16;
void fragment(){
 // UV.x is exact depth along jamb from existing .05 m trim face to .10 m plaster facade.
 // Only the connected reveal seam fades across 35 mm; no broad surface darkening.
 ALBEDO=vec3(.025,.028,.026);
 ALPHA=seam_contact_alpha*(1.-smoothstep(0.,.70,UV.x));
}
