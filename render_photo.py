import bpy, math, json, os, time, random, struct
from mathutils import Matrix, Vector
from pathlib import Path
D=Path(__file__).resolve().parent/'dist'
mode=os.getenv('ESTATE_RENDER_MODE','house'); overview=mode in ('overview','livestock','garden','energy','river','feed','top','all','final','allv5')
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
A=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
inv=A.inverted()
imgs={}
def image(name,noncolor=False):
 if not name:return None
 key=(name,noncolor)
 if key not in imgs:
  path=D/name
  if not path.exists():return None
  im=bpy.data.images.load(str(path),check_existing=True);imgs[key]=im
  if noncolor:
   try:im.colorspace_settings.name='Non-Color'
   except:pass
 return imgs[key]
def material(j,name):
 m=bpy.data.materials.new(name);m.diffuse_color=(*j['color'],j.get('alpha',1));m.use_nodes=True
 n=m.node_tree.nodes;l=m.node_tree.links;bs=n.get('Principled BSDF')
 bs.inputs['Base Color'].default_value=(*j['color'],1);bs.inputs['Roughness'].default_value=j.get('roughness',.8);bs.inputs['Metallic'].default_value=j.get('metal',0)
 t=j.get('texture');texcoords=None;mapping=None
 if j.get('water'):
  bs.inputs['Base Color'].default_value=(.047,.12,.11,1);bs.inputs['Metallic'].default_value=.05;bs.inputs['Roughness'].default_value=.19;bs.inputs['Transmission Weight'].default_value=.20;bs.inputs['IOR'].default_value=1.333
  coord=n.new('ShaderNodeTexCoord');coord.object=world_origin;noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=3.2;noise.inputs['Detail'].default_value=4.2;noise.inputs['Roughness'].default_value=.68;l.new(coord.outputs['Object'],noise.inputs['Vector']);bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.24;bump.inputs['Distance'].default_value=.048;l.new(noise.outputs['Fac'],bump.inputs['Height']);l.new(bump.outputs['Normal'],bs.inputs['Normal']);return m
 if j.get('greenhouseFilm'):
  bs.inputs['Base Color'].default_value=(.91,.96,.91,1);bs.inputs['Roughness'].default_value=.33;bs.inputs['Metallic'].default_value=0;bs.inputs['Transmission Weight'].default_value=.35
  transp=n.new('ShaderNodeBsdfTransparent');blend=n.new('ShaderNodeMixShader');blend.inputs[0].default_value=.23;l.new(transp.outputs[0],blend.inputs[1]);l.new(bs.outputs[0],blend.inputs[2]);l.new(blend.outputs[0],n.get('Material Output').inputs['Surface']);return m
 if j.get('glazing'):
  bs.inputs['Base Color'].default_value=(.81,.92,.96,1);bs.inputs['Roughness'].default_value=.08;bs.inputs['Metallic'].default_value=0
  bs.inputs['Transmission Weight'].default_value=.92;bs.inputs['IOR'].default_value=1.46
  return m
 worldmap=t and not j.get('foliage') and not j.get('groundGrass') and not j.get('water') and not j.get('surround') and not j.get('residentialTurf') and not j.get('assetUV') and t!='ground-real.jpg'
 if t and 'wood_' in t and (D/'textures/oak_diff.jpg').exists(): t=t.replace('wood_','oak_');j['normal']='textures/oak_nor_gl.jpg';j['rough']='textures/oak_rough.jpg'
 if t and 'stone_' in t and (D/'textures/stackstone_diff.jpg').exists(): t=t.replace('stone_','stackstone_');j['normal']='textures/stackstone_nor_gl.jpg';j['rough']='textures/stackstone_rough.jpg'

 def tex(path,noncolor=False):
  nonlocal texcoords,mapping
  im=image(path,noncolor)
  if not im:return None
  q=n.new('ShaderNodeTexImage');q.image=im;q.extension='REPEAT'
  if not texcoords:
   texcoords=n.new('ShaderNodeTexCoord');mapping=n.new('ShaderNodeMapping');rp=j.get('repeat',[1,1]);mapping.inputs['Scale'].default_value=(rp[0],rp[1],1);l.new(texcoords.outputs['Object' if worldmap else 'UV'],mapping.inputs['Vector']);
   if worldmap:texcoords.object=world_origin;mapping.inputs['Scale'].default_value=(.7,.7,.7)
  l.new(mapping.outputs['Vector'],q.inputs['Vector']);
  if worldmap:q.projection='BOX';q.projection_blend=.12
  return q
 q=tex(t)
 if q:
  if worldmap:
   mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=.35;mix.inputs[2].default_value=(*j['color'],1);l.new(q.outputs['Color'],mix.inputs[1]);l.new(mix.outputs[0],bs.inputs['Base Color'])
  else:
   if j.get('assetUV') and ('_leaves_' in t or 'crop_leaf' in t):
    hue=n.new('ShaderNodeHueSaturation');hue.inputs['Saturation'].default_value=1.27;hue.inputs['Hue'].default_value=.515;l.new(q.outputs['Color'],hue.inputs['Color']);l.new(hue.outputs['Color'],bs.inputs['Base Color']);bs.inputs['Subsurface Weight'].default_value=.04
   else:l.new(q.outputs['Color'],bs.inputs['Base Color'])
  if j.get('foliage') or j.get('assetAlpha'):l.new(q.outputs['Alpha'],bs.inputs['Alpha'])
 if j.get('normal') and t!='ground-real.jpg':
  qn=tex(j['normal'],True)
  if qn:
   nm=n.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.35;l.new(qn.outputs['Color'],nm.inputs['Color']);l.new(nm.outputs['Normal'],bs.inputs['Normal'])
 if j.get('rough'):
  qr=tex(j['rough'],True)
  if qr:l.new(qr.outputs['Color'],bs.inputs['Roughness'])
 if j.get('alpha',1)<1 and not j.get('foliage'):
  bs.inputs['Alpha'].default_value=j['alpha']
  if bs.inputs.get('Transmission Weight'):bs.inputs['Transmission Weight'].default_value=.12
 if t=='ground-real.jpg':
  # Full-site mask remains accurate, fine turf/crop detail added at ground scale.
  qbase=q; detail=n.new('ShaderNodeTexImage');detail.image=image('textures/lawn_v5_diff.jpg' if (D/'textures/lawn_v5_diff.jpg').exists() else 'textures/grass_diff.jpg')
  uvw=n.new('ShaderNodeTexCoord');uvw.object=world_origin;scale=n.new('ShaderNodeVectorMath');scale.operation='SCALE';scale.inputs[3].default_value=.63;l.new(uvw.outputs['Object'],scale.inputs[0]);l.new(scale.outputs[0],detail.inputs['Vector'])
  mm=n.new('ShaderNodeMixRGB');mm.blend_type='MULTIPLY';mm.inputs[0].default_value=.25;l.new(qbase.outputs['Color'],mm.inputs[1]);l.new(detail.outputs['Color'],mm.inputs[2]);l.new(mm.outputs[0],bs.inputs['Base Color'])
 return m
world_origin=bpy.data.objects.new('Texture world origin',None);scene.collection.objects.link(world_origin)
groups=json.load(open(str(D.parent/'scene-photo.json')));count=0
for i,g in enumerate(groups):
 if g['material'].get('treeProxy'):continue
 select=[]
 for a in g['matrix']:
  x,z,y=a[12]+200,a[14]+125,a[13]
  # close architectural view: retain a generous landscape radius, exact geometry of visible estate.
  if (overview and mode!='garden') or g['geo']['type']=='PlaneGeometry' or (mode=='garden' and -10<x<240 and -80<z<170) or (mode!='garden' and x>5 and x<250 and z>-70 and z<155) or g['geo']['type']=='BufferGeometry' and len(g['matrix'])==1:
   select.append(a)
 if not select:continue
 geo=g['geo'];v=geo['pos'];vertices=[(v[k],-v[k+2],v[k+1]) for k in range(0,len(v),3)];inds=geo['idx'] or list(range(len(vertices)));faces=[tuple(inds[k:k+3]) for k in range(0,len(inds)-2,3)]
 mesh=bpy.data.meshes.new('Geo'+str(i));mesh.from_pydata(vertices,[],faces);mesh.update()
 if geo['uv']:
  uv=mesh.uv_layers.new();u=geo['uv']
  for loop in mesh.loops:uv.data[loop.index].uv=(u[loop.vertex_index*2],u[loop.vertex_index*2+1])
 if geo['type'] in ('SphereGeometry','IcosahedronGeometry','CylinderGeometry','ConeGeometry') or g['material'].get('assetUV'):
  for poly in mesh.polygons:poly.use_smooth=True
 mesh.materials.append(material(g['material'],'Mat'+str(i)))
 for a in select:
  o=bpy.data.objects.new('Part',mesh);scene.collection.objects.link(o);M=Matrix([a[j::4] for j in range(4)]);o.matrix_world=A@M@inv;count+=1
print('OBJECTS',count,flush=True)
rng=random.Random(1216)
def importasset(name):
 prior=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=f'/tmp/estate-assets/{name}/{name}_1k.gltf')
 obj=[o for o in bpy.data.objects if o not in prior and o.type=='MESH']
 for o in obj:
  # Detach source from scene, keep linked geometry and texture materials available
  for coll in list(o.users_collection):coll.objects.unlink(o)
 return obj
def inst(src,name,loc,scale,rot=0):
 o=bpy.data.objects.new(name,src.data);scene.collection.objects.link(o);o.location=loc;o.scale=scale;o.rotation_euler=(0,0,rot);return o
# V5 authored structures, including actual greenhouse crop beds and detailed production complex.
raw=Path('/tmp/estate-v5/raw-models');v5=raw.exists() and (raw/'home.glb').exists()
def authored(name):
 prior=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(raw/(name+'.glb')))
 new=[o for o in bpy.data.objects if o not in prior]
 # Detach imported geometry at its full scene transform; root offset matches Three.js placement.
 for o in new:
  if o.type!='MESH':continue
  M=Matrix.Translation(Vector((-71,90,0)))@o.matrix_world.copy();o.parent=None;o.matrix_world=M
 for o in new:
  if o.type!='MESH' and o.name in bpy.data.objects:bpy.data.objects.remove(o,do_unlink=True)
def normalized_asset(name):
 prior=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(raw/'animals-plants'/(name+'.glb')))
 new=[o for o in bpy.data.objects if o not in prior];parts=[]
 for o in new:
  if o.type=='MESH':
   parts.append((o.data,o.matrix_world.copy()))
 for o in new:
  if o.name in bpy.data.objects:bpy.data.objects.remove(o,do_unlink=True)
 return parts
if v5:
 for n in ['home','greenhouse','farm']:authored(n)
 for index in ['animal-sites.json','special-sites.json']:
  sites=json.load(open(D.parent/index));base={}
  for t in sites:
   n=t['type'];x,z=t['x'],t['z'];ang=t.get('rot',0)
   if n not in base:base[n]=normalized_asset(n)
   M=Matrix.Translation(Vector((x-200,125-z,.045)))@Matrix.Rotation(-ang,4,'Z')
   for m,matrix in base[n]:
    o=bpy.data.objects.new('Licensed 3D model '+n,m);scene.collection.objects.link(o);o.matrix_world=M@matrix
 for m,matrix in normalized_asset('tractor'):
  o=bpy.data.objects.new('Actual textured tractor',m);scene.collection.objects.link(o);o.matrix_world=Matrix.Translation(Vector((337-200,125-46.5,.04)))@Matrix.Rotation(-1.1,4,'Z')@matrix
 print('V5 actual modules and species models loaded',flush=True)
# Real geometry lawn: 110-clump textured patch built from scanned/photogrammetry-derived asset.
def packed_meshes(name):
 descs=json.load(open(D/'models'/f'{name}.json'));data=(D/'models'/f'{name}.bin').read_bytes();objs=[]
 for j,desc in enumerate(descs):
  n=desc['verts'];ni=desc['indices'];vv=struct.unpack_from('<'+str(n*3)+'f',data,desc['pos']);uu=struct.unpack_from('<'+str(n*2)+'f',data,desc['uv']);ii=struct.unpack_from('<'+str(ni)+'I',data,desc['index'])
  m=bpy.data.meshes.new(name+str(j));m.from_pydata([(vv[i],-vv[i+2],vv[i+1]) for i in range(0,len(vv),3)],[],[ii[i:i+3] for i in range(0,len(ii),3)]);m.update();uv=m.uv_layers.new()
  for loop in m.loops:uv.data[loop.index].uv=(uu[loop.vertex_index*2],1-uu[loop.vertex_index*2+1])
  for poly in m.polygons:poly.use_smooth=True
  tex=desc['textures'];mat=material({'color':[.85,.85,.85],'texture':'models/'+tex[0],'normal':'models/'+tex[1] if tex[1] else None,'roughness':.76,'repeat':[1,1],'assetUV':True,'assetAlpha':tex[0].endswith('.png')},name+' material')
  m.materials.append(mat);o=bpy.data.objects.new(name,m);objs.append(o)
 return objs
def packed_mesh(name):return packed_meshes(name)[0]
# Same packed mesh and calibrated crown diameter as interactive Three.js.
trees1=packed_meshes('tree');trees2=packed_meshes('tree2')
for i,t in enumerate(json.load(open(D.parent/'tree-sites.json'))):
 x,z=t['x'],t['z']
 if mode=='house' and not (-70<x<480 and -100<z<230):continue
 if mode=='garden' and not (-110<x<270 and -150<z<300):continue
 h,crown=t['h'],t['crown'];v=t.get('variant',i%3!=0);src=trees2 if v else trees1;sc=2*crown/(1.2542 if v else .9458)
 for o in src:inst(o,'Canopy tree',(x-200,125-z,.05),(sc,sc,h),-t['rot'])
furniture=[] if v5 else json.load(open(D.parent/'furniture-sites.json'));furnCache={}
for name,x,z,h,k,rot in furniture:
 if name not in furnCache:furnCache[name]=packed_meshes(name)
 for o in furnCache[name]:inst(o,name,(x-200,125-z,h),(k,k,k),-rot)
flowers=[packed_meshes(n) for n in ['flower','flower2','flower3']]
for f in json.load(open(D.parent/'flower-sites.json')):
 if v5 and 112<=f['x']<=142 and 21<=f['z']<=58:continue
 x,z=f['x'],f['z']
 if not overview and not (85<x<164 and 8<z<80):continue
 for m in flowers[f.get('variant',0)]:inst(m,'Flowering plant',(x-200,125-z,.08),(f['k'],)*3,-f['r'])
turf=packed_mesh('turf')
def lawnok(x,z):
 return not ((121<x<138 and 25<z<45) or (113.5<x<126.6 and 34.4<z<48.5 and not (114.5<x<118.1 and 41.1<z<45.8)) or (129<x<143 and 49<z<65) or (117.7<x<122.5 and 47<z<54))
if not v5 and (not overview or mode in ('garden','all','final')):
 for k in range(5600):
  x=rng.uniform(105,142);z=rng.uniform(17,60)
  if lawnok(x,z):
   inst(turf,'Turf', (x-200,125-z,.055),(1.35,1.35,rng.uniform(.7,1.1)),rng.uniform(0,6.283))
# Ferns and moss-covered rocks on the residential garden edge, not new planting zones.
ferns=packed_meshes('fern');rocks=importasset('rock_moss_set_01')
if not v5 and (not overview or mode in ('all','final')):
 shrubs=packed_meshes('shrub')
 for j in range(170):
  x=111.2+math.sin(j*13.7)**2*1.65 if j<120 else 114.1+(j-120)*.105;z=34.2+j*.108 if j<120 else 46.11;sc=.78+(j%5)*.14 if j<120 else .52+(j%4)*.09
  for o in shrubs:inst(o,'Dense shrub',(x-200,125-z,.11 if j<120 else .26),(sc,sc,sc),-j*2.399)
 for j in range(56):
  x=112.3+rng.uniform(-.4,.36);z=35+rng.uniform(0,12)
  src=ferns[j%len(ferns)];sc=rng.uniform(.27,.49);inst(src,'Border fern',(x-200,125-z,.1),(sc,sc,sc),rng.random()*6.28)
 for j in range(9):
  x=110.3+rng.uniform(-1.4,1.2);z=35+rng.uniform(0,12);sc=rng.uniform(.18,.45)
  inst(rocks[j%len(rocks)],'Moss rock',(x-200,125-z,.06),(sc,sc,sc),rng.uniform(0,6.283))
# Environment HDRI and physically based sun; camera at near-human height.
world=bpy.data.worlds.new('World');world.use_nodes=True;scene.world=world
nt=world.node_tree;bg=nt.nodes.get('Background');env=nt.nodes.new('ShaderNodeTexEnvironment');env.image=image('textures/sky.hdr');nt.links.new(env.outputs['Color'],bg.inputs['Color']);bg.inputs['Strength'].default_value=.88
light=bpy.data.lights.new('Warm afternoon','SUN');light.energy=2.6;light.angle=math.radians(3.0);light.color=(1,.93,.80);o=bpy.data.objects.new('Sun',light);scene.collection.objects.link(o);o.rotation_euler=(math.radians(48),math.radians(-27),math.radians(-52))
def pos(x,z,h):return Vector((x-200,125-z,h))
if mode=='house':
 # Interior daylight fill and warm accent lighting, for believable glass and furniture depth.
 for x,z,h,energy in [(124.8,30.7,3.40,180),(133.2,39.1,3.40,200),(127.4,32.6,3.4,100)]:
  li=bpy.data.lights.new('Interior warm area','AREA');li.energy=energy;li.color=(1,.84,.64);li.shape='DISK';li.size=1.7
  lo=bpy.data.objects.new('Interior warm area',li);scene.collection.objects.link(lo);lo.location=pos(x,z,h)

cam=bpy.data.cameras.new('Architecture');o=bpy.data.objects.new('Camera',cam);scene.collection.objects.link(o)
shots={'house':((108,55,2.35),(129,35,2.65),33),'overview':((560,475,370),(205,130,0),38),'livestock':((308,248,37),(243,194,1.2),31),'garden':((116,104,4.2),(92,84,2.25),31),'energy':((398,127,35),(345,70,2),34),'river':((460,182,25),(413,127,1),34),'feed':((230,167,16),(196,145,2.1),34),'top':((205,126,560),(205,125,0),42),'cow':((172,230,7),(150,205,1.3),35),'poultry':((336,240,8),(299,207,.7),35)}
eye,target,lens=shots.get(mode,shots['house']);o.location=pos(*eye);target=pos(*target);o.rotation_euler=(target-o.location).to_track_quat('-Z','Y').to_euler();cam.lens=lens;cam.clip_end=2200;scene.camera=o
if mode=='house':cam.dof.use_dof=True;cam.dof.focus_distance=(o.location-target).length;cam.dof.aperture_fstop=5.6
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=int(os.getenv('SAMPLES','54' if not overview else '36'));scene.cycles.use_adaptive_sampling=True;scene.cycles.adaptive_threshold=.025;scene.cycles.use_denoising=False;scene.cycles.max_bounces=8;scene.cycles.transparent_max_bounces=8 if mode=='garden' else 32
scene.render.resolution_x=1800;scene.render.resolution_y=1125;scene.render.resolution_percentage=int(os.getenv('ESTATE_RES','100'));scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=93
scene.render.threads_mode='FIXED';scene.render.threads=int(os.getenv('ESTATE_THREADS','8'))
scene.view_settings.view_transform='AgX';scene.view_settings.exposure=.15
scene.render.filepath=str(D/('render-estate.jpg' if mode=='overview' else 'render-'+mode+'.jpg'))
if not overview and os.getenv('SAVE_BLEND')=='1':bpy.ops.wm.save_as_mainfile(filepath=str(D.parent/'Estate-Visual.blend'))
if mode in ('all','final','allv5'):
 for k in (['overview','livestock','feed','energy','river','cow','poultry'] if mode=='allv5' else ['house','overview','garden','livestock','feed','energy','river'] if mode=='final' else ['overview','livestock','garden','feed','energy','river','top']):
  eye,target,lens=shots[k];o.location=pos(*eye);target=pos(*target);o.rotation_euler=(target-o.location).to_track_quat('-Z','Y').to_euler();cam.lens=lens
  scene.render.filepath=str(D/('render-estate.jpg' if k=='overview' else 'render-'+k+'.jpg'))
  scene.render.resolution_x=1800 if k=='house' else 1600 if k=='overview' else 1280;scene.render.resolution_y=1125 if k=='house' else 1000 if k=='overview' else 800
  scene.cycles.samples=int(os.getenv('SAMPLES','22')) if mode=='allv5' else 88 if k=='house' else 44 if k=='overview' else 24
  cam.dof.use_dof=k=='house';cam.dof.focus_distance=(o.location-target).length;cam.dof.aperture_fstop=5.6
  print('START VIEW',k,flush=True);bpy.ops.render.render(write_still=True)
else:bpy.ops.render.render(write_still=True)
