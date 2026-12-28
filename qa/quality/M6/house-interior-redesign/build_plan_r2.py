from pathlib import Path
import json,copy,math
import numpy as np
from scipy.ndimage import distance_transform_edt,label
from PIL import Image,ImageDraw,ImageFont
R=Path('qa/quality/M6/house-interior-redesign'); base=json.loads(Path('native/assets/generated/house-a15/house-plan.json').read_text()); p=copy.deepcopy(base)
p['version']='A100-interior-layout-candidate-r2';p['title']='ELY residence | open courtyard social hub, compact 3-bedroom lobby';p['notes']=['Concept in-game layout. 207m² centerline footprint; not construction documentation. Preserve A55 exterior, roof/glazing, foundation and material palette exactly.','Furniture footprints conservative design dimensions; actual source imported asset fits may be smaller. Custom yaw indicated explicitly. No new exterior window openings.']
def room(id,category,label,rects):return {'id':id,'category':category,'name':label,'rects':rects, 'gross_centerline_m2':round(sum(r[2]*r[3] for r in rects),3)}
p['rooms']=[room('master','private','Master bedroom',[[1.8,0,3.02,2.2],[0,2.2,4.82,2.3]]),room('ensuite','wet','Private ensuite',[[0,0,1.8,2.2]]),room('bed2','private','Bedroom 2',[[4.82,0,3.18,3.15]]),room('bed3','private','Bedroom 3',[[8,0,3.4,4.5]]),room('office','work','Quiet office',[[11.4,0,3.6,4]]),room('hall','circulation','Private vestibule',[[4.82,3.15,3.18,1.35]]),room('living','social','Living + dining',[[0,4.5,8.5,4.5],[8.5,4.5,2.9,1.4]]), room('library','quiet','Library',[[8.5,5.9,3.7,3.1]]),room('access','circulation','Window-lit guest lobby',[[11.4,4,3.6,1.9],[12.2,5.9,2.8,.1]]),room('bath','wet','Guest bathroom',[[12.2,6,2.8,3]]),room('kitchen','food','Cooking kitchen',[[7,9,3.7,3.8]]),room('bakery','food','Bakery kitchen',[[10.7,9,4.3,3.8]]),room('service','support','Shared mudroom / pantry',[[7,12.8,8,.4],[7,13.2,6.7,1.2]]),room('workshop','work','Electronics workshop',[[7,14.4,4.8,3.6]]),room('laundry','support','Laundry',[[11.8,14.4,1.9,3.6]]),room('stairs','circulation','Roof terrace stair',[[13.7,13.2,1.3,4.8]])]
# Exact exterior wall dictionaries, openings and dimensions from approved A55.
p['walls']=[copy.deepcopy(w) for w in base['walls'] if w['external']]
def op(id,lo,hi,rooms,swing=0,kind='door'):
 return {'id':id,'start':lo,'end':hi,'kind':kind,'height':2.18,'rooms':rooms,'style':'hinge' if kind=='door' else 'open','swing':swing}
def wall(id,axis,fixed,start,end,openings=[]):
 openings=copy.deepcopy(openings)
 for x in openings:x['wall']=id
 p['walls'].append({'id':id,'axis':axis,'fixed':fixed,'start':start,'end':end,'thickness':.13,'external':False,'openings':openings})
wall('master-private-south','x',4.5,0,4.82)
wall('master-vestibule','z',4.82,0,4.5,[op('master-entry',3.28,4.36,['hall','master'],-1)])
wall('bed2-vestibule','x',3.15,4.82,8,[op('bed2-entry',4.88,5.96,['hall','bed2'],1)])
wall('bed3-vestibule','z',8,0,4.5,[op('bed3-entry',3.28,4.36,['hall','bed3'],1)])
wall('bed3-south','x',4.5,8,11.4)
wall('bed3-office','z',11.4,0,4.5)
wall('office-south','x',4,11.4,15,[op('office-entry',12.61,13.69,['access','office'],1)])
wall('ensuite-side','z',1.8,0,2.2,[op('ensuite-door',1.00,2.08,['master','ensuite'],-1)])
p['walls'][-1]['openings'][0]['style']='pocket-slide';p['walls'][-1]['openings'][0]['slide_direction']=-1
wall('ensuite-end','x',2.2,0,1.8)
wall('private-lobby-screen','x',4.5,4.82,8,[op('living-hall',6.35,7.85,['living','hall'],0,'passage')])
wall('library-west','z',8.5,5.9,9,[{'id':'library-borrowed-light','start':6.06,'end':7.49,'kind':'window','sill':.75,'height':1.65},op('library-door',7.76,8.84,['living','library'],1)])
wall('library-north','x',5.9,8.5,12.2)
wall('library-east','z',12.2,5.9,9)
wall('bath-entry-wall','x',6.0,12.2,15,[op('bath-entry',13.12,14.20,['access','bath'],-1)])
wall('living-kitchen-open','x',9,7,15,[op('living-kitchen',7.08,8.43,['living','kitchen'],0,'passage')])
wall('kitchen-bakery','z',10.7,9,12.8,[op('kitchen-bakery-door',10.27,11.35,['kitchen','bakery'],1)])
wall('kitchen-service-wall','x',12.8,7,15,[op('kitchen-service',7.10,8.64,['kitchen','service'],0,'passage')])
wall('workshop-cross','x',14.4,7,13.7,[op('workshop-door',9.36,10.44,['service','workshop'],-1),op('laundry-door',12.21,13.29,['service','laundry'],-1)])
wall('work-laundry','z',11.8,14.4,18)
wall('laundry-stair','z',13.7,14.4,18)
p['doors']=[o for w in p['walls'] for o in w['openings'] if o['kind'] in ['door','passage']];p['windows']=[o for w in p['walls'] for o in w['openings'] if o['kind']=='window']; p['connections']=[{'from':o['rooms'][0],'to':o['rooms'][1],'door':o['id']} for o in p['doors']]+[{'from':'living','to':'access','door':'open gallery'}, {'from':'service','to':'stairs','door':'open stair approach'}]
# Actual physical item plan, with custom rotation separate from existing import rotation.
F={f['id']:f for f in p['furniture']}
def f(id,**kw):F[id].update(kw)
f('master-bed',x=3.31,z=1.18);f('master-wardrobe',x=1.25,z=4.07,d=1.40,custom_yaw=90)
f('bed2-bed',x=6.40,z=1.14,w=1.20);f('bed2-wardrobe',x=7.58,z=2.44,d=1.20,custom_yaw=180)
f('bed3-bed',x=9.67,z=1.18);f('bed3-wardrobe',x=11.0,z=3.55,d=1.30,custom_yaw=180)
f('office-cabinet',x=14.60,z=2.65)
f('family-sofa',x=.67,z=6.67); f('family-coffee',x=1.58,z=6.80,w=.95,d=.58); f('family-media',x=3.15,z=6.25,w=.42,d=1.30); f('family-chair',x=2.13,z=8.05)
f('dining-table',x=5.90,z=6.95);f('dining-seat-0',x=5.40,z=6.20);f('dining-seat-1',x=6.40,z=6.20);f('dining-seat-2',x=5.40,z=7.70);f('dining-seat-3',x=6.40,z=7.70)
f('library-bookcase',x=11.86,z=7.46,d=2.45);f('library-seat',x=9.34,z=6.45);f('library-side-table',x=10.15,z=6.52)
f('ensuite-shower',x=.91,z=.51,w=1.55,d=.78);f('ensuite-wc',x=.37,z=1.32);f('ensuite-vanity',x=.42,z=1.92,w=.60,d=.40)
f('bath-shower',x=14.04,z=8.50,w=1.56,d=.76,custom_yaw=180);f('bath-wc',x=12.66,z=8.34,custom_yaw=180);f('bath-vanity',x=12.68,z=6.43,w=.82,d=.48)
f('kitchen-counter',x=7.40,z=11.05);f('kitchen-sink',x=7.40,z=10.58);f('kitchen-stove',x=10.02,z=12.30);f('kitchen-tall',x=10.10,z=9.48)
f('bakery-bench',x=12.65,z=9.42,w=3.40,d=.65);f('bakery-mixer',x=11.35,z=9.42);f('bakery-microwave',x=13.68,z=9.42);f('bakery-oven',x=14.46,z=10.55,custom_yaw=-90);f('bakery-rack',x=11.18,z=12.12);f('workbench-west',x=7.43);f('printer-unit',x=7.43)
# Functional storage, not an invented residual room. New bespoke cabinetry uses existing palette.
p['furniture']+=[{'id':'mudroom-pantry','room':'service','kind':'low storage cabinet','x':11.65,'z':13.09,'w':2.5,'d':.40,'h':1.05,'rotation':0,'asset':None,'collision':True,'custom_yaw':0},{'id':'mudroom-boot-bench','room':'service','kind':'boot bench','x':9.08,'z':13.08,'w':.85,'d':.40,'h':.44,'rotation':0,'asset':None,'collision':True,'custom_yaw':0},{'id':'public-linen-cabinet','room':'access','kind':'low storage cabinet','x':14.52,'z':5.55,'w':.68,'d':.42,'h':1.05,'rotation':0,'asset':None,'collision':True,'custom_yaw':0}, {'id':'kitchen-stove-landing-south','room':'kitchen','kind':'solid prep counter','x':9.18,'z':12.32,'w':.86,'d':.65,'h':.92,'rotation':0,'asset':None,'collision':True,'custom_yaw':0},{'id':'kitchen-stove-landing-east','room':'kitchen','kind':'solid prep counter','x':10.34,'z':11.65,'w':.55,'d':.59,'h':.92,'rotation':0,'asset':None,'collision':True,'custom_yaw':0},{'id':'bakery-second-prep','room':'bakery','kind':'pastry bench','x':12.75,'z':12.43,'w':2.25,'d':.60,'h':.92,'rotation':0,'asset':None,'collision':True,'custom_yaw':0},{'id':'family-media-screen','room':'living','kind':'media screen','x':3.15,'z':6.25,'w':.12,'d':1.02,'h':.52,'rotation':0,'asset':None,'collision':False,'custom_yaw':0}]
# Validation: exact coverage at 2.5cm cell width; all exterior unchanged.
step=.025;nx=600;nz=720; X,Z=np.meshgrid((np.arange(nx)+.5)*step,(np.arange(nz)+.5)*step); footprint=(Z<9)|((X>=7)&(Z>=9));occ=np.zeros_like(X,dtype=np.int16)
for r in p['rooms']:
 for x,z,w,d in r['rects']:occ+=(X>=x)&(X<x+w-1e-8)&(Z>=z)&(Z<z+d-1e-8)
assert np.all(occ[footprint]==1) and not np.any(occ[~footprint])
assert [w for w in p['walls'] if w['external']]==[w for w in base['walls'] if w['external']]
assert abs(sum(r['gross_centerline_m2'] for r in p['rooms'])-207)<.0001
# Conservative floor-level collision occupancy, all interior doors staged open.
blocked=~footprint.copy(); wall_mask=np.zeros_like(blocked); furniture_mask=np.zeros_like(blocked)
def mark(mask,x0,z0,x1,z1):mask|=(X>=x0)&(X<=x1)&(Z>=z0)&(Z<=z1)
def linewall(w,a,b,mask=wall_mask):
 if b-a<=0:return
 t=w['thickness']/2;k=w['fixed']
 if w['axis']=='x':mark(mask,a,k-t,b,k+t)
 else:mark(mask,k-t,a,k+t,b)
def door_geom(w,o):
 c=(o['start']+o['end'])/2; a=c-.45; sign=o['swing']; k=w['fixed'];return (a,k,sign,0) if w['axis']=='x' else (k,a,sign,1)
for w in p['walls']:
 start=w['start']
 for o in sorted(w['openings'],key=lambda q:q['start']):
  linewall(w,start,o['start'])
  if o['kind']=='window':linewall(w,o['start'],o['end'])
  elif o['kind']=='door':
   # Frame jambs occupy .09m each; actual open leaf .90m × .05m.
   linewall(w,o['start'],o['start']+.09);linewall(w,o['end']-.09,o['end'])
   x,z,sign,vertical=door_geom(w,o)
   if o.get('style')=='pocket-slide':pass
   elif vertical:mark(wall_mask,min(x,x+sign*.9)-.025,z-.025,max(x,x+sign*.9)+.025,z+.025)
   else:mark(wall_mask,x-.025,min(z,z-sign*.9)-.025,x+.025,max(z,z-sign*.9)+.025)
  start=o['end']
 linewall(w,start,w['end'])
room_recs={r['id']:r for r in p['rooms']}; footprint_violations=[]; rectangles={}
for v in p['furniture']:
 w,d=v['w'],v['d']; yaw=abs(v.get('custom_yaw',0))%180
 if yaw==90:w,d=d,w
 # Imported furniture fit is bounded by target world dimensions (not source yaw extent).
 x,z=v['x'],v['z']; rect=(x-w/2,z-d/2,x+w/2,z+d/2);rectangles[v['id']]=rect
 if v['collision']:
  mark(furniture_mask,*rect)
  for px,pz in [(rect[0]+.002,rect[1]+.002),(rect[2]-.002,rect[1]+.002),(rect[0]+.002,rect[3]-.002),(rect[2]-.002,rect[3]-.002)]:
   if not any(q[0]<=px<=q[0]+q[2] and q[1]<=pz<=q[1]+q[3] for q in room_recs[v['room']]['rects']):footprint_violations.append(v['id']);break
 # Shower glass barrier actual half panel, not entire shower blocked.
 if v['kind']=='shower':
  ysign=-1 if v.get('custom_yaw',0)%360==180 else 1;xx=x-w*.23*ysign;zz=z+d*.46*ysign;mark(furniture_mask,xx-w*.27,zz-.015,xx+w*.27,zz+.015)
# Swing are actual quarter disks conservative + 2.5cm leaf thickness. Exclude door frame itself.
swing_conflicts=[]
for w in p['walls']:
 for o in w['openings']:
  if o['kind']!='door' or o.get('style')=='pocket-slide':continue
  x,z,sign,vertical=door_geom(w,o);dx=X-x;dz=Z-z
  if vertical:sweep=(dz>=-.02)&(dx*sign>=-.02)&(dx*dx+dz*dz<=.925**2)
  else:sweep=(dx>=-.02)&(-dz*sign>=-.02)&(dx*dx+dz*dz<=.925**2)
  hit=sweep&furniture_mask
  if np.any(hit):
   conflicts=[]
   for k,r in rectangles.items():
    if not F.get(k,{'collision':True})['collision']:continue
    if np.any(hit&(X>=r[0])&(X<=r[2])&(Z>=r[1])&(Z<=r[3])):conflicts.append(k)
   swing_conflicts.append({'door':o['id'],'items':conflicts})
blocked|=wall_mask|furniture_mask; clearance=distance_transform_edt(~blocked)*step; navigable=clearance>=.33; components,nc=label(navigable);start=(int(8.35/step),int(3.35/step));con=components[start];reachable=components==con if con else np.zeros_like(navigable); reach_rows=[]
for r in p['rooms']:
 room_mask=np.zeros_like(reachable)
 for x,z,w,d in r['rects']:mark(room_mask,x,z,x+w,z+d)
 a=np.count_nonzero(reachable&room_mask)*step**2;reach_rows.append({'room':r['id'],'gross_m2':r['gross_centerline_m2'],'reachable_player_center_m2':round(a,2)})
# Audit actual overlap of physical furniture plan rectangles; adjacent rows on common source cabinet deliberately excluded.
intersections=[]
for i,a in enumerate(p['furniture']):
 if not a['collision']:continue
 for b in p['furniture'][i+1:]:
  if not b['collision']:continue
  ra,rb=rectangles[a['id']],rectangles[b['id']];v=max(0,min(ra[2],rb[2])-max(ra[0],rb[0]))*max(0,min(ra[3],rb[3])-max(ra[1],rb[1]));
  if v>.008:intersections.append({'a':a['id'],'b':b['id'],'overlap_m2':round(v,3)})
wall_contact=[]
for item in p['furniture']:
 if not item['collision']:continue
 a=rectangles[item['id']];count=np.count_nonzero(wall_mask&(X>=a[0])&(X<=a[2])&(Z>=a[1])&(Z<=a[3]));
 if count*step**2>.005:wall_contact.append({'item':item['id'],'overlap_m2':round(count*step**2,4)})
proof={'wall_furniture_overlap_flags':wall_contact,'gross_centerline_m2':207,'exterior_openings_unchanged':True,'exterior_window_count':sum(o['kind']=='window' for w in p['walls'] if w['external'] for o in w['openings']),'internal_glazing_count':sum(o['kind']=='window' for w in p['walls'] if not w['external'] for o in w['openings']),'physical_doors':sum(o['kind']=='door' for o in p['doors']),'old_physical_doors':15,'room_area_m2':{r['id']:r['gross_centerline_m2'] for r in p['rooms']},'master_queen_side_clear_m':{'west':round(3.31-.76-(1.8+.065),3),'east':round((4.82-.065)-(3.31+.76),3)},'master_queen_both_side_grid_connected':bool(reachable[int(1.4/step),int(2.2075/step)] and reachable[int(1.4/step),int(4.4125/step)]),'player_radius_m':.30,'required_clearance_radius_m':.33,'grid_resolution_m':step,'all_zone_centers_connected':all(r['reachable_player_center_m2']>0 for r in reach_rows),'plan_reachable_area':reach_rows,'furniture_outside_room':footprint_violations,'door_swing_conflicts':swing_conflicts,'furniture_overlaps':intersections,'limits':'Conservative 2D planned collision, not actual engine route. Door swings and furniture geometry must verify in 3D. Gross centerline area includes wall thickness. Stair 1.3m bay, existing 1.10m treads and rail geometry. No structural/code compliance claim.'}
print(json.dumps(proof,indent=2));(R/'house-plan-candidate-r2.json').write_text(json.dumps(p,indent=2));(R/'plan-grid-validation-r2.json').write_text(json.dumps(proof,indent=2))
# Dimensioned plan; all physical walls/window apertures, furniture and clear navigation overprint.
S=108; margin=170; W=2480;H=2350;im=Image.new('RGB',(W,H),'#f4f1e9');draw=ImageDraw.Draw(im);fontroot=Path('C:/Windows/Fonts'); font=lambda s,b=False:ImageFont.truetype(str(fontroot/('segoeuib.ttf' if b else 'segoeui.ttf')),s)
Fhead=font(47,True);Fsub=font(25);Flab=font(22,True);Fsmall=font(17);Ft=font(24,True)
ox,oz=margin,210
P=lambda x,z:(round(ox+x*S),round(oz+z*S));Q=lambda x,z,w,d:(*P(x,z),*P(x+w,z+d));
colors={'private':'#e8dfd0','wet':'#c6dce0','work':'#d7ded1','circulation':'#f3e6ce','social':'#e4ead3','quiet':'#d9e1d4','food':'#edddc1','support':'#e2e0d6'}
draw.text((margin,55),'ELY RESIDENCE  |  INTERIOR R2',font=Fhead,fill='#243029');draw.text((margin,117),'Open social hub · compact bedroom lobby · separate bakery · existing facade retained',font=Fsub,fill='#59645a')
for r in p['rooms']:
 for x,z,w,d in r['rects']:draw.rectangle(Q(x,z,w,d),fill=colors[r['category']])
# Courtyard extent, intentionally outside 207m².
draw.rectangle(Q(0,9,7,9),fill='#d8e1ce',outline='#97a78c',width=3);draw.text(P(.35,13.9),'COURTYARD / PARTY GARDEN\n(outside 207 m² house)',font=Ft,fill='#66785f')
# Main circulation paths solved on the actual connected clearance mask, not
# manually drawn arrows through furniture. 5cm sampled nodes, target nearest
# verified connected cell; no movement or engine performance claim.
from heapq import heappop,heappush
nav2=reachable[::2,::2];N,M=nav2.shape; points=np.argwhere(nav2)
def near(pos):
 q=np.array([pos[1]/(2*step),pos[0]/(2*step)]);idx=np.argmin(np.sum((points-q)**2,axis=1));return tuple(int(v) for v in points[idx])
def route(a,b):
 a,b=near(a),near(b);q=[(0.,0.,a)];best={a:0.};parent={}
 while q:
  _,g,u=heappop(q)
  if u==b:break
  if g!=best.get(u):continue
  for dz,dx,weight in [(0,1,1.),(0,-1,1.),(1,0,1.),(-1,0,1.),(1,1,1.4142),(1,-1,1.4142),(-1,1,1.4142),(-1,-1,1.4142)]:
   v=(u[0]+dz,u[1]+dx)
   if not(0<=v[0]<N and 0<=v[1]<M and nav2[v]):continue
   if dx and dz and not(nav2[u[0],v[1]] and nav2[v[0],u[1]]):continue
   ng=g+weight
   if ng<best.get(v,1e9):best[v]=ng;parent[v]=u;heappush(q,(ng+math.hypot(v[0]-b[0],v[1]-b[1]),ng,v))
 if b not in best:return []
 path=[b]
 while path[-1]!=a:path.append(parent[path[-1]])
 return [(x*step*2+.0125,z*step*2+.0125) for z,x in reversed(path)]
route_pairs=[((3.35,8.35),(6.95,3.90)),((4.2,5.25),(13.05,5.15)),((3.35,8.35),(8.5,10.10)),((8.5,10.1),(8.16,13.55)),((8.16,13.55),(14.32,13.78))]
for start,end in route_pairs:
 path=route(start,end)
 for i in range(0,len(path)-1,7):draw.line([P(*v) for v in path[i:min(i+4,len(path))]],fill='#719780',width=3)
 if path:
  px,py=P(*path[-1]);draw.ellipse((px-5,py-5,px+5,py+5),fill='#719780')
# Draw actual furniture footprints and small tags.
short={'master-bed':'Queen bed','bed2-bed':'1.20m bed','bed3-bed':'Bed','master-wardrobe':'Wardrobe','bed2-wardrobe':'Wardrobe','bed3-wardrobe':'Wardrobe','office-desk':'Desk','office-chair':'Chair','office-cabinet':'Cabinet','family-sofa':'Sofa','family-coffee':'Coffee','family-media':'Media','family-chair':'Lounge','dining-table':'Dining 4','library-bookcase':'Books','library-seat':'Reading','library-side-table':'Side','ensuite-shower':'Shower','ensuite-wc':'WC','ensuite-vanity':'Sink','bath-shower':'Shower','bath-wc':'WC','bath-vanity':'Vanity','kitchen-counter':'Counter','kitchen-sink':'Sink','kitchen-stove':'Stove','kitchen-tall':'Fridge','bakery-bench':'Worktop','bakery-mixer':'Mixer','bakery-microwave':'Microwave','bakery-oven':'Oven','bakery-rack':'Rack','workbench-south':'Electronics bench','workbench-west':'Printer bench','work-server':'Server','work-toolchest':'Tools','laundry-utility':'Washer','laundry-counter':'Sink','mudroom-pantry':'Shared pantry','mudroom-boot-bench':'Boots','kitchen-stove-landing-south':'Prep','kitchen-stove-landing-east':'Prep','bakery-second-prep':'Cooling / pastry prep','public-linen-cabinet':'Linen'}
for v in p['furniture']:
 x0,z0,x1,z1=rectangles[v['id']];fill='#ad8f70' if v['collision'] else '#e5e9e5';edge='#695744';draw.rounded_rectangle((*P(x0,z0),*P(x1,z1)),radius=4,fill=fill,outline=edge,width=2)
 text=short.get(v['id'],''); px,py=P((x0+x1)/2,(z0+z1)/2)
 if text and min(x1-x0,z1-z0)>.34:draw.text((px,py),text,font=font(15 if len(text)>7 else 16),fill='#25352b',anchor='mm')
# stair treads and up arrow
for i in range(16):z=13.85+3.5*(i+.5)/16;draw.line([P(13.80,z),P(14.90,z)],fill='#96774d',width=2)
draw.line([P(14.35,13.95),P(14.35,17.15)],fill='#496c57',width=5);draw.polygon([P(14.35,17.34),P(14.19,17.06),P(14.51,17.06)],fill='#496c57')
# Wall lines + window cyan and quarter arc actual hinge.
for w in p['walls']:
 def wp(a):return P(a,w['fixed']) if w['axis']=='x' else P(w['fixed'],a)
 start=w['start'];width=round(w['thickness']*S)
 for o in sorted(w['openings'],key=lambda q:q['start']):
  draw.line([wp(start),wp(o['start'])],fill='#303b36',width=width)
  if o['kind']=='window':draw.line([wp(o['start']),wp(o['end'])],fill='#5599ac',width=8)
  elif o['kind']=='door' and o.get('style')=='pocket-slide':
   draw.line([wp(o['start']-.80),wp(o['start']-.09)],fill='#af8b6d',width=5);draw.line([wp(o['start']+.10),wp(o['end']-.10)],fill='#8b7054',width=3)
  elif o['kind']=='door':
   x,z,sign,vertical=door_geom(w,o);p0=P(x,z);p1=P(x+sign*.90,z) if vertical else P(x,z-sign*.90);draw.line([p0,p1],fill='#74543d',width=4)
   pts=[]
   for t in np.linspace(0,math.pi/2,21):pts.append(P(x+sign*.90*math.sin(t),z+.90*math.cos(t)) if vertical else P(x+.90*math.cos(t),z-sign*.90*math.sin(t)))
   draw.line(pts,fill='#ab8a6c',width=2)
  start=o['end']
 draw.line([wp(start),wp(w['end'])],fill='#303b36',width=width)
# Room headings and actual dimensions. Place away from most furniture as practical.
labels={'master':(2.72,2.67),'ensuite':(.96,1.05),'bed2':(6.22,2.44),'bed3':(9.72,2.65),'office':(13.08,2.85),'hall':(6.15,3.75),'living':(4.95,4.95),'library':(10.3,8.55),'access':(12.92,5.20),'bath':(13.48,7.55),'kitchen':(8.86,11.16),'bakery':(12.83,11.2),'service':(10.45,13.78),'workshop':(9.48,15.81),'laundry':(12.72,15.50),'stairs':(14.36,13.6)}
for r in p['rooms']:
 x,z=labels[r['id']];px,py=P(x,z);name=r['name'];name={'hall':'PRIVATE LOBBY','living':'LIVING + DINING','access':'GUEST LOBBY','service':'MUDROOM / PANTRY','workshop':'ELECTRONICS WORKSHOP','stairs':'ROOF STAIR'}.get(r['id'],name.upper())
 draw.text((px,py-10),name,font=font(17 if len(name)>18 else 20,True),fill='#26382c',anchor='mm');draw.text((px,py+15),f"{r['gross_centerline_m2']:.2f} m²",font=Fsmall,fill='#52665a',anchor='mm')
# Exterior dimension lines with tick marks.
def dim(x1,z1,x2,z2,text):
 a,b=P(x1,z1),P(x2,z2);draw.line([a,b],fill='#525e52',width=2);draw.line([(a[0]-5,a[1]-5),(a[0]+5,a[1]+5)],fill='#525e52',width=2);draw.line([(b[0]-5,b[1]-5),(b[0]+5,b[1]+5)],fill='#525e52',width=2);draw.text(((a[0]+b[0])//2,(a[1]+b[1])//2-11),text,font=Fsmall,fill='#47584a',anchor='ms')
dim(0,-.38,15,-.38,'15.00 m');dim(7,18.35,15,18.35,'8.00 m');dim(15.36,0,15.36,18,'18.00 m');dim(-.40,0,-.40,9,'9.00 m');dim(-.40,9,-.40,18,'9.00 m')
# Side legend/areas and clear path diagram: indicative paths in actual navigation grid; no fake walk claim.
sx=1855;draw.text((sx,215),'AREA & FLOW',font=font(33,True),fill='#243029');y=275
for r in p['rooms']:
 draw.rectangle((sx,y+6,sx+22,y+28),fill=colors[r['category']],outline='#89978b');draw.text((sx+35,y),r['name'],font=font(20),fill='#344239');draw.text((W-60,y),f"{r['gross_centerline_m2']:.2f}",font=font(20,True),fill='#344239',anchor='ra');y+=39
draw.line((sx,y+5,W-60,y+5),fill='#8d988d',width=2);draw.text((sx,y+20),'TOTAL GROSS',font=font(23,True),fill='#243029');draw.text((W-60,y+20),'207.00 m²',font=font(23,True),fill='#243029',anchor='ra');y+=85
lines=['11 hinged + 1 pocket door (was 15)','Open central social circulation','Private lobby 3.18 × 1.35 m','Cooking kitchen 3.70 × 3.80 m','Separate bakery 4.30 × 3.80 m','Guest bath 2.80 × 3.00 m','Existing roof stair bay 1.30 m','16 exterior windows + borrowed-light glazing','Queen bedside clear: 0.685 m each','Bedroom 2: 1.20 × 2.00 m guest bed']
for t in lines:draw.text((sx,y),t,font=font(19),fill='#3d5142');y+=37
# Highlight path points from entrance to vestibule/kitchen, with actual occupancy route computed separately.
draw.text((sx,y+15),'GRID QA (2.5 cm)',font=font(24,True),fill='#243029');y+=55
for t in [f"All room centers connected: {proof['all_zone_centers_connected']}",f"Furniture boundary flags: {len(footprint_violations)}",f"Door sweep conflicts: {len(swing_conflicts)}",f"Furniture overlap flags: {len(intersections)}",f"Wall overlap flags: {len(wall_contact)}",'Actual 3D validation pending.']:
 draw.text((sx,y),t,font=font(19),fill='#52665a');y+=36
# A small occupancy overlay thumbnail to inspect actual 2D clear route.
nav=np.ones((nz,nx,3),np.uint8)*245;nav[~footprint]=[230,230,225];nav[footprint]=[230,218,196];nav[blocked]=[66,73,65];nav[reachable]=[155,188,151];navimg=Image.fromarray(nav).resize((270,324));im.paste(navimg,(sx,y+15));draw.text((sx,y+350),'Green = connected 0.66m\nplayer-center clearance; dotted = routes',font=font(18),fill='#52665a')
draw.text((margin,H-75),'Architectural concept for game geometry only · dimensions measured to nominal centerlines · validate fixture swings & player path before building',font=font(20),fill='#66736a');im.save(R/'ELY-interior-plan-r2.png')

# Verified clearance route waypoints for source actual collision/playtest. The
# actual scene must move with player input and must reject if blocked.
def simplify(path):
 if len(path)<3:return path
 out=[path[0]];i=0
 while i<len(path)-1:
  j=min(len(path)-1,i+80)
  while j>i+1:
   a,b=path[i],path[j];length=math.hypot(b[0]-a[0],b[1]-a[1]);n=max(2,math.ceil(length/.025))
   if all(reachable[min(nz-1,max(0,int((a[1]+(b[1]-a[1])*t/n)/step))),min(nx-1,max(0,int((a[0]+(b[0]-a[0])*t/n)/step)))] for t in range(n+1)):break
   j-=1
  out.append(path[j]);i=j
 return out
sites=[('entry','living',(3.35,8.35)),('private-lobby','hall',(6.91,3.88)),('master','master',(3.72,3.05)),('master-west-bed','master',(2.2075,1.4)),('private-ensuite','ensuite',(1.25,1.55)),('master-east-bed','master',(4.4125,1.4)),('bed2','bed2',(5.42,1.55)),('bed3','bed3',(9.20,3.7)),('office','office',(13.30,2.8)),('guest-bath','bath',(13.5,7.45)),('library','library',(10.35,7.90)),('dining','living',(4.2,6.3)),('kitchen','kitchen',(8.55,11.12)),('bakery','bakery',(12.65,11.15)),('service','service',(10.0,13.8)),('workshop','workshop',(9.8,15.55)),('laundry','laundry',(12.65,15.6)),('stair-foot','stairs',(14.35,13.55))]
def within(room,pos):return any(r[0]<pos[0]<r[0]+r[2] and r[1]<pos[1]<r[1]+r[3] for r in room_recs[room]['rects'])
rows=[];prev=None
for name,room,goal in sites:
 ip=near(goal);pt=(ip[1]*step*2+.0125,ip[0]*step*2+.0125);assert within(room,pt),(name,pt)
 if prev is None:way=[pt]
 else:
  way=simplify(route(prev,pt));assert len(way)>0,(name,prev,pt)
 rows.append({'name':name,'room':room,'target':[round(v,4) for v in pt],'waypoints':[[round(v,4) for v in q] for q in way]});prev=pt
# Exact door approach candidates based on actual wall axes/leaf swing. Pocket
# slides north within wall; both sides are considered during physical QA.
doors=[]
for w in p['walls']:
 for o in w['openings']:
  if o['kind']!='door':continue
  c=(o['start']+o['end'])/2;k=w['fixed'];sign=o['swing'];isx=w['axis']=='x';center=(c,k) if isx else (k,c)
  n=(0,sign) if isx else (-sign,0);approaches=[]
  for sgn in [1,-1]:
   for dist in [.68,.87,1.03]:
    for off in [0,.14,-.14]:
     pt=(center[0]+sgn*n[0]*dist+(off if isx else 0),center[1]+sgn*n[1]*dist+(0 if isx else off));approaches.append([round(v,4) for v in pt])
  doors.append({'id':o['id'],'style':o['style'],'center':list(center),'approaches':approaches})
(R/'r2-actual-engine-waypoints.json').write_text(json.dumps({'routes':rows,'doors':doors,'player_clear_radius_m':.33},indent=2));print('WAYPOINTS',sum(len(r['waypoints']) for r in rows), 'rooms',len(rows),'doors',len(doors))
