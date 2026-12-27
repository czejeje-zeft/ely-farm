shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,depth_prepass_alpha;
uniform vec2 estate_origin_world;
uniform sampler2D lawn_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lawn_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D soil_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D soil_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 beds[18];
uniform vec4 water_depressions[4];
uniform float surface_wetness:hint_range(0.,1.)=0.;
uniform sampler2D relief_height : repeat_enable, filter_linear_mipmap;
uniform float relief_m=0.018;
varying vec3 wp;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p);vec2 f=fract(p);vec2 u=f*f*(3.-2.*f);return mix(mix(hash2(i),hash2(i+vec2(1,0)),u.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),u.x),u.y);}
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec2 local=wp.xz-estate_origin_world;
 float d=min(min(local.x+17.5,13.5-local.x),min(local.y+17.,14.5-local.y));
 float taper=smoothstep(.0,1.20,d);
 // Physically scaled source displacement, raised above canonical flat
 // ground by no more than 18 mm. Collision is unchanged.
 VERTEX.y += textureLod(relief_height,local*.86,0.0).r*relief_m*taper;
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 local=wp.xz-estate_origin_world;vec2 p=local+vec2(7.5,9.);
 float b=0.;for(int i=0;i<18;i++){vec4 a=beds[i];float r=length((p-a.xy)/max(a.zw,vec2(.01)));b=max(b,1.-smoothstep(.78,1.08,r+(noise2(p*3.)-.5)*.18));}
 float depression=0.;for(int i=0;i<4;i++){vec4 a=water_depressions[i];float r=length((p-a.xy)/max(a.zw,vec2(.03)));depression=max(depression,1.-smoothstep(1.06,1.38,r+(noise2(p*9.)-.5)*.09));} b=max(b,depression);
 float v=noise2(p*.42)*.62+noise2(p*.11)*.38;
 vec2 uv=local*.86;
 vec3 turf=mix(texture(lawn_color,uv).rgb,texture(grass_color,uv*1.4).rgb,smoothstep(.18,.9,v)*.7);
 vec3 tnorm=mix(texture(lawn_normal,uv).rgb,texture(grass_normal,uv*1.4).rgb,.58);
 ALBEDO=mix(turf*vec3(.86,.88,.82),texture(soil_color,uv*.78).rgb*vec3(.50,.44,.37),b)*mix(.74,1.04,noise2(p*.17));
 float w=surface_wetness*(.78+.22*noise2(p*2.1));float film=smoothstep(.25,.95,w);
 ALBEDO*=mix(1.,mix(.72,.52,b),w);
 NORMAL_MAP=mix(mix(tnorm,texture(soil_normal,uv*.78).rgb,b),vec3(.5,.5,1.),film*b*.28);NORMAL_MAP_DEPTH=mix(.76,.60,film*b);ROUGHNESS=mix(mix(.96,.92,b),mix(.86,.56,b),film);SPECULAR=mix(.18,mix(.25,.36,b),film);
 float d=min(min(local.x+17.5,13.5-local.x),min(local.y+17.,14.5-local.y));ALPHA=smoothstep(0.,1.15,d);
}
