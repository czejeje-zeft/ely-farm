shader_type sky;
uniform sampler2D clear_panorama : source_color, filter_linear_mipmap;
uniform sampler2D cloudy_panorama : source_color, filter_linear_mipmap;
uniform float cloud_mix=0.2;
uniform float daylight=1.0;
uniform float twilight=0.0;
uniform float rain_amount=0.0;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void sky(){
	vec3 day=mix(texture(clear_panorama,SKY_COORDS).rgb,texture(cloudy_panorama,SKY_COORDS).rgb,cloud_mix);
	day*=mix(.78,.62,rain_amount);
	// Blend out the temperate tree line embedded in the photographic sky.
	// Actual estate vegetation supplies the horizon silhouettes.
	vec3 haze=vec3(.31,.40,.43);day=mix(haze,day,smoothstep(.015,.18,EYEDIR.y));
	vec3 night=vec3(.014,.025,.050)*(0.6+max(EYEDIR.y,0.0)*.7);
	vec2 cell=floor(SKY_COORDS*vec2(1400.0,700.0));
	float stars=step(.9984,h(cell))*smoothstep(0.0,.25,EYEDIR.y)*(1.0-cloud_mix);
	float moon_dot=clamp(dot(EYEDIR,normalize(vec3(.31,.46,-.82))),0.0,1.0);
	float moon=smoothstep(.99996,.99999,moon_dot)*(1.0-cloud_mix);
	night+=vec3(stars*.25)+vec3(.65,.74,.92)*(moon*.8+pow(moon_dot,128.0)*.009);
	vec3 sunset=vec3(.13,.048,.021)*twilight*pow(max(1.0-abs(EYEDIR.y),0.0),7.0);
	COLOR=mix(night,day,daylight)+sunset;
}
