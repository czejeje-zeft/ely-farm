shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
void fragment(){
    ALBEDO=COLOR.rgb*vec3(0.68,0.76,0.67);
    ROUGHNESS=0.92;
    SPECULAR=0.12;
    EMISSION=ALBEDO*0.035;
}
void light(){
    float wrap=clamp((dot(NORMAL,LIGHT)+0.6)/1.6,0.0,1.0);
    DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*wrap*0.82;
}

