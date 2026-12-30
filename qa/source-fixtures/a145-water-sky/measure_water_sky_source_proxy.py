"""Numerical source HDR readback proxy only, not Godot screen colors/render.
Input: actual previously imported RGBF HDR exports: uint32 width,height; RGB32F.
No copied textures in this source archive."""
import argparse,hashlib,json,pathlib,struct
import numpy as np
NAMES={"medium":"kloppenheim_03_puresky.hdr","cloudy":"overcast_soil_puresky.hdr","clear":"qwantani_noon_diffuse_repaired.hdr","sparse":"kloofendal_48d_partly_cloudy_puresky.hdr"}
L=np.array([.2126,.7152,.0722])
def sud(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return a*(1-t)+b*t
def sample(im,u,v):
 h,w=im.shape[:2];x=(u%1.)*w-.5;y=np.clip(v,0,1)*h-.5
 x0=int(np.floor(x));y0=int(np.floor(y));tx=x-x0;ty=y-y0
 return mix(mix(im[np.clip(y0,0,h-1),x0%w],im[np.clip(y0,0,h-1),(x0+1)%w],tx),mix(im[np.clip(y0+1,0,h-1),x0%w],im[np.clip(y0+1,0,h-1),(x0+1)%w],tx),ty)
def angular(u,v,peak):
 a=v*np.pi;b=peak[1]*np.pi;du=(u-peak[0]+.5)%1-.5
 return np.arccos(np.clip(np.cos(a)*np.cos(b)+np.sin(a)*np.sin(b)*np.cos(du*2*np.pi),-1,1))
def run(root,out):
 images={};rows={}
 for key,name in NAMES.items():
  p=root/(name+".rgbf");b=p.read_bytes();w,h=struct.unpack_from("<II",b);assert (w,h)==(2048,1024) and len(b)==8+w*h*12
  im=np.frombuffer(b,dtype="<f4",offset=8).reshape(h,w,3);assert np.isfinite(im).all() and np.min(im)>=0
  # Simple box LOD 1 proxy, not necessarily native GPU imported mip algorithm.
  images[key]=im.reshape(h//2,2,w//2,2,3).mean((1,3))
  actual=list((root/"assets").rglob(name));assert len(actual)==1
  rows[key]={"rgbf_readback_sha256":hashlib.sha256(b).hexdigest(),"source_hdr_sha256":hashlib.sha256(actual[0].read_bytes()).hexdigest(),"source_hdr_path":str(actual[0].relative_to(root)),"native_import_size":[w,h]}
 def donor(kind,u,v,anchor=.6,drift=0.):
  im=images[kind]
  if kind=="cloudy":return sample(im,(u+drift)%1,v)
  a={"clear":.600341796875,"sparse":.594970703125,"medium":.6002197}[kind];q=(u+a-anchor+drift)%1
  x=sample(im,q,v)
  if kind=="clear":return x*1.9475802
  if kind=="sparse":
   t=1-sud(np.radians(7),np.radians(18),angular(q,v,(.594970703125,.23388671875)))
   return mix(x,sample(im,(q+.1201171875)%1,v),t)
  t=1-sud(np.radians(5),np.radians(14),angular(q,v,(.6002197,.1740723)))
  return mix(x,x*min(1,1.51/max(.001,float(x@L))),t)
 def reflect(dir,cloud,day,rain,ratio):
  y=max(0.,dir[1]);u=np.arctan2(dir[0],-dir[2])/(2*np.pi)%1;v=np.arccos(y)/np.pi
  night=np.array([.014,.025,.050])*(.6+y*.7)
  if day<=1e-5:return night/(1+night)*.75
  if cloud<.135:day_rgb=mix(donor("clear",u,v),donor("sparse",u,v),sud(0,.135,cloud))
  elif cloud<.65:day_rgb=mix(donor("sparse",u,v),donor("medium",u,v),sud(.135,.65,cloud))
  else:day_rgb=mix(donor("medium",u,v),donor("cloudy",u,v),sud(.65,.975,cloud))
  day_rgb*=mix(1,np.sqrt(np.clip(ratio,.04,1.15)),.5)*mix(.78,.62,rain)
  day_rgb=mix(np.array([.31,.40,.43]),day_rgb,sud(.015,.18,y))
  sky=mix(night,day_rgb,day)
  # Direct solar disk/twilight disabled in this proxy; use actual source HDR
  # and simple weather anchors to isolate day/night source luminance mismatch.
  return sky/(1+sky)*.75
 samples={};tint=np.array([61,88,77])/255.;base=tint*(.71+.5*.10)
 for angle,cosine in [("grazing",.15),("mid",.50),("top",.92)]:
  before=[];after={k:[] for k in ["clear_anchor","overcast_anchor","night_anchor"]}
  f=.025+.975*(1-cosine)**5
  reflect_old=np.clip(f*.96+.09,0,1);reflect_new=.0204+.9796*(1-cosine)**5
  for az in np.linspace(0,2*np.pi,48,endpoint=False):
   d=np.array([np.sin(az)*np.sqrt(1-cosine*cosine),cosine,-np.cos(az)*np.sqrt(1-cosine*cosine)])
   old_u=(np.arctan2(d[0],d[2])/(2*np.pi)+.5)%1;v=np.arccos(cosine)/np.pi
   sky=sample(images["medium"],old_u,v);sky=sky/(1+sky)*.75
   before.append(float(mix(base,sky,reflect_old)@L))
   for name,(cloud,day,rain,ratio) in {"clear_anchor":(.135,1.,0.,1.),"overcast_anchor":(.975,1.,0.,.55),"night_anchor":(.98,0.,0.,1.)}.items():
    body=mix(.035,1.,day)*mix(1.,.78,cloud)*mix(1.,.88,rain)
    out_rgb=mix(base*body,reflect(d,cloud,day,rain,ratio),reflect_new)
    after[name].append(float(out_rgb@L))
  a={k:{"median":float(np.median(v)),"min":float(min(v)),"max":float(max(v))} for k,v in after.items()}
  samples[angle]={"old_fixed_daytime_median_source_luma":float(np.median(before)),"new_source_proxy_luma":a,"night_to_original_ratio":a["night_anchor"]["median"]/float(np.median(before)),"old_reflection_weight":float(reflect_old),"new_reflection_weight":float(reflect_new)}
  assert samples[angle]["night_to_original_ratio"]<.2 and a["night_anchor"]["median"]<a["clear_anchor"]["median"]
 # Shader source mapping verified analytically at cardinal headings.
 result={"scope":"actual HDR imported image source arithmetic proxy, no native game pixels or visual acceptance","assets":rows,"angles":samples,"exact_new_coordinate_cardinals":[["-z",0],["+x",.25],["+z",.5],["-x",.75]],"old_coordinate_cardinals":[["-z",0],["+x",.75],["+z",.5],["-x",.25]],"actual_solar_disk_disabled_in_proxy":True,"lod_box_proxy":True,"color_space_display_unverified":True}
 out.write_text(json.dumps(result,indent=2)+"\n")
 print("A145_ACTUAL_DONOR_SOURCE_ARITHMETIC_PROXY_PASS",json.dumps(samples))
if __name__=="__main__":
 p=argparse.ArgumentParser();p.add_argument("--readbacks",type=pathlib.Path,required=True);p.add_argument("--out",type=pathlib.Path,required=True)
 a=p.parse_args();run(a.readbacks,a.out)
