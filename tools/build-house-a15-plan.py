"""A coherent measured interior candidate inside the canonical L footprint.
Coordinates local to map x=122, z=26 metres. Concept for game modelling, not
construction documents. Room rectangles partition exactly 207 m2 gross.
"""
import json,math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from scipy.ndimage import distance_transform_edt,label
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'assets/source-house-a15';OUT.mkdir(exist_ok=True)
qa=ROOT/'qa/quality/M1/house-a15';qa.mkdir(parents=True,exist_ok=True)
rooms=[]
def room(id,name,rects,kind):
 rooms.append(dict(id=id,name=name,rects=rects,category=kind,gross_m2=round(sum(r[2]*r[3] for r in rects),2)))
room('master','Master bedroom',[[1.8,0,2.8,2.2],[0,2.2,4.6,1.8]],'private')
room('ensuite','Private ensuite',[[0,0,1.8,2.2]],'wet')
room('bed2','Bedroom 2',[[4.6,0,3.4,4]],'private')
room('bed3','Bedroom 3',[[8,0,3.4,4]],'private')
room('office','Office',[[11.4,0,3.6,4]],'private')
room('hall','Bedroom hall',[[0,4,15,1.35]],'circulation')
room('living','Living + dining',[[0,5.35,8.5,3.65]],'public')
room('library','Library',[[8.5,5.35,3.2,3.65]],'public')
room('bath','Shared bathroom',[[11.7,5.35,2.1,2.65]],'wet')
room('linen','Linen storage',[[11.7,8,2.1,1]],'support')
room('access','Service access',[[13.8,5.35,1.2,3.65]],'circulation')
room('kitchen','Main kitchen',[[7,9,3.5,4.2]],'food')
room('bakery','Separate bakery',[[10.5,9,3.2,4.2]],'food')
room('service','Service hall',[[13.7,9,1.3,4.2],[7,13.2,6.7,1.2]],'circulation')
room('workshop','Electronics workshop',[[7,14.4,4.8,3.6]],'work')
room('laundry','Laundry / utilities',[[11.8,14.4,1.9,3.6]],'support')
room('stairs','Rooftop stair',[[13.7,13.2,1.3,4.8]],'circulation')
walls=[];doors=[];windows=[]
def wall(id,axis,fixed,start,end,external=False):
 r=dict(id=id,axis=axis,fixed=fixed,start=start,end=end,thickness=.20 if external else .13,external=external,openings=[])
 walls.append(r);return r
def door(w,id,center,rooms,width=1.08,style='hinge'):
 r=dict(id=id,wall=w['id'],start=center-width/2,end=center+width/2,kind='door' if style=='hinge' else 'passage',height=2.18,rooms=rooms,style=style)
 w['openings'].append(r);doors.append(r)
def window(w,id,start,end,sill=0.9,height=1.35):
 r=dict(id=id,wall=w['id'],start=start,end=end,kind='window',sill=sill,height=height)
 w['openings'].append(r);windows.append(r)
n=wall('north','x',0,0,15,True)
for a,id in [(2.0,'master-north'),(5,'bed2-north'),(8.5,'bed3-north'),(11.8,'office-north')]:window(n,id,a,min(a+2.35,14.6))
e=wall('east','z',15,0,18,True);window(e,'office-east',.65,3.05);window(e,'hall-east',4.2,5.1,.6,1.5);window(e,'stair-east',14.5,17.4,.75,1.8)
south=wall('wing-south','x',18,7,15,True);window(south,'workshop-south',7.45,10.7,1.05,1.20);window(south,'utility-south',12.05,13.40,1.15,.95)
westwing=wall('wing-west','z',7,9,18,True);window(westwing,'kitchen-west',9.45,11.85,.97,1.15);door(westwing,'service-exit',13.8,['service','outside']);window(westwing,'workshop-west',14.9,17.5,1.10,1.18)
main_south=wall('court-facing','x',9,0,7,True);window(main_south,'living-glass-west',.45,2.55,.18,2.40);door(main_south,'front-entry',3.35,['outside','living']);window(main_south,'living-glass-east',4.12,6.55,.18,2.40)
west=wall('main-west','z',0,0,9,True);window(west,'ensuite-frosted',.55,1.5,1.45,.55);window(west,'master-west',2.5,3.65,.9,1.35);window(west,'living-west',6.0,8.40,.4,2.0)
hallnorth=wall('private-hall','x',4,0,15)
for id,center in [('master',2.8),('bed2',6.3),('bed3',9.7),('office',13.15)]:door(hallnorth,id+'-entry',center,['hall',id])
for x,name in [(4.6,'master-bed2'),(8,'bed2-bed3'),(11.4,'bed3-office')]:wall(name,'z',x,0,4)
p=wall('ensuite-side','z',1.8,0,2.2);door(p,'ensuite-door',1.1,['master','ensuite'])
wall('ensuite-end','x',2.2,0,1.8)
p=wall('public-hall','x',5.35,0,13.8);door(p,'living-hall',2.6,['living','hall'],1.4,'open');door(p,'bath-entry',12.75,['hall','bath'])
p=wall('library-side','z',8.5,5.35,9);door(p,'library-door',7.25,['living','library'])
wall('library-bath','z',11.7,5.35,9)
p=wall('bath-service','z',13.8,5.35,9);door(p,'linen-door',8.5,['access','linen'],.85,'open')
wall('bath-linen','x',8,11.7,13.8)
p=wall('main-wing','x',9,7,13.7);door(p,'living-kitchen',7.77,['living','kitchen'],1.30,'open')
p=wall('kitchen-bakery','z',10.5,9,13.2);door(p,'kitchen-bakery-door',10.82,['kitchen','bakery'])
p=wall('bakery-access','z',13.7,9,13.2);door(p,'bakery-service',11.9,['bakery','service'])
p=wall('kitchen-cross','x',13.2,7,13.7);door(p,'kitchen-service',8.15,['kitchen','service']);door(p,'bakery-cross',12.27,['bakery','service'])
p=wall('workshop-cross','x',14.4,7,13.7);door(p,'workshop-door',9.9,['service','workshop']);door(p,'laundry-door',12.75,['service','laundry'])
wall('work-laundry','z',11.8,14.4,18);wall('laundry-stair','z',13.7,14.4,18)
# Fixed swing direction follows circulation. Horizontal wall: + opens north;
# vertical wall: + opens east. All hinges reviewed in actual native tests later.
swings={'master-entry':1,'bed2-entry':1,'bed3-entry':1,'office-entry':1,'ensuite-door':-1,'bath-entry':-1,'library-door':1,'front-entry':1,'service-exit':-1,'kitchen-bakery-door':1,'bakery-service':-1,'kitchen-service':1,'bakery-cross':1,'workshop-door':-1,'laundry-door':-1}
for obj in doors:
 if obj['kind']=='door':obj['swing']=swings[obj['id']]
# Hall/service/stair connections without partitions.
connections=[['hall','access'],['access','service'],['service','stairs'],['stairs','rooftop']]
furniture=[]
def furnish(id,room,kind,x,z,w,depth,h,rot=0,asset=None,collision=True):
 furniture.append(dict(id=id,room=room,kind=kind,x=x,z=z,w=w,d=depth,h=h,rotation=rot,asset=asset,collision=collision))
# Coordinates are centers and target footprint sizes, used by independent native builder.
furnish('master-bed','master','bed',3.38,1.18,1.52,2.0,.90,asset='old_bed_frame')
furnish('master-wardrobe','master','wardrobe',.75,3.04,.60,1.52,1.95,90,asset='modern_wooden_cabinet')
furnish('bed2-bed','bed2','bed',6.25,1.22,1.40,2.0,.83,asset='old_bed_frame')
furnish('bed2-wardrobe','bed2','wardrobe',7.60,2.58,.62,1.40,1.9,90,asset='modern_wooden_cabinet')
furnish('bed3-bed','bed3','bed',9.67,1.22,1.40,2.0,.83,asset='old_bed_frame')
furnish('bed3-wardrobe','bed3','wardrobe',11.00,2.58,.62,1.40,1.9,90,asset='modern_wooden_cabinet')
furnish('office-desk','office','desk',13.12,.72,2.15,.70,.76,asset=None)
furnish('office-chair','office','chair',13.13,1.86,.56,.60,.86,180,asset='dining_chair_02')
furnish('office-cabinet','office','cabinet',14.63,2.8,.45,1.18,1.3,90,asset='modern_wooden_cabinet')
furnish('family-sofa','living','sofa',.70,6.83,.82,2.65,.91,90,asset=None)
furnish('family-coffee','living','coffee table',1.45,7.20,1.15,.57,.43,90,asset='modern_coffee_table_01')
furnish('family-media','living','media cabinet',3.45,6.82,.46,1.45,.58,90,asset='modern_wooden_cabinet')
furnish('family-chair','living','lounge chair',2.27,8.19,.77,.76,.89,180,asset='mid_century_lounge_chair')
furnish('dining-table','living','dining table',5.4,7.24,1.75,.90,.76,asset=None)
for i,(x,z,rot) in enumerate([(4.92,6.52,0),(5.88,6.52,0),(4.92,7.96,180),(5.88,7.96,180)]):
 furnish('dining-seat-'+str(i),'living','dining chair',x,z,.47,.51,.86,rot,asset='dining_chair_02')
furnish('library-bookcase','library','bookcase',11.22,7.12,.40,2.65,2.10,90,asset='wooden_bookshelf_worn')
furnish('library-seat','library','reading chair',9.61,6.15,.80,.80,.88,135,asset='mid_century_lounge_chair')
furnish('library-side-table','library','side table',10.46,6.45,.46,.46,.56,asset='modern_coffee_table_01')
# Wet room fixtures, custom ceramic geometry. Leave entry and access unobstructed.
furnish('ensuite-shower','ensuite','shower',.85,.45,1.62,.82,2.13,None if False else 0,collision=False)
furnish('ensuite-wc','ensuite','toilet',.37,1.40,.43,.68,.78,90)
furnish('ensuite-vanity','ensuite','vanity',1.09,1.94,.78,.40,.82)
furnish('bath-shower','bath','shower',12.75,7.57,1.92,.72,2.13,collision=False)
furnish('bath-wc','bath','toilet',12.08,6.70,.45,.70,.78,90)
furnish('bath-vanity','bath','vanity',13.47,6.40,.49,.75,.84,90)
# Two distinct kitchen workspaces: no oversized island blocking the aisle.
furnish('kitchen-counter','kitchen','counter',7.34,11.05,.58,2.40,.90,90)
furnish('kitchen-sink','kitchen','sink',7.34,10.58,.55,.70,.93,90,collision=False)
furnish('kitchen-stove','kitchen','stove',9.95,12.73,.80,.68,.90,asset='electric_stove')
furnish('kitchen-tall','kitchen','fridge',9.94,9.45,.72,.73,1.89)
furnish('bakery-bench','bakery','pastry bench',11.92,9.38,2.55,.65,.92)
furnish('bakery-oven','bakery','oven',13.24,10.24,.76,.77,1.35,90)
furnish('bakery-mixer','bakery','stand mixer',11.14,9.39,.38,.40,.42,0,collision=False)
furnish('bakery-microwave','bakery','microwave',12.72,9.40,.47,.39,.31,asset='vintage_microwave',collision=False)
furnish('bakery-rack','bakery','ingredient rack',10.88,12.30,.50,.70,1.80,90,asset='worn_metal_rack')
furnish('workbench-south','workshop','electronics bench',9.10,17.55,3.52,.70,.91)
furnish('workbench-west','workshop','printer bench',7.38,16.35,.64,1.45,.91,90)
furnish('work-server','workshop','server rack',11.20,17.16,.62,.80,1.95)
furnish('work-toolchest','workshop','tool chest',10.98,15.35,.64,.48,.66,asset='metal_tool_chest')
furnish('printer-unit','workshop','3D printer',7.38,16.28,.46,.43,.50,collision=False)
furnish('electronics-station','workshop','electronics tools',8.77,17.55,.82,.42,.46,collision=False)
furnish('laundry-utility','laundry','washer dryer',12.19,17.47,.65,.67,1.73)
furnish('laundry-counter','laundry','utility sink',13.23,16.82,.60,1.22,.90,90)
plan=dict(version='A15',title='Courtyard L-house measured interior candidate',origin_canonical=[122,26],footprint_rects=[[0,0,15,9],[7,9,8,9]],wall_height=2.80,floor_level=.12,roof_level=3.10,rooms=rooms,walls=walls,doors=doors,windows=windows,connections=connections,furniture=furniture,roof={'lounge_rect':[7.6,9.8,5.60,7.22],'stair_opening':[13.7,14.0,1.3,3.35],'guard_height':1.10,'stair_width':1.10,'risers':16,'run_m':3.50},notes=['Concept for game, not building permit / structural or MEP certification.','Public entry directly into living/dining; bedroom hall separate; master ensuite private and shared bathroom off hall, kitchens separated by doors; electronics workshop separated by service hall.','Gross rectangles include wall allowance; actual clear dimensions reduce by wall thickness.','Roof deck and stair concept, dedicated service exit.'])
assert abs(sum(r['gross_m2'] for r in rooms)-207)<.01
for w in walls:
 prev=w['start']
 for o in sorted(w['openings'],key=lambda r:r['start']):
  assert o['start']>=prev-.001 and o['end']<=w['end']+.001,(w['id'],o)
  prev=o['end']
# Validate room ownership and connectivity rigorously at .05m resolution.
RES=.05;W,H=300,360
xx=(np.arange(W)+.5)*RES;zz=(np.arange(H)+.5)*RES;X,Z=np.meshgrid(xx,zz)
mask=np.zeros((H,W),int);ids={}
for i,r in enumerate(rooms,1):
 ids[r['id']]=i
 for x,z,w,h in r['rects']:
  rr=(X>=x)&(X<x+w)&(Z>=z)&(Z<z+h)
  assert not np.any(mask[rr]),('overlap',r['id'])
  mask[rr]=i
foot=(Z<9)|((X>=7)&(Z>=9))
assert np.array_equal(mask>0,foot)
graph={r['id']:set() for r in rooms};graph.update(outside=set(),rooftop=set())
for a,b in [x['rooms'] for x in doors]+connections:graph[a].add(b);graph[b].add(a)
todo=['outside'];seen=set()
while todo:
 a=todo.pop()
 if a in seen:continue
 seen.add(a);todo.extend(graph[a]-seen)
assert set(graph)==seen
# Actual horizontal clearances at person-scale using walls and major furniture.
# Doors are assumed open, no swing clearance certification.
obs=~foot
for w in walls:
 occupied=np.ones_like(obs,dtype=bool)
 a=X if w['axis']=='x' else Z;perp=Z if w['axis']=='x' else X
 occupied=(a>=w['start'])&(a<=w['end'])&(abs(perp-w['fixed'])<=w['thickness']/2)
 for o in w['openings']:
  if o['kind'] in ['door','passage']:occupied&=~((a>o['start'])&(a<o['end']))
 obs|=occupied
for f in furniture:
 if not f['collision']:continue
 obs|=(abs(X-f['x'])<f['w']/2)&(abs(Z-f['z'])<f['d']/2)
clear=distance_transform_edt(~obs)*RES
walkable=clear>=.30
labels,count=label(walkable)
entry_idx=(int(8.5/RES),int(3.35/RES));component=labels[entry_idx]
assert component>0
reach={}
for r in rooms:
 area=labels[mask==ids[r['id']]]
 reach[r['id']]=bool(np.any(area==component))
print('HOUSE_PLAN_GROSS',sum(r['gross_m2'] for r in rooms),'graph',len(seen),'reachable',reach,flush=True)
assert all(reach.values()),[k for k,v in reach.items() if not v]
(OUT/'house-plan.json').write_text(json.dumps(plan,indent=2))
(qa/'plan-validation.json').write_text(json.dumps({'gross_area_m2':207,'room_count':len(rooms),'connected_graph':sorted(seen),'open_door_floor_navigation_radius_m':.30,'open_door_reachable_rooms':reach,'wall_thickness_m':[.13,.20],'warning':'2D open-door clearance only, stair slope and physical door swing require actual native test; not building code certification.'},indent=2))
# Accurate diagram for visual review: scaled plan, furniture, door openings.
s=72;pad=58;im=Image.new('RGB',(W//20*s+pad*2+250,H//20*s+pad*2),'#e9e7df');draw=ImageDraw.Draw(im)
font=ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf',14);bold=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',15)
colors={'private':'#d2dacf','wet':'#a9c5d5','circulation':'#eee8d5','public':'#e5d2b6','food':'#e5c8aa','work':'#b8bfbb','support':'#d5d0c7'}
def xy(x,z):return pad+x*s,pad+z*s
for r in rooms:
 for x,z,w,h in r['rects']:draw.rectangle([xy(x,z),xy(x+w,z+h)],fill=colors[r['category']],outline='#968f82',width=1)
for f in furniture:
 x,z,w,h=f['x'],f['z'],f['w'],f['d'];draw.rounded_rectangle([xy(x-w/2,z-h/2),xy(x+w/2,z+h/2)],radius=3,outline='#4d554d',fill='#c0b3a0' if f['collision'] else '#8d9c9d',width=1)
for w in walls:
 start=w['start'];axis=w['axis'];fi=w['fixed']
 def line(a,b,color,width):draw.line([xy(a,fi) if axis=='x' else xy(fi,a),xy(b,fi) if axis=='x' else xy(fi,b)],fill=color,width=width)
 for o in sorted(w['openings'],key=lambda x:x['start']):
  line(start,o['start'],'#34433a',max(3,round(w['thickness']*s)))
  line(o['start'],o['end'],'#508b9a' if o['kind']=='window' else '#f4eedb',4)
  start=o['end']
 line(start,w['end'],'#34433a',max(3,round(w['thickness']*s)))
for r in rooms:
 x,z,w,h=max(r['rects'],key=lambda a:a[2]*a[3]);tx,tz=xy(x+w*.5,z+h*.52)
 text=r['name']+'\n'+str(r['gross_m2'])+' m²'
 draw.multiline_text((tx,tz),text,font=bold,fill='#17251e',anchor='mm',align='center',stroke_width=1,stroke_fill='#f1eee4')
draw.text((pad,20),'ELY FARM / A15  •  L-HOUSE INTERIOR (gross 207 m²)',font=bold,fill='#12221a')
draw.text((pad,xy(0,18)[1]+15),'North ↑  |  Local metres  |  Canonical location x122,z26',font=font,fill='#243328')
legendx=pad+15*s+28
for j,(name,color) in enumerate(colors.items()):
 y=pad+35*j;draw.rectangle([legendx,y,legendx+23,y+19],fill=color,outline='#536157');draw.text((legendx+32,y),name.title(),font=font,fill='#243328')
draw.text((legendx,pad+280),'Roof lounge over wing\nStair: 16 rises / 3.50m run\nWindow: teal\nDoor: pale opening\nEntry → living\nService exit → yard',font=font,fill='#243328',spacing=8)
im.save(qa/'measured-plan.png')
print('HOUSE_PLAN_VALID',qa)
