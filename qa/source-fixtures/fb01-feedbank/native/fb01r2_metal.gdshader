shader_type spatial;
render_mode cull_disabled;
// Source CC0 PBR scan, directional UV. Geometry supplies macro ridges in LOD0;
// unresolved slopes travel in mipmapped normal + roughness response in coarser LOD.
uniform sampler2D diffuse_scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_scan : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_scan : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_scan : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_strength : hint_range(0.,1.)=0.;
uniform float rough_floor : hint_range(0.,1.)=.45;
void fragment(){
 ALBEDO=texture(diffuse_scan,UV).rgb;
 METALLIC=texture(metal_scan,UV).r;
 float source_rough=texture(rough_scan,UV).r;
 // Conservative screen-space specular anti-aliasing of unresolved surface normals.
 // Floors reflect chosen LOD approximation, not measured material roughness.
 vec3 dx=dFdx(NORMAL),dy=dFdy(NORMAL);
 float geometric_variance=clamp(.20*(dot(dx,dx)+dot(dy,dy)),0.,.25);
 float r=max(source_rough,rough_floor);
 ROUGHNESS=sqrt(clamp(r*r+geometric_variance,0.,1.));
 NORMAL_MAP=texture(normal_scan,UV).rgb;
 NORMAL_MAP_DEPTH=normal_strength;
 SPECULAR=.5;
}
