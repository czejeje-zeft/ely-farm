"""
A full-scale architectural scene, built independently from the earlier procedural
site blocks. Coordinates in meters and the Rev07 L-footprint are preserved.
The photoreal view is Cycles rendering of this geometry, not an AI concept image.
"""
import bpy, math, random, json, struct, os
from mathutils import Vector, Matrix
from pathlib import Path
from math import sin,cos,pi
D=Path(__file__).resolve().parent/'dist';ROOT=D.parent
MODE=os.getenv('MODE','house'); OUT=Path(os.getenv('OUTPUT','/tmp/estate-v5/house-preview.jpg'))
rng=random.Random(27306)
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene; s.unit_settings.system='METRIC'
def collection(name):
 c=bpy.data.collections.new(name);s.collection.children.link(c);return c
arch=collection('ARCHITECTURE | scalable model');garden=collection('GARDEN | actual vegetation');context=collection('CONTEXT | landscaped surroundings');lights=collection('LIGHTING')
def move(o,c):
 for old in list(o.users_collection):old.objects.unlink(o)
 c.objects.link(o);return o
def point(x,z,h):return (x-129,35-z,h)
worldOrigin=bpy.data.objects.new('World material coordinates',None);context.objects.link(worldOrigin)
def color(c):return tuple(c) if len(c)==4 else (*c,1)
cache={}
def mat(name,col=(.5,.5,.5),rough=.65,metal=0,tex=None,repeat=1.0,uv=False,normal=None,roughtex=None,trans=0,ior=1.45,subsurface=0):
 if name in cache:return cache[name]
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=color(col);nt=m.node_tree;n=nt.nodes;l=nt.links;b=n.get('Principled BSDF')
 b.inputs['Base Color'].default_value=color(col);b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal;b.inputs['Transmission Weight'].default_value=trans;b.inputs['IOR'].default_value=ior
 if subsurface:b.inputs['Subsurface Weight'].default_value=subsurface
 if tex:
  tc=n.new('ShaderNodeTexCoord');tc.object=worldOrigin;mp=n.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(repeat,repeat,repeat);l.new(tc.outputs['UV' if uv else 'Object'],mp.inputs['Vector'])
  def im(path,nc=False):
   o=n.new('ShaderNodeTexImage');o.image=bpy.data.images.load(str(D/path),check_existing=True)
   if nc:
    try:o.image.colorspace_settings.name='Non-Color'
    except:pass
   if not uv:o.projection='BOX';o.projection_blend=.08
   l.new(mp.outputs['Vector'],o.inputs[0]);return o
  q=im(tex);mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=.62;mix.inputs[2].default_value=color(col);l.new(q.outputs[0],mix.inputs[1]);l.new(mix.outputs[0],b.inputs['Base Color'])
  if normal:
   nm=n.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.55;l.new(im(normal,True).outputs[0],nm.inputs['Color']);l.new(nm.outputs[0],b.inputs['Normal'])
  if roughtex:l.new(im(roughtex,True).outputs[0],b.inputs['Roughness'])
  if tex.endswith('.png'):l.new(q.outputs['Alpha'],b.inputs['Alpha'])
 m['v5_texture']=tex or '';m['v5_normal']=normal or '';m['v5_roughtex']=roughtex or '';m['v5_repeat']=repeat;m['v5_uv']=uv;m['v5_color']=color(col);m['v5_roughness']=rough;m['v5_metallic']=metal;m['v5_trans']=trans;m['v5_ior']=ior
 cache[name]=m;return m
wood=mat('Oiled tropical hardwood',(.44,.26,.12),.42,tex='textures/oak_diff.jpg',repeat=.57,normal='textures/oak_nor_gl.jpg',roughtex='textures/oak_rough.jpg')
wood2=mat('Dark hardwood',(.24,.135,.065),.48,tex='textures/oak_diff.jpg',repeat=.75,normal='textures/oak_nor_gl.jpg')
wood_variants=[mat(f'Deck timber board {i}',(.45+rng.uniform(-.06,.06),.27+rng.uniform(-.04,.04),.13+rng.uniform(-.025,.025)),.47,tex='textures/oak_diff.jpg',repeat=.8,normal='textures/oak_nor_gl.jpg',roughtex='textures/oak_rough.jpg') for i in range(5)]
stone=mat('Weathered natural grey stone',(.48,.45,.37),.75,tex='textures/stackstone_diff.jpg',repeat=.8,normal='textures/stackstone_nor_gl.jpg',roughtex='textures/stackstone_rough.jpg')
stonevar=[mat(f'Individual irregular fieldstones {i}',(.35+i*.04,.37+i*.032,.32+i*.038),.86,tex='textures/stackstone_diff.jpg',repeat=1.3,normal='textures/stackstone_nor_gl.jpg') for i in range(5)]
mortar=mat('Masonry joints',(.19,.18,.15),.96)
plaster=mat('Warm mineral plaster',(.71,.68,.60),.89)
dark=mat('Blackened aluminium',(.042,.049,.043),.29,.55)
roofmat=mat('Graphite standing seam roof',(.065,.075,.067),.37,.45)
concrete=mat('Concrete, warm gray',(.42,.40,.35),.9,tex='textures/stone_diff.jpg',repeat=.75,normal='textures/stone_nor_gl.jpg')
glass=mat('Clear architectural glass',(.91,.98,.96),.045,trans=1,ior=1.46)
cloth=mat('Unbleached linen',(.77,.72,.61),.94,subsurface=.08)
indoor=mat('Interior cream',(.70,.64,.51),.84)
leafmat=mat('Glossy broad tropical leaf',(.095,.25,.056),.43,subsurface=.10)
soil=mat('Dark moist tropical soil',(.245,.165,.095),.94,tex='textures/field_diff.jpg',repeat=1.8,normal='textures/field_nor_gl.jpg',roughtex='textures/field_rough.jpg')
lawn=mat('Real dense short grass photogrammetry',(.83,.92,.78),.88,tex='textures/lawn_v5_diff.jpg',repeat=1.05,normal='textures/lawn_v5_normal.jpg',roughtex='textures/lawn_v5_rough.jpg',uv=True)
dirt=mat('Compact gravel path',(.36,.30,.22),.9,tex='textures/gravel_diff.jpg',repeat=1.65,normal='textures/gravel_nor_gl.jpg')
def bevel(o,r=.014,seg=2):
 if not r:return o
 m=o.modifiers.new('Real microscopic edge radius','BEVEL');m.width=r;m.segments=seg;m.limit_method='ANGLE'
 n=o.modifiers.new('Weighted corner normals','WEIGHTED_NORMAL');n.keep_sharp=True
 return o
def box(name,x,z,w,d,h,y,ma,c=arch,b=.012):
 v=[(x+xx,z+zz,y+yy) for yy in [0,h] for zz in [0,d] for xx in [0,w]]
 faces=[(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)]
 o=mesh(name,v,faces,ma,c);bevel(o,min(b,w/4,d/4,h/4));return o
def beam(name,a,b,w,h,ma,c=arch):
 a=Vector(point(*a));b=Vector(point(*b));v=b-a;Q=v.to_track_quat('Z','Y');mid=(a+b)/2
 verts=[mid+Q@Vector((xx*w/2,yy*h/2,zz*v.length/2)) for zz in [-1,1] for yy in [-1,1] for xx in [-1,1]]
 m=bpy.data.meshes.new(name);m.from_pydata(verts,[],[(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)]);m.update();m.materials.append(ma);o=bpy.data.objects.new(name,m);c.objects.link(o);bevel(o,min(.008,w*.18,h*.18));return o
def mesh(name,verts,faces,ma,c=arch,smooth=False,uvs=None):
 m=bpy.data.meshes.new(name);m.from_pydata([point(*q) for q in verts],[],[tuple(reversed(f)) for f in faces]);m.update();m.materials.append(ma)
 if uvs:
  uv=m.uv_layers.new()
  for loop in m.loops:uv.data[loop.index].uv=uvs[loop.vertex_index]
 if smooth:
  for poly in m.polygons:poly.use_smooth=True
 o=bpy.data.objects.new(name,m);c.objects.link(o);return o
def groundpatch(name,x,z,w,d,ma,c=context,step=.55,base=0):
 nx=max(2,int(w/step));nz=max(2,int(d/step));v=[];uv=[];f=[]
 for j in range(nz+1):
  for i in range(nx+1):
   xx=x+w*i/nx;zz=z+d*j/nz;hh=base+.006*sin(xx*8.2+zz*7.8)+.009*sin(xx*2.7+zz*3.4)
   v.append((xx,zz,hh));uv.append(((xx-x)/.72,(zz-z)/.72))
 for j in range(nz):
  for i in range(nx):
   k=j*(nx+1)+i;f.append((k,k+1,k+nx+2,k+nx+1))
 return mesh(name,v,f,ma,c,smooth=True,uvs=uv)
def slab(name,coords,z0,z1,ma,c=arch,b=.008):
 n=len(coords);v=[(x,z,z0) for x,z in coords]+[(x,z,z1) for x,z in coords]
 f=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 o=mesh(name,v,f,ma,c);bevel(o,b);return o
def cylinder(name,x,z,r,h,y,ma,c=arch,vertices=12):
 p=[(x+cos(2*pi*i/vertices)*r,z+sin(2*pi*i/vertices)*r,y+yy) for yy in [0,h] for i in range(vertices)]
 f=[tuple(range(vertices-1,-1,-1)),tuple(range(vertices,vertices*2))]+[(i,(i+1)%vertices,(i+1)%vertices+vertices,i+vertices) for i in range(vertices)]
 return mesh(name,p,f,ma,c,smooth=True)
SC={}
def sphere(name,x,z,h,sc,ma,c=arch):
 key=ma.name
 if key not in SC:
  vv=[];ff=[];nr=10;ns=18
  for j in range(nr+1):
   a=j*pi/nr
   for k in range(ns):
    b=k*2*pi/ns;vv.append((sin(a)*cos(b),sin(a)*sin(b),cos(a)))
  for j in range(nr):
   for k in range(ns):
    i=j*ns+k;ff.append((i,j*ns+(k+1)%ns,(j+1)*ns+(k+1)%ns,i+ns))
  me=bpy.data.meshes.new(name);me.from_pydata(vv,[],ff);me.update();me.materials.append(ma)
  for poly in me.polygons:poly.use_smooth=True
  SC[key]=me
 o=bpy.data.objects.new(name,SC[key]);c.objects.link(o);o.location=point(x,z,h);o.scale=sc;return o
def area(name,x,z,h,power,size,look):
 li=bpy.data.lights.new(name,'AREA');li.energy=power;li.shape='DISK';li.size=size;li.color=(1,.81,.59);o=bpy.data.objects.new(name,li);lights.objects.link(o);o.location=point(x,z,h);o.rotation_euler=(Vector(point(*look))-o.location).to_track_quat('-Z','Y').to_euler()
def packed(name):
 desc=json.load(open(D/'models'/f'{name}.json'));blob=(D/'models'/f'{name}.bin').read_bytes();objs=[]
 for j,d in enumerate(desc):
  nv,ni=d['verts'],d['indices'];v=struct.unpack_from('<'+str(nv*3)+'f',blob,d['pos']);u=struct.unpack_from('<'+str(nv*2)+'f',blob,d['uv']);idx=struct.unpack_from('<'+str(ni)+'I',blob,d['index'])
  m=bpy.data.meshes.new(name+str(j));m.from_pydata([(v[k],-v[k+2],v[k+1]) for k in range(0,len(v),3)],[],[idx[k:k+3] for k in range(0,len(idx),3)]);m.update();uv=m.uv_layers.new()
  for loop in m.loops:uv.data[loop.index].uv=(u[loop.vertex_index*2],1-u[loop.vertex_index*2+1])
  for poly in m.polygons:poly.use_smooth=True
  t=d['textures'];ma=mat(name+' source '+str(j),(.9,.91,.84),.77,tex='models/'+t[0],repeat=1,uv=True,normal='models/'+t[1] if t[1] else None,subsurface=.05 if name in ('fern','flower','flower2','flower3','shrub','turf','tree','tree2') else 0)
  m.materials.append(ma);objs.append(m)
 return objs
P={}
def asset(name,x,z,h,k,rot=0,c=garden,scale=None):
 if name not in P:P[name]=packed(name)
 for m in P[name]:
  o=bpy.data.objects.new(name,m);c.objects.link(o);o.location=point(x,z,h);o.scale=scale or (k,k,k);o.rotation_euler.z=rot
def full_tree(asset_id,variant):
 p=Path('/tmp/estate-assets')/asset_id/(asset_id+'_1k.gltf')
 if not p.exists():return None
 before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(p))
 src=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
 if not src:return None
 bounds=[]
 for o in src:
  bounds += [o.matrix_world@Vector(v) for v in o.bound_box]
 lo=Vector(tuple(min(v[k] for v in bounds) for k in range(3)));hi=Vector(tuple(max(v[k] for v in bounds) for k in range(3)))
 copies=[]
 for o in src:
  ma=o.matrix_world.copy();m=o.data.copy();m.transform(ma)
  for vert in m.vertices:vert.co.z-=lo.z
  copies.append(m)
  for col in list(o.users_collection):col.objects.unlink(o)
 height=hi.z-lo.z;width=hi.x-lo.x
 return copies,height,width
Trees={}
def tree(x,z,height,crown,variant,c=context,full=False):
 if os.getenv('EXPORT_ONLY'):return
 key=(variant,full)
 if key not in Trees:
  fullasset=full_tree('jacaranda_tree' if variant else 'island_tree_01',variant) if full else None
  if fullasset:Trees[key]=fullasset
  else:
   n='tree2' if variant else 'tree'
   if n not in P:P[n]=packed(n)
   Trees[key]=(P[n],1.0,1.2542 if variant else .9458)
 meshes,h,w=Trees[key];sc=crown*2/w;rot=rng.random()*6.28
 for m in meshes:
  o=bpy.data.objects.new('Mature broadleaf canopy',m);c.objects.link(o);o.location=point(x,z,0.03);o.scale=(sc,sc,height/h);o.rotation_euler.z=rot
def stone_column(x,z,w,d,height,y=0):
 box('Stone core with mortar',x,z,w,d,height,y,mortar,b=.007)
 for side in range(4):
  sidew=w if side<2 else d
  pos=0
  while pos<height-.03:
   course=min(rng.uniform(.22,.39),height-pos);a=0
   while a<sidew-.025:
    sw=min(rng.uniform(.19,.42),sidew-a)
    gap=.012;h0=y+pos+gap;h1=y+pos+course-gap
    if sw<.06:break
    corners=[(gap,h0+rng.uniform(0,.022)),(sw-gap,h0),(sw-gap,h1-rng.uniform(0,.027)),(gap,h1)]
    def cv(u,h,offset):
     if side==0:return (x+a+u,z-offset,h)
     if side==1:return (x+a+u,z+d+offset,h)
     if side==2:return (x-offset,z+a+u,h)
     return (x+w+offset,z+a+u,h)
    verts=[cv(u,h,.018) for u,h in corners]+[cv(u,h,rng.uniform(.047,.074)) for u,h in corners]
    ob=mesh('Rough individual stone veneer',verts,[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],rng.choice(stonevar));bevel(ob,.015)
    a+=sw
   pos+=course
def panelZ(x,z,w,base,h):
 box('Glazing panel',x,z,w,.038,h,base,glass,b=.003)
 for xx in [x-.035,x+w-.035]:box('Dark glazing jamb',xx,z-.035,.075,.11,h+.12,base-.06,dark,b=.005)
 for yy in [base-.065,base+h]:box('Glazing head and sill',x,z-.035,w,.11,.065,yy,dark,b=.004)
def panelX(x,z,d,base,h):
 box('Glazing pane',x,z,.038,d,h,base,glass,b=.003)
 for zz in [z-.035,z+d-.035]:box('Glazing jamb',x-.035,zz,.11,.075,h+.12,base-.06,dark,b=.005)
 for yy in [base-.06,base+h]:box('Glazing sill/head',x-.035,z,.11,d,.065,yy,dark,b=.004)
# Global continuous ground for local close-up; plot geometry comes from plan, not camera image.
box('Earth below garden',95,5,80,70,.15,-.17,soil,context,b=0)
groundpatch('Continuous natural manicured lawn',100,10,65,55,lawn,context,step=.8,base=.006)
# Mature trees use the plan’s residential-ring centers. Two landscape shade trees in home buffer
# are a conceptual yard planting addition, not an alteration of cultivated acreage.
if MODE=='house':
 treepts=[(104,19,10,4.6),(104,29,9,4.5),(104,39,9,4.2),(104,49,10,5.0),(104,59,10,4.5),(154,19,11,5.2),(154,30,9,4.8),(154,41,11,5.4),(154,52,10,4.6),(154,62,9.5,4.6),(115,14,9,4.0),(126,14,9,3.6),(137,14,10,4.5)]
 for j,(x,z,h,r) in enumerate(treepts): tree(x,z,h,r,j%2,context,full=j in (2,3,4,5,7))
 tree(113,29,11.0,5.1,1,garden,True);tree(112.5,55,10.5,5.0,0,garden,True)
 for i in range(28):
  x=85+rng.random()*95;z=7+rng.random()*67
  if 100<x<163 and 12<z<65:continue
  tree(x,z,rng.uniform(8,15),rng.uniform(3.8,6.4),i%2,context,False)
 # house footprint/foundation
 poly=[(122,26),(137,26),(137,44),(129,44),(129,35),(122,35)]
 slab('Raised L footprint masonry',poly,.08,.62,concrete,b=.025);slab('Hardwood living floor',poly,.62,.78,wood,b=.008)
 base=.78;top=3.78;H=top-base
 # back and end walls form actual enclosure
 box('Back structural wall',122,26,15,.23,H,base,plaster)
 box('Eastern structural wall',136.76,26,.24,18,H,base,plaster)
 box('Southern bedroom service wall',129,43.76,8,.24,H,base,plaster)
 # Western facade high glazing and stone piers
 stone_column(122,26,.54,.56,H,base)
 for z in [26.6,28.4,30.2,32.0]:panelX(122.13,z,1.75,base+.09,2.73)
 box('West low sill',122,26.56,.22,7.92,.12,base,wood2)
 # Living room front - actual sliding glass with multiple mullions and timber beam
 stone_column(122,34.40,.53,.60,H,base)
 for x,w in [(122.57,1.58),(124.17,1.58),(125.77,1.58),(127.37,1.42)]:panelZ(x,34.93,w,base+.07,2.72)
 box('Lintel above sliding glazing',122.5,34.65,6.38,.34,.29,3.52,wood2)
 # Courtyard wing: structural stone pier, timber side, recessed doors.
 stone_column(128.97,35.0,.59,.61,H,base);stone_column(128.97,43.33,.6,.67,H,base)
 for z in [35.7,37.52,39.34,41.16]:panelX(129.06,z,1.76,base+.10,2.66)
 box('Wing glazing lintel',129,35.53,.32,7.84,.30,3.49,wood)
 # Wood cladding, individual ventilated battens and dark window frames on front edges
 for z in [26.3+i*.17 for i in range(49)]:
  box('Vertical timber rainscreen board',136.97,z,.044,.135,H-.06,base+.03,wood if int(z*10)%3 else wood2,b=.002)
 for z in [35.30+i*.17 for i in range(49)]:
  if z<43.66:box('Wing exterior rainscreen',136.97,z,.044,.135,H-.06,base+.03,wood2,b=.003)
 for i in range(50):
  xx=129.07+i*.156
  box('South wing timber rainscreen',xx,43.98,.134,.055,H-.06,base+.03,wood,b=.003)
 # main triangular gables and exposed beams
 eL,eR,ridge=4.13,3.98,5.54;xl,xr,xc=121.05,138.05,129.20;zn,zs=24.75,36.40
 for z in [26.04,34.99]:
  for a,b,y0,y1 in [(122,129.2,eL,ridge),(129.2,137,ridge,eR)]:
   mesh('Clerestory triangular facade',[(a,z,top),(b,z,top),(b,z,y1-.18),(a,z,y0-.18)],[(0,1,2,3)],glass)
   beam('Exposed diagonal gable frame',(a,z,y0-.14),(b,z,y1-.14),.19,.24,wood2)
  beam('Exposed timber tie',(122,z,top),(137,z,top),.21,.27,wood)
  for xx in [123.6,125.38,127.16,129.0,130.75,132.5,134.3,136.05]:
   y=eL+(ridge-eL)*(xx-xl)/(xc-xl) if xx<xc else ridge+(eR-ridge)*(xx-xc)/(xr-xc)
   beam('Clerestory timber mullion',(xx,z,top),(xx,z,y-.15),.10,.10,wood)
 # roof faces plus standing seams continuous from eave to ridge
 for a,b,ha,hb in [(xl,xc,eL,ridge),(xc,xr,ridge,eR)]:
  verts=[(a,zn,ha),(b,zn,hb),(b,zs,hb),(a,zs,ha)]
  o=mesh('Standing seam metal roof',verts,[(0,1,2,3)],roofmat);solid=o.modifiers.new('Roof thickness','SOLIDIFY');solid.thickness=.08;bevel(o,.008)
  for zz in [zn+.10+i*.47 for i in range(int((zs-zn)/.47))]:
   beam('Standing seam folded metal ridge',(a,zz,ha+.033),(b,zz,hb+.033),.025,.022,roofmat)
   beam('Exposed timber roof rafter',(a,zz,ha-.18),(b,zz,hb-.18),.085,.13,wood2)
  for zz in [zn,zs]:
   beam('Deep cedar fascia',(a,zz,ha-.085),(b,zz,hb-.085),.22,.18,wood)
  beam('Outer fascia',(a,zn,ha-.065),(a,zs,ha-.065),.19,.18,wood2)
 beam('Ridge flashing',(xc,zn,ridge+.035),(xc,zs,ridge+.035),.14,.095,dark)
 # flat wing roof and planted roof terrace
 box('Wing roof structural slab',128.70,35,8.60,9.36,.27,3.82,roofmat,b=.025)
 box('Wing roof terrace top with drainage',129.03,35.2,7.96,8.6,.09,4.09,wood,b=.008)
 for i in range(53):
  xx=129.07+i*.149
  box('Roof decking individual board',xx,35.24,.138,8.52,.035,4.18,wood_variants[i%5],b=.002)
 for x,z in [(129.12,43.66),(130.98,43.66),(132.84,43.66),(134.7,43.66),(136.64,43.66),(136.64,41.58),(136.64,39.50),(136.64,37.42),(136.64,35.34)]:
  box('Roof safety guardrail post',x,z,.075,.075,1.05,4.22,dark,b=.004)
 for y in [4.65,5.26]:
  beam('Terrace railing horizontal',(129.12,43.66,y) if False else (129.12,43.66,y),(136.64,43.66,y),.045,.045,dark)
  beam('Terrace railing horizontal',(136.64,35.34,y),(136.64,43.66,y),.045,.045,dark)
 # Note beam coordinate convention x,z,h; correct guardrail endpoints using tuples x,z,h.
 # Depth and warm lamps through clear glass
 box('Internal partition',128.68,26.3,.14,7.4,H,base,indoor)
 box('Wing internal partition',129.3,39.7,7.1,.13,H,base,indoor)
 asset('sofa',125.4,31.1,.80,1.25,0,arch);asset('coffee',125.55,32.25,.80,1.0,1.57,arch)
 asset('armchair',123.4,31.4,.80,.9,1.2,arch);asset('armchair',127.2,32.1,.80,.9,-1.2,arch)
 for k in range(4):
  box('Bookshelf oak horizontal',134.8,40.08,1.58,.37,.045,.93+k*.45,wood2,b=.003)
  for j in range(10):
   col=[(.23,.16,.10),(.17,.26,.21),(.43,.23,.15),(.43,.41,.30)][j%4]
   ma=mat('Book '+str(j%4),col,.72)
   box('Book spine',134.84+j*.145,40.10,.12,.27,.29+(j%3)*.025,.98+k*.45,ma,b=.002)
 box('Bookshelf side',134.73,40.07,.065,.39,2.0,.81,wood);box('Bookshelf side',136.41,40.07,.065,.39,2.0,.81,wood)
 # Partially drawn linen drapes inside wing, actual folds.
 verts=[];faces=[];n=60
 for i in range(n+1):
  z=40.3+3.05*i/n;x=129.34+.07*sin(i*1.95)
  verts+=[(x,z,.90),(x,z,3.53)]
 for i in range(n):faces.append((2*i,2*i+1,2*i+3,2*i+2))
 mesh('Soft linen curtains',verts,faces,cloth,smooth=True)
 # Lanterns (small scale, warm practical light)
 emit=mat('Warm amber lamp shade',(.8,.45,.18),.48)
 bs=emit.node_tree.nodes.get('Principled BSDF');bs.inputs['Emission Color'].default_value=(1.0,.66,.25,1);bs.inputs['Emission Strength'].default_value=2.0
 for x,z in [(122.9,32.0),(126.7,31.8),(132.3,37.2)]:
  cylinder('Pendant cable',x,z,.012,.74,3.22,dark);sphere('Warm spherical pendant',x,z,3.07,(.155,.155,.185),emit);area('Pendant fill',x,z,2.95,22,.30,(x,z,1.8))
 # Deck with small gaps, materials, patio soft furniture and sun shading
 box('Deck raised timber frame',114,35,15,5.5,.37,.06,wood2,b=.014)
 box('Return walkway deck',122.7,40.5,6.3,5.2,.37,.06,wood2,b=.014)
 for x0,z0,w,d in [(114,35,15,5.5),(122.7,40.5,6.3,5.2)]:
  for i in range(int(w/.145)):
   box('Hand laid timber deck plank',x0+i*.145,z0,.136,d,.055,.43,wood_variants[i%5],b=.004)
 for w,z0,h in [(4.0,45.70,.36),(4.25,46.08,.23),(4.5,46.46,.11)]:
  box('Wide natural stone entry stairs',124-(w/2),z0,w,.43,h,.025,stone,b=.025)
 # warm timber pergola, cantilever roof overhang extends courtyard side
 for x,z in [(114.25,35.55),(119.67,35.55),(114.25,40.19),(119.67,40.19)]:
  box('Solid hardwood pergola column',x,z,.19,.19,3.0,.48,wood2,b=.012)
 for z in [35.45,40.09]:
  beam('Pergola main beam',(114.1,z,3.54),(120.1,z,3.54),.24,.29,wood)
 for i in range(16):
  x=114.2+i*.38;beam('Pergola timber slats',(x,35.2,3.68),(x,40.5,3.68),.105,.155,wood2)
 asset('sofa',115.65,36.6,.49,1.15,0,arch);asset('armchair',117.55,37.97,.49,1.0,-pi/2,arch);asset('armchair',114.6,38.45,.49,.95,pi/2,arch);asset('coffee',116.24,38.25,.49,1.0,0,arch)
 asset('outdoor',124.60,42.1,.49,1.12,pi/2,arch)
 asset('potted',120.1,36.1,.49,2.6,0,arch);asset('potted',126.7,45.3,.49,3.0,.3,arch);asset('potted',135.95,42.8,4.23,2.7,0,arch)
 asset('armchair',131.18,37.4,4.23,1.05,1.7,arch);asset('armchair',131.18,39.2,4.23,1.05,1.4,arch);asset('coffee',132.6,38.3,4.23,.85,0,arch)
 # natural stepping stones are individually irregular, rather than pale rectangles
 for i in range(8):
  x=122.85+rng.uniform(-.23,.23);z=47.2+.85*i
  poly=[(x+cos(a)*rng.uniform(.62,.85),z+sin(a)*rng.uniform(.32,.44)) for a in [k*2*pi/8 for k in range(8)]]
  slab('Irregular dark natural flagstone',poly,.018,.075,stonevar[i%len(stonevar)],garden,b=.022)
 # Sculpted mulch beds and varied plant mass in the house grounds
 def patch(x0,z0,w,d,count,flowers=True):
  # irregular bed outline, no crisp toy rectangles
  poly=[(x0+w*.5+w*.5*cos(a)*(1+rng.uniform(-.04,.04)),z0+d*.5+d*.5*sin(a)*(1+rng.uniform(-.07,.07))) for a in [i*2*pi/24 for i in range(24)]]
  slab('Organic dark mulch planting bed',poly,.02,.065,soil,garden,b=.008)
  for i in range(count):
   a=rng.random()*2*pi;r=math.sqrt(rng.random())*.85;x=x0+w/2+cos(a)*w/2*r;z=z0+d/2+sin(a)*d/2*r
   if flowers and i%5 in (0,1,2):
    n=['flower','flower2','flower3'][i%3];k=rng.uniform(.63,1.25)
   else:n=['fern','shrub'][i%2];k=rng.uniform(.42,.91)
   asset(n,x,z,.065,k,rng.random()*2*pi)
 for args in [(112.1,40.5,3.5,7.5,62),(112.3,23.3,3.5,8.8,54),(116.9,45.0,4.9,2.2,48),(126.4,47.5,3.4,1.8,35),(138.0,30,2.7,12,70),(117.0,51.8,3.5,2.8,46),(124.8,52.2,4.1,3.8,57)]:
  patch(*args)
 # Grass mesh, at realistic 5-10 cm height; deliberately not giant broad leaves.
 def ok(x,z):
  if 121.6<x<137.4 and 25.6<z<44.4 and (z<35.5 or x>128.6):return False
  if 113.8<x<129.2 and 34.8<z<40.7:return False
  if 122.5<x<129.2 and 40.3<z<46.8:return False
  if 121.9<x<123.8 and 46.3<z<54:return False
  return True
 for i in range(54):
  for j in range(66):
   x=108+i*.62+rng.uniform(-.16,.16);z=18+j*.62+rng.uniform(-.14,.14)
   if x>143 or z>61 or not ok(x,z):continue
   asset('turf',x,z,.02,1,rng.random()*6.28,garden,scale=(1.01,1.01,rng.uniform(.58,.94)))
 # Real mossy boulders, actual surface variation along garden edges.
 rpath=Path('/tmp/estate-assets/rock_moss_set_01/rock_moss_set_01_1k.gltf')
 if rpath.exists():
  old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(rpath));rocks=[o for o in bpy.data.objects if o not in old and o.type=='MESH']
  for o in rocks:
   for col in list(o.users_collection):col.objects.unlink(o)
  for i in range(14):
   o=bpy.data.objects.new('Weathered moss landscape rock',rocks[i%len(rocks)].data);garden.objects.link(o);o.location=point(112+rng.uniform(.3,2.6),40+rng.uniform(0,8),.09);k=rng.uniform(.11,.33);o.scale=(k,k,k);o.rotation_euler.z=rng.random()*2*pi
 camera_eye=(111.9,50.8,1.64);target=(128.7,35.7,2.35);lens=31
else:
 # Indonesian tropical protected cropping: galvanised steel, translucent UV film,
 # insect screen, access doors, moist raised beds, crop and irrigation detail.
 box('Farm soil',45,49,90,80,.15,-.15,soil,context,b=0)
 box('Narrow approach grass verge',110,75,7,25,.025,.005,lawn,context,b=0)
 gravelUV=mat('Photographic gravel approach',(.58,.51,.40),.88,tex='textures/gravel_diff.jpg',uv=True,repeat=1,normal='textures/gravel_nor_gl.jpg');groundpatch('Detailed gravel greenhouse approach',65,100,55,5,gravelUV,context,step=.45,base=.04)
 galvanised=mat('Brushed galvanised steel',(.68,.71,.69),.36,.46)
 darksteel=mat('Galvanised joining plates',(.21,.25,.23),.42,.5)
 pvc=mat('Black drip irrigation hose',(.028,.034,.030),.65)
 film=mat('Greenhouse moulded UV polyethylene',(.94,.97,.90),.32,trans=.30,ior=1.46)
 # True translucent diffusing film: not solid white panels.
 fnt=film.node_tree;fn=fnt.nodes;fl=fnt.links;transparent=fn.new('ShaderNodeBsdfTransparent');blend=fn.new('ShaderNodeMixShader');blend.inputs[0].default_value=.45;fl.new(transparent.outputs[0],blend.inputs[1]);fl.new(fn.get('Principled BSDF').outputs[0],blend.inputs[2]);fl.new(blend.outputs[0],fn.get('Material Output').inputs['Surface'])
 screen=mat('Insect screen polyester fine weave',(.58,.61,.56),.82)
 sn=screen.node_tree;nn=sn.nodes;ll=sn.links;uv=nn.new('ShaderNodeTexCoord');mapping=nn.new('ShaderNodeMapping');mapping.inputs['Scale'].default_value=(260,190,1);ll.new(uv.outputs['UV'],mapping.inputs['Vector'])
 wave1=nn.new('ShaderNodeTexWave');wave1.wave_type='BANDS';wave1.bands_direction='X';wave1.inputs['Scale'].default_value=1;wave1.inputs['Distortion'].default_value=0
 wave2=nn.new('ShaderNodeTexWave');wave2.wave_type='BANDS';wave2.bands_direction='Y';wave2.inputs['Scale'].default_value=1
 for w in [wave1,wave2]:ll.new(mapping.outputs[0],w.inputs['Vector'])
 m1=nn.new('ShaderNodeMath');m1.operation='GREATER_THAN';m1.inputs[1].default_value=.965;ll.new(wave1.outputs['Color'],m1.inputs[0]);m2=nn.new('ShaderNodeMath');m2.operation='GREATER_THAN';m2.inputs[1].default_value=.965;ll.new(wave2.outputs['Color'],m2.inputs[0]);maximum=nn.new('ShaderNodeMath');maximum.operation='MAXIMUM';ll.new(m1.outputs[0],maximum.inputs[0]);ll.new(m2.outputs[0],maximum.inputs[1]);mi=nn.new('ShaderNodeMixShader');transp=nn.new('ShaderNodeBsdfTransparent');ll.new(maximum.outputs[0],mi.inputs[0]);ll.new(transp.outputs[0],mi.inputs[1]);ll.new(nn.get('Principled BSDF').outputs[0],mi.inputs[2]);ll.new(mi.outputs[0],nn.get('Material Output').inputs['Surface'])
 def qpanel(name,vertices,ma):
  return mesh(name,vertices,[(0,1,2,3)],ma,arch,uvs=[(0,0),(1,0),(1,1),(0,1)])
 # Detailed custom lettuce geometry; smooth curved leaves with veination and rough light response.
 lettuce_mats=[]
 for i in range(5):
  ma=mat('Leaf lettuce healthy foliage '+str(i),(.050+i*.014,.17+i*.027,.030+i*.006),.43,subsurface=.13)
  no=ma.node_tree.nodes;li=ma.node_tree.links;bs=no.get('Principled BSDF')
  texc=no.new('ShaderNodeTexCoord');tex=no.new('ShaderNodeTexNoise');tex.inputs['Scale'].default_value=30;tex.inputs['Detail'].default_value=3.2;li.new(texc.outputs['Generated'],tex.inputs['Vector']);b=no.new('ShaderNodeBump');b.inputs['Strength'].default_value=.17;b.inputs['Distance'].default_value=.008;li.new(tex.outputs['Fac'],b.inputs['Height']);li.new(b.outputs[0],bs.inputs['Normal'])
  lettuce_mats.append(ma)
 def lettuce_mesh(k):
  vv=[];ff=[];ix=[];mats=[]
  for j in range(14):
   a=j*2.399+rng.uniform(-.13,.13);rad=.11+.017*j;radius=rad*(1+(k*.07));wid=.065+.005*j;rise=.06+.009*(13-j)
   start=len(vv);nx,nz=8,5
   for n in range(nx+1):
    t=n/nx;w=wid*(sin(pi*t)**.7+.015)*(1+.09*sin(t*20+j));u=radius*t
    for m in range(nz+1):
     q=m/nz*2-1;h=.035+rise*sin(t*pi*.80)-.025*t*t+.028*q*q*sin(t*pi)+.005*sin(t*27+q*6)*(abs(q)**2)
     vv.append((cos(a)*u-sin(a)*q*w,sin(a)*u+cos(a)*q*w,h))
   for n in range(nx):
    for m in range(nz):
     ix0=start+n*(nz+1)+m;ff.append((ix0,ix0+1,ix0+nz+2,ix0+nz+1));mats.append(j%5)
  me=bpy.data.meshes.new('Curled individual lettuce leaves');me.from_pydata(vv,[],ff);me.update()
  for material in lettuce_mats:me.materials.append(material)
  for i,p in enumerate(me.polygons):p.use_smooth=True;p.material_index=mats[i]
  return me
 let=[lettuce_mesh(i) for i in range(4)]
 def letplant(x,z,base,k,rot,c=arch):
  o=bpy.data.objects.new('Mature lettuce head',let[k%4]);c.objects.link(o);o.location=point(x,z,base);sc=rng.uniform(.78,1.22);o.scale=(sc,sc,sc);o.rotation_euler.z=rot
 # Paprika and tomato foliage grown upright, trellised.
 tomatoLeaf=mat('Tomato leaf',(.052,.19,.038),.48,subsurface=.12)
 fruitmat=mat('Ripe tomatoes red',(.55,.042,.022),.26,subsurface=.05)
 greenfruit=mat('Immature tomato',(.22,.36,.072),.44)
 # Build single high detail leafy tomato cluster geometry for repetition without toy spheres.
 def tomato_mesh():
  vv=[];ff=[]
  for j in range(24):
   a=j*2.399;height=.14+(j%8)*.145;L=.24+.065*sin(j*1.79)**2
   for side in (-1,1):
    off=len(vv);nx=6;nw=4
    for i in range(nx+1):
     t=i/nx;w=.065*sin(pi*t)**.75;rad=L*t
     for k in range(nw+1):
      q=k/nw*2-1;angle=a+side*.38
      vv.append((cos(angle)*rad-sin(angle)*q*w,sin(angle)*rad+cos(angle)*q*w,height+.17*sin(pi*t*.95)-.035*t*t+.015*(1-q*q)))
    for i in range(nx):
     for k in range(nw):
      ii=off+i*(nw+1)+k;ff.append((ii,ii+1,ii+nw+2,ii+nw+1))
  m=bpy.data.meshes.new('Compound tomato leaves');m.from_pydata(vv,[],ff);m.update();m.materials.append(tomatoLeaf)
  for p in m.polygons:p.use_smooth=True
  return m
 tmesh=tomato_mesh()
 for bay in range(4):
  x=70+bay*10;z0=75;d=25;base=.12;wallh=2.55;ridge=4.16
  box('Concrete foundation apron',x+.03,z0+.04,9.94,24.92,.11,.02,concrete,b=.009)
  for j in range(11):
   zz=z0+j*2.5
   for xx in [x+.12,x+9.88]:
    box('Steel greenhouse column',xx-.045,zz-.045,.09,.09,wallh,.13,galvanised,b=.004)
    box('Floor column baseplate',xx-.12,zz-.12,.24,.24,.035,.12,darksteel,b=.004)
   beam('Trussed roof rafter',(x+.12,zz,2.68),(x+5,zz,ridge),.085,.075,galvanised)
   beam('Trussed roof rafter',(x+5,zz,ridge),(x+9.88,zz,2.68),.085,.075,galvanised)
   beam('Cross tie under roof',(x+.12,zz,2.68),(x+9.88,zz,2.68),.055,.05,galvanised)
   beam('Central roof truss',(x+5,zz,2.68),(x+5,zz,ridge),.05,.055,galvanised)
   for xx in [x+2.5,x+7.5]:beam('Slender web diagonal',(xx,zz,2.68),(x+5,zz,ridge),.042,.042,galvanised)
  for j in range(9):
   xx=x+j*1.25;hh=2.68+1.48*(1-abs(j-4)/4)
   beam('Longitudinal roof purlin',(xx,z0,hh),(xx,z0+d,hh),.05,.05,galvanised)
  for xx in [x+.10,x+9.90]:
   for h in [.50,1.35,2.68]:beam('Longitudinal side rail',(xx,z0,h),(xx,z0+d,h),.045,.045,galvanised)
   for zz in [z0,z0+22.5]:
    beam('End bay bracing',(xx,zz,.18),(xx,zz+2.5,2.68),.035,.035,galvanised)
   for zz in [z0+i*2.5 for i in range(10)]:
    qpanel('Fine insect screen sidewall',[(xx,zz,.15),(xx,zz+2.5,.15),(xx,zz+2.5,2.67),(xx,zz,2.67)],screen)
  # actual roof film with tension joints and gentle regular rise
  for j in range(10):
   zz=z0+j*2.5
   qpanel('UV plastic roof film left',[(x,zz,2.71),(x+5,zz,4.19),(x+5,zz+2.5,4.19),(x,zz+2.5,2.71)],film)
   qpanel('UV plastic roof film right',[(x+5,zz,4.19),(x+10,zz,2.71),(x+10,zz+2.5,2.71),(x+5,zz+2.5,4.19)],film)
  # front and rear, frame and wide access door with actual swing
  for zz in [z0+.06,z0+d-.06]:
   for xx in [x+.12,x+3.9,x+6.1,x+9.88]:
    box('End facade upright',xx-.035,zz-.035,.07,.07,2.55,.13,galvanised,b=.003)
   for a,b in [(x+.12,x+3.86),(x+6.14,x+9.88)]:
    qpanel('End wall screen',[(a,zz,.15),(b,zz,.15),(b,zz,2.68),(a,zz,2.68)],screen)
   qpanel('Triangular gable screen',[(x+.12,zz,2.68),(x+5,zz,4.16),(x+9.88,zz,2.68),(x+5,zz,2.68)],screen)
   beam('Door opening header',(x+3.86,zz,2.35),(x+6.14,zz,2.35),.075,.075,galvanised)
   qpanel('Door upper transom screen',[(x+3.9,zz,2.36),(x+6.1,zz,2.36),(x+6.1,zz,2.68),(x+3.9,zz,2.68)],screen)
   # one door leaf visually open, allowing eye-level view inside.
   sign=1 if zz<87 else -1
   xh=x+3.92;zz2=zz+sign*.88;xx2=xh+.65
   for hh in [.17,1.3,2.33]:beam('Open hinged door horizontal frame',(xh,zz,hh),(xx2,zz2,hh),.05,.05,galvanised)
   for xx,za in [(xh,zz),(xx2,zz2)]:beam('Door frame stile',(xx,za,.17),(xx,za,2.33),.05,.05,galvanised)
   qpanel('Door finer insect screen',[(xh,zz,.17),(xx2,zz2,.17),(xx2,zz2,2.33),(xh,zz,2.33)],screen)
  # Raised beds with wooden/brick borders and dark moist soil, drip hoses.
  for j in range(4):
   xx=x+.55+j*2.19
   box('Raised soil cultivation bed',xx,75.50,1.35,24.0,.26,.13,soil,b=.025)
   for xx2 in [xx,xx+1.29]:box('Bed retaining board',xx2,75.50,.055,24,.23,.13,wood2,b=.008)
   for zz in [75.5,99.43]:box('Bed head board',xx,zz,1.35,.06,.23,.13,wood2,b=.008)
   for xx2 in [xx+.33,xx+1.00]:
    beam('Drip irrigation tubing',(xx2,75.6,.42),(xx2,99.36,.42),.025,.025,pvc)
   if j%2==0:
    for n in range(62):
     zz=75.76+n*.38
     for ii in range(3):letplant(xx+.22+ii*.46,zz+rng.uniform(-.035,.035),.40,(n+ii)%4,rng.random()*2*pi)
   else:
    for n in range(37):
     zz=75.85+n*.63;xx2=xx+.68
     cylinder('Tomato support string lower stem',xx2,zz,.012,1.62,.40,tomatoLeaf)
     beam('String to overhead wire',(xx2,zz,.40),(xx2,zz,2.55),.013,.013,pvc)
     o=bpy.data.objects.new('Trellised tomato foliage',tmesh);arch.objects.link(o);o.location=point(xx2,zz,.42);o.rotation_euler.z=rng.random()*2*pi
     for k in range(3):
      a=n*2.399+k*1.8;sphere('Growing tomato fruit',xx2+.10*cos(a),zz+.10*sin(a),.75+k*.15,(.042,.042,.045),fruitmat if (n+k)%3 else greenfruit,arch)
  # main service trench and wiring across the aisles
  for xx in [x+.42,x+5.05,x+9.58]:
   beam('Irrigation distribution pipe',(xx,99.7,.18),(xx,75.25,.18),.048,.048,pvc)
  # rainwater gutter on the eaves, cylindrical downspouts
  for xx in [x-.07,x+10.07]:
   beam('Eaves rain gutter',(xx,z0,2.60),(xx,z0+d,2.60),.12,.095,galvanised)
   cylinder('Rainwater down pipe',xx,z0+d-.07,.055,2.53,.06,galvanised)
 # Foreground field rows alongside greenhouse, realistic maize plant geometry based on curved leaf surfaces.
 maize=mat('Corn leaves green',(.071,.23,.039),.44,subsurface=.10)
 vv=[];ff=[]
 for j in range(10):
  a=j*2.399;h=.22+j*.132;L=.57+.18*sin(j*1.81)**2;W=.045+.009*sin(j**2)**2;off=len(vv);nx=13;nw=4
  for i in range(nx+1):
   t=i/nx;w=W*sin(pi*t)**.72;rad=L*t
   for k in range(nw+1):
    q=k/nw*2-1;vv.append((cos(a)*rad-sin(a)*q*w,sin(a)*rad+cos(a)*q*w,h+.46*sin(pi*t*.8)-.35*t*t+.018*(1-q*q)*sin(pi*t)))
  for i in range(nx):
   for k in range(nw):
    ii=off+i*(nw+1)+k;ff.append((ii,ii+1,ii+nw+2,ii+nw+1))
 m=bpy.data.meshes.new('Fine curved corn leaf geometry');m.from_pydata(vv,[],ff);m.update();m.materials.append(maize)
 for p in m.polygons:p.use_smooth=True
 for n in range(7):
  xx=60+n*1.38
  box('Dark raised row for maize',xx-.29,73,.57,27,.12,.02,soil,context,b=.022)
  for i in range(72):
   zz=73.2+i*.37;o=bpy.data.objects.new('Corn',m);context.objects.link(o);o.location=point(xx,zz,.14);o.scale=(1,1,rng.uniform(.82,1.09));o.rotation_euler.z=rng.random()*2*pi
 # Existing farm context trees intentionally separated from crop rows.
 for i in range(30):
  xx=44+rng.random()*95;zz=47+rng.random()*20
  tree(xx,zz,rng.uniform(8,13),rng.uniform(3.2,5.6),i%2,context,False)
 # Real grass along approach, walkway with greenhouse eye-level scale and no fake crop silhouettes.
 for i in range(160):
  xx=110.5+rng.random()*5.5;zz=74+rng.random()*27
  asset('turf',xx,zz,.03,1,rng.random()*6.28,garden,scale=(.9,.9,.67))
 camera_eye=(113.2,103.0,1.76);target=(94.5,88,2.12);lens=29
# shared lighting and rendering
world=bpy.data.worlds.new('Tropical daylight with actual canopy geometry');world.use_nodes=True;s.world=world;n=world.node_tree.nodes;l=world.node_tree.links
env=n.new('ShaderNodeTexEnvironment');env.image=bpy.data.images.load(str(D/'textures/sky.hdr'))
env2=n.new('ShaderNodeTexEnvironment');env2.image=bpy.data.images.load(str(D/'textures/sky.hdr'))
# The lighting environment can reflect greenery; only pure sky is directly visible, not a close-range HDR photograph.
coord=n.new('ShaderNodeTexCoord');mp=n.new('ShaderNodeMapping');mp.inputs['Rotation'].default_value=(0,0,.80);l.new(coord.outputs['Normal'],mp.inputs['Vector']);l.new(mp.outputs[0],env.inputs['Vector']);l.new(mp.outputs[0],env2.inputs['Vector'])
b1=n.get('Background');l.new(env2.outputs['Color'],b1.inputs[0]);b1.inputs[1].default_value=.98
b2=n.new('ShaderNodeBackground');l.new(env.outputs[0],b2.inputs[0]);b2.inputs[1].default_value=.70
lp=n.new('ShaderNodeLightPath');mix=n.new('ShaderNodeMixShader');l.new(lp.outputs['Is Camera Ray'],mix.inputs[0]);l.new(b1.outputs[0],mix.inputs[1]);l.new(b2.outputs[0],mix.inputs[2]);l.new(mix.outputs[0],n.get('World Output').inputs[0])
sun=bpy.data.lights.new('Dappled afternoon sunlight','SUN');sun.energy=3.4 if MODE=='garden' else 2.7;sun.angle=math.radians(2.0);sun.color=(1,.94,.84);sunO=bpy.data.objects.new('Sun',sun);lights.objects.link(sunO);sunO.rotation_euler=Vector((-.50,.60,-.68) if MODE=='garden' else (.46,.58,-.67)).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.cameras.new('Architectural eye level');o=bpy.data.objects.new('Camera',cam);lights.objects.link(o);o.location=point(*camera_eye);o.rotation_euler=(Vector(point(*target))-o.location).to_track_quat('-Z','Y').to_euler();cam.lens=lens;cam.clip_end=350;s.camera=o
cam.dof.use_dof=True;cam.dof.focus_distance=(Vector(point(*target))-o.location).length;cam.dof.aperture_fstop=8.0
s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=int(os.getenv('SAMPLES','32'));s.cycles.use_adaptive_sampling=True;s.cycles.adaptive_threshold=.035;s.cycles.use_denoising=False;s.cycles.max_bounces=8;s.cycles.transparent_max_bounces=16;s.render.threads_mode='FIXED';s.render.threads=int(os.getenv('THREADS','8'))
s.render.resolution_x=int(os.getenv('WIDTH','1280'));s.render.resolution_y=int(os.getenv('HEIGHT','850'));s.render.resolution_percentage=100;s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=95;s.render.filepath=str(OUT);s.view_settings.view_transform='AgX'
try:s.view_settings.look='AgX - Medium High Contrast'
except:pass
s.view_settings.exposure=.38
if os.getenv('SAVE_BLEND')=='1':
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Estate-Architecture-V5.blend'))
if os.getenv('EXPORT_GLB')=='1':
 selected=list(arch.objects)
 if MODE=='house':
  selected += [o for o in garden.objects if o.type=='MESH' and o.name.split('.')[0] not in ('turf','Mature broadleaf canopy')]
 # Baking world-mapped textures into explicit UVs before export preserves texel scale in Three.js.
 seen=set();webm={}
 for o in selected:
  if o.type!='MESH':continue
  me=o.data
  if me in seen:continue
  seen.add(me)
  oldm=list(me.materials)
  worldMapped=[j for j,m in enumerate(oldm) if m and m.get('v5_texture') and not m.get('v5_uv')]
  if worldMapped:
   uv=me.uv_layers.active or me.uv_layers.new(name='World boxed UV')
   for poly in me.polygons:
    if poly.material_index not in worldMapped:continue
    ma=oldm[poly.material_index];rate=ma.get('v5_repeat',1.0);n=poly.normal;axis=max(range(3),key=lambda i:abs(n[i]))
    for li in poly.loop_indices:
     p=o.matrix_world@me.vertices[me.loops[li].vertex_index].co
     u,v=(p.y,p.z) if axis==0 else (p.x,p.z) if axis==1 else (p.x,p.y)
     uv.data[li].uv=(u*rate,v*rate)
  for i,m in enumerate(oldm):
   if not m:continue
   name=m.name
   if name not in webm:
    if not m.get('v5_color'): continue
    wm=bpy.data.materials.new('PBR web '+name);wm.use_nodes=True;wm.diffuse_color=m.diffuse_color;bs=wm.node_tree.nodes.get('Principled BSDF');ln=wm.node_tree.links;nds=wm.node_tree.nodes
    bs.inputs['Base Color'].default_value=tuple(m['v5_color']);bs.inputs['Roughness'].default_value=m['v5_roughness'];bs.inputs['Metallic'].default_value=m['v5_metallic'];bs.inputs['IOR'].default_value=m['v5_ior'];bs.inputs['Transmission Weight'].default_value=m['v5_trans']
    if 'Insect screen' in name or 'Greenhouse moulded UV polyethylene' in name:
     bs.inputs['Base Color'].default_value=(.84,.88,.81,1);bs.inputs['Roughness'].default_value=.58 if 'screen' in name else .28;bs.inputs['Transmission Weight'].default_value=0;bs.inputs['Alpha'].default_value=.15 if 'screen' in name else .24
     try:wm.surface_render_method='BLENDED'
     except:pass
    if name=='Warm amber lamp shade':bs.inputs['Emission Color'].default_value=(1,.61,.21,1);bs.inputs['Emission Strength'].default_value=1.8
    def texnode(path,nc=False):
     nd=nds.new('ShaderNodeTexImage');nd.image=bpy.data.images.load(str(D/path),check_existing=True);nd.extension='REPEAT'
     if nc:
      try:nd.image.colorspace_settings.name='Non-Color'
      except:pass
     return nd
    if m.get('v5_texture'):
     q=texnode(m['v5_texture']);ln.new(q.outputs['Color'],bs.inputs['Base Color'])
     if m['v5_texture'].endswith('.png'):
      ln.new(q.outputs['Alpha'],bs.inputs['Alpha'])
      try:wm.surface_render_method='DITHERED'
      except:pass
    if m.get('v5_normal'):
     q=texnode(m['v5_normal'],True);nmap=nds.new('ShaderNodeNormalMap');nmap.inputs['Strength'].default_value=.55;ln.new(q.outputs[0],nmap.inputs[1]);ln.new(nmap.outputs[0],bs.inputs['Normal'])
    if m.get('v5_roughtex'):
     q=texnode(m['v5_roughtex'],True);ln.new(q.outputs[0],bs.inputs['Roughness'])
    webm[name]=wm
   me.materials[i]=webm.get(name,m)
 # Merge static geometry by material. This keeps bevelled geometry and UVs while avoiding
 # hundreds of draw calls and hundreds of duplicate texture exports for individual boards.
 dg=bpy.context.evaluated_depsgraph_get();groups={};instances=[]
 for ob in selected:
  if ob.type!='MESH':continue
  if ob.data.users>1 and not ob.modifiers:
   instances.append(ob);continue
  eo=ob.evaluated_get(dg);em=eo.to_mesh(preserve_all_data_layers=True,depsgraph=dg);uv=em.uv_layers.active
  for face in em.polygons:
   if face.material_index>=len(em.materials):continue
   ma=em.materials[face.material_index]
   if ma is None:continue
   key=ma.name
   if key not in groups:groups[key]={'m':ma,'v':[],'f':[],'uv':[],'smooth':[]}
   g=groups[key];inds=[]
   for li in face.loop_indices:
    vi=em.loops[li].vertex_index;p=ob.matrix_world@em.vertices[vi].co
    inds.append(len(g['v']));g['v'].append(tuple(p));g['uv'].append(tuple(uv.data[li].uv) if uv else (0,0))
   g['f'].append(inds);g['smooth'].append(face.use_smooth)
  eo.to_mesh_clear()
 merged=[]
 for name,g in groups.items():
  me=bpy.data.meshes.new('Optimized static '+name);me.from_pydata(g['v'],[],g['f']);me.update();me.materials.append(g['m']);uv=me.uv_layers.new(name='UVMap')
  for li,loop in enumerate(me.loops):uv.data[li].uv=g['uv'][loop.vertex_index]
  for i,poly in enumerate(me.polygons):poly.use_smooth=g['smooth'][i]
  ob=bpy.data.objects.new('Architectural batch '+name,me);arch.objects.link(ob);merged.append(ob)
 print('WEB GEOMETRY:',len(merged),'material batches and',len(instances),'shared asset instances',flush=True)
 for ob in bpy.context.selected_objects:ob.select_set(False)
 for ob in merged+instances:ob.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/'dist'/('home-v5.glb' if MODE=='house' else 'greenhouse-v5.glb')),export_format='GLB',use_selection=True,export_apply=True,export_gpu_instances=True,export_extras=True,export_image_quality=85)
if not os.getenv('EXPORT_ONLY'):bpy.ops.render.render(write_still=True)
