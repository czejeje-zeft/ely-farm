shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform int botany_part=0;
uniform sampler2D micro_photo : filter_linear_mipmap;
uniform float roughness_value=.65;
varying vec3 p;
float hash3(vec3 q){
	return fract(sin(dot(q,vec3(12.9898,78.233,37.719)))*43758.5453);
}
float noise3(vec3 q){
	vec3 i=floor(q), f=fract(q);
	f=f*f*(3.0-2.0*f);
	float a=mix(hash3(i),hash3(i+vec3(1,0,0)),f.x);
	float b=mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x);
	float c=mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x);
	float d=mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x);
	return mix(mix(a,b,f.y),mix(c,d,f.y),f.z);
}
void vertex(){p=VERTEX;}
void fragment(){
	vec3 pigment=clamp(COLOR.rgb,0.0,1.0);
	// glTF vertex RGB is linear. Compatibility output is sRGB; do not double-darken.
	if(OUTPUT_IS_SRGB){pigment=pow(pigment,vec3(1.0/2.2));}
	float mottling=noise3(p*185.0)*.09+noise3(p*690.0)*.045-.065;
	float micro=noise3(p*1400.0);
	float vein=0.0;
	if(botany_part==1){
		float side=abs(UV.y-.5)*2.0;
		vein=exp(-side*side*230.0)*.08;
		vein+=exp(-pow(sin(22.0*(UV.x-.12*side)),2.0)*32.0)*.025;
	}
	float photograph=texture(micro_photo,UV).r;
	vec3 tint=botany_part==1?vec3(.66,.63,.71):(botany_part==2?vec3(.82):vec3(.87));
	ALBEDO=clamp(pigment*tint*(1.0+mottling+vein+(photograph-.5)*.72),0.0,1.0);
	ROUGHNESS=clamp(roughness_value+(micro-.5)*.1,.35,.95);
	SPECULAR=.32;
	if(botany_part==1 || botany_part==2){
		BACKLIGHT=ALBEDO*(botany_part==1?.15:.25);
	}
}
