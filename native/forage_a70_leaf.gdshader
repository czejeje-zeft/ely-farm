shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D leaf_color:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaf_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float lod=0.;
uniform float wind_strength=.65;
uniform float wetness=0.;
varying float height;
void vertex(){
 height=clamp(VERTEX.y/1.1,0.,1.);
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float wind=(sin(world.x*.87+world.z*.47+TIME*1.35)*.028+sin(world.z*2.3+TIME*2.)*.008)*wind_strength;
 VERTEX.x+=wind*height*height;VERTEX.z+=wind*.43*height*height;
}
void fragment(){
 vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 vec3 n=dot(NORMAL,up)<0.?-NORMAL:NORMAL;
 NORMAL=normalize(mix(n,up,.57+lod*.11));
 vec3 raw=texture(leaf_color,UV).rgb;
 vec3 green=vec3(.23,.34,.125);
 if(!OUTPUT_IS_SRGB)green=pow(green,vec3(2.2));
 float midrib=1.-smoothstep(.025,.085,abs(UV.x-.5));float side_lit=mix(.91,1.03,smoothstep(.08,.96,UV.x));float blade_veins=.985+.015*sin(UV.y*120.+abs(UV.x-.5)*16.);ALBEDO=mix(raw,green,.43)*mix(vec3(.89),COLOR.rgb,.83)*mix(.59,1.06,smoothstep(.03,.85,height))*mix(1.,.84,wetness)*side_lit*blade_veins*(1.+.09*midrib);
 NORMAL_MAP=texture(leaf_normal,UV).rgb;NORMAL_MAP_DEPTH=mix(.23,.09,lod*.5);
 ROUGHNESS=mix(.81,.56,wetness);SPECULAR=.20;BACKLIGHT=ALBEDO*.17;AO=mix(.57,1.,height);AO_LIGHT_AFFECT=.21;
}
