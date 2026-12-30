shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D leaf_color:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaf_unhinted:filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec2 sample_uv=vec2(.5,.5);
uniform float mip=0.;
uniform int mode=0;
void fragment(){
 vec3 raw=textureLod(leaf_color,sample_uv,mip).rgb;
 vec3 a74=vec3(.26,.355,.145);
 vec3 a67=vec3(.26,.38,.16);
 if(!OUTPUT_IS_SRGB){a74=pow(a74,vec3(2.2));a67=pow(a67,vec3(2.2));}
 float tip=1.-sample_uv.y;
 float vein=1.-smoothstep(.025,.14,abs(sample_uv.x-.5));
 float leaf_side=mix(.96,1.03,smoothstep(0.,1.,sample_uv.x));
 vec3 shade=mix(raw,a74,.54)*mix(vec3(.91),COLOR.rgb,.68);
 shade*=mix(.77,1.065,smoothstep(.03,.90,tip))*leaf_side*(1.+.07*vein);
 vec3 color=mix(raw*1.02,a67,.27)*mix(vec3(.91),COLOR.rgb,.67);
 color*=mix(.49,1.07,smoothstep(.03,.92,tip));
 if(mode==0)ALBEDO=OUTPUT_IS_SRGB?vec3(1.,0.,0.):vec3(0.,1.,0.);
 else if(mode==1)ALBEDO=a74;
 else if(mode==2)ALBEDO=raw;
 else if(mode==3)ALBEDO=textureLod(leaf_unhinted,sample_uv,mip).rgb;
 else if(mode==4)ALBEDO=shade;
 else if(mode==5)ALBEDO=color;
 else if(mode==6)ALBEDO=COLOR.rgb;
 else {vec3 v=vec3(.50);if(!OUTPUT_IS_SRGB)v=pow(v,vec3(2.2));ALBEDO=v;}
}
