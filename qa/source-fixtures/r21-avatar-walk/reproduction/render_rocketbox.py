import bpy, numpy as np, math, hashlib, json
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parent
P=R/'source/Male_Adult_01_facial.fbx'
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=str(P),use_anim=True,ignore_leaf_bones=False)
scene=bpy.context.scene;arm=next(x for x in scene.objects if x.type=='ARMATURE');o=next(x for x in scene.objects if x.type=='MESH');m=o.data
arm.data.pose_position='REST';scene.frame_set(1);bpy.context.view_layer.update();m.calc_loop_triangles()
def digest(): 
 v=np.asarray([tuple(x.co) for x in m.vertices],np.float32);faces=np.asarray([tuple(t.vertices) for t in m.loop_triangles],np.int32);uv=np.asarray([tuple(x.uv) for x in m.uv_layers[0].data],np.float32);weights=str([[(g.group,g.weight) for g in x.groups] for x in m.vertices]).encode()
 return hashlib.sha256(v.tobytes()+faces.tobytes()+uv.tobytes()+weights).hexdigest()
orig=digest();maps={}
for mat in m.materials:
 key=mat.name
 assert key in ('m002_body','m002_head','m002_opacity'),key
 mat.use_nodes=True;N=mat.node_tree.nodes;N.clear();L=mat.node_tree.links
 bs=N.new('ShaderNodeBsdfPrincipled');output=N.new('ShaderNodeOutputMaterial');L.new(bs.outputs['BSDF'],output.inputs['Surface']);bs.inputs['Roughness'].default_value=.53 if key=='m002_head' else .65;bs.inputs['Metallic'].default_value=0
 def image(suffix,color):
  path=R/'source'/(key+'_'+suffix+'.tga');img=bpy.data.images.load(str(path));img.colorspace_settings.name=color;tex=N.new('ShaderNodeTexImage');tex.image=img;maps[path.name]=list(img.size);return tex
 color=image('color','sRGB');L.new(color.outputs['Color'],bs.inputs['Base Color'])
 if key=='m002_opacity':L.new(color.outputs['Alpha'],bs.inputs['Alpha'])
 else:
  nt=image('normal','Non-Color');normal=N.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=1.;L.new(nt.outputs['Color'],normal.inputs['Color']);L.new(normal.outputs['Normal'],bs.inputs['Normal'])
  st=image('specular','Non-Color');L.new(st.outputs['Color'],bs.inputs['Specular IOR Level'])
# No vertex, weight, UV, bone, or morph edits. Original face material receives actual source normal/spec maps.
assert digest()==orig
def head(name):
 b=arm.data.bones[name];return np.asarray(arm.matrix_world@b.head_local)
v=np.asarray([tuple(o.matrix_world@x.co) for x in m.vertices]);weights=[sum(g.weight for g in x.groups) for x in m.vertices];groups=[sum(g.weight>1e-5 for g in x.groups) for x in m.vertices]
b_names=[b.name for b in arm.data.bones];rig={'bones':len(b_names),'finger_bones':sum('Finger' in b for b in b_names),'nonzero_influence_max':max(groups),'nonzero_influence_gt4':sum(k>4 for k in groups),'weight_sum_max_abs_error':float(np.max(np.abs(np.asarray(weights)-1))),'unweighted_verts':sum(k==0 for k in groups),'morphs_excluding_basis':len(m.shape_keys.key_blocks)-1}
segments={}
for side in ('L','R'):
 joints=[head('Bip01 '+side+' '+x) for x in ['UpperArm','Forearm','Hand']]
 length1=float(np.linalg.norm(joints[1]-joints[0]));length2=float(np.linalg.norm(joints[2]-joints[1]));a=joints[1]-joints[0];angle=float(math.degrees(math.atan2(-a[2],math.hypot(a[0],a[1]))));segments[side]={'upperarm_m':length1,'forearm_m':length2,'upper_arm_drop_angle_deg':angle,'hand_head_xyz_m':joints[2].tolist()}
receipt={'source_fbx_sha256':hashlib.sha256(P.read_bytes()).hexdigest(),'license':'MIT (c) 2020 Microsoft. Neutral composite characters, photographs used as source references/materials; not photogrammetry. Source textures and rig verified same pinned tree.','source_geometry_digest_immutable_after_material_setup':orig,'source_vertices':len(m.vertices),'source_triangles':len(m.loop_triangles),'raw_world_bbox_min':v.min(0).tolist(),'raw_world_bbox_max':v.max(0).tolist(),'actual_metric_extent':np.ptp(v,axis=0).tolist(),'source_materials':maps,'rig':rig,'neutral_pose_segments':segments,'test_material':'Source diffuse/normal/specular maps; original alpha; Principled roughness .53 head/.65 clothes neutral approximation, specular map scalar not calibrated. Source normal convention not independently calibrated. No albedo embellishments. No gameplay export or A94 replacement.'}
(R/'rocketbox-visual-receipt.json').write_text(json.dumps(receipt,indent=2));print('RECEIPT',receipt,flush=True)
# Exactly the R15 A94 lighting camera relative to face direction. Rocketbox faces -Y; rotate camera/light positions 180 degrees, not mesh.
scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.seed=17;scene.cycles.use_denoising=False;scene.render.threads_mode='FIXED';scene.render.threads=2;scene.render.resolution_x=720;scene.render.resolution_y=720;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX';scene.view_settings.exposure=-.15
scene.world=bpy.data.worlds.new('Neutral source proof');scene.world.use_nodes=True;bg=scene.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.63,.71,.8,1);bg.inputs[1].default_value=.3
def look(o,t):o.rotation_euler=(t-o.location).to_track_quat('-Z','Y').to_euler()
for loc,power,size in [((1.5,1.4,2.6),190,1.7),((-.9,1.7,1.65),65,1.3),((.8,-.8,1.8),70,1.0)]:
 loc=(-loc[0],-loc[1],loc[2]);bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.data.energy=power;l.data.size=size;look(l,Vector((0,0,.85)))
bpy.ops.object.camera_add(location=(0,-3,1.0));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
def shot(name,scale,z):
 cam.location=(0,-3,z+.10);look(cam,Vector((0,0,z)));cam.data.ortho_scale=scale;scene.render.filepath=str(R/(name+'.png'));bpy.ops.render.render(write_still=True)
shot('Rocketbox-close',.42,float(v[:,2].max()-.16));shot('Rocketbox-medium',1.95,.92)
# Supplemental hand close (20cm span) in original A-pose; no simulated grip.
t=head('Bip01 L Hand');cam.location=(float(t[0]),-3,float(t[2]-.04));look(cam,Vector((float(t[0]),float(t[1]),float(t[2]-.04))));cam.data.ortho_scale=.25;scene.render.filepath=str(R/'Rocketbox-hand.png');bpy.ops.render.render(write_still=True)
print('ROCKETBOX_SOURCE_RENDER_DONE',flush=True)
