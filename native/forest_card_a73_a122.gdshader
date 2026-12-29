shader_type spatial;
render_mode cull_disabled,fog_disabled,diffuse_burley,specular_disabled;
uniform sampler2D card0:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D card1:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D card2:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D card3:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool directional=false;
uniform vec3 tint:source_color=vec3(.92,.98,.89);
uniform vec3 mist:source_color=vec3(.47,.57,.53);
uniform float climate_light=1.;
uniform float baked_day_weight=1.;
uniform float weather_radiance_ratio=1.;
uniform float humidity=0.;
varying vec3 p_world;
varying flat float source_view;
varying flat float site_tone;
void vertex(){
 // Preserve the legacy photo-plane bottom-edge correction. A26 cards are
 // native renders centred on their measured root and need no offset.
 if(!directional)VERTEX.y-=.045;
 vec3 center=MODEL_MATRIX[3].xyz;
 site_tone=directional?(.92+.16*fract(sin(dot(center.xz,vec2(.017,.039)))*13758.54)):1.;
 vec3 to_eye=CAMERA_POSITION_WORLD-center;to_eye.y=0.;
 float eye_len=max(length(to_eye),.0001);
 vec3 face=to_eye/eye_len;
 if(eye_len<.01)face=vec3(0.,0.,1.);
 vec3 right=normalize(cross(vec3(0.,1.,0.),face));
 vec3 base_x=MODEL_MATRIX[0].xyz;
 vec3 base_z=MODEL_MATRIX[2].xyz;
 float angle=atan(dot(face,normalize(base_x)),dot(face,normalize(base_z)));
 source_view=mod(floor(angle/1.5707963+.5)+4.,4.);
 // Exact same root centre and scale, one facing quad rather than crossed planes.
 mat4 facing=mat4(vec4(right*length(base_x),0.),vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.),vec4(face,0.),vec4(center,1.));
 p_world=(facing*vec4(VERTEX,1.)).xyz;
 MODELVIEW_MATRIX=VIEW_MATRIX*facing;
}
void fragment(){
 vec4 src;
 if(!directional||source_view<.5)src=texture(card0,UV);
 else if(source_view<1.5)src=texture(card1,UV);
 else if(source_view<2.5)src=texture(card2,UV);
 else src=texture(card3,UV);
 ALPHA=src.a;ALPHA_SCISSOR_THRESHOLD=directional?.34:.28;
 float meters=length(p_world-CAMERA_POSITION_WORLD);
 float extinction=1.-exp(-meters*mix(.0007,.0023,humidity));
 vec3 col=src.rgb*tint*climate_light*site_tone;
 vec3 physical_color=mix(src.rgb*tint*site_tone,mist,extinction*.76);
 float weather_gain=OUTPUT_IS_SRGB?pow(weather_radiance_ratio,1./2.2):weather_radiance_ratio; EMISSION=mix(col,mist*climate_light,extinction*.76)*baked_day_weight*weather_gain; ALBEDO=physical_color*(1.-baked_day_weight); ROUGHNESS=1.; SPECULAR=0.;
}
