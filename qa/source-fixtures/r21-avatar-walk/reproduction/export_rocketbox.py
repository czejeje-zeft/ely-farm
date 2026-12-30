from pathlib import Path
R=Path(__file__).resolve().parent
exec(compile((R/'render_rocketbox.py').read_text().split('# Exactly the R15')[0],'render_rocketbox_source','exec'))
# Exact source rest pose and original rig untouched. No animation exported.
for x in bpy.context.scene.objects:
 if x.animation_data:x.animation_data_clear()
if m.shape_keys and m.shape_keys.animation_data:m.shape_keys.animation_data_clear()
for block in m.shape_keys.key_blocks:block.value=0
assert digest()==orig
bpy.ops.export_scene.gltf(filepath=str(R/'r17/fixture/Rocketbox.glb'),export_format='GLB',export_animations=False,export_apply=False,export_yup=True,export_skins=True,export_morph=True,export_morph_normal=True,export_all_influences=False)
print('R17_ROCKETBOX_EXPORT',digest(),flush=True)
