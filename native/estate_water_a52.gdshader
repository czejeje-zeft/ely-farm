shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
uniform sampler2D waves : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flow_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D panorama : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D planar : filter_linear_mipmap;
uniform vec2 flow_direction=vec2(0.0,1.0);
uniform bool has_planar=false;
uniform float wave_scale=1.0;
uniform vec3 water_tint : source_color=vec3(.16,.23,.16);
varying vec3 world_pos;
vec2 panorama_uv(vec3 dir){
   return vec2(atan(dir.x,dir.z)/(6.2831853)+.5,acos(clamp(dir.y,-1.0,1.0))/3.14159265);
}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    vec2 p=world_pos.xz;
    vec2 flow=(texture(flow_map,p/8.0).rg*2.0-1.0)*.075+flow_direction*.16;
    float t=TIME*.27;
    vec2 n1=texture(waves,p*.83*wave_scale-flow*t).xy*2.0-1.0;
    vec2 n2=texture(waves,p*1.91*wave_scale+vec2(-flow.y,flow.x)*t*.63).xy*2.0-1.0;
    vec2 ripple=n1*.23+n2*.13;
    vec3 N=normalize(vec3(ripple.x,1.0,ripple.y));
    vec3 V=normalize(CAMERA_POSITION_WORLD-world_pos);
    vec3 R=reflect(-V,N);
    float fresnel=.025+.975*pow(1.0-clamp(dot(N,V),0.0,1.0),5.0);
    vec3 sky=texture(panorama,panorama_uv(R)).rgb;
    sky=sky/(vec3(1.0)+sky)*.75;
    vec2 refl=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y)+ripple*.019;
    vec3 reflected=has_planar?texture(planar,clamp(refl,vec2(.005),vec2(.995))).rgb:sky;
    float current=clamp(.5+(n1.x+n2.y)*.35,0.0,1.0);
    vec3 depth=water_tint*(.71+current*.10);
    ALBEDO=mix(depth,reflected,clamp(fresnel*.96+.09,0.0,1.0));
    vec2 q=world_pos.xz+vec2(200.,125.);
    bool west=q.x>1.&&q.x<3.&&((q.y>=38.&&q.y<=78.)||(q.y>=149.&&q.y<=179.)||(q.y>=194.&&q.y<=224.));
    bool north=q.y>1.&&q.y<3.&&((q.x>=90.&&q.x<=130.)||(q.x>=194.&&q.x<=234.));
    ALPHA=west||north?mix(.40,.96,fresnel):1.;
}
