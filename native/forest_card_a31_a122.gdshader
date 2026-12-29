shader_type spatial;
render_mode cull_disabled,fog_disabled,diffuse_burley,specular_disabled;
uniform sampler2D canopy : source_color,filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(.90,.96,.85);
uniform vec3 mist : source_color = vec3(.47,.57,.53);
uniform float climate_light=1.;
uniform float baked_day_weight=1.;
uniform float weather_radiance_ratio=1.;
uniform float humidity=0.;
varying vec3 p_world;
void vertex(){VERTEX.y-=.045;p_world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec4 src=texture(canopy,UV);
    ALPHA=src.a;ALPHA_SCISSOR_THRESHOLD=.28;
    float meters=length(p_world-CAMERA_POSITION_WORLD);
    // Explicit bounded atmospheric extinction on alpha-masked photo
    // impostors; prevents Compatibility fog turning the canopy solid white.
    float extinction=1.-exp(-meters*mix(.0007,.0023,humidity));
    vec3 color=src.rgb*tint*climate_light;
    vec3 physical_color=mix(src.rgb*tint,mist,extinction*.76);
    float weather_gain=OUTPUT_IS_SRGB?pow(weather_radiance_ratio,1./2.2):weather_radiance_ratio; EMISSION=mix(color,mist*climate_light,extinction*.76)*baked_day_weight*weather_gain; ALBEDO=physical_color*(1.-baked_day_weight); ROUGHNESS=1.; SPECULAR=0.;
}
