import bpy,math,os
from mathutils import Vector
from pathlib import Path
asset=os.environ['ASSET'];out=os.environ['OUT']
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=f'/tmp/estate-assets/{asset}/{asset}_1k.gltf');sc=bpy.context.scene
verts=[o.matrix_world@Vector(v) for o in sc.objects if o.type=='MESH' for v in o.bound_box]
lo=Vector(tuple(min(v[i] for v in verts) for i in range(3)));hi=Vector(tuple(max(v[i] for v in verts) for i in range(3)));mid=(lo+hi)/2;size=max(hi-lo)
world=bpy.data.worlds.new('World');world.use_nodes=True;sc.world=world;nt=world.node_tree;env=nt.nodes.new('ShaderNodeTexEnvironment');env.image=bpy.data.images.load(str(Path(__file__).resolve().parent/'dist/textures/sky.hdr'));nt.links.new(env.outputs['Color'],nt.nodes.get('Background').inputs['Color']);nt.nodes.get('Background').inputs[1].default_value=.85
l=bpy.data.lights.new('Sun','SUN');l.energy=2.7;l.angle=.12;o=bpy.data.objects.new('Sun',l);sc.collection.objects.link(o);o.rotation_euler=(.7,-.3,-.8)
cam=bpy.data.cameras.new('Tree');cam.type='ORTHO';cam.ortho_scale=size*1.13;o=bpy.data.objects.new('Camera',cam);sc.collection.objects.link(o);o.location=mid+Vector((size*.18,-size*3,size*.08));o.rotation_euler=(mid-o.location).to_track_quat('-Z','Y').to_euler();sc.camera=o
sc.render.engine='CYCLES';sc.cycles.samples=20;sc.cycles.use_denoising=False;sc.cycles.max_bounces=5
sc.render.film_transparent=True;sc.render.resolution_x=700;sc.render.resolution_y=700;sc.render.resolution_percentage=100;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.render.filepath=str(Path(__file__).resolve().parent/'dist/models'/out);sc.render.threads_mode='FIXED';sc.render.threads=8;sc.view_settings.view_transform='AgX';sc.view_settings.exposure=.25;bpy.ops.render.render(write_still=True)
