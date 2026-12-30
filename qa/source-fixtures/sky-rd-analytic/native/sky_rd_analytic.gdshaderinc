// A121R2 isolated background-display parity only. Godot 4.8 pinned source
// engine color-domain math, no fitted coefficients, no source texture edits.
// Inputs are final composed original sky COLOR. Do NOT call in cubemap,
// half-res, quarter-res, other sky pass, or unsupported render buffer.
// Exact source fixture uses Filmic white/exposure/brightness=1, BCS enabled
// contrast1.035 / saturation.93, opaque GL10bit and Mobile half-scale UNORM10.
vec3 legacy_decode(vec3 x){
 return x*(x*(x*.305306011+.682171111)+.012522878);
}
vec3 legacy_oetf(vec3 x){
 return max(vec3(1.055)*pow(max(x,vec3(0.)),vec3(1./2.4))-vec3(.055),vec3(0.));
}
vec3 exact_oetf(vec3 x){
 x=max(x,vec3(0.));
 return mix(vec3(1.055)*pow(x,vec3(1./2.4))-vec3(.055),12.92*x,lessThan(x,vec3(.0031308)));
}
vec3 inverse_exact_oetf(vec3 x){
 x=max(x,vec3(0.));
 return mix(pow((x+vec3(.055))/vec3(1.055),vec3(2.4)),x/12.92,lessThan(x,vec3(.04045)));
}
vec3 filmic_raw(vec3 x){
 return ((x*(.88*x+vec3(.06))+vec3(.002))/(x*(.88*x+vec3(.6))+vec3(.06)))-vec3(.01/.3);
}
vec3 normalized_filmic(vec3 x){
 return max(vec3(0.),filmic_raw(x)/filmic_raw(vec3(1.)));
}
vec3 inverse_filmic(vec3 y){
 vec3 v=y*filmic_raw(vec3(1.))+vec3(.01/.3);
 vec3 a=.88*(vec3(1.)-v);
 vec3 b=vec3(.06)-.6*v;
 vec3 c=vec3(.002)-.06*v;
 return max(vec3(0.),(-2.*c)/(b+sqrt(max(b*b-4.*a*c,vec3(0.)))));
}
vec3 exact_bcs_display(vec3 x){
 vec3 z=mix(vec3(.5),x,1.035);
 return clamp(mix(vec3(dot(z,vec3(1./3.))),z,.93),vec3(0.),vec3(1.));
}
vec3 legacy_display_rd(vec3 c){
 // Legacy opaque GL RGB10_A2 sRGB scene target, then its BCS/Filmic post.
 vec3 gl_buffer=floor(clamp(legacy_oetf(legacy_decode(max(c,vec3(0.)))),vec3(0.),vec3(1.))*1023.+vec3(.5))/1023.;
 vec3 target_pre_bcs=legacy_oetf(normalized_filmic(legacy_decode(gl_buffer)));
 vec3 target=exact_bcs_display(target_pre_bcs);
 // Inverse exact Mobile display OETF/Filmic, then choose representable
 // linear half-scale UNORM bins using the analytical GL target only.
 vec3 ideal=clamp(inverse_filmic(inverse_exact_oetf(target_pre_bcs))*.5*1023.,vec3(0.),vec3(1023.));
 vec3 lo=floor(ideal);
 vec3 hi=min(lo+vec3(1.),vec3(1023.));
 vec3 lo_code=exact_oetf(normalized_filmic(lo*2./1023.));
 vec3 hi_code=exact_oetf(normalized_filmic(hi*2./1023.));
 vec3 best=lo;float best_max=1e5;float best_l1=1e5;
 // Tie order exactly lexicographic (R,G,B), low first as offline model.
 for(int i=0;i<8;i++){
  vec3 bits=vec3(float((i>>2)&1),float((i>>1)&1),float(i&1));
  vec3 candidate=exact_bcs_display(mix(lo_code,hi_code,bits));
  vec3 d=abs(candidate-target);float mx=max(d.r,max(d.g,d.b));float l1=d.r+d.g+d.b;
  if(mx<best_max||(mx==best_max&&l1<best_l1)){best=mix(lo,hi,bits);best_max=mx;best_l1=l1;}
 }
 // Interior of the selected native UNORM bin avoids truncation boundary.
 return min(best+vec3(.5),vec3(1023.))*2./1023.;
}
