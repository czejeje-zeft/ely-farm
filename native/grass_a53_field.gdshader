shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D leaf_color:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaf_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D shade_map:filter_linear_mipmap;
uniform float lod=0.0;
uniform float wind_strength=.85;
uniform float climate_light=1.0;
varying float blade_t;
varying vec2 world_uv;
void vertex(){
 blade_t=1.0-UV.y;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 world_uv=clamp((p.xz+vec2(200.,125.))/vec2(400.,250.),vec2(0.),vec2(1.));
 float sway=(sin(p.x*.9+p.z*.62+TIME*1.7)*.007+sin(p.x*2.7-p.z*1.8+TIME*2.3)*.002)*wind_strength;
 VERTEX.x+=sway*blade_t*blade_t;VERTEX.z+=sway*.52*blade_t*blade_t;
}
void fragment(){
 vec3 raw=texture(leaf_color,UV).rgb;
 vec3 natural=vec3(.21,.32,.105);
 if(!OUTPUT_IS_SRGB){natural=pow(natural,vec3(2.2));}
 vec3 calibrated=mix(raw*vec3(.85,1.06,.80),natural,.33);
 float shade=texture(shade_map,world_uv).r;
 vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 NORMAL=normalize(mix(FRONT_FACING?NORMAL:-NORMAL,up,.78));
 NORMAL_MAP=texture(leaf_normal,UV).rgb;NORMAL_MAP_DEPTH=.06;
 ALBEDO=calibrated*.85*mix(vec3(.86),COLOR.rgb,.25)*mix(.56,1.03,smoothstep(0.,.94,blade_t))*(1.-shade*.30);
 ROUGHNESS=.88;SPECULAR=.16;BACKLIGHT=ALBEDO*.17;AO=mix(.84,1.,blade_t);AO_LIGHT_AFFECT=.12;
}
