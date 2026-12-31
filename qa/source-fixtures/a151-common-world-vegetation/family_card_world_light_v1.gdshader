shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx,alpha_to_coverage;
uniform sampler2D reflectance : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D view_relative_normal : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D physical_roughness : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D material_weights : filter_linear_mipmap_anisotropic,repeat_disable;
uniform float source_angle=0.;
// Explicit BRDF values from the source/accepted near material audit, order bark, leaf, branch.
// Source dielectric defaults and branch KHR IOR1.45/specularFactor .41.
// Adapter must refuse if source-owner or audited expected near values differ.
uniform vec3 source_f0=vec3(.04,.04,.0138317);
// Effective class BRDF supplied only by shared VegetationLightingPolicy, world_light_v1.
uniform vec3 effective_f0=vec3(.04,.04,.0138317);
uniform vec3 roughness_scale=vec3(1.);
uniform vec3 leaf_backlight:source_color=vec3(0.12,0.20,0.09);
uniform float alpha_cut=.34;
uniform float alpha_edge=.20;
// Model-space normal is encoded before camera-facing rotation; preserve actual owner yaw.
varying flat vec3 object_x;
varying flat vec3 object_y;
varying flat vec3 object_z;
vec3 decode_oct(vec2 e){
 vec2 f=e*2.-1.;
 vec3 n=vec3(f,1.-abs(f.x)-abs(f.y));
 float t=max(-n.z,0.);
 n.xy+=mix(vec2(t),vec2(-t),greaterThanEqual(n.xy,vec2(0.)));
 return normalize(n);
}
void vertex(){
 object_x=normalize(MODEL_MATRIX[0].xyz);
 object_y=normalize(MODEL_MATRIX[1].xyz);
 object_z=normalize(MODEL_MATRIX[2].xyz);
 // Byte-for-byte spatial orientation formula from A122; only the lighting method changes.
 vec3 up=vec3(0.,1.,0.);
 vec3 side=normalize(cross(up,INV_VIEW_MATRIX[2].xyz));
 vec3 facing=normalize(cross(side,up));
 mat4 oriented=mat4(vec4(side*length(MODEL_MATRIX[0].xyz),0.),vec4(up*length(MODEL_MATRIX[1].xyz),0.),vec4(facing*length(MODEL_MATRIX[2].xyz),0.),MODEL_MATRIX[3]);
 MODELVIEW_MATRIX=VIEW_MATRIX*oriented;
 MODELVIEW_NORMAL_MATRIX=mat3(VIEW_MATRIX)*mat3(side,up,facing);
}
void fragment(){
 vec4 alb=texture(reflectance,UV);
 vec2 nr=texture(view_relative_normal,UV).rg;
 vec2 lb=texture(material_weights,UV).rg;
 float l=lb.r;
 float b=lb.g;
 vec3 w=vec3(max(1.-l-b,0.),l,b);
 w/=max(dot(w,vec3(1.)),.00001);
 vec3 n=decode_oct(nr);
 float c=cos(source_angle),s=sin(source_angle);
 n=vec3(c*n.x+s*n.z,n.y,-s*n.x+c*n.z);
 // NOR returns the existing physical perspective-normal in source tree object coordinates, not billboard-facing normal.
 NORMAL=normalize(mat3(VIEW_MATRIX)*(object_x*n.x+object_y*n.y+object_z*n.z));
 ALBEDO=alb.rgb;
 METALLIC=0.;
 ROUGHNESS=clamp(texture(physical_roughness,UV).r*dot(w,roughness_scale),0.,1.);
 // Both Godot GL and RD compute dielectric F0=.16*SPECULAR^2. Blend F0, not the square-root control.
 SPECULAR=sqrt(clamp(dot(w,effective_f0)/.16,0.,1.));
 BACKLIGHT=leaf_backlight*w.y;
 ALPHA=alb.a;
 ALPHA_SCISSOR_THRESHOLD=alpha_cut;
 ALPHA_ANTIALIASING_EDGE=alpha_edge;
 ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(reflectance,0));
 // Deliberately no EMISSION output or baked climate gain.
}
