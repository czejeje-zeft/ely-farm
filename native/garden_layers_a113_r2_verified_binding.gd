extends "res://garden_layers_a112_r2_world_binding.gd"
## A113R2 runtime opt-in. Prior native 24-site selection is immutable. All
## candidate visuals stay hidden until exact live source and clearance checks.
const EXPECTED_SELECTION="res://assets/landscape-a112/accepted-24-native-world-source-selection.json"
const EXPECTED_SELECTION_SHA256="80c577deb39ca48517e6ee19f41807c442780b4824119319134fb5628d552ba6"
const EXPECTED_PLAN_SHA256="1734efdf2591f41155fccfbbde897063bd4fb9cffe50185c3e4a0a6d861ab3ac"
var verified_proof:Dictionary={}
func _close_enough(a:Variant,b:Variant,tolerance:float)->bool:
 if not (a is float or a is int) or not (b is float or b is int):return false
 return is_finite(float(a)) and is_finite(float(b)) and absf(float(a)-float(b))<=tolerance
func _same_vec2(a:Variant,b:Variant,tolerance:float)->bool:
 return a is Array and b is Array and a.size()==2 and b.size()==2 and _close_enough(a[0],b[0],tolerance) and _close_enough(a[1],b[1],tolerance)
func reject(reason:String)->Dictionary:
 hide();if is_instance_valid(source_placement):source_placement.hide();source_placement.queue_free();source_placement=null
 verified_proof={"applied":false,"headless_visual_skip":false,"native_selected_count":0,"reason":reason,"existing_assets_unchanged":true}
 return verified_proof
func verify_selection(actual:Dictionary,expected:Dictionary)->String:
 var actual_rows:Variant=actual.get("actual_source_root_placements",[]);var expected_rows:Variant=expected.get("accepted_source_transforms",[])
 if not actual_rows is Array or not expected_rows is Array or actual_rows.size()!=24 or expected_rows.size()!=24:return "native source selection count differs from exact 24"
 if int(actual.get("precomputed_source_sites",0))!=56 or int(actual.get("source_geometry_matches",0))!=int(expected.get("source_plan_geometry_matches",-1)):return "source geometry plan differs"
 if int(actual.get("accepted_actual_live_sites",0))!=int(expected.get("accepted_count",-1)) or int(actual.get("rejected_colliding_sites",0))!=int(expected.get("rejected_count",-1)):return "accepted/rejected site set differs"
 if int(actual.get("actual_existing_plant_rock_tree_roots",0))!=int(expected.get("actual_existing_root_count",-1)):return "existing root/rock source registry differs"
 var counts:Variant=actual.get("actual_source_instances",{});if not counts is Dictionary:return "source batch receipt missing"
 if int(counts.get("source_triangles",-1))!=int(expected.get("source_triangles",-2)) or int(counts.get("spatial_material_batches",-1))!=int(expected.get("spatial_batches",-2)):return "source geometry/batches differ"
 var clearance:Variant=actual.get("source_root_clearance_proof",[]);var baseline_clearance:Variant=expected.get("source_root_clearance_proof",[])
 if not clearance is Array or not baseline_clearance is Array or clearance.size()!=24 or baseline_clearance.size()!=24:return "native overlap margin receipt missing"
 for i in range(24):
  var a:Dictionary=actual_rows[i];var b:Dictionary=expected_rows[i]
  for k in ["source","source_id","layer","source_triangles","base"]:
   if a.get(k)!=b.get(k):return "source ID/material layer differs at site "+str(i)
  for k in ["local_xz_m","source_bbox_xz_m"]:
   if not _same_vec2(a.get(k),b.get(k),.00015):return "source position/size differs at site "+str(i)
  for k in ["yaw_rad","uniform_source_scale","actual_source_height_m","root_site_clearance_m","embed_m"]:
   if not _close_enough(a.get(k),b.get(k),.00015):return "source transform differs at site "+str(i)
  if not _close_enough(a.get("root_ground_m"),b.get("root_ground_m"),.001):return "native terrain root height differs at site "+str(i)
  var c:Dictionary=clearance[i];var d:Dictionary=baseline_clearance[i]
  if not _same_vec2(c.get("local_xz_m"),d.get("local_xz_m"),.00015) or not _close_enough(c.get("minimum_existing_root_or_rock_clearance_margin_m"),d.get("minimum_existing_root_or_rock_clearance_margin_m"),.001) or float(c.get("minimum_existing_root_or_rock_clearance_margin_m",-1.))<0.:return "native root/rock clearance differs at site "+str(i)
 if not _close_enough(actual.get("max_camera_dependent_root_surface_delta_m"),expected.get("maximum_micro_height_delta_m"),.001):return "native root micro-terrain height differs"
 if not _close_enough(actual.get("minimum_existing_root_and_rock_clearance_margin_m"),expected.get("minimum_root_clearance_margin_m"),.001):return "native global root clearance minimum differs"
 return ""
func install_exact_world(g:GroundA57,h:EstateHomesteadA30,micro:Node3D)->Dictionary:
 hide()
 if DisplayServer.get_name()=="headless":return {"applied":false,"headless_visual_skip":true,"native_selected_count":0,"reason":"headless visual allocations skipped"}
 if not is_instance_valid(g) or not is_instance_valid(h) or not is_instance_valid(micro) or g.home!=h or micro.ground!=g or not micro.base_mat or not micro.base_mat.shader or micro.base_mat.shader.resource_path!="res://courtyard_a74_ground.gdshader":return reject("actual A74 courtyard / A59 root surface not available")
 if not FileAccess.file_exists(PLAN) or not FileAccess.file_exists(EXPECTED_SELECTION):return reject("exact source plan or accepted selection file missing")
 if FileAccess.get_sha256(PLAN)!=EXPECTED_PLAN_SHA256 or FileAccess.get_sha256(EXPECTED_SELECTION)!=EXPECTED_SELECTION_SHA256:return reject("exact native-approved source plan/selection checksum differs")
 var ex:Variant=JSON.parse_string(FileAccess.get_file_as_string(EXPECTED_SELECTION));if not ex is Dictionary or int(ex.get("schema",0))!=1 or int(ex.get("accepted_count",0))!=24:return reject("accepted source selection invalid")
 var layout:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN));if not layout is Dictionary or not layout.get("source_plan",[]) is Array or layout.source_plan.size()!=56:return reject("source placement plan invalid")
 for r in layout.source_plan:
  if not r is Dictionary or not SOURCES.has(r.get("source_id","")) or not ResourceLoader.exists(SOURCES[r.source_id]):return reject("exact approved source plant unavailable")
 # Inherited binder runs the same accepted live native geometry/clearance
 # checks; this parent remains hidden until the exact receipt is verified.
 var actual:Dictionary=install_world(g,h,micro)
 var reason:=verify_selection(actual,ex)
 if not reason.is_empty():return reject(reason)
 if not is_instance_valid(source_placement):return reject("source visual batch unavailable")
 verified_proof={"applied":true,"headless_visual_skip":false,"native_selected_count":24,"source_selection_exact":true,"source_selection_sha256":EXPECTED_SELECTION_SHA256,"source_plan_sha256":EXPECTED_PLAN_SHA256,"same_source_transform_and_height_proof":true,"actual_native_clearance_min_m":actual.minimum_existing_root_and_rock_clearance_margin_m,"native_source_receipt":actual,"existing_assets_unchanged":true}
 show();source_placement.show();return verified_proof