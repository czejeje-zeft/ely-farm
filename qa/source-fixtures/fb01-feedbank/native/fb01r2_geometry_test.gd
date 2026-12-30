extends SceneTree
## CPU-only actual Godot ArrayMesh builder/selection test using exact prior specimen profile and original panel coordinates.
## Does not load original warehouse scene or render materials.
const LAB=preload("res://fb01.gd")
const BAKE=preload("res://fb01r2_profile.gd")
func _initialize()->void:
 var lab:=LAB.new()
 lab.profile=PackedFloat32Array(BAKE.SAMPLES)
 var context:=HashingContext.new();context.start(HashingContext.HASH_SHA256);context.update(lab.profile.to_byte_array())
 if context.finish().hex_encode()!=BAKE.FLOAT32_SHA256:printerr("FB01R2 baked profile mismatch");lab.free();quit(1);return
 for i in range(3):lab.lod_materials.append(ShaderMaterial.new())
 lab.detail_mesh=MeshInstance3D.new()
 for s in [-1.,1.]:
  lab.sheet("Side"+str(s),Vector3(s*5.075,.14,-10),Vector3.BACK,Vector3.UP,Vector3(s,0,0),20.,4.90,4.90)
 lab.sheet("Rear",Vector3(-5,.14,-10.075),Vector3.RIGHT,Vector3.UP,Vector3.FORWARD,10.,4.9,4.9)
 for x in [-5.,2.28]:lab.sheet("FrontWing"+str(x),Vector3(x,.14,10.075),Vector3.RIGHT,Vector3.UP,Vector3.BACK,2.72,4.9,4.9)
 lab.sheet("FrontHeader",Vector3(-2.28,3.56,10.08),Vector3.RIGHT,Vector3.UP,Vector3.BACK,4.56,1.48,1.48)
 for z in [-10.,10.]:
  var n:=Vector3(0,0,signf(z))
  lab.sheet("Gable"+str(z)+"L",Vector3(-5,5.04,z+signf(z)*.075),Vector3.RIGHT,Vector3.UP,n,5.,0.,1.15)
  lab.sheet("Gable"+str(z)+"R",Vector3(0,5.04,z+signf(z)*.075),Vector3.RIGHT,Vector3.UP,n,5.,1.15,0.)
 for s in [-1.,1.]:
  var b:=Basis(Vector3.BACK,-s*atan2(1.18,5.5));var t:=Transform3D(b,Vector3(s*2.75,5.66,0))
  lab.sheet("Roof"+str(s),t*Vector3(-2.84,.045,-10.65),t.basis.z.normalized(),t.basis.x.normalized(),t.basis.y.normalized(),21.3,5.68,5.68)
 var valid:=true
 var all:Array=[]
 for pos in [Vector3(13,4.,18.),Vector3(6.8,2.4,12.8),Vector3(9.2,8.3,12.9)]:
  if not lab.choose_lod(pos):valid=false;break
  var row:=lab.selected_lod.duplicate(true);all.append(row)
  if row.total_triangles>3500 or row.surfaces>3 or row.counts[0]+row.counts[1]+row.counts[2]!=lab.baked_tiles.size():valid=false
 if all.size()!=3 or all[1].counts[0]<=0 or all[0].counts[2]<=0:valid=false
 print("FB01R2_CPU_BAKED_SELECTION ",JSON.stringify({"views":all,"tile_count":lab.baked_tiles.size(),"panel_count":lab.shell_rows.size(),"no_native_render":true}))
 lab.detail_mesh.free();lab.free()
 if not valid:printerr("FB01R2 geometry budget rejected");quit(1);return
 print("FB01R2_CPU_GEOMETRY_SELECTION_PASS");quit(0)
