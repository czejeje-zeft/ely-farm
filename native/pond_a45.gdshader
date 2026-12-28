shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D waves : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flow_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D panorama : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D planar : filter_linear_mipmap;
uniform vec2 flow_direction=vec2(0.0,1.0);
uniform bool has_planar=false;
uniform float wave_scale=1.0;
uniform vec4 pond_rect;
uniform vec3 water_tint : source_color=vec3(.16,.23,.16);
varying vec3 world_pos;
vec2 panorama_uv(vec3 dir){
   return vec2(atan(dir.x,dir.z)/(6.2831853)+.5,acos(clamp(dir.y,-1.0,1.0))/3.14159265);
}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    vec2 p=world_pos.xz;
    vec2 flow=(texture(flow_map,p/8.0).rg*2.0-1.0)*.035;
    float t=TIME*.27;
    vec2 n1=texture(waves,p*.83*wave_scale-flow*t).xy*2.0-1.0;
    vec2 n2=texture(waves,p*1.91*wave_scale+vec2(-flow.y,flow.x)*t*.63).xy*2.0-1.0;
    vec2 ripple=n1*.23+n2*.13;
    vec3 N=normalize(vec3(ripple.x,1.0,ripple.y));
    vec3 V=normalize(CAMERA_POSITION_WORLD-world_pos);
    vec3 R=reflect(-V,N);
    float fresnel=.025+.975*pow(1.0-clamp(dot(N,V),0.0,1.0),5.0);
    // Explicit LOD: implicit derivatives at the longitude wrap generate a visible seam.
    vec3 sky=textureLod(panorama,panorama_uv(R),0.0).rgb;
    sky=sky/(vec3(1.0)+sky)*.75;
    vec2 refl=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y)+ripple*.019;
    vec3 reflected=has_planar?texture(planar,clamp(refl,vec2(.005),vec2(.995))).rgb:sky;
    float current=clamp(.5+(n1.x+n2.y)*.35,0.0,1.0);
    vec2 q=p+vec2(200.0,125.0);vec2 edge=min(q-pond_rect.xy,pond_rect.zw-q);
    float deep=smoothstep(.28,1.4,min(edge.x,edge.y));
    vec3 shallow=vec3(.20,.19,.105);
    if(!OUTPUT_IS_SRGB)shallow=pow(shallow,vec3(2.2));
    vec3 depth=mix(shallow,water_tint,deep)*(.80+current*.09);
    ALBEDO=mix(depth,reflected,clamp(fresnel*.96+.09,0.0,1.0));
}
