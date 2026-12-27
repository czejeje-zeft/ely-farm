import bpy,math,sys,os
from mathutils import Vector
from pathlib import Path
asset=sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f'/tmp/estate-assets/{asset}/{asset}_1k.gltf')
sc=bpy.context.scene
world=bpy.data.worlds.new('World');world.use_nodes=True;sc.world=world;world.node_tree.nodes.get('Background').inputs[0].default_value=(.71,.83,1,1);world.node_tree.nodes.get('Background').inputs[1].default_value=.9
light=bpy.data.lights.new('Sky Sun','SUN');light.energy=2.2;light.angle=.18;light.color=(1,.96,.85);o=bpy.data.objects.new('Light',light);sc.collection.objects.link(o);o.rotation_euler=(.3,-.5,-.4)
cam=bpy.data.cameras.new('Tree crown');cam.type='ORTHO';cam.ortho_scale=5.1;o=bpy.data.objects.new('Camera',cam);sc.collection.objects.link(o);o.location=(0,-.8,12);o.rotation_euler=(0,0,0);sc.camera=o
sc.render.engine='CYCLES';sc.cycles.samples=12;sc.cycles.use_denoising=False;sc.cycles.max_bounces=3
sc.render.film_transparent=True;sc.render.resolution_x=640;sc.render.resolution_y=640;sc.render.resolution_percentage=100;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.render.filepath=str(Path(__file__).resolve().parent/'dist/models'/f'crown-{asset}.png');sc.render.threads_mode='FIXED';sc.render.threads=3
sc.view_settings.view_transform='AgX';sc.view_settings.exposure=.25
bpy.ops.render.render(write_still=True)
