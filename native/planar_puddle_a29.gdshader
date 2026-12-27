shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
uniform sampler2D reflected_view:filter_linear,repeat_disable;
uniform float wetness:hint_range(0.,1.)=0.;
uniform vec3 water_tint:source_color=vec3(.23,.19,.14);
uniform float ripple_strength:hint_range(0.,1.)=.35;
uniform float distortion=0.0012;
varying vec2 puddle_uv;
varying vec3 world_pos;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),f.x),f.y);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;puddle_uv=UV;}
void fragment(){
 vec2 q=(puddle_uv-vec2(.5))*2.;float r=length(q);
 float edge=.79+(noise2(q*3.)-.5)*.31+(noise2(q*8.)-.5)*.10;
 float expand=mix(.62,1.06,smoothstep(.35,.95,wetness));
 float mask=1.-smoothstep(edge*expand-.055,edge*expand+.035,r);
 float body=smoothstep(.25,.68,wetness);if(mask*body<.007)discard;
 vec2 ripple=vec2(sin(world_pos.x*48.+TIME*7.)+sin(world_pos.z*39.-TIME*5.),cos(world_pos.x*31.-TIME*6.)+cos(world_pos.z*41.+TIME*5.));
 float fresnel=pow(1.-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.,1.),5.);
 vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+ripple*distortion*ripple_strength;
 vec3 real_reflection=texture(reflected_view,clamp(uv,vec2(.001),vec2(.999))).rgb;
 ALBEDO=mix(water_tint*.72,real_reflection,.30+.62*fresnel);
 ALPHA=mask*body*(.46+.50*fresnel);
}
