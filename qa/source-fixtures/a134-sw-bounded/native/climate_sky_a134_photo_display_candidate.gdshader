shader_type sky;
uniform sampler2D clear_panorama : source_color, filter_linear_mipmap;
uniform sampler2D cloudy_panorama : source_color, filter_linear_mipmap;
uniform float cloud_mix=0.2;
uniform float daylight=1.;
uniform float twilight=0.;
uniform float rain_amount=0.;
uniform vec3 solar_direction=vec3(0.,1.,0.);
uniform float solar_disk_visibility=0.;
uniform sampler2D photo_clear : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D photo_sparse : source_color, filter_linear_mipmap, repeat_enable;
uniform float solar_anchor_u=.6;
uniform float cloud_drift_u=0.;
uniform float sky_irradiance_ratio=1.;
float photo_donor_az(float x,float donor_u){return fract(x+donor_u-solar_anchor_u+cloud_drift_u);}
vec3 tame_baked_sun(vec3 c,vec2 uv,vec2 src_peak,float cap_luma){
    float du=fract(uv.x-src_peak.x+.5)-.5;
    float th=uv.y*3.14159265;
    float t0=src_peak.y*3.14159265;
    float d=acos(clamp(cos(th)*cos(t0)+sin(th)*sin(t0)*cos(du*6.2831853),-1.,1.));
    float weight=1.-smoothstep(radians(5.),radians(14.),d);
    float l=dot(c,vec3(.2126,.7152,.0722));
    return mix(c,c*min(1.,cap_luma/max(.001,l)),weight);
}

float photo_angular_dist(vec2 uv, vec2 peak){
    float th=uv.y*3.14159265;float t0=peak.y*3.14159265;float du=fract(uv.x-peak.x+.5)-.5;
    return acos(clamp(cos(th)*cos(t0)+sin(th)*sin(t0)*cos(du*6.2831853),-1.,1.));
}
vec3 photo_daylight_toe(vec3 c){
 float gate=smoothstep(.80,.98,daylight)*(1.-smoothstep(.135,.65,cloud_mix))*(1.-smoothstep(.18,.80,rain_amount));
 float l=dot(c,vec3(.2126,.7152,.0722));
 if(gate<=0. || l>=.40 || l<=.00001)return c;
 float blue=smoothstep(1.15,1.60,c.b/max(c.r,.001))*smoothstep(1.04,1.25,c.b/max(c.g,.001));
 if(blue<=0.)return c;
 float lifted=.40*pow(clamp(l/.40,0.,1.),.36);
 return c*(1.+gate*blue*max(0.,lifted-l)/l);
}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void sky(){
    // Three continuous photo weather anchors; no artificial cloud cutouts.
    vec2 clear_uv=vec2(photo_donor_az(SKY_COORDS.x,.600341796875),SKY_COORDS.y);
    vec2 sparse_uv=vec2(photo_donor_az(SKY_COORDS.x,.594970703125),SKY_COORDS.y);
    vec2 medium_uv=vec2(photo_donor_az(SKY_COORDS.x,.6002197),SKY_COORDS.y);
    vec2 overcast_uv=vec2(fract(SKY_COORDS.x+cloud_drift_u),SKY_COORDS.y);
    vec3 clear=texture(photo_clear,clear_uv).rgb*1.9475802;
    // Suppress the original camera glare by borrowing nearby actual source sky at
    // the same elevation, with a smooth 7-18 degree spherical blend.
    float sparse_cap=1.-smoothstep(radians(7.),radians(18.),photo_angular_dist(sparse_uv,vec2(.594970703125,.23388671875)));
    vec3 sparse=mix(texture(photo_sparse,sparse_uv).rgb,texture(photo_sparse,vec2(fract(sparse_uv.x+.1201171875),sparse_uv.y)).rgb,sparse_cap);
    vec3 medium=tame_baked_sun(texture(clear_panorama,medium_uv).rgb,medium_uv,vec2(.6002197,.1740723),1.51);
    vec3 overcast=texture(cloudy_panorama,overcast_uv).rgb;
    vec3 day;
    if(cloud_mix<.135)day=mix(clear,sparse,smoothstep(0.,.135,cloud_mix));
    else if(cloud_mix<.65)day=mix(sparse,medium,smoothstep(.135,.65,cloud_mix));
    else day=mix(medium,overcast,smoothstep(.65,.975,cloud_mix));
    day=photo_daylight_toe(day);
    // Existing bounded Haurwitz relative irradiance visual display factor.
    day*=mix(1.,sqrt(clamp(sky_irradiance_ratio,.04,1.15)),.5);
    day*=mix(.78,.62,rain_amount);
    vec3 haze=vec3(.31,.40,.43);day=mix(haze,day,smoothstep(.015,.18,EYEDIR.y));
    vec3 night=vec3(.014,.025,.050)*(.6+max(EYEDIR.y,0.)*.7);
    vec2 grid=SKY_COORDS*vec2(1400.,700.);
    vec2 cell=floor(grid);
    // Point-source angular PSF, not a bright rectangular grid cell. UV cell
    // area shrinks toward poles; derivatives anti-alias through native FOV.
    vec2 offset=vec2(.30+.40*h(cell+vec2(11.,47.)),.30+.40*h(cell+vec2(29.,3.)));
    vec2 angular=(fract(grid)-offset)*vec2(6.2831853*max(.02,sin(3.14159265*SKY_COORDS.y))/1400.,3.14159265/700.);
    float angular_dist=length(angular);
    float aa=max(.000025,fwidth(angular_dist));
    float radius=.00018;
    float point=1.-smoothstep(max(0.,radius-aa*.5),radius+aa*.5,angular_dist);
    float flux=min(1.,radius*radius/max(radius*radius,aa*aa));
    float stars=step(.9984,h(cell))*point*flux*smoothstep(0.,.25,EYEDIR.y)*(1.-cloud_mix);
    night+=vec3(stars*.25);
    // One solar disk: 0.266-degree geometric angular radius, same world
    // vector as DirectionalLight3D. Feather <=.05 degree (pixel stability).
    float sd=clamp(dot(normalize(EYEDIR),normalize(solar_direction)),0.,1.);
    float disk=smoothstep(cos(radians(.316)),cos(radians(.266)),sd);
    float halo=pow(sd,1800.)*.22;
    vec3 sunlight=mix(vec3(1.,.95,.87),vec3(1.,.51,.18),twilight*.78);
    // Bounded artistic display radiance, not another light source or true HDR DNI.
    vec3 sun_component=sunlight*(disk*12.+halo)*solar_disk_visibility;
    vec3 sunset=vec3(.13,.048,.021)*twilight*pow(max(1.-abs(EYEDIR.y),0.),7.)*pow(max(sd,0.),3.);
    COLOR=mix(night,day,daylight)+sunset+sun_component;
}
