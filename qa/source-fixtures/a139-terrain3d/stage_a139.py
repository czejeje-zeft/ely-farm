"""Repack only exact source-stage receipts, no substitutes. Non-equivalent built-in shader experiment."""
import argparse,json,hashlib,pathlib as P,struct,math
from PIL import Image
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def main(root):
 root=P.Path(root); receipt=json.loads((root/'source-stage-receipt.json').read_text())['source_stage']
 out=root/'a139-pilot';out.mkdir(exist_ok=False); used={}
 def get(path):
  p=root/path;r=receipt[path]; assert p.is_file() and sha(p)==r['raw_sha256'] and p.stat().st_size==r['bytes'],path
  used[path]=r['raw_sha256'];return Image.open(p).copy()
 base='assets/generated/'
 groups={
 'grass':('pasture-a22/Grass001-color.jpg','pasture-a22/Grass001-normalgl.jpg','pasture-a22/Grass001-roughness.jpg','pasture-a22/Grass001-displacement.jpg'),
 'earth':('terrain-scans/mud_forest/diffuse.jpg','terrain-scans/mud_forest/nor_gl.jpg','terrain-scans/mud_forest/rough.jpg','terrain-scans/mud_forest/displacement.jpg'),
 'road':('ground-a58/gravel_road/diffuse.jpg','ground-a58/gravel_road/normal.jpg','ground-a58/gravel_road/roughness.jpg','ground-a58/gravel_road/displacement.jpg')}
 height={}
 for key,paths in groups.items():
  a,n,r,h=[get(base+p) for p in paths];height[key]=h.convert('L')
  # All arrays share 2048²; original normal/colour/height/roughness source bytes recorded.
  # Candidate resampling/mips are NOT equivalent to original A125 imports.
  def size(im,m):return im.convert(m).resize((2048,2048),Image.Resampling.BILINEAR)
  ah=size(a,'RGB'); ah.putalpha(size(h,'L')); ah.save(out/(key+'-albedo-height.png'))
  nr=size(n,'RGB'); nr.putalpha(size(r,'L')); nr.save(out/(key+'-normal-roughness.png'))
 macro=get(base+'world/ground-real.jpg').convert('RGB');bed=get(base+'world/bed-material-mask.png').convert('L');cult=get(base+'ground-a54/cultivated-mask.png').convert('L')
 def sample(im,u,v,repeat=False):
  # Exact sample-centre convention, but CPU decoder/raw rather than GPU-compressed source, declared approximation.
  w,h=im.size;x=u*w-.5;y=v*h-.5;ix=math.floor(x);iy=math.floor(y);fx=x-ix;fy=y-iy
  def px(i,j):
   p=im.getpixel((i%w,j%h) if repeat else (max(0,min(w-1,i)),max(0,min(h-1,j))))
   return tuple(c/255 for c in p) if isinstance(p,tuple) else (p/255,)
  a,b,c,d=px(ix,iy),px(ix+1,iy),px(ix,iy+1),px(ix+1,iy+1)
  return tuple((aa*(1-fx)+bb*fx)*(1-fy)+(cc*(1-fx)+dd*fx)*fy for aa,bb,cc,dd in zip(a,b,c,d))
 control=bytearray();heights=bytearray();counts={'grass_or_earth':0,'road':0,'outside_64m':0,'outside_exact_tile':0}; h_min=1.;h_max=0.
 for iz in range(256):
  for ix in range(256):
   x,z=-128+ix*.5,-128+iz*.5;u,v=(x+200)/400,(z+125)/250
   m=sample(macro,u,v);b=sample(bed,u,v)[0];c=sample(cult,u,v)[0]
   green=smooth(-.015,.043,m[1]-m[0])*(1-max(b,c))
   # Existing 3 road rectangles, no new road footprint. 64m context window centered canonical tile.
   p,q=x+200,z+125
   road=any(a<=p<=a+w and d<=q<=d+h for a,d,w,h in [(5,120,390,6),(135,60,5,60),(340,55,6,65)])
   in64=-105<=x<=-41 and -116<=z<=-52
   exact=-92<=x<=-54 and -109<=z<=-59
   if not in64: counts['outside_64m']+=1
   if not exact: counts['outside_exact_tile']+=1
   # Candidate clipping to exact tile deliberately leaves Terrain3D vertex-hole seam for validation.
   hole=not exact
   if road: val=(2<<27)|(2<<22);counts['road']+=1
   else: val=(1<<27)|(0<<22)|(round(green*255)<<14);counts['grass_or_earth']+=1
   if hole: val|=4
   control+=struct.pack('<I',val)
   # Legacy A125 vertex relief formula, CPU source approximation, preserve canonical base plane 0.04m.
   g=smooth(-.015,.043,m[1]-m[0])*(1-b)
   raw=sample(height['earth'],x/2.3,z/2.3,True)[0]*(1-g)+sample(height['grass'],x*.7142857,z*.7142857,True)[0]*g
   taper=smooth(0,1.3,min(19-abs(x+73),25-abs(z+84)))
   h=.04+raw*.012*taper;heights+=struct.pack('<f',h);h_min=min(h_min,h);h_max=max(h_max,h)
 (out/'height.rf').write_bytes(heights);(out/'control.rf').write_bytes(control)
 proof={'source_raw_sha256':used,'source_stage_sha256':sha(root/'source-stage-receipt.json'),'candidate_not_equivalent':True,'tile_world':[-92,-109,38,50],'context_window_world':[-105,-116,64,64],'map_origin':[-128,-128],'region_size':128,'vertex_spacing':.5,'height_min':h_min,'height_max':h_max,'counts':counts,'outputs':{p.name:sha(p) for p in out.iterdir()}}
 (out/'receipt.json').write_text(json.dumps(proof,indent=2))
 print('A139_EXACT_SOURCE_PACKED_NON_EQUIVALENT',len(used),h_min,h_max)
if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('--stage',required=True);main(a.parse_args().stage)
