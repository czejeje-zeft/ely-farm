shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float wind_strength=1.0;
uniform float climate_light=1.0;
uniform sampler2D shade_map : filter_linear_mipmap;
varying vec2 world_uv;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    world_uv=clamp((p.xz+vec2(200.0,125.0))/vec2(400.0,250.0),vec2(0.0),vec2(1.0));
    float wind=sin(p.x*.75+p.z*.53+TIME*1.8)*.011;
    VERTEX.x+=wind*wind_strength*UV.y*UV.y;
}
void fragment(){
    vec3 root=vec3(.19,.245,.09);
    vec3 tip=vec3(.33,.388,.16);
    if(!OUTPUT_IS_SRGB){root=pow(root,vec3(2.2));tip=pow(tip,vec3(2.2));}
    float shade=texture(shade_map,world_uv).r;
    ALBEDO=climate_light*mix(root,tip,sqrt(clamp(UV.y,0.0,1.0)))*UV.x*(1.0-shade*.45);
}
