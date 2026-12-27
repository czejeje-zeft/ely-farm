shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D leafy : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sparse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leafy_norm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sparse_norm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_norm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
float random(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);vec2 u=f*f*(3.0-2.0*f);return mix(mix(random(i),random(i+vec2(1,0)),u.x),mix(random(i+vec2(0,1)),random(i+vec2(1,1)),u.x),u.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 uv=wp.xz*.78;
 float large=n(wp.xz*.078);float detail=n(wp.xz*.43);
 float soil=smoothstep(.63,.86,large*.68+detail*.32);
 float mixg=smoothstep(.22,.76,n(wp.xz*.19)*.72+detail*.28);
 vec3 a=texture(leafy,uv).rgb;vec3 b=texture(sparse,uv*.89).rgb;vec3 c=texture(mud,uv*.82).rgb;
 vec3 grass=mix(a,b,mixg);ALBEDO=mix(grass,c,soil)*mix(.74,.97,large)*vec3(.89,.94,.87);
 vec3 an=texture(leafy_norm,uv).rgb;vec3 bn=texture(sparse_norm,uv*.89).rgb;vec3 cn=texture(mud_norm,uv*.82).rgb;
 NORMAL_MAP=mix(mix(an,bn,mixg),cn,soil);NORMAL_MAP_DEPTH=.75;
 ROUGHNESS=mix(.92,.79,soil);SPECULAR=.18;
}
