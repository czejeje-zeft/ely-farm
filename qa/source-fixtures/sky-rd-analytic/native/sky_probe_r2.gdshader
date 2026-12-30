shader_type sky;
#include "res://sky_rd_analytic.gdshaderinc"
uniform bool use_texture=false;
uniform bool use_raw=false;
uniform bool legacy_output_decode=false;
uniform vec3 constant_color=vec3(.31,.40,.43);
uniform float sample_scale=1.;
uniform vec2 sample_uv=vec2(.5);
uniform sampler2D donor:source_color,filter_linear_mipmap;
uniform sampler2D donor_raw:filter_linear_mipmap;
void sky(){
 vec3 c=constant_color;
 if(use_texture)c=(use_raw?textureLod(donor_raw,sample_uv,0.).rgb:textureLod(donor,sample_uv,0.).rgb)*sample_scale;
 // Exact official Godot4.8 GLES3 sky post-user-COLOR transfer, diagnostic only.
 if(legacy_output_decode&&!AT_CUBEMAP_PASS&&!AT_HALF_RES_PASS&&!AT_QUARTER_RES_PASS)c=legacy_display_rd(c);
 COLOR=c;
}
