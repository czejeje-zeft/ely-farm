shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D blade_atlas : source_color, filter_linear_mipmap;
uniform float blade_height=0.15;
uniform float wind_strength=1.0;
uniform float climate_light=1.0;
uniform sampler2D shade_map : filter_linear_mipmap;
varying vec2 world_uv;
varying float height_fraction;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    height_fraction=clamp(VERTEX.y/blade_height,0.0,1.0);
    world_uv=clamp((p.xz+vec2(200.0,125.0))/vec2(400.0,250.0),vec2(0.0),vec2(1.0));
    float sw=sin(p.x*.83+p.z*.49+TIME*1.65)*.010+sin(p.x*.36-p.z*.64+TIME*2.3)*.005;
    VERTEX.x += sw*wind_strength*height_fraction*height_fraction;
    VERTEX.z += sw*.45*wind_strength*height_fraction*height_fraction;
}
void fragment(){
    vec4 tex=texture(blade_atlas,UV);
    ALPHA=tex.a;
    ALPHA_SCISSOR_THRESHOLD=.34;
    vec3 base=vec3(.25,.31,.13);
    if(!OUTPUT_IS_SRGB){base=pow(base,vec3(2.2));}
    vec3 leaf=mix(base,tex.rgb*vec3(1.13,1.20,1.10),.48);
    ALBEDO=leaf*climate_light*mix(.76,1.12,sqrt(height_fraction))*(1.0-texture(shade_map,world_uv).r*.53);
}
