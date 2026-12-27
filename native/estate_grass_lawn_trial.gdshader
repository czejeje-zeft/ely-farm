shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D blade_atlas : source_color, filter_linear_mipmap;
uniform float blade_height=.15;
uniform sampler2D shade_map : filter_linear_mipmap;
uniform float wind_strength=1.0;
uniform float climate_light=1.0;
uniform bool photo=true;
varying vec2 world_uv;
varying float height_fraction;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	height_fraction=clamp(VERTEX.y/blade_height,0.0,1.0);
	world_uv=clamp((p.xz+vec2(200.0,125.0))/vec2(400.0,250.0),vec2(0.0),vec2(1.0));
	float sw=(sin(p.x*.73+p.z*.43+TIME*1.50)*.014+sin(p.x*.37-p.z*.64+TIME*2.1)*.006)*wind_strength;
	VERTEX.x+=sw*height_fraction*height_fraction;
	VERTEX.z+=sw*.45*height_fraction*height_fraction;
}
void fragment(){
	vec3 root=vec3(.22,.29,.105),tip=vec3(.41,.47,.22);
	if(!OUTPUT_IS_SRGB){root=pow(root,vec3(2.2));tip=pow(tip,vec3(2.2));}
	vec3 color=mix(root,tip,sqrt(clamp(height_fraction,0.0,1.0)));
	if(photo){
		vec4 tex=texture(blade_atlas,UV);
		ALPHA=tex.a;ALPHA_SCISSOR_THRESHOLD=.34;
		color=mix(color,tex.rgb*vec3(1.05,1.12,1.03),.56);
	}else{
		ALPHA=1.0;
		color*=UV.x;
	}
	float canopy=texture(shade_map,world_uv).r;
	ALBEDO=color*(1.0-canopy*.34);
	BACKLIGHT=ALBEDO*.25;
	ROUGHNESS=.86;SPECULAR=.16;
}
