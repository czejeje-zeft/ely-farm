shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled,alpha_to_coverage;
uniform sampler2D canopy:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 source_tint:source_color=vec4(1.);
uniform float baked_day_weight=1.;
uniform float weather_radiance_ratio=1.;
uniform float legacy_day_light=1.;
uniform float alpha_cut=.34;
uniform float alpha_edge=.20;
uniform bool use_instance_color=false;
void vertex(){
 // Native fixed-Y camera-facing billboard, preserve exact instance x/y scale
 // and center, including the existing exterior belt Transform3D.
 vec3 up=vec3(0.,1.,0.);
 vec3 side=normalize(cross(up,INV_VIEW_MATRIX[2].xyz));
 vec3 facing=normalize(cross(side,up));
 mat4 oriented=mat4(vec4(side*length(MODEL_MATRIX[0].xyz),0.),vec4(up*length(MODEL_MATRIX[1].xyz),0.),vec4(facing*length(MODEL_MATRIX[2].xyz),0.),MODEL_MATRIX[3]);
 MODELVIEW_MATRIX=VIEW_MATRIX*oriented;
 MODELVIEW_NORMAL_MATRIX=mat3(VIEW_MATRIX)*mat3(side,up,facing);
}
void fragment(){
 vec4 tex=texture(canopy,UV);
 vec3 rgb=tex.rgb*source_tint.rgb*(use_instance_color?COLOR.rgb:vec3(1.));
 ALPHA=tex.a*source_tint.a*(use_instance_color?COLOR.a:1.);
 ALPHA_SCISSOR_THRESHOLD=alpha_cut;
 ALPHA_ANTIALIASING_EDGE=alpha_edge;
 ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(canopy,0));
 // Day source is baked, so do not double-light it. Night emission is zero.
 // Actual scene ambient/mapped directional moon illuminate the same atlas.
 float weather_gain=OUTPUT_IS_SRGB?pow(weather_radiance_ratio,1./2.2):weather_radiance_ratio;
 EMISSION=rgb*legacy_day_light*baked_day_weight*weather_gain;
 ALBEDO=rgb*(1.-baked_day_weight);
 ROUGHNESS=1.;SPECULAR=0.;
}
