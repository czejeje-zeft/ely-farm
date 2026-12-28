shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D albedo_map:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D normal_map:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 source_tint:source_color=vec4(1.);
uniform bool use_alpha=true;
uniform bool use_normal=true;
uniform float alpha_cutoff=.40;
uniform float source_height=1.;
uniform float wind_strength=.30;
uniform float field_saturation=1.;
uniform float field_value=1.;
varying float height_ratio;
void vertex(){
 height_ratio=clamp(VERTEX.y/max(source_height,.12),0.,1.);
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float sway=(sin(p.x*.8+p.z*.45+TIME*1.7)*.032+sin(p.x*1.7-p.z*2.2+TIME*2.3)*.012)*wind_strength;
 VERTEX.x+=sway*height_ratio*height_ratio;VERTEX.z+=sway*.55*height_ratio*height_ratio;
}
void fragment(){
 vec4 pixel=texture(albedo_map,UV);
 ALPHA=use_alpha?pixel.a:1.;ALPHA_SCISSOR_THRESHOLD=use_alpha?alpha_cutoff:.25;
 vec3 base=pixel.rgb*source_tint.rgb*mix(vec3(.88),clamp(COLOR.rgb,vec3(.45),vec3(1.15)),.28);
 vec3 floor_color=vec3(.032,.033,.012);
 if(!OUTPUT_IS_SRGB)floor_color=pow(floor_color,vec3(2.2));
 base=max(base,floor_color);
 float gray=dot(base,vec3(.2126,.7152,.0722));
 base=mix(vec3(gray),base,field_saturation)*field_value;
 vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 NORMAL=normalize(mix(FRONT_FACING?NORMAL:-NORMAL,up,.22));
 if(use_normal){NORMAL_MAP=texture(normal_map,UV).rgb;NORMAL_MAP_DEPTH=.48;}
 ALBEDO=base*mix(.73,1.03,smoothstep(.01,.75,height_ratio));ROUGHNESS=.70;SPECULAR=.24;BACKLIGHT=ALBEDO*.20;AO=mix(.68,.97,height_ratio);AO_LIGHT_AFFECT=.25;
}
