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
 vec3 leaf=vec3(.27,.35,.145);
 if(!OUTPUT_IS_SRGB){leaf=pow(leaf,vec3(2.2));}
 // Source photograph retains natural speckle; colour calibration keeps leaf
 // reflectance consistent with the real turf scan (no black pixel fringe).
 vec3 color=mix(raw*.99,leaf,.45)*mix(vec3(.90),COLOR.rgb,.52);
 color*=mix(.74,1.08,smoothstep(.03,.90,tip));
 vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 NORMAL=normalize(mix(FRONT_FACING?NORMAL:-NORMAL,up,.38+lod*.16));
 NORMAL_MAP=texture(leaf_normal,UV).rgb;NORMAL_MAP_DEPTH=.09;
 ALBEDO=color*mix(1.,.80,wetness);ROUGHNESS=mix(.88,.70,wetness);SPECULAR=.18;
 BACKLIGHT=color*.20;AO=mix(.62+lod*.075,1.,tip);AO_LIGHT_AFFECT=.25;
}
