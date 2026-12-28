extends "res://garden_layers_a112_candidate.gd"
## Optional actual-world visual candidate; no production route replacement.
## Existing A58 garden source holders and 19 flagstones remain in place.
## Only exact tested R2 specimen positions that remain safely clear are added.
const PLAN="res://assets/landscape-a112/dense-physical-bed-source-plan.json"
var live_proof:Dictionary={}
var base_height_image:Image
var actual_arm:Image
var source_placement:Node3D
var existing:Array[Dictionary]=[]
var roots_seen:Dictionary={}
var skipped:Array[Dictionary]=[]
func measure_actual_root(p:Vector2)->Dictionary:
 var uv:Vector2=(p-ground.min_corner)/ground.extent
 var pos:=uv*Vector2(base_height_image.get_size()-Vector2i.ONE);var x:=clampi(floori(pos.x),0,base_height_image.get_width()-2);var z:=clampi(floori(pos.y),0,base_height_image.get_height()-2);var f:=pos-Vector2(x,z)
 var a:=base_height_image.get_pixel(x,z).r;var b:=base_height_image.get_pixel(x+1,z).r;var c:=base_height_image.get_pixel(x,z+1).r;var d:=base_height_image.get_pixel(x+1,z+1).r
 var h:float=a+(b-a)*f.x+(c-a)*f.y if f.x+f.y<=1. else d+(c-d)*(1.-f.x)+(b-d)*(1.-f.y)
 # Correct root is lower of exact coarse collision surface and potential A59
 # micro visual displacement. Camera-dependent envelope [0,1] can only change
 # height between those two values. Stem is never suspended above either.
 var q:=uv*Vector2(actual_arm.get_size())-Vector2(.5,.5);var ix:=clampi(floori(q.x),0,actual_arm.get_width()-2);var iz:=clampi(floori(q.y),0,actual_arm.get_height()-2);var fu:=clampf(q.x-ix,0.,1.);var fv:=clampf(q.y-iz,0.,1.)
 var sh:=lerpf(lerpf(actual_arm.get_pixel(ix,iz).b,actual_arm.get_pixel(ix+1,iz).b,fu),lerpf(actual_arm.get_pixel(ix,iz+1).b,actual_arm.get_pixel(ix+1,iz+1).b,fu),fv)
 var micro:=maxf(.001,h+(sh-.5)*.058)
 return {"coarse_height_m":h,"possible_micro_height_m":micro,"safe_root_m":minf(h,micro),"max_surface_delta_m":absf(micro-h)}
func actual_root_height(x:float,z:float)->float:return float(measure_actual_root(Vector2(x,z)).safe_root_m)
func scan_existing_sources()->void:
 # A58 retains original individual source holder nodes even after mesh hiding.
 # Count each direct source wrapper once; do not traverse or modify house.
 for holder in home.garden.get_children():
  if not holder is Node3D:continue
  if holder is TreeA26:
   var p:Vector3=ground.to_local(holder.global_position);var rr:float=maxf(.18,float(holder.trunk_collision_radius)+.12)
   existing.append({"p":Vector2(p.x,p.z),"clearance":rr,"kind":"existing-tree-trunk","source":str(holder.name)})
   continue
  for child in holder.get_children():
   var src:String=child.scene_file_path.to_lower()
   if not ("plant-a12/" in src or "courtyard-plants/" in src or "fern-a22-" in src or "shrub-a22-" in src or "flower_gazania" in src or "rock_" in src or "boulder_" in src):continue
   if roots_seen.has(holder.get_instance_id()):break
   roots_seen[holder.get_instance_id()]=true
   var p:Vector3=ground.to_local(holder.global_position);var bb:AABB;var first:=true
   for mi in child.find_children("*","MeshInstance3D",true,false):
    if not mi.mesh:continue
    var box:AABB=(ground.global_transform.affine_inverse()*mi.global_transform)*mi.get_aabb();bb=box if first else bb.merge(box);first=false
   if first:continue
   # Root exclusion intentionally smaller than a tall plant canopy. Existing
   # source leaves may naturally overlap lower source ferns. Rocks exclude
   # their physical footprint entirely, and can never receive a new root.
   var is_rock:bool="rock_" in src or "boulder_" in src
   var radius:float=maxf(.15,Vector2(bb.size.x,bb.size.z).length()*.50+.06) if is_rock else clampf(minf(bb.size.x,bb.size.z)*.24,.13,.25)
   if is_rock:p=bb.get_center()
   existing.append({"p":Vector2(p.x,p.z),"clearance":radius,"kind":"existing-rock" if is_rock else "existing-source-plant","source":src})
   break
func install_world(g:GroundA57,h:EstateHomesteadA30,micro:Node3D)->Dictionary:
 assert(DisplayServer.get_name()!="headless" and g.home==h and micro.ground==g and micro.base_mat.shader.resource_path=="res://courtyard_a74_ground.gdshader")
 ground=g;home=h;bounds=Rect2(-11.,3.,11.,10.);isolate_imported_source_materials=true;rng.seed=1120327
 base_height_image=micro.coarse.get_image();actual_arm=(micro.base_mat.get_shader_parameter("arm_height") as Texture2D).get_image()
 if base_height_image.is_compressed():base_height_image.decompress()
 if actual_arm.is_compressed():actual_arm.decompress()
 root_height=Callable(self,"actual_root_height");scan_existing_sources();assert(not existing.is_empty(),"existing native garden source roots must be known before adding")
 base_sites=existing.duplicate()
 var plan:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN));assert(plan is Dictionary and bool(plan.target_met))
 var max_delta:float=0.;var source_matches:int=0;var min_root_margin:float=1000.;var existing_clearance_proof:Array=[]
 for r:Dictionary in plan.source_plan:
  var p:=Vector2(float(r.local_xz_m[0]),float(r.local_xz_m[1]));var id:String=r.source_id;var sc:float=float(r.scale);var cr:float=float(r.root_clearance_m);var src:=source(id);var bb:AABB=src.bounds
  assert(absf(bb.size.y*sc-float(r.height_m))<.004 and int(src.triangles)==int(r.source_triangles));source_matches+=1
  if not allowed(p,cr):skipped.append({"source_id":id,"local_xz_m":[p.x,p.y],"why":"existing root or rock / native clearance"});continue
  var nearest:float=1000.;for ex:Dictionary in existing:nearest=minf(nearest,p.distance_to(ex.p)-cr-float(ex.clearance))
  assert(nearest>=-.0001);min_root_margin=minf(min_root_margin,nearest);existing_clearance_proof.append({"local_xz_m":[p.x,p.y],"minimum_existing_root_or_rock_clearance_margin_m":nearest})
  var ht:float=float(r.height_m);var root:=measure_actual_root(p);max_delta=maxf(max_delta,float(root.max_surface_delta_m));var layer:String="anchor-mature-broadleaf" if ht>.38 and id.begins_with("calathea") else "fern-understory" if id.begins_with("fern") else "low-broadleaf-groundcover"
  accepted.append({"id":id,"p":p,"height_m":ht,"yaw":float(r.yaw_rad),"scale":sc,"clearance":cr,"layer":layer,"source_bbox_xz_m":Vector2(bb.size.x,bb.size.z)*sc,"source_triangles":src.triangles,"base":false})
 source_placement=Node3D.new();source_placement.name="A112R2PhysicalCourtyardPlants";add_child(source_placement)
 var m:Dictionary=realize(accepted,source_placement)
 live_proof={"actual_existing_plant_rock_tree_roots":existing.size(),"source_root_clearance_proof":existing_clearance_proof,"minimum_existing_root_and_rock_clearance_margin_m":min_root_margin if not accepted.is_empty() else null,"precomputed_source_sites":plan.new_source_sites,"source_geometry_matches":source_matches,"accepted_actual_live_sites":accepted.size(),"rejected_colliding_sites":skipped.size(),"actual_source_instances":m,"max_camera_dependent_root_surface_delta_m":max_delta,"actual_source_root_placements":records.duplicate(true),"skipped_source_sites":skipped.duplicate(true),"preserved_existing_garden_plant_meshes":true,"preserved_physical_flagstones":19,"actual_a74_source_material_path":micro.base_mat.shader.resource_path,"only_tested_11x10m_source_plan":true,"specimen_coverage_not_claimed_for_live_world":true}
 print("A112R2_WORLD_SOURCE_BOUND ",live_proof);return live_proof
func set_candidate_visible(enabled:bool)->void:
 if source_placement:source_placement.visible=enabled