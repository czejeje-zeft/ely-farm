shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform sampler2D environment_panorama : source_color, filter_linear_mipmap, repeat_enable;
void fragment(){
    // Direction-only sky reflection is an honest inexpensive fallback,
    // not planar or screen-space reflection. Alpha transmits the actual
    // visible interior geometry in the current native scene.
    vec3 n=normalize(NORMAL);
    vec3 r=reflect(-normalize(VIEW),n);
    vec3 wr=normalize((INV_VIEW_MATRIX*vec4(r,0.0)).xyz);
    vec2 uv=vec2(atan(wr.x,-wr.z)/TAU+.5,acos(clamp(wr.y,-1.0,1.0))/PI);
    vec3 reflected=texture(environment_panorama,uv).rgb;
    reflected=reflected/(vec3(1.0)+reflected);
    float fresnel=.04+.96*pow(1.0-clamp(dot(n,normalize(VIEW)),0.0,1.0),5.0);
    ALBEDO=mix(vec3(.055,.091,.083),reflected,clamp(.24+fresnel*.65,0.0,1.0));
    ALPHA=clamp(.12+fresnel*.64,.13,.76);
}
