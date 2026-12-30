extends RefCounted
## Opt-in diagnostic only. Existing A55 plaster identity, geometry and color
## remain exact; existing local reflection probe is reused, never duplicated.
const PLASTER="res://assets/generated/house-a15/materials/white_plaster_02/"
const PANE_IDS:Array[String]=["living-glass-west","living-glass-east"]
var walls:Array=[]
var panes:Array=[]
var p:StandardMaterial3D
var glass:StandardMaterial3D
var glass_review:StandardMaterial3D
var original:Dictionary={}
var untouched:Dictionary={}
var probe:ReflectionProbe
var probe_count:int=0
var rig:Node
var house:Node3D
var world:Node
var select_reason:String=""
var active_plaster:bool=false
var active_glass:bool=false
static func wall_contract(mat:StandardMaterial3D)->bool:
 return is_instance_valid(mat) and mat.albedo_texture!=null and mat.albedo_texture.resource_path==PLASTER+"clean-plaster.jpg" and mat.albedo_color.is_equal_approx(Color("#e9e1d6")) and is_equal_approx(mat.roughness,.91) and mat.normal_enabled and mat.normal_texture!=null and mat.normal_texture.resource_path==PLASTER+"nor_gl.jpg" and mat.roughness_texture!=null and mat.roughness_texture.resource_path==PLASTER+"rough.jpg" and mat.uv1_triplanar and mat.uv1_world_triplanar and not mat.ao_enabled and not mat.heightmap_enabled
static func candidate_plaster(mat:StandardMaterial3D)->bool:
 if not wall_contract(mat):return false
 # Poly Haven scan manifest dimensions 1000×1000 mm; match 1 m per repeat.
 # Use original photographed normal slopes with restrained strength, no
 # arbitrary color change and no unsupported triplanar parallax.
 mat.normal_scale=.55;mat.uv1_scale=Vector3.ONE
 return wall_contract(mat)
static func material_receipt(m:StandardMaterial3D)->Dictionary:
 return {"identity":m.get_instance_id(),"albedo_path":m.albedo_texture.resource_path if m.albedo_texture else "","albedo_color":m.albedo_color.to_html(),"normal_path":m.normal_texture.resource_path if m.normal_texture else "","normal_scale":m.normal_scale,"roughness_path":m.roughness_texture.resource_path if m.roughness_texture else "","roughness":m.roughness,"metallic":m.metallic,"specular":m.metallic_specular,"uv_scale":str(m.uv1_scale),"heightmap_enabled":m.heightmap_enabled,"ao_enabled":m.ao_enabled,"transparency":m.transparency,"cull_mode":m.cull_mode}
static func actual_a54_glass_contract(m:StandardMaterial3D)->bool:
 # Runtime A54 changes A23 tint/alpha/roughness; A55 leaves glass intact.
 return is_instance_valid(m) and m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and m.cull_mode==BaseMaterial3D.CULL_DISABLED and m.albedo_color.is_equal_approx(Color(.38,.48,.46,.14)) and is_equal_approx(m.metallic,.10) and is_equal_approx(m.metallic_specular,.70) and is_equal_approx(m.roughness,.065)
func rejected(reason:String)->bool:
 select_reason=reason;print("S27_R2_SELECTOR_REJECT ",reason);return false
func select(w:Node)->bool:
 select_reason=""
 if not is_instance_valid(w) or not is_instance_valid(w.get("home")) or not is_instance_valid(w.get("lights_a55")) or not is_instance_valid(w.get("probe_a55")):return rejected("actual world/home/rig/probe missing")
 world=w;house=w.home.house;rig=w.lights_a55;probe=w.probe_a55
 if not is_instance_valid(house) or rig.fixture_count!=45 or w.use_a56_facade():return rejected("house/45 fixtures/original A55 facade mismatch")
 var d:Dictionary=house.facade_a55_proof()
 if d.solid_wall_meshes!=108 or d.white_gable_panels!=4 or not d.all_wall_surfaces_exact_material:return rejected("108 wall + 4 exact white gables mismatch: "+str(d))
 p=house.mats.plaster;glass=house.mats.glass
 if not wall_contract(p) or not is_equal_approx(p.normal_scale,.14) or not p.uv1_scale.is_equal_approx(Vector3.ONE*.72):return rejected("A55 plaster properties: "+str(material_receipt(p)) if is_instance_valid(p) else "A55 plaster missing")
 if not actual_a54_glass_contract(glass):return rejected("actual A54 runtime glass properties: "+str(material_receipt(glass)) if is_instance_valid(glass) else "actual A54 glass missing")
 original={"normal_scale":p.normal_scale,"uv_scale":p.uv1_scale,"plaster_receipt":material_receipt(p),"glass_receipt":material_receipt(glass),"probe_transform":probe.global_transform,"probe_size":probe.size,"probe_mode":probe.update_mode,"probe_mask":probe.reflection_mask,"probe_cull_mask":probe.cull_mask}
 probe_count=w.find_children("*","ReflectionProbe",true,false).size()
 for key in ["stoneface","timber","metal","roof"]:
  untouched[key]=material_receipt(house.mats[key])
 for m:MeshInstance3D in house.facade_wall_surfaces+house.facade_gables:
  if not is_instance_valid(m) or m.get_active_material(0)!=p:return rejected("A55 wall surface material identity")
  var body:StaticBody3D=m.get_parent() as StaticBody3D
  var collider:CollisionShape3D=null
  if is_instance_valid(body):
   for c in body.get_children():
    if c is CollisionShape3D:collider=c;break
  walls.append({"node":m,"mesh":m.mesh,"pose":m.global_transform,"override":m.material_override,"body":body,"body_pose":body.global_transform if body else Transform3D.IDENTITY,"collider":collider,"collider_pose":collider.global_transform if collider else Transform3D.IDENTITY,"shape":collider.shape if collider else null,"shape_size":collider.shape.size if collider and collider.shape is BoxShape3D else Vector3.ZERO,"collider_disabled":collider.disabled if collider else false})
 var expected:Dictionary={}
 for line in house.plan.walls:
  if not bool(line.get("external",false)):continue
  for opening in line.openings:
   if str(opening.kind)!="window" or not PANE_IDS.has(str(opening.id)):continue
   var x:float=(float(opening.start)+float(opening.end))*.5 if str(line.axis)=="x" else float(line.fixed)
   var z:float=float(line.fixed) if str(line.axis)=="x" else (float(opening.start)+float(opening.end))*.5
   expected[str(opening.id)]={"center":house.to_global(house.at(x,z,house.floor_y+float(opening.sill)+float(opening.height)*.5)),"size":Vector3(float(opening.end)-float(opening.start)-.07,float(opening.height)-.07,.028)}
 if expected.size()!=2:return rejected("exact source living pane role count "+str(expected.size()))
 for id in PANE_IDS:
  var e:Dictionary=expected[id];var found:Array=[]
  for m in house.shell.find_children("*","MeshInstance3D",true,false):
   if not m.mesh is BoxMesh or not m.get_parent() is StaticBody3D or m.global_position.distance_to(e.center)>.003 or m.mesh.size.distance_to(e.size)>.003 or m.get_active_material(0)!=glass:continue
   found.append(m)
  if found.size()!=1:return rejected("exact pane source "+id+" count "+str(found.size())+" expected "+str(e))
  var m:MeshInstance3D=found[0];var body:StaticBody3D=m.get_parent()
  var c:CollisionShape3D=null
  for child in body.get_children():
   if child is CollisionShape3D:c=child;break
  if c==null or not c.shape is BoxShape3D or c.shape.size.distance_to(e.size)>.003:return rejected("pane collider shape "+id)
  # Entire pane must be within existing reflection probe's bounds except
  # tolerance of the original court-facing plane; no new probe or fake sky.
  var local:Vector3=probe.to_local(m.global_position)
  if absf(local.x)>probe.size.x*.5+.05 or absf(local.y)>probe.size.y*.5+.05 or absf(local.z)>probe.size.z*.5+.05:return rejected("pane center outside existing probe: "+id+" local "+str(local)+" size "+str(probe.size))
  panes.append({"id":id,"node":m,"mesh":m.mesh,"pose":m.global_transform,"override":m.material_override,"layer":m.layers,"body":body,"body_pose":body.global_transform,"collider":c,"collider_pose":c.global_transform,"shape":c.shape,"shape_size":c.shape.size,"collider_disabled":c.disabled})
 if not verify():return rejected("selected source roles failed exact verify")
 print("S27_R2_SELECTOR_READY ",JSON.stringify({"glass":material_receipt(glass),"plaster":material_receipt(p),"walls":walls.size(),"panes":panes.size(),"fixtures":rig.fixture_count,"probe_count":probe_count}))
 return true
func apply_plaster()->bool:
 if active_plaster or not verify():return false
 if not candidate_plaster(p):return false
 active_plaster=true;return verify()
func apply_glass()->bool:
 if active_glass or not verify():return false
 # Same original tint and opacity, correct dielectric/Fresnel inputs, no
 # glossy metal approximation or fake emissive reflection. This does not
 # guarantee Compatibility actually renders transparent probe reflections;
 # actual A/B pixels must demonstrate that before adoption.
 glass_review=glass.duplicate() as StandardMaterial3D
 glass_review.metallic=0.;glass_review.metallic_specular=.50;glass_review.roughness=.055
 for row in panes:row.node.material_override=glass_review
 active_glass=true;return verify()
func restore()->bool:
 if not is_instance_valid(p):return false
 p.normal_scale=original.normal_scale;p.uv1_scale=original.uv_scale;active_plaster=false
 for row in panes:row.node.material_override=row.override
 active_glass=false;glass_review=null;return verify()
func verify()->bool:
 return verify_source_for_s28()
func verify_source_for_s28(approved_pane_override:Material=null)->bool:
 if not is_instance_valid(world) or not is_instance_valid(house) or not is_instance_valid(probe) or not is_instance_valid(rig) or rig.fixture_count!=45 or world.probe_a55!=probe or world.find_children("*","ReflectionProbe",true,false).size()!=probe_count:return false
 if not probe.global_transform.is_equal_approx(original.probe_transform) or not probe.size.is_equal_approx(original.probe_size) or probe.update_mode!=original.probe_mode or probe.reflection_mask!=original.probe_mask or probe.cull_mask!=original.probe_cull_mask:return false
 if not wall_contract(p) or house.mats.plaster!=p or house.mats.glass!=glass or not actual_a54_glass_contract(glass) or material_receipt(glass)!=original.glass_receipt:return false
 if active_glass:
  if not is_instance_valid(glass_review) or not glass_review.albedo_color.is_equal_approx(glass.albedo_color) or not is_equal_approx(glass_review.metallic,0.) or not is_equal_approx(glass_review.metallic_specular,.50) or not is_equal_approx(glass_review.roughness,.055):return false
  var g:=material_receipt(glass_review);g.identity=original.glass_receipt.identity;g.metallic=original.glass_receipt.metallic;g.specular=original.glass_receipt.specular;g.roughness=original.glass_receipt.roughness
  if g!=original.glass_receipt:return false
 if not is_equal_approx(p.normal_scale,.55 if active_plaster else original.normal_scale) or not p.uv1_scale.is_equal_approx(Vector3.ONE if active_plaster else original.uv_scale):return false
 var pr:=material_receipt(p);pr.normal_scale=original.plaster_receipt.normal_scale;pr.uv_scale=original.plaster_receipt.uv_scale
 if pr!=original.plaster_receipt:return false
 for key in untouched:
  if material_receipt(house.mats[key])!=untouched[key]:return false
 for row in walls+panes:
  var m:MeshInstance3D=row.node
  if not is_instance_valid(m) or m.mesh!=row.mesh or not m.global_transform.is_equal_approx(row.pose):return false
  if row.has("layer"):
   if m.layers!=row.layer or m.material_override!=(approved_pane_override if approved_pane_override else (glass_review if active_glass else row.override)):return false
  elif m.material_override!=row.override or m.get_active_material(0)!=p:return false
  if is_instance_valid(row.body) and not row.body.global_transform.is_equal_approx(row.body_pose):return false
  if is_instance_valid(row.collider) and (row.collider.shape!=row.shape or not row.collider.global_transform.is_equal_approx(row.collider_pose) or row.collider.disabled!=row.collider_disabled or (row.collider.shape is BoxShape3D and not row.collider.shape.size.is_equal_approx(row.shape_size))):return false
 return walls.size()==112 and panes.size()==2 and house.facade_a55_proof().all_wall_surfaces_exact_material
func receipt()->Dictionary:
 return {"plaster":material_receipt(p),"original":original.plaster_receipt,"original_a54_glass":original.glass_receipt,"review_glass":material_receipt(glass_review) if active_glass else {},"wall_meshes":108,"gable_meshes":4,"pane_ids":PANE_IDS,"fixture_count":rig.fixture_count,"probe_count":probe_count,"existing_probe_only":true,"no_geometry_change":true,"untouched_materials":untouched,"plaster_active":active_plaster,"glass_active":active_glass,"all_source_guards":verify(),"production":false}
