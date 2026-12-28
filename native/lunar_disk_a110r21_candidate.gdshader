shader_type spatial;
render_mode unshaded,skip_vertex_transform,cull_disabled,depth_draw_never,blend_mix,fog_disabled,shadows_disabled;
uniform sampler2D lunar_albedo : source_color,filter_linear;
uniform vec3 moon_direction=vec3(0.,-1.,0.);
uniform vec3 moon_north=vec3(0.,0.,-1.);
uniform vec3 solar_direction=vec3(0.,1.,0.);
uniform float moon_radius=.00465;
uniform float moon_visibility=0.;
uniform float daylight=0.;
uniform float sky_distance=450.;
void vertex(){
 vec3 md=normalize(moon_direction);
 vec3 mn=normalize(moon_north-md*dot(moon_north,md));
 vec3 mr=normalize(cross(md,mn));
 // View-relative geometry at the actual angular size, without dependence on
 // player camera translation. Regular depth testing against terrain/buildings.
 vec3 relative_world=md*sky_distance+(mr*VERTEX.x+mn*VERTEX.y)*2.*tan(moon_radius)*sky_distance;
 VERTEX=(VIEW_MATRIX*vec4(relative_world,0.)).xyz;
}
void fragment(){
 vec3 md=normalize(moon_direction);
 vec3 mn=normalize(moon_north-md*dot(moon_north,md));
 vec3 mr=normalize(cross(md,mn));
 vec2 xy=vec2(UV.x*2.-1.,1.-UV.y*2.);
 float rr=dot(xy,xy);
 if(rr>1.02)discard;
 float f=sqrt(max(0.,1.-rr));
 vec3 normal=normalize(mr*xy.x+mn*xy.y-md*f);
 vec3 actual_ray=normalize(md+(mr*xy.x+mn*xy.y)*tan(moon_radius));
 float above=smoothstep(-.00015,.00015,actual_ray.y);
 float incidence=max(dot(normal,normalize(solar_direction)),0.);
 vec2 atlas=vec2(.5+atan(xy.x,f)/6.2831853,.5-asin(clamp(xy.y,-1.,1.))/3.14159265);
 vec3 surface=texture(lunar_albedo,atlas).rgb;
 // Calibrated source map p99 219/255, R2 full disk was 100% clipped.
 // Keep photographic maria/crater contrast within display headroom.
 // The dark terminator is transparent against actual sky: no black disk.
 ALBEDO=surface*pow(incidence,.32)*mix(.95,1.05,daylight);
 ALPHA=moon_visibility*(1.-smoothstep(.96,1.02,rr))*smoothstep(0.,.035,incidence)*above;
}
