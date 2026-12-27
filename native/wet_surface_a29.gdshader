shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D base_map:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normal_map:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rough_map:filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool use_rough_map=false;
uniform vec3 dry_tint:source_color=vec3(.90,.86,.82);
uniform float dry_roughness:hint_range(0.0,1.0)=.92;
uniform float absorption:hint_range(0.0,1.0)=.55;
uniform float uv_scale=1.0;
uniform float wetness:hint_range(0.0,1.0)=0.0;
varying vec3 world_pos;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise21(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=world_pos.xz*uv_scale;
 vec3 dry=texture(base_map,uv).rgb*dry_tint;
 float pore=.74+.26*noise21(world_pos.xz*3.1);
 float w=clamp(wetness*pore,0.,1.);
 float film=smoothstep(.15,.83,w);
 ALBEDO=dry*mix(1.,max(.34,1.-absorption),w);
 float rough=use_rough_map?texture(rough_map,uv).r:dry_roughness;
 ROUGHNESS=mix(rough,max(.16,rough*.30),film);
 NORMAL_MAP=mix(texture(normal_map,uv).rgb,vec3(.5,.5,1.),film*.26);
 NORMAL_MAP_DEPTH=mix(.82,.60,film);
 SPECULAR=mix(.24,.50,film);
}
