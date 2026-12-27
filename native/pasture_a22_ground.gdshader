shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grass_dark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_mix : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dark_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mix_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bed_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bed_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dark_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D mix_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D path_ao : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
float rnd(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p);vec2 f=fract(p);vec2 u=f*f*(3.0-2.0*f);return mix(mix(rnd(i),rnd(i+vec2(1,0)),u.x),mix(rnd(i+vec2(0,1)),rnd(i+vec2(1,1)),u.x),u.y);}
float path_weight(vec2 p){float center=.52*sin(p.y*.38);float edge=.64+.055*sin(p.y*5.2)+.065*sin(p.y*2.7+1.);return 1.-smoothstep(edge-.16,edge+.25,abs(p.x-center));}
float bed_weight(vec2 p){vec2 a=(p-vec2(-4.1,-3.4))/vec2(2.1,1.9);vec2 b=(p-vec2(5.5,-5.5))/vec2(1.30,1.1);return 1.-smoothstep(.68,1.17,min(length(a),length(b))+.045*sin(p.x*9.+p.y*6.));}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=wp.xz/1.4;
 float g=smoothstep(.13,.87,noise2(wp.xz*.55)*.6+noise2(wp.xz*.16)*.4);
 float pw=path_weight(wp.xz);float bed=bed_weight(wp.xz)*(1.-pw);
 float distance_m=distance(CAMERA_POSITION_WORLD,wp);
 float farfade=smoothstep(15.,70.,distance_m);
 vec3 dark=texture(grass_dark,uv).rgb;vec3 light=texture(grass_mix,uv*1.13).rgb;vec3 dirt=texture(path_color,uv*.82).rgb;
 vec3 turf=mix(dark,light,g*.64);vec3 average_turf=mix(vec3(.16,.24,.10),vec3(.22,.29,.13),g);
 if(!OUTPUT_IS_SRGB){average_turf=pow(average_turf,vec3(2.2));}
 turf=mix(turf,average_turf,farfade*.95);
 vec3 raw=mix(mix(turf,dirt,pw),texture(bed_color,uv).rgb,bed)*mix(.88,1.0,noise2(wp.xz*.09));
 float lum=dot(raw,vec3(.2126,.7152,.0722)); ALBEDO=mix(raw,vec3(lum),.12)*vec3(.96,.96,.88);
 NORMAL_MAP=mix(mix(mix(texture(dark_normal,uv).rgb,texture(mix_normal,uv*1.13).rgb,g*.64),texture(path_normal,uv*.82).rgb,pw),texture(bed_normal,uv).rgb,bed);
 NORMAL_MAP_DEPTH=mix(.82,.20,farfade);AO=mix(mix(texture(dark_ao,uv).r,texture(mix_ao,uv*1.13).r,g*.64),texture(path_ao,uv*.82).r,pw);AO_LIGHT_AFFECT=.22;ROUGHNESS=mix(.95,.84,pw);SPECULAR=.14;
}
