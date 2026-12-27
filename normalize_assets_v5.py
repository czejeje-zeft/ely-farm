"""Normalize licensed 3D assets to real dimensions; no placeholder downloads."""
import bpy, math, os, numpy as np
from mathutils import Vector,Matrix
from pathlib import Path
S=Path('/tmp/estate-v5/objaverse/chosen');O=Path('/tmp/estate-v5/raw-models/animals-plants');O.mkdir(parents=True,exist_ok=True)
specs=[
('cow','cow.glb',1.43),('sheep','sheep.glb',.78),
('duck','duck-vinish.glb',.38),('hen','hen-vinish.glb',.39),('goose','duck-vinish.glb',.76),('turkey','hen-vinish.glb',.92),
('tractor','tractor.glb',2.75),('banana','banana.glb',3.1),('bamboo','bamboo.glb',8.2),('palm','palm.glb',8.0),('corn','corn.glb',1.85)]
def recolor_image(im,style):
 if im is None or not im.has_data:return
 n=im.size[0]*im.size[1]*4
 if not n:return
 a=np.zeros(n,np.float32);im.pixels.foreach_get(a);r=a.reshape(-1,4);rgb=r[:,:3];lum=rgb@np.array([.2126,.7152,.0722],np.float32)
 if style=='white':
  orange=(rgb[:,0]>rgb[:,1]*1.23)&(rgb[:,1]>rgb[:,2]*1.4)&(rgb[:,0]>.22)
  # Preserve feet/beak warm pigmentation; convert feather albedo to neutral white/cream with real texture.
  gray=np.clip(.54+lum*.39,0,1);new=np.stack([gray,gray*.984,gray*.91],axis=1);rgb[~orange]=new[~orange]
 elif style=='hen':
  vividred=(rgb[:,0]>rgb[:,1]*1.6)&(rgb[:,0]>rgb[:,2]*1.5)
  gray=np.clip(lum,.04,.95);new=np.stack([gray*.87+.07,gray*.64+.025,gray*.40+.018],axis=1);rgb[~vividred]=new[~vividred]
 elif style=='turkey':
  gray=np.clip(lum,.04,.95);new=np.stack([gray*.59+.018,gray*.43+.012,gray*.29+.015],axis=1);rgb[:]=new
 im.pixels.foreach_set(a);im.update()
 # Pack derived bytes, preserving user-allowed source license attribution.
 im.pack()
def import_asset(src,name,target):
 bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene
 bpy.ops.import_scene.gltf(filepath=str(S/src))
 dg=bpy.context.evaluated_depsgraph_get();objs=[o for o in s.objects if o.type=='MESH'];meshes=[];bounds=[]
 for o in objs:
  # Remove unrelated ground/platform and props, never alter source content outside model.
  nm=o.name.lower()
  if any(t in nm for t in ('icosphere','groundplane','ground_plane','pedestal','plinth','baseplate','background','stage','pot_base')):continue
  eo=o.evaluated_get(dg);m=bpy.data.meshes.new_from_object(eo,preserve_all_data_layers=True,depsgraph=dg);m.transform(o.matrix_world)
  if len(m.vertices)==0:continue
  vv=[v.co for v in m.vertices];bounds.extend([Vector(tuple(min(v[i] for v in vv) for i in range(3))),Vector(tuple(max(v[i] for v in vv) for i in range(3)))])
  meshes.append((o.name,m))
 if not meshes:raise RuntimeError(name+' has no geometry')
 lo=Vector(tuple(min(v[i] for v in bounds) for i in range(3)));hi=Vector(tuple(max(v[i] for v in bounds) for i in range(3)))
 center=Vector(((hi.x+lo.x)/2,(hi.y+lo.y)/2,lo.z))
 h=hi.z-lo.z;sc=target/h
 print('asset',name,'src-bounds',tuple(hi-lo),'scale',sc,flush=True)
 # Remove imported objects, including animation rigs, keep baked static posed meshes only.
 for o in list(s.objects):bpy.data.objects.remove(o,do_unlink=True)
 orient=Matrix.Rotation(math.pi/2,4,'Z') if (hi.x-lo.x)>(hi.y-lo.y)*1.25 and name in ('cow','sheep','hen','duck','goose','turkey','tractor') else Matrix.Identity(4)
 T=orient@Matrix.Scale(sc,4)@Matrix.Translation(-center)
 images=set()
 for nm,m in meshes:
  m.transform(T)
  # Shape adaptation: shortened rooster tail and small comb for a hen; longer-neck white goose.
  if name in ('hen','turkey') and 'tail' in nm.lower():
   b=[v.co.copy() for v in m.vertices]; mid=sum(b,Vector())/len(b)
   for v in m.vertices:v.co=mid+(v.co-mid)*(.53 if name=='hen' else .75)
  if name=='hen' and 'head' in nm.lower():
   for v in m.vertices:
    if v.co.z>target*.78:v.co.z=target*.78+(v.co.z-target*.78)*.63
  if name=='goose':
   for v in m.vertices:
    if v.co.z>target*.58:v.co.z=target*.58+(v.co.z-target*.58)*1.27
    v.co.x*=.92
  if name=='turkey':
   for v in m.vertices:v.co.x*=1.16
  # Change source poultry feather textures into practical stand-ins; keep original material texture detail.
  if name in ('hen','goose','turkey'):
   for ma in m.materials:
    if ma and ma.use_nodes and 'eye' not in ma.name.lower():
     for n in ma.node_tree.nodes:
      if n.type=='TEX_IMAGE' and n.image and n.image not in images and n.image.colorspace_settings.name!='Non-Color':
       images.add(n.image);recolor_image(n.image,'white' if name=='goose' else 'hen' if name=='hen' else 'turkey')
  o=bpy.data.objects.new(nm,m);s.collection.objects.link(o);o.select_set(True)
 # Model turkey tail fan using individually shaped large bronze feather vanes, not a single round primitive.
 if name=='turkey':
  # Locate rear direction from model's tail mesh centre.
  tail_points=[v.co for nm,m in meshes if 'tail' in nm.lower() for v in m.vertices]
  side=1 if not tail_points or sum(v.y for v in tail_points)>0 else -1
  ma=bpy.data.materials.new('Bronze turkey tail feather');ma.diffuse_color=(.20,.09,.045,1);ma.use_nodes=True
  bs=ma.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.20,.09,.045,1);bs.inputs['Roughness'].default_value=.66
  for i in range(17):
   a=(i-8)*math.pi/19;v=[];f=[];L=.40;w=.046
   for j in range(9):
    t=j/8
    for q in [-1,0,1]:v.append((math.sin(a)*L*t+math.cos(a)*q*w*math.sin(math.pi*t)**.65,side*(.17+.13*t+.019*q*q),.44+math.cos(a)*L*t))
   for j in range(8):
    for k in range(2):a0=j*3+k;f.append((a0,a0+1,a0+4,a0+3))
   m=bpy.data.meshes.new('Feather');m.from_pydata(v,[],f);m.update();m.materials.append(ma);o=bpy.data.objects.new('Fanned turkey feather',m);s.collection.objects.link(o);o.select_set(True)
 # Static normalized local asset, ready for real scale instancing in Three.js and Blender.
 bpy.ops.export_scene.gltf(filepath=str(O/(name+'.glb')),export_format='GLB',use_selection=True,export_image_quality=78,export_apply=True)
 print('EXPORTED',name,flush=True)
names=os.getenv('SPECIES','').split(',') if os.getenv('SPECIES') else [x[0] for x in specs]
for name,src,target in specs:
 if name in names:
  import_asset(src,name,target)
