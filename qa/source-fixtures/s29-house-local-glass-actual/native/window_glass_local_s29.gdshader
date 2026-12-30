shader_type spatial;
render_mode unshaded, cull_back, blend_mix, shadows_disabled;
uniform sampler2D s28_medium_photo : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 source_tint : source_color = vec4(.38,.48,.46,.14);
uniform sampler2D local_planar : source_color, filter_linear, repeat_disable;
varying vec3 world_pos;
varying vec3 world_normal;
uniform sampler2D s28_photo_clear : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D s28_photo_sparse : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D s28_cloudy : source_color, repeat_enable, filter_linear_mipmap;
uniform float s28_cloud=0.2;
uniform float s28_daylight=1.0;
uniform float s28_twilight=0.0;
uniform float s28_rain=0.0;
uniform float s28_irradiance=1.0;
uniform float s28_solar_anchor=.6;
uniform float s28_drift=0.0;
uniform vec3 s28_solar_direction=vec3(0.,1.,0.);
uniform float s28_disk_visibility=0.0;
float s28_az(float x,float donor){return fract(x+donor-s28_solar_anchor+s28_drift);}
float s28_dist(vec2 uv,vec2 peak){
    float a=uv.y*3.14159265;
    float b=peak.y*3.14159265;
    float du=fract(uv.x-peak.x+.5)-.5;
    return acos(clamp(cos(a)*cos(b)+sin(a)*sin(b)*cos(du*6.2831853),-1.,1.));
}
vec2 s28_coords(vec3 d){
    float az=length(d.xz)<.000001?0.:fract(atan(d.x,-d.z)/6.2831853);
    return vec2(az,acos(clamp(d.y,-1.,1.))/3.14159265);
}
vec3 s28_clear(vec2 uv){
    return textureLod(s28_photo_clear,vec2(s28_az(uv.x,.600341796875),uv.y),1.).rgb*1.9475802;
}
vec3 s28_sparse(vec2 uv){
    vec2 u=vec2(s28_az(uv.x,.594970703125),uv.y);
    float w=1.-smoothstep(radians(7.),radians(18.),s28_dist(u,vec2(.594970703125,.23388671875)));
    return mix(textureLod(s28_photo_sparse,u,1.).rgb,textureLod(s28_photo_sparse,vec2(fract(u.x+.1201171875),u.y),1.).rgb,w);
}
vec3 s28_medium(vec2 uv){
    vec2 u=vec2(s28_az(uv.x,.6002197),uv.y);
    vec3 c=textureLod(s28_medium_photo,u,1.).rgb;
    float w=1.-smoothstep(radians(5.),radians(14.),s28_dist(u,vec2(.6002197,.1740723)));
    float lum=dot(c,vec3(.2126,.7152,.0722));
    return mix(c,c*min(1.,1.51/max(.001,lum)),w);
}
vec3 s28_overcast(vec2 uv){
    return textureLod(s28_cloudy,vec2(fract(uv.x+s28_drift),uv.y),1.).rgb;
}
vec3 s28_reflected_sky(vec3 reflected_dir){
    // Caller gates below-horizon directions; this is live sky only, not scene reflection.
    vec3 d=normalize(reflected_dir);
    vec2 uv=s28_coords(d);
    vec3 night=vec3(.014,.025,.050)*(.6+max(d.y,0.)*.7);
    vec3 day=night;
    // Existing A121 photo weather anchors, same live uniforms; branch by
    // weather so only the needed 2 donors sampled per pixel. Fixed LOD 1
    // removes derivative seam; not a calibrated BRDF convolution.
    if(s28_daylight>.00001){
        if(s28_cloud<.135)day=mix(s28_clear(uv),s28_sparse(uv),smoothstep(0.,.135,s28_cloud));
        else if(s28_cloud<.65)day=mix(s28_sparse(uv),s28_medium(uv),smoothstep(.135,.65,s28_cloud));
        else day=mix(s28_medium(uv),s28_overcast(uv),smoothstep(.65,.975,s28_cloud));
        day*=mix(1.,sqrt(clamp(s28_irradiance,.04,1.15)),.5);
        day*=mix(.78,.62,s28_rain);
        day=mix(vec3(.31,.40,.43),day,smoothstep(.015,.18,d.y));
    }
    float sd=clamp(dot(d,normalize(s28_solar_direction)),0.,1.);
    float disk=smoothstep(cos(radians(.316)),cos(radians(.266)),sd);
    float halo=pow(sd,1800.)*.22;
    vec3 sunlight=mix(vec3(1.,.95,.87),vec3(1.,.51,.18),s28_twilight*.78);
    vec3 sunset=vec3(.13,.048,.021)*s28_twilight*pow(max(1.-abs(d.y),0.),7.)*pow(sd,3.);
    return mix(night,day,s28_daylight)+sunset+sunlight*(disk*12.+halo)*s28_disk_visibility;
}

// Thin double-interface clear glass, IOR 1.52. Two interface reflection with
// incoherent interior bounces. At normal incidence target A54 alpha .14;
// the rest of opacity is a restrained tinted absorption, not an opaque gray screen.
float glass_fresnel(float c) {
 float eta=1.52;
 float st=sqrt(max(0.,1.-c*c))/eta;
 float ct=sqrt(max(0.,1.-st*st));
 float rs=(c-eta*ct)/(c+eta*ct);
 float rp=(eta*c-ct)/(eta*c+ct);
 float f=.5*(rs*rs+rp*rp);
 return (2.*f)/(1.+f);
}
void vertex(){
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 V=normalize(CAMERA_POSITION_WORLD-world_pos);
 vec3 N=normalize(world_normal);
 if(dot(N,V)<0.)N=-N;
 float cos_i=clamp(dot(N,V),.0001,1.);
 vec3 R=reflect(-V,N);
 // No fabricated landscape reflection below horizon. Existing A121 live sky
 // only, with horizon confidence taper. Transmission is native alpha blend
 // of actual interior, no screen-copy texture, no new probe or viewport.
 float F=glass_fresnel(cos_i);
 float F0=glass_fresnel(1.);
 float A=clamp((source_tint.a-F0)/(1.-F0),0.,1.);
 float sky_confidence=smoothstep(0.,.10,R.y);
 // Exact shared reflected camera with horizontal flip of the main screen ray.
 // Private viewport transparent alpha gates actual copied pergola/tree geometry.
 vec4 scene=texture(local_planar,vec2(1.-SCREEN_UV.x,SCREEN_UV.y));
 float geom=clamp(scene.a,0.,1.);
 float avail=geom+(1.-geom)*sky_confidence;
 float reflected_share=F*avail;
 float body=mix(source_tint.a,(1.-F)*A,avail);
 float alpha=clamp(reflected_share+body,0.,.985);
 vec3 sky=s28_reflected_sky(normalize(vec3(R.x,max(R.y,.0001),R.z)));
 vec3 reflected=(geom*scene.rgb+(1.-geom)*sky_confidence*sky)/max(avail,.0001);
 ALBEDO=(reflected_share*reflected+body*source_tint.rgb)/max(alpha,.0001);
 ALPHA=alpha;
}
