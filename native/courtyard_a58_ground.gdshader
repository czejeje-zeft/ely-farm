shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_back;
uniform vec2 estate_origin_world;
uniform sampler2D lawn_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lawn_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lawn_ao:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lawn_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D soil_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D soil_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D soil_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D earth_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D earth_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D earth_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 beds[18];
uniform vec4 water_depressions[4];
uniform vec4 stone_sites[19];
uniform sampler2D path_color:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path_rough:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path_ao:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D control_mask:filter_linear_mipmap,repeat_disable;
uniform vec2 control_corner;
uniform vec2 control_size;
uniform float surface_wetness:hint_range(0.,1.)=0.;
varying vec3 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 local=wp.xz-estate_origin_world;vec2 p=local+vec2(7.5,9.);float macro=n(p*.37)*.66+n(p*.99)*.24+n(p*2.71)*.10;
 vec4 control=texture(control_mask,clamp((local-control_corner)/control_size,vec2(0.),vec2(1.)));float beds_mask=control.r;float pools=control.g;float path=control.b;
 float sparse=smoothstep(.67,.92,macro)*.37;float dirt=clamp(max(max(beds_mask*.84,pools*.94),path*.63)+sparse*(1.-beds_mask),0.,1.);
 vec2 uv=local*.95;
 vec3 turf=mix(texture(lawn_color,uv).rgb,texture(grass_color,uv*.62+vec2(.27,.18)).rgb,smoothstep(.26,.8,macro)*.44);
 float lum=dot(turf,vec3(.2126,.7152,.0722));turf=mix(turf,vec3(lum),.20)*vec3(.86,.87,.82)*mix(.72,1.11,macro);
 float earthy=smoothstep(.16,.76,dirt);vec3 moss=texture(soil_color,local*.82).rgb;vec3 loam=texture(earth_color,local*.80).rgb;vec3 soil=mix(moss*vec3(.83,.81,.75),loam*vec3(.94,.90,.83),earthy*.65);soil=mix(soil,vec3(dot(soil,vec3(.2126,.7152,.0722))),.12);
 float transition=clamp(dirt+(n(p*9.5)-.5)*.14,0.,1.);vec3 col=mix(turf,soil,transition);float near_stone=control.a;
 float wet=surface_wetness*(.80+.20*n(p*2.));ALBEDO=col*mix(1.,.67,wet)*mix(1.,.96,near_stone);vec3 gn=mix(texture(lawn_normal,uv).rgb,texture(grass_normal,uv*.62+vec2(.27,.18)).rgb,.45);vec3 sn=mix(texture(soil_normal,local*.82).rgb,texture(earth_normal,local*.80).rgb,earthy*.74);NORMAL_MAP=mix(gn,sn,transition);NORMAL_MAP_DEPTH=mix(.66,.88,transition);ROUGHNESS=mix(texture(lawn_rough,uv).r,mix(texture(soil_rough,local*.82).r,texture(earth_rough,local*.80).r,earthy),transition);ROUGHNESS=mix(ROUGHNESS,.45,wet*.70);SPECULAR=mix(.16,.29,wet);AO=mix(texture(lawn_ao,uv).r,.87,transition)*mix(1.,.90,near_stone);AO_LIGHT_AFFECT=.25;
 float path_mix=control.b*.83;vec3 scanned_path=texture(path_color,local).rgb*mix(.92,1.08,macro)*mix(1.,.69,wet);ALBEDO=mix(ALBEDO,scanned_path,path_mix);NORMAL_MAP=mix(NORMAL_MAP,texture(path_normal,local).rgb,path_mix);ROUGHNESS=mix(ROUGHNESS,texture(path_rough,local).r,path_mix);AO=mix(AO,texture(path_ao,local).r,path_mix);
 // Fully opaque, true geometry receives cast shadows; no alpha-blended green overlay.
}
