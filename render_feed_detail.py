# Focused close architectural render: exact feed-bank geometry, not a separate design.
import os
from pathlib import Path
p=Path(__file__).with_name('render_photo.py');source_text=p.read_text()
exec(source_text[:source_text.index('groups=json.load')])
raw=Path('/tmp/estate-v5/raw-models')
exec(source_text[source_text.index('def authored(name):'):source_text.index('def normalized_asset(name):')]);authored('farm')
# Continuous site terrain, same UV layout and texture as the full estate.
bpy.ops.mesh.primitive_plane_add(size=2,location=(0,0,.04))
o=bpy.context.object;o.scale=(200,125,1)
o.data.materials.append(material({'color':[1,1,1],'texture':'ground-real.jpg','roughness':.86,'repeat':[1,1]},'Rev07 ground'))
exec(source_text[source_text.index('def inst(src,'):source_text.index('# V5 authored')])
# Existing planted tree points around the actual feed bank; no arbitrary redesign.
exec(source_text[source_text.index('def packed_meshes(name):'):source_text.index('furniture=[]')].replace(" if mode=='house' and not (-70<x<480 and -100<z<230):continue"," if not (80<x<360 and -60<z<240):continue"))
# Exact coordinate conversion and original HDR lighting
exec(source_text[source_text.index('# Environment HDRI'):source_text.index("if mode=='house':cam.dof")])
eye=pos(222,158,6.4);target=pos(195,141,2.8);o.location=eye;o.rotation_euler=(target-eye).to_track_quat('-Z','Y').to_euler();cam.lens=31
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=22;scene.cycles.use_adaptive_sampling=True;scene.cycles.adaptive_threshold=.035;scene.cycles.use_denoising=False;scene.cycles.max_bounces=7
scene.render.resolution_x=1360;scene.render.resolution_y=850;scene.render.resolution_percentage=90;scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=94;scene.render.threads_mode='FIXED';scene.render.threads=5;scene.view_settings.view_transform='AgX';scene.view_settings.exposure=.15;scene.render.filepath=str(D/'render-feed-detail.jpg');bpy.ops.render.render(write_still=True)
