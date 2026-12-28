shader_type sky;
uniform sampler2D clear_panorama : source_color, filter_linear_mipmap;
uniform sampler2D cloudy_panorama : source_color, filter_linear_mipmap;
uniform float cloud_mix=0.2;
uniform float daylight=1.;
uniform float twilight=0.;
uniform float rain_amount=0.;
uniform vec3 solar_direction=vec3(0.,1.,0.);
uniform float solar_disk_visibility=0.;
uniform sampler2D lunar_albedo : source_color, filter_linear_mipmap;
uniform vec3 moon_direction=vec3(0.,-1.,0.);
uniform vec3 moon_north=vec3(0.,0.,-1.);
uniform float moon_radius=0.00465;
uniform float moon_disk_visibility=0.;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void sky(){
    vec3 clear=texture(clear_panorama,SKY_COORDS).rgb;
    // Verified baked source solar peak at UV .6002197,.1740723 (40176.9
    // luminance). Angular source mask, cap with actual measured surrounding
    // diffuse ring median (~1.51 at 10–13deg). Preserve cloud chromatic detail.
    vec2 du=SKY_COORDS-vec2(.6002197,.1740723);
    du.x=fract(du.x+.5)-.5;
    float old_d=length(du*vec2(6.2831853*sin(3.14159265*.1740723),3.14159265));
    float old_w=1.-smoothstep(radians(6.),radians(13.),old_d);
    float old_l=dot(clear,vec3(.2126,.7152,.0722));
    clear=mix(clear,clear*min(1.,1.51/max(.001,old_l)),old_w);
    vec3 day=mix(clear,texture(cloudy_panorama,SKY_COORDS).rgb,cloud_mix);
    day*=mix(.78,.62,rain_amount);
    vec3 haze=vec3(.31,.40,.43);day=mix(haze,day,smoothstep(.015,.18,EYEDIR.y));
    vec3 night=vec3(.014,.025,.050)*(.6+max(EYEDIR.y,0.)*.7);
    vec2 cell=floor(SKY_COORDS*vec2(1400.,700.));
    float stars=step(.9984,h(cell))*smoothstep(0.,.25,EYEDIR.y)*(1.-cloud_mix);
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
    vec3 sky_color=mix(night,day,daylight)+sunset+sun_component;
    // Actual 0.49–0.57 degree lunar diameter from the topocentric distance.
    // Earth-facing spherical normal gives the true Sun-directed terminator.
    // NASA LROC color mosaic, mean pole orientation, no baked phase/libration.
    vec3 md=normalize(moon_direction);
    float forward_dot=dot(normalize(EYEDIR),md);
    if (EYEDIR.y>0. && moon_disk_visibility>0.001 && forward_dot>cos(moon_radius*1.06)) {
        vec3 mn=normalize(moon_north-md*dot(moon_north,md));
        vec3 mr=normalize(cross(md,mn));
        vec2 xy=vec2(dot(EYEDIR,mr),dot(EYEDIR,mn))/sin(moon_radius);
        float rr=dot(xy,xy);
        float feather=1.-smoothstep(.94,1.02,rr);
        float f=sqrt(max(0.,1.-rr));
        vec3 normal=normalize(mr*xy.x+mn*xy.y-md*f);
        float incidence=max(dot(normal,normalize(solar_direction)),0.);
        vec2 uv=vec2(.5+atan(xy.x,f)/6.2831853,.5-asin(clamp(xy.y,-1.,1.))/3.14159265);
        vec3 surface=texture(lunar_albedo,uv).rgb;
        // Dark lunar side is transparent to the sky; no bright black disk
        // at new moon, and no arbitrary broad halo baked in the panorama.
        vec3 lunar=surface*pow(incidence,.53)*mix(3.8,2.2,daylight);
        float lit=smoothstep(0.,.045,incidence);
        sky_color=mix(sky_color,sky_color*(1.-.72*lit)+lunar,moon_disk_visibility*feather);
    }
    COLOR=sky_color;
}
