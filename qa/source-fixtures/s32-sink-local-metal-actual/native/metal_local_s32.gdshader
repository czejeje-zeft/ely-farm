shader_type spatial;
render_mode cull_back, ambient_light_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D actual_local_radiance : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 metal_base : source_color=vec4(.57,.59,.60,1.0);
uniform float metal_fraction : hint_range(0,1)=.96;
uniform float roughness_value : hint_range(0.05,1)=.32;
const float PI_LOCAL=3.141592653589793;
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 v=normalize(VIEW);
 vec3 r=normalize((INV_VIEW_MATRIX*vec4(reflect(-v,n),0.0)).xyz);
 float u=atan(r.z,r.x)/(2.0*PI_LOCAL)+0.5;
 float vv=clamp(acos(clamp(r.y,-1.0,1.0))/PI_LOCAL,0.001953125,0.998046875);
 // Same actual local directional capture, LDR bounded approximation;
 // roughness-dependent mip prevents a perfect chrome mirror.
 vec3 local=textureLod(actual_local_radiance,vec2(u,vv),roughness_value*6.0).rgb;
 vec3 f0=mix(vec3(0.04),metal_base.rgb,metal_fraction);
 vec3 f=f0+(vec3(1.0)-f0)*pow(1.0-clamp(dot(v,n),0.0,1.0),5.0);
 ALBEDO=metal_base.rgb;
 METALLIC=metal_fraction;
 ROUGHNESS=roughness_value;
 SPECULAR=.5;
 // Rendering engine ambient/radiance map contribution is disabled ONLY
 // for these imported metal surfaces. Direct light remains. This term is
 // reflected captured light, not an extra scene light or bloom multiplier.
 EMISSION=local*f;
}
