import bpy,math
from mathutils import Vector
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/tmp/estate-assets/island_tree_02/island_tree_02_1k.gltf')
sc=bpy.context.scene
for o in sc.objects:
 if o.type=='MESH':print(o.name,len(o.data.polygons),o.dimensions[:],flush=True)
for m in bpy.data.materials:
 if m.use_nodes:
  bs=m.node_tree.nodes.get('Principled BSDF')
  if bs:
   bs.inputs['Roughness'].default_value=.75
   if 'leaves' in m.name.lower():
    # Slight translucency under direct sun.
    if bs.inputs.get('Subsurface Weight'):bs.inputs['Subsurface Weight'].default_value=.065
world=bpy.data.worlds.new('World');world.use_nodes=True;sc.world=world;world.node_tree.nodes.get('Background').inputs[0].default_value=(.61,.78,1,1);world.node_tree.nodes.get('Background').inputs[1].default_value=.8
for pos,power,size in [((-4,-7,8),1100,5),((4,3,5),600,3)]:
 l=bpy.data.lights.new('Sun area','AREA');l.energy=power;l.shape='DISK';l.size=size;o=bpy.data.objects.new('Light',l);sc.collection.objects.link(o);o.location=pos;o.rotation_euler=(Vector((0,-.9,1.5))-o.location).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.cameras.new('Tree');cam.type='ORTHO';cam.ortho_scale=5.25;o=bpy.data.objects.new('Camera',cam);sc.collection.objects.link(o);o.location=(5,-10,4.3);o.rotation_euler=(Vector((.04,-.9,1.68))-o.location).to_track_quat('-Z','Y').to_euler();sc.camera=o
sc.render.engine='CYCLES';sc.cycles.samples=20;sc.cycles.use_denoising=False;sc.cycles.max_bounces=4
sc.render.film_transparent=True;sc.render.resolution_x=768;sc.render.resolution_y=768;sc.render.resolution_percentage=100;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.render.filepath=str(Path(__file__).resolve().parent/'dist/models/tree-photo.png');sc.render.threads_mode='FIXED';sc.render.threads=8
sc.view_settings.view_transform='AgX';sc.view_settings.exposure=.35
bpy.ops.render.render(write_still=True)
