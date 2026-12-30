shader_type spatial;
render_mode ambient_light_disabled, diffuse_lambert, specular_disabled, cull_disabled;
varying float receiver_x;
const float TAU_LOCAL=6.283185307179586;
void vertex(){receiver_x=VERTEX.x;}
void fragment(){ALBEDO=vec3(1.0);ROUGHNESS=1.0;SPECULAR=0.0;}
void light(){
 // Each actual loop iteration contributes only to its own physical-bearing
 // signature band. No raw RGB code that changes with renderer transfer.
 // Positive range/cone/shadow attenuation is required for visible signature.
 vec3 dir=normalize((INV_VIEW_MATRIX*vec4(LIGHT,0.0)).xyz);
 float theta=atan(dir.z,dir.x);
 int signature=int(floor((theta+TAU_LOCAL+TAU_LOCAL/18.0)/(TAU_LOCAL/9.0)))%9;
 int band=int(clamp(floor((receiver_x+0.45)*10.0),0.0,8.0));
 if(!LIGHT_IS_DIRECTIONAL && signature==band && ATTENUATION>0.0001 && length(LIGHT_COLOR)>0.0001){
  DIFFUSE_LIGHT+=vec3(0.18);
 }
}
