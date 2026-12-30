shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D leaf_color:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaf_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float wind_strength=.85;
uniform float lod=0.;
uniform float wetness=0.;
varying float tip;
uniform sampler2D exact_coverage:filter_nearest,repeat_disable;
uniform vec2 coverage_corner;
uniform vec2 coverage_extent=vec2(80.);
uniform sampler2D physical_height_grid:filter_nearest,repeat_disable;
uniform vec2 height_corner;
uniform vec2 height_step;
uniform ivec2 height_dimensions;

varying float root_valid;
float physical_height(vec2 p){
 vec2 q=(p-height_corner)/height_step;
 ivec2 ij=clamp(ivec2(floor(q)),ivec2(0),height_dimensions-ivec2(2));
 vec2 f=clamp(q-vec2(ij),vec2(0.),vec2(1.));
 float a=texelFetch(physical_height_grid,ij,0).r;
 float b=texelFetch(physical_height_grid,ij+ivec2(1,0),0).r;
 float c=texelFetch(physical_height_grid,ij+ivec2(0,1),0).r;
 float d=texelFetch(physical_height_grid,ij+ivec2(1,1),0).r;
 return f.x+f.y<=1.?a+f.x*(b-a)+f.y*(c-a):d+(1.-f.x)*(c-d)+(1.-f.y)*(b-d);
}

void vertex(){
 tip=1.-UV.y;
 // True root world point, invariant across every vertex of same blade.
 vec3 root=(MODEL_MATRIX*vec4(UV2.x,0.,UV2.y,1.)).xyz;
 vec2 mask_uv=(root.xz-coverage_corner)/coverage_extent;
 vec2 hq=(root.xz-height_corner)/height_step;
 root_valid=0.;
 if(all(greaterThanEqual(mask_uv,vec2(0.)))&&all(lessThan(mask_uv,vec2(1.)))&&all(greaterThanEqual(hq,vec2(0.)))&&all(lessThanEqual(hq,vec2(height_dimensions-ivec2(1))))){
  ivec2 tex_size=textureSize(exact_coverage,0);
  vec2 rg=texelFetch(exact_coverage,ivec2(floor(mask_uv*vec2(tex_size))),0).rg;
  // R is exact source blade eligibility; G only thins tillers at the
  // approved grass/soil transition. Never grows outside source mask.
  root_valid=step(.5,rg.r)*step(fract(sin(dot(root.xz,vec2(12.9898,78.233)))*43758.5453),mix(.68,1.,smoothstep(.23,.80,rg.g)));
  // Exact physical A57 triangle interpolation, not shader-displaced colour.
  VERTEX.y+=(physical_height(root.xz)-root.y-.003)/max(.001,length(MODEL_MATRIX[1].xyz));
 }

 vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float sway=(sin(w.x*.93+w.z*.61+TIME*1.58)*.009+sin(w.x*2.8-w.z*1.7+TIME*2.3)*.004)*wind_strength;
 VERTEX.x+=sway*tip*tip;VERTEX.z+=sway*.45*tip*tip;
}
void fragment(){
 if(root_valid<.5)discard;
 vec3 raw=texture(leaf_color,UV).rgb;
 vec3 grass=vec3(.26,.355,.145);
 if(!OUTPUT_IS_SRGB){grass=pow(grass,vec3(2.2));}
 float vein=1.-smoothstep(.025,.14,abs(UV.x-.5));
 float leaf_side=mix(.96,1.03,smoothstep(0.,1.,UV.x));
 vec3 shade=mix(raw,grass,.54)*mix(vec3(.91),COLOR.rgb,.68);
 shade*=mix(.77,1.065,smoothstep(.03,.90,tip))*leaf_side*(1.+.07*vein);
 // Both sides represent actual opaque thin blades; orient normal towards the sky
 // before hemispheric blending to avoid the rejected A67 dark facing specks.
 vec3 up=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 vec3 n=dot(NORMAL,up)<0.?-NORMAL:NORMAL;
 NORMAL=normalize(mix(n,up,.61+lod*.12));
 NORMAL_MAP=texture(leaf_normal,UV).rgb;
 NORMAL_MAP_DEPTH=mix(.12,.05,lod*.5);
 ALBEDO=shade*mix(1.,.80,wetness);
 ROUGHNESS=mix(.83,.57,wetness);SPECULAR=.18;
 BACKLIGHT=shade*.17;AO=mix(.79,1.,tip);AO_LIGHT_AFFECT=.19;
}
