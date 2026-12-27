shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D canopy : source_color,filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(.90,.96,.85);
uniform vec3 mist : source_color = vec3(.47,.57,.53);
uniform float climate_light=1.;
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
    ALBEDO=mix(color,mist*climate_light,extinction*.76);
}
