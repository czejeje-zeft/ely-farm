shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D leaf_color:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaf_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float lod=0.;
uniform float wind_strength=.75;
uniform float color_gain=1.17;
uniform float surface_wetness:hint_range(0.,1.)=0.;
varying float blade_t;
void vertex(){
 blade_t=1.-UV.y;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float sway=(sin(p.x*1.2+p.z*.75+TIME*1.9)*.006+sin(p.x*3.7-p.z*1.1+TIME*2.7)*.002)*wind_strength;
 VERTEX.x+=sway*blade_t*blade_t;VERTEX.z+=sway*.53*blade_t*blade_t;
}
void fragment(){
 vec3 raw=texture(leaf_color,UV).rgb;
 vec3 tint=COLOR.rgb;
 vec3 base=raw*vec3(.94,1.03,.94)*color_gain*mix(1.0,.96,smoothstep(0.,2.,lod))*mix(vec3(.74),tint,.40)*mix(.72,1.10,smoothstep(0.,.9,blade_t));
 vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 // Real ribbon surface normal plus foliage's diffuse sky-facing energy, no alpha mask.
 NORMAL=normalize(mix(FRONT_FACING?NORMAL:-NORMAL,up,.65));
 NORMAL_MAP=texture(leaf_normal,UV).rgb;NORMAL_MAP_DEPTH=.10;
 ALBEDO=base*mix(1.,.76,surface_wetness);ROUGHNESS=mix(.88,.76,surface_wetness);SPECULAR=mix(.18,.25,surface_wetness);BACKLIGHT=base*.29;
 AO=mix(.90,1.0,smoothstep(0.,.45,blade_t));AO_LIGHT_AFFECT=.18;
}
