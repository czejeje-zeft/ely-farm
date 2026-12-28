shader_type spatial;
render_mode cull_back;
uniform sampler2D surface_color : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D surface_normal : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D surface_rough : repeat_enable,filter_linear_mipmap;
uniform sampler2D verge_color : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float scale_m=2.;
uniform float wetness=0.;
uniform float surface_gain=1.;
uniform bool is_asphalt=true;
uniform bool is_verge=false;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float n(vec2 p){
 vec2 i=floor(p),f=smoothstep(vec2(0.),vec2(1.),fract(p));
 float a=fract(sin(dot(i,vec2(127.1,311.7)))*43758.54);
 float b=fract(sin(dot(i+vec2(1,0),vec2(127.1,311.7)))*43758.54);
 float c=fract(sin(dot(i+vec2(0,1),vec2(127.1,311.7)))*43758.54);
 float d=fract(sin(dot(i+vec2(1,1),vec2(127.1,311.7)))*43758.54);
 return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
void fragment(){
 vec2 p=wp.xz;
 vec2 uv=p/scale_m;
 vec3 base=texture(surface_color,uv).rgb;
 float variation=.78+.22*n(p*.034)+.16*n(p*.18)+.08*n(p*.71);
 float road_x=abs(p.x+200.-419.);
 float edge=is_asphalt?smoothstep(2.30,3.0,road_x):0.;
 float track=(exp(-pow((road_x-.91)/.27,2.))+exp(-pow((road_x-2.1)/.27,2.)))*.08;
 if(is_verge){
  float dry=n(p*.37)*.66+n(p*1.9)*.34;
  base=mix(base*vec3(.53,.61,.55),texture(verge_color,p*.78).rgb,smoothstep(.52,.88,dry)*.35);
 }
 if(is_asphalt)base=mix(base,texture(verge_color,p*.51).rgb,edge*.37);
 ALBEDO=base*surface_gain*variation*(1.-track)*mix(1.,.54,wetness);
 NORMAL_MAP=texture(surface_normal,uv).rgb;
 NORMAL_MAP_DEPTH=is_asphalt?.54:.72;
 ROUGHNESS=mix(texture(surface_rough,uv).r,.34,wetness*.67);
 SPECULAR=mix(.13,.27,wetness);
}
