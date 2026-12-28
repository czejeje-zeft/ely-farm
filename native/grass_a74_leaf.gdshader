shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D leaf_color:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaf_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float wind_strength=.85;
uniform float lod=0.;
uniform float wetness=0.;
varying float tip;
void vertex(){
 tip=1.-UV.y;
 vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float sway=(sin(w.x*.93+w.z*.61+TIME*1.58)*.009+sin(w.x*2.8-w.z*1.7+TIME*2.3)*.004)*wind_strength;
 VERTEX.x+=sway*tip*tip;VERTEX.z+=sway*.45*tip*tip;
}
void fragment(){
 vec3 raw=texture(leaf_color,UV).rgb;
 vec3 grass=vec3(.26,.355,.145);
 if(!OUTPUT_IS_SRGB){grass=pow(grass,vec3(2.2));}
 float vein=1.-smoothstep(.025,.14,abs(UV.x-.5));
 float leaf_side=mix(.96,1.03,smoothstep(0.,1.,UV.x));
 vec3 shade=mix(raw,grass,.54)*mix(vec3(.91),COLOR.rgb,.68);
 shade*=mix(.77,1.065,smoothstep(.03,.90,tip))*leaf_side*(1.+.07*vein);
 // Both sides represent actual opaque thin blades; orient normal towards the sky
 // before hemispheric blending to avoid the rejected A67 dark facing specks.
 vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 vec3 n=dot(NORMAL,up)<0.?-NORMAL:NORMAL;
 NORMAL=normalize(mix(n,up,.61+lod*.12));
 NORMAL_MAP=texture(leaf_normal,UV).rgb;
 NORMAL_MAP_DEPTH=mix(.12,.05,lod*.5);
 ALBEDO=shade*mix(1.,.80,wetness);
 ROUGHNESS=mix(.83,.57,wetness);SPECULAR=.18;
 BACKLIGHT=shade*.17;AO=mix(.79,1.,tip);AO_LIGHT_AFFECT=.19;
}
