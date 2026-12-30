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
// A145 opt-in: live photographic sky reflection, no reflection probe,
// planar viewport, bank change, new texture, or fish opacity change.
// Existing Godot 4.8 sky direction convention (sky.glsl 4.8-stable):
// x azimuth from -z toward +x. Exact trigonometry, unlike engine approximate atan.
uniform sampler2D a145_photo_clear : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D a145_photo_sparse : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D a145_cloudy : source_color, repeat_enable, filter_linear_mipmap;
uniform float a145_cloud=0.2;
uniform float a145_daylight=1.0;
uniform float a145_twilight=0.0;
uniform float a145_rain=0.0;
uniform float a145_irradiance=1.0;
uniform float a145_solar_anchor=.6;
uniform float a145_drift=0.0;
uniform vec3 a145_solar_direction=vec3(0.,1.,0.);
uniform float a145_disk_visibility=0.0;
float a145_az(float x,float donor){return fract(x+donor-a145_solar_anchor+a145_drift);}
float a145_dist(vec2 uv,vec2 peak){
    float a=uv.y*3.14159265;
    float b=peak.y*3.14159265;
    float du=fract(uv.x-peak.x+.5)-.5;
    return acos(clamp(cos(a)*cos(b)+sin(a)*sin(b)*cos(du*6.2831853),-1.,1.));
}
vec2 a145_coords(vec3 d){
    float az=length(d.xz)<.000001?0.:fract(atan(d.x,-d.z)/6.2831853);
    return vec2(az,acos(clamp(d.y,-1.,1.))/3.14159265);
}
vec3 a145_clear(vec2 uv){
    return textureLod(a145_photo_clear,vec2(a145_az(uv.x,.600341796875),uv.y),1.).rgb*1.9475802;
}
vec3 a145_sparse(vec2 uv){
    vec2 u=vec2(a145_az(uv.x,.594970703125),uv.y);
    float w=1.-smoothstep(radians(7.),radians(18.),a145_dist(u,vec2(.594970703125,.23388671875)));
    return mix(textureLod(a145_photo_sparse,u,1.).rgb,textureLod(a145_photo_sparse,vec2(fract(u.x+.1201171875),u.y),1.).rgb,w);
}
vec3 a145_medium(vec2 uv){
    vec2 u=vec2(a145_az(uv.x,.6002197),uv.y);
    vec3 c=textureLod(panorama,u,1.).rgb;
    float w=1.-smoothstep(radians(5.),radians(14.),a145_dist(u,vec2(.6002197,.1740723)));
    float lum=dot(c,vec3(.2126,.7152,.0722));
    return mix(c,c*min(1.,1.51/max(.001,lum)),w);
}
vec3 a145_overcast(vec2 uv){
    return textureLod(a145_cloudy,vec2(fract(uv.x+a145_drift),uv.y),1.).rgb;
}
vec3 a145_reflected_sky(vec3 reflected_dir){
    // A sky-only approximation, no reflected buildings/trees/moon geometry.
    // Water ripples can point just under horizon; clamp to visible sky.
    vec3 d=normalize(vec3(reflected_dir.x,max(.00001,reflected_dir.y),reflected_dir.z));
    vec2 uv=a145_coords(d);
    vec3 night=vec3(.014,.025,.050)*(.6+max(d.y,0.)*.7);
    vec3 day=night;
    // Existing A121 photo weather anchors, same live uniforms; branch by
    // weather so only the needed 2 donors sampled per pixel. Fixed LOD 1
    // removes derivative seam; not a calibrated BRDF convolution.
    if(a145_daylight>.00001){
        if(a145_cloud<.135)day=mix(a145_clear(uv),a145_sparse(uv),smoothstep(0.,.135,a145_cloud));
        else if(a145_cloud<.65)day=mix(a145_sparse(uv),a145_medium(uv),smoothstep(.135,.65,a145_cloud));
        else day=mix(a145_medium(uv),a145_overcast(uv),smoothstep(.65,.975,a145_cloud));
        day*=mix(1.,sqrt(clamp(a145_irradiance,.04,1.15)),.5);
        day*=mix(.78,.62,a145_rain);
        day=mix(vec3(.31,.40,.43),day,smoothstep(.015,.18,d.y));
    }
    float sd=clamp(dot(d,normalize(a145_solar_direction)),0.,1.);
    float disk=smoothstep(cos(radians(.316)),cos(radians(.266)),sd);
    float halo=pow(sd,1800.)*.22;
    vec3 sunlight=mix(vec3(1.,.95,.87),vec3(1.,.51,.18),a145_twilight*.78);
    vec3 sunset=vec3(.13,.048,.021)*a145_twilight*pow(max(1.-abs(d.y),0.),7.)*pow(sd,3.);
    return mix(night,day,a145_daylight)+sunset+sunlight*(disk*12.+halo)*a145_disk_visibility;
}
float a145_body_light(){
    // Keep existing source water-tint hue; only luminance responds to shared
    // sky daylight and cloud/rain. Bounded visual proxy, no hydrology.
    return mix(.035,1.,a145_daylight)*mix(1.,.78,a145_cloud)*mix(1.,.88,a145_rain);
}
float a145_reflection_weight(float old_fresnel){
    // Dielectric air-water normal reflectance ~.0204; remove old .09
    // additive reflection floor. Preserve legacy Fresnel for fish alpha.
    return .0204+.9796*clamp((old_fresnel-.025)/.975,0.,1.);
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
    vec3 sky=a145_reflected_sky(R);
    sky=sky/(vec3(1.0)+sky)*.75;
    vec2 refl=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y)+ripple*.019;
    vec3 reflected=has_planar?texture(planar,clamp(refl,vec2(.005),vec2(.995))).rgb:sky;
    float current=clamp(.5+(n1.x+n2.y)*.35,0.0,1.0);
    vec2 q=p+vec2(200.0,125.0);vec2 edge=min(q-pond_rect.xy,pond_rect.zw-q);
    float deep=smoothstep(.28,1.4,min(edge.x,edge.y));
    vec3 shallow=vec3(.20,.19,.105);
    if(!OUTPUT_IS_SRGB)shallow=pow(shallow,vec3(2.2));
    vec3 depth=mix(shallow,water_tint,deep)*(.80+current*.09);
    ALBEDO=mix(depth*a145_body_light(),reflected,a145_reflection_weight(fresnel));
}
