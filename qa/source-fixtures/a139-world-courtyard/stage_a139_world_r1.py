"""World-specific R1 candidate only after actual source receipt. No runtime edits.
CPU raw-source height/coverage approximate shader sampling; Terrain3D collider remains off.
"""
import argparse,hashlib,json,math,pathlib,struct
from PIL import Image
P=pathlib.Path
ROLES=("grass_detail","grass_normal","grass_rough","grass_height","earth_detail","earth_normal","earth_rough","earth_height","road_color","road_normal","road_rough","road_height","ground_macro","bed_mask","cultivated_mask","shade_map","contact_map")
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def closed(r,x,z):
 a,b,w,h=r;return a<=x<=a+w and b<=z<=b+h
def core(r,x,z):
 a,b,w,h=r;return a+.5<x<a+w-.5 and b+.5<z<b+h-.5
def boundary(r,x,z):
 a,b,w,h=r;return closed(r,x,z) and (x==a or x==a+w or z==b or z==b+h)
def main(root,source):
 root=root.resolve();source=source.resolve();r=json.loads(source.read_text())
 assert root.name.startswith(("a136-native","a139-world-native")) and r['actual_world'] is True and r['fixture_not_world'] is False
 assert r['tile_world']==[-92,-109,38,50] and abs(r['base_y']-.04)<.0001 and set(r['roles'])==set(ROLES)
 assert r['source_shader_sha256']=='f4e3780f22b81b6ebdc594d93af21d516f31a2150539bb278f26611297ddbcc7'
 assert isinstance(r['contract_sha256'],str) and len(r['contract_sha256'])==64
 assert r["actual_world_source_mapping_complete"] and r["candidate_mapping_ready"] and not r["unbound_samplers"] and not r["unresolved_samplers"]
 assert r['uniforms']['global_micro'] in (None,False),'actual global micro geometry needs distinct review'
 rect=r['protected_a57_world_rect'];assert len(rect)==4 and rect[2]>0 and rect[3]>0
 assert float(r['relief_strength'])==0.0 and 0<=float(r['contact_strength'])<=1, 'scope fixed to actual Eco zero-relief plane'
 assert r['protected_a57_visual_owner']['ok'] and float(r['protected_a57_visual_owner']['visual_floor_min_y'])-float(r['base_y'])>=.0005, 'actual A57 base/micro visual underlay clearance unavailable'
 # Each file path and byte hash from actual native owner; do not substitute tiny material.
 used={};source_rows={};maps={}
 for role in ROLES:
  row=r['roles'][role];assert row['kind']=='raw_file';n=row['path'];p=(root/n).resolve()
  assert n.startswith("assets/generated/") and p.is_relative_to(root) and p.is_file()
  assert sha(p)==row['raw_sha256'] and p.stat().st_size==row['bytes'],role
  used[n]=row['raw_sha256'];source_rows[n]={'raw_sha256':row['raw_sha256'],'bytes':row['bytes']}
  with Image.open(p) as im:maps[role]=im.copy()
 stage_receipt=root/'source-stage-receipt.json';assert not stage_receipt.exists(),'Separate dedicated world candidate stage required'
 stage_receipt.write_text(json.dumps({'source_stage':source_rows,'world_source_receipt_sha256':sha(source),'world_source_contract_sha256':r['contract_sha256'],'actual_world_role_mapping':True},indent=2)+'\n')
 out=root/'a139-pilot';out.mkdir(exist_ok=False)
 def size(im,m):return im.convert(m).resize((2048,2048),Image.Resampling.BILINEAR)
 groups={'grass':('grass_detail','grass_normal','grass_rough','grass_height'),'earth':('earth_detail','earth_normal','earth_rough','earth_height'),'road':('road_color','road_normal','road_rough','road_height')}
 hmaps={}
 for label,roles in groups.items():
  a,n,rough,h=[maps[key] for key in roles];hmaps[label]=h.convert('L')
  ah=size(a,'RGB');ah.putalpha(size(h,'L'));ah.save(out/(label+'-albedo-height.png'))
  nr=size(n,'RGB');nr.putalpha(size(rough,'L'));nr.save(out/(label+'-normal-roughness.png'))
 macro=maps['ground_macro'].convert('RGB');bed=maps['bed_mask'].convert('L');cult=maps['cultivated_mask'].convert('L')
 def sample(im,u,v,repeat=False):
  w,h=im.size;x=u*w-.5;y=v*h-.5;ix=math.floor(x);iy=math.floor(y);fx=x-ix;fy=y-iy
  def px(i,j):
   p=im.getpixel((i%w,j%h) if repeat else (max(0,min(w-1,i)),max(0,min(h-1,j))))
   return tuple(c/255 for c in p) if isinstance(p,tuple) else (p/255,)
  a,b,c,d=px(ix,iy),px(ix+1,iy),px(ix,iy+1),px(ix+1,iy+1)
  return tuple((aa*(1-fx)+bb*fx)*(1-fy)+(cc*(1-fx)+dd*fx)*fy for aa,bb,cc,dd in zip(a,b,c,d))
 controls=bytearray();heights=bytearray();grid_visible=set();counts={'visible':0,'visible_exterior':0,'protected_a57_core_holes':0,'protected_boundary_underlay':0,'protected_inner_underlay':0,'outside_tile_holes':0,'road':0,'visible_road':0,'grass_or_earth':0,'exterior_full_cells':0,'exterior_missing_corner_cells':0}
 for iz in range(256):
  for ix in range(256):
   x,z=-128+ix*.5,-128+iz*.5;u,v=(x+200)/400,(z+125)/250
   m=sample(macro,u,v);b=sample(bed,u,v)[0];c=sample(cult,u,v)[0] if r['uniforms']['cultivated_enabled'] else 0
   green=smooth(-.015,.043,m[1]-m[0])*(1-max(b,c))
   p,q=x+200,z+125
   road=any(a<=p<=a+w and d<=q<=d+h for a,d,w,h in [(5,120,390,6),(135,60,5,60),(340,55,6,65)])
   val=(2<<27)|(2<<22) if road else (1<<27)|(0<<22)|(round(green*255)<<14)
   counts['road' if road else 'grass_or_earth']+=1
   in_tile=closed(r['tile_world'],x,z);in_protected=closed(rect,x,z);is_core=core(rect,x,z)
   if not in_tile:val|=4;counts['outside_tile_holes']+=1
   elif is_core:val|=4;counts['protected_a57_core_holes']+=1
   else:
    grid_visible.add((ix,iz));counts['visible']+=1
    if in_protected:
     assert not road, 'physical road overlaps protected underlap ring'
     counts['protected_boundary_underlay' if boundary(rect,x,z) else 'protected_inner_underlay']+=1
    else:counts['visible_exterior']+=1
    if road:counts['visible_road']+=1
   controls+=struct.pack('<I',val)
   # Known actual Rev07 vertex relief source formula, CPU approximation only.
   g=smooth(-.015,.043,m[1]-m[0])*(1-b)
   raw=sample(hmaps['earth'],x/2.3,z/2.3,True)[0]*(1-g)+sample(hmaps['grass'],x*.7142857,z*.7142857,True)[0]*g
   taper=smooth(0,1.3,min(19-abs(x+73),25-abs(z+84)))
   # Exterior and protected perimeter vertices retain exact source base. Only
   # true inner underlap vertices sit 2mm beneath base (source A57 min y > base).
   y=float(r['base_y'])-.002 if in_tile and in_protected and not is_core and not boundary(rect,x,z) else float(r['base_y'])
   heights+=struct.pack('<f',y)
 # Every half-metre cell fully inside source tile and with zero-area overlap
 # of protected A57 must have all four visible corners. This eliminates the
 # previous control-hole vertex erosion outside the source A57 footprint.
 a,b,w,h=rect
 for j in range(255):
  for i in range(255):
   x,z=-128+i*.5,-128+j*.5
   if not (closed(r['tile_world'],x,z) and closed(r['tile_world'],x+.5,z+.5)):continue
   if not (x+.5<=a or x>=a+w or z+.5<=b or z>=b+h):continue
   counts['exterior_full_cells']+=1
   if not all(q in grid_visible for q in ((i,j),(i+1,j),(i,j+1),(i+1,j+1))):counts['exterior_missing_corner_cells']+=1
 assert counts['visible_exterior']==3745 and counts['protected_boundary_underlay']==250 and counts['protected_inner_underlay']==242 and counts['protected_a57_core_holes']==3540
 assert counts['visible']==4237 and counts['visible_road']==143 and counts['exterior_full_cells']>0 and counts['exterior_missing_corner_cells']==0
 (out/'height.rf').write_bytes(heights);(out/'control.rf').write_bytes(controls)
 proof={'source_raw_sha256':used,'source_stage_sha256':sha(stage_receipt),'world_source_receipt_sha256':sha(source),'world_source_contract_sha256':r['contract_sha256'],'candidate_not_equivalent':True,'road_underlay_base_y_only':True,'protected_underlap_policy':{'width_m':.5,'inner_offset_below_base_m':.002,'source_a57_y_min':r['protected_a57_y_min'],'source_a57_y_max':r['protected_a57_y_max'],'source_a57_visual_floor_y':r['protected_a57_visual_owner']['visual_floor_min_y'],'core_not_visible':True,'base_zfight_clearance_m':float(r['protected_a57_visual_owner']['visual_floor_min_y'])-float(r['base_y'])},'actual_source_relief_strength':r['relief_strength'],'tile_world':r['tile_world'],'protected_a57_world_rect':rect,'map_origin':[-128,-128],'region_size':128,'vertex_spacing':.5,'counts':counts,'outputs':{p.name:sha(p) for p in out.iterdir()},'limitations':'Principal 3 maps, CPU raw material approximation, source lawn coverage and moss/wetness not equivalent; no collision changes'}
 (out/'receipt.json').write_text(json.dumps(proof,indent=2)+'\n')
 print('A139_WORLD_MAPPED_R1_STAGE_READY',counts)
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--stage',type=P,required=True);p.add_argument('--world-source-receipt',type=P,required=True);a=p.parse_args();main(a.stage,a.world_source_receipt)
