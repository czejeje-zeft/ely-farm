"""R2 only. Exact R1 geometry/role bytes, neutral-luminance source color + blend-only height normalization."""
import argparse,hashlib,json,pathlib,numpy as np
from PIL import Image
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main(root,world_path=None):
 root=pathlib.Path(root);old=root/'a139-pilot';out=root/'a139-pilot-r2';r1=json.loads((old/'receipt.json').read_text());src=json.loads((root/'source-stage-receipt.json').read_text())
 assert r1['source_stage_sha256']==sha(root/'source-stage-receipt.json') and r1['candidate_not_equivalent']
 for n,h in r1['outputs'].items():assert sha(old/n)==h,n
 for n,h in r1['source_raw_sha256'].items():assert sha(root/n)==h,n
 world=json.loads(pathlib.Path(world_path).read_text()) if world_path else None
 if world:
  assert world['actual_world'] and not world['fixture_not_world'] and r1['world_source_receipt_sha256']==sha(pathlib.Path(world_path)), 'exact actual world-specific R1 mandatory'
  assert world['tile_world']==[-92,-109,38,50] and world.get('protected_a57_world_rect')
 out.mkdir(exist_ok=False);used={};ranges={}
 # A125 source saturation is measured too strong in R1. Preserve linear-light
 # luminance, reduce chroma by .18. Do not globally dim/tint this material.
 for key in ['grass','earth','road']:
  a=np.asarray(Image.open(old/(key+'-albedo-height.png')).convert('RGBA')).copy()
  h=a[:,:,3].astype(np.float32)/255;p10,p50,p90=np.percentile(h,[10,50,90])
  a[:,:,3]=np.rint(np.clip(.5+.2*(h-p50)/max(p90-p10,1e-6),.35,.65)*255).astype(np.uint8)
  ranges[key]=[float(p10),float(p50),float(p90)]
  if key=='grass':
   srgb=a[:,:,:3].astype(np.float32)/255
   lin=np.where(srgb<=.04045,srgb/12.92,((srgb+.055)/1.055)**2.4)
   lum=np.sum(lin*np.array([.2126,.7152,.0722],np.float32),axis=2,keepdims=True)
   lin=.82*lin+.18*lum
   a[:,:,:3]=np.rint(np.clip(np.where(lin<=.0031308,12.92*lin,1.055*lin**(1/2.4)-.055),0,1)*255).astype(np.uint8)
  Image.fromarray(a).save(out/(key+'-albedo-height.png'))
 def source(role,default):
  n=world['roles'][role]['path'] if world else default
  p=root/n;h=sha(p);assert h==src['source_stage'][n]['raw_sha256'],n
  if world:assert h==world['roles'][role]['raw_sha256'],role
  used[n]=h;return Image.open(p).copy()
 macro=source('ground_macro','assets/generated/world/ground-real.jpg').convert('RGB')
 shade=source('shade_map','assets/generated/world/canopy-shade.png').convert('L')
 contact=source('contact_map','assets/generated/world/ground-contact.png').convert('L')
 strength=float(world['contact_strength']) if world else .3
 def sample(im,u,v,rep=False):
  w,h=im.size;x=u*w-.5;y=v*h-.5;i,j=int(np.floor(x)),int(np.floor(y));fx,fy=x-i,y-j
  def px(a,b):
   q=im.getpixel((a%w,b%h) if rep else (max(0,min(w-1,a)),max(0,min(h-1,b))))
   return np.array(q if isinstance(q,tuple) else (q,),dtype=float)/255
  return (px(i,j)*(1-fx)+px(i+1,j)*fx)*(1-fy)+(px(i,j+1)*(1-fx)+px(i+1,j+1)*fx)*fy
 dry=np.full((256,256,4),255,dtype=np.uint8);dry[:,:,3]=128
 neutral=dry.copy();wet=dry.copy();codes=np.frombuffer((old/'control.rf').read_bytes(),dtype='<u4').reshape(256,256)
 rough=[Image.open(old/(k+'-normal-roughness.png')).getchannel('A') for k in ['grass','earth','road']]
 scale=[.7142857,1/2.3,.5];witness=.7;clipped=0;minfactor=1.;maxfactor=0.
 for j in range(256):
  for i in range(256):
   x,z=-128+.5*i,-128+.5*j;u,v=(x+200)/400,(z+125)/250;code=int(codes[j,i]);a=(code>>27)&31;b=(code>>22)&31;f=((code>>14)&255)/255
   assert a<=2 and b<=2
   if a==2:factor=1.
   else:
    m=sample(macro,u,v);s=float(sample(shade,u,v)[0]);c=float(sample(contact,u,v)[0]);broad=np.clip(np.dot(m,[.2126,.7152,.0722])/.15,.78,1.12)
    factor=float(broad*(1-s*.46)*(1-c*strength))
    clipped+=factor>1
   factor=float(np.clip(factor,0,1));minfactor=min(minfactor,factor);maxfactor=max(maxfactor,factor)
   ra=float(sample(rough[a],x*scale[a],z*scale[a],True)[0]);rb=float(sample(rough[b],x*scale[b],z*scale[b],True)[0]);r=ra*(1-f)+rb*f
   target=(1-witness)*r+witness*max(.33,r*.54)
   dry[j,i,:3]=round(factor*255)
   wet[j,i,:3]=round(factor*(1-.28*witness)*255);wet[j,i,3]=round(np.clip((1-(r-target))/2,0,1)*255)
 for n,img in [('color-neutral.rgba',neutral),('color-dry.rgba',dry),('color-wet.rgba',wet)]: (out/n).write_bytes(img.tobytes())
 rec={'candidate_not_equivalent':True,'r1_receipt_sha256':sha(old/'receipt.json'),'r1_height_sha256':sha(old/'height.rf'),'r1_control_sha256':sha(old/'control.rf'),'r1_geometry_unchanged':True,'source_raw_sha256':used,'blend_only_height_alpha_normalized':True,'height_alpha_percentiles':ranges,'grass_linear_luminance_desaturation':.18,'blend_sharpness':.12,'macro_variation_enabled':False,'source_contact_strength':strength,'wetness_witness':witness,'dry_alpha_quantized_128':True,'broad_color_clipped_samples':int(clipped),'source_colormap_factor_range':[minfactor,maxfactor],'world_source_receipt_sha256':sha(pathlib.Path(world_path)) if world else None,'outputs':{p.name:sha(p) for p in out.iterdir()},'limitations':'No moss, no exact wetness/live weather, candidate source color map is 0.5m CPU approximation; no A125 visual equivalence claim'}
 (out/'receipt.json').write_text(json.dumps(rec,indent=2))
 print('A139R2_EXACT_R1_GEOMETRY_AND_SOURCE_COLOR_READY',rec['source_colormap_factor_range'],clipped)
if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('--stage',required=True);a.add_argument('--world-source-receipt');x=a.parse_args();main(x.stage,x.world_source_receipt)
