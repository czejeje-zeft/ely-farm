shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
// Subpixel averaging of insect mesh avoids solid white and distant moire.
varying vec3 wp;
varying vec3 wn;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;wn=MODEL_NORMAL_MATRIX*NORMAL;}
void fragment(){
 vec2 uv=(abs(normalize(wn).x)>.5?wp.zy:wp.xy)*310.0;
 vec2 edge=abs(fract(uv-.5)-.5);vec2 sw=fwidth(uv);
 vec2 a=1.0-smoothstep(vec2(.055),vec2(.055)+sw,edge);
 float m=max(a.x,a.y);
 float avg=clamp(max(sw.x,sw.y)*.9,0.0,1.0);
 ALBEDO=vec3(.33,.39,.32);ROUGHNESS=.9;ALPHA=mix(m*.67,.20,avg);
}
