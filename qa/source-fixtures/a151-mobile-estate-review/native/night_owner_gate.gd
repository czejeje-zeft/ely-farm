extends RefCounted
## Read-only actual R5 native night-owner evidence. No source/renderer changes.
const MAY_INDEX=29781
const JULY_INDEX=31054
const SEED=149217
const DOWN={"source_index":MAY_INDEX,"elapsed_game_ms":12517200000,"nominal_local_unix":1811278800,"cloud":98.0,"hour":21,"month":5,"day":25,"moon_up":false}
const UP={"source_index":JULY_INDEX,"elapsed_game_ms":17100000000,"nominal_local_unix":1815861600,"cloud":8.0,"hour":22,"month":7,"day":17,"moon_up":true}
static func expected(sample_tag:String)->Dictionary:
 if "moon-up" in sample_tag or "moon_up" in sample_tag:return UP
 if "moon-down" in sample_tag or "moon_down" in sample_tag:return DOWN
 return {}
static func actual_pos(w:Node,x:float,z:float,y:float)->Vector3:
 return w.home.to_global(w.home.house.at(x,z,y))
static func actual_sites(w:Node)->Array:
 # Existing A55 courtyard and living framing, plus exact house-transform poses
 # for kitchen/library occlusion. Far foliage uses the route's already-approved
 # actual full-estate view; don't manufacture a geometry-only view.
 var kitchen:Vector3=actual_pos(w,8.65,11.62,w.home.house.floor_y+.030)
 var kt:Vector3=actual_pos(w,8.7,9.0,1.45)
 return [{"id":"porch","at":Vector2(124.,44.),"target":w.geometry.v(130.,29.,1.3),"actual_estate":true},{"id":"living","at":Vector2(125.85,31.9),"target":w.geometry.v(123.7,33.5,1.05),"actual_estate":true},{"id":"kitchen-library","at":Vector2(kitchen.x+200.,kitchen.z+125.),"world_base":kitchen,"target":kt,"actual_estate":true}]
static func ray(w:Node,a:Vector3,b:Vector3)->Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(a,b)
 q.collide_with_areas=false
 if w.player is CollisionObject3D:q.exclude=[w.player.get_rid()]
 var r:Dictionary=w.get_world_3d().direct_space_state.intersect_ray(q)
 if r.is_empty():return {"hit":false}
 return {"hit":true,"path":str(r.collider.get_path()),"position":str(r.position),"distance":a.distance_to(r.position),"actual_house":w.home.house.is_ancestor_of(r.collider),"actual_measured_shell":w.home.house.shell.is_ancestor_of(r.collider)}
static func holder(w:Node,point:Vector3,group:String)->Dictionary:
 # Resolve from actual rig.entries, not guessed child name/legacy coordinates.
 # Record every actual owner ID/location in the requested group for evidence.
 var owners:Array=[];var inventory:Array=[];var matches:Array=[]
 for e in w.lights_a55.entries:
  if e.group!=group:continue
  var n:Node3D=e.light.get_parent()
  if n.get_parent()!=w.lights_a55:return {"ok":false,"reason":"noncanonical source owner ancestry","source_path":str(e.light.get_path())}
  if not owners.has(n):owners.append(n)
 for n:Node3D in owners:
  inventory.append({"holder_id":n.get_instance_id(),"path":str(n.get_path()),"world_transform":str(n.global_transform),"distance_to_expected":n.global_position.distance_to(point)})
  if n.global_position.distance_to(point)<.001:matches.append(n)
 if matches.size()!=1:return {"ok":false,"reason":"exact actual group holder position not unique","count":matches.size(),"group":group,"expected_world":str(point),"actual_group_owners":inventory}
 var n:Node3D=matches[0];var entries:Array=[]
 for e in w.lights_a55.entries:
  if e.light.get_parent()==n:
   if e.group!=group:return {"ok":false,"reason":"wrong exact group","actual_group_owners":inventory}
   entries.append(e)
 var meshes:Array=[]
 for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
  if m.mesh and m.is_visible_in_tree():meshes.append({"path":str(m.get_path()),"transform":str(m.global_transform),"mesh_id":m.mesh.get_instance_id()})
 return {"ok":true,"node":n,"holder_id":n.get_instance_id(),"actual_transform":str(n.global_transform),"entries":entries,"meshes":meshes,"actual_group_owners":inventory}
static func light_rows(entries:Array)->Array:
 var rows:Array=[]
 for e in entries:
  var l:Light3D=e.light;var reach:float=l.spot_range if l is SpotLight3D else l.omni_range
  rows.append({"path":str(l.get_path()),"source_id":l.get_instance_id(),"holder_id":l.get_parent().get_instance_id(),"type":l.get_class(),"source_power":e.power,"color":l.light_color.to_html(),"actual_energy":l.light_energy,"range":reach,"visible":l.is_visible_in_tree(),"shadow_enabled":l.shadow_enabled,"shadow_source_requested":e.shadow,"group":e.group,"world_position":str(l.global_position)})
 return rows
static func in_camera(cam:Camera3D,p:Vector3)->bool:
 return not cam.is_position_behind(p) and cam.get_viewport().get_visible_rect().has_point(cam.unproject_position(p))
static func card_witness(w:Node,standard:Array)->Dictionary:
 var camera:=w.get_viewport().get_camera_3d()
 var candidates:Array=[];var visible_nodes:int=0;var checked_belt:int=0
 for e in standard:
  var n:GeometryInstance3D=e.node
  if not n.is_visible_in_tree():continue
  visible_nodes+=1
  if n is MultiMeshInstance3D and n.multimesh:
   var count:int=n.multimesh.instance_count
   var step:int=maxi(1,ceili(float(count)/256.))
   for i in range(0,count,step):
    checked_belt+=1
    var p:Vector3=n.global_transform*n.multimesh.get_instance_transform(i).origin
    var sample:=p+Vector3.UP*2.5
    if camera.global_position.distance_to(p)>=14. and in_camera(camera,sample):
     candidates.append({"family":e.family,"node":str(n.get_path()),"instance":i,"world":str(p),"screen":str(camera.unproject_position(sample)),"distance_m":camera.global_position.distance_to(p),"geometric_frustum_witness":true})
     break
  elif n is MeshInstance3D and n.mesh:
   var p:Vector3=n.global_transform*n.mesh.get_aabb().get_center()
   if in_camera(camera,p):candidates.append({"family":e.family,"node":str(n.get_path()),"world":str(p),"screen":str(camera.unproject_position(p)),"distance_m":camera.global_position.distance_to(p),"geometric_frustum_witness":true})
  if candidates.size()>=12:break
 return {"camera":str(camera.global_transform),"visible_owner_nodes":visible_nodes,"checked_belt_instances":checked_belt,"geometric_witnesses":candidates,"actual_pixel_visibility_pending_native_capture":true}
static func ray_gate(w:Node,_tag:String)->Dictionary:
 var porch:Array=[];var camera:=w.get_viewport().get_camera_3d();var holder_ok:bool=true
 # Actual physical A55 sconces. Support rays record real wall/window owner
 # rather than inventing a mounting proof. The helper never changes fixtures.
 for x:float in [.52,6.50]:
  var q:=holder(w,actual_pos(w,x,9.24,2.12),"outside")
  if not q.ok:holder_ok=false;porch.append(q);continue
  var n:Node3D=q.node;var h:=light_rows(q.entries);var support:=ray(w,n.global_position,actual_pos(w,x,8.92,2.12))
  var ray_to_camera:=ray(w,camera.global_position,n.global_position)
  var visible_witness:bool=in_camera(camera,n.global_position) and not ray_to_camera.hit
  var ok:bool=q.entries.size()==1 and q.meshes.size()==2 and q.entries[0].light is SpotLight3D and is_equal_approx(float(q.entries[0].power),.82) and is_equal_approx(q.entries[0].light.spot_range,3.7) and q.entries[0].light.light_color.to_html()=="ffd19aff"
  holder_ok=holder_ok and ok
  porch.append({"ok":ok,"path":str(n.get_path()),"holder_id":q.holder_id,"actual_transform":q.actual_transform,"actual_fixture_meshes":q.meshes,"actual_sources":h,"mounting_support_ray":support,"camera_ray":ray_to_camera,"owner_in_frame_unoccluded":visible_witness})
 var kitchen:=holder(w,actual_pos(w,8.7,10.3,2.78),"food")
 if not kitchen.ok:return {"ok":false,"porch":porch,"kitchen":kitchen}
 var spots:Array=[]
 for e in kitchen.entries:
  if e.light is SpotLight3D:spots.append(e)
 if spots.size()!=1:return {"ok":false,"porch":porch,"reason":"exact kitchen spot owner"}
 var e:Dictionary=spots[0];var l:SpotLight3D=e.light
 var k_ok:bool=is_equal_approx(float(e.power),1.1) and is_equal_approx(l.spot_range,4.5) and l.light_color.to_html()=="fff0d4ff" and kitchen.meshes.size()==3
 var clear_pt:=actual_pos(w,8.7,10.9,1.20)
 var blocked_pt:=actual_pos(w,9.2,8.75,1.20)
 var witness:Array=[]
 for p in [clear_pt,blocked_pt]:
  var delta:Vector3=p-l.global_position
  var angle:float=rad_to_deg(acos(clampf((-l.global_transform.basis.z.normalized()).dot(delta.normalized()),-1.,1.)))
  witness.append({"point":str(p),"range_m":delta.length(),"cone_angle_deg":angle,"inside_source_cone":delta.length()<=l.spot_range and angle<=l.spot_angle,"actual_occluder":ray(w,l.global_position,p)})
 var geometric:bool=witness[0].inside_source_cone and witness[1].inside_source_cone and not witness[0].actual_occluder.hit and witness[1].actual_occluder.hit and witness[1].actual_occluder.actual_measured_shell
 return {"ok":holder_ok and k_ok,"porch":porch,"kitchen":{"ok":k_ok,"path":str(kitchen.node.get_path()),"holder_id":kitchen.holder_id,"actual_transform":kitchen.actual_transform,"actual_fixture_meshes":kitchen.meshes,"actual_sources":light_rows(kitchen.entries),"occlusion_witness":witness,"physical_clear_and_blocked_ray_pass":geometric,"actual_spot_shadow_enabled":l.shadow_enabled,"actual_visual_shadow_claimed":false}}
static func actual_r4_hall_owners(w:Node)->Dictionary:
 # Active A100 interior adapter (called from A101 then R4 override) already
 # relocated the four A55 hall holders. Verify real IDs and transforms only.
 # This closes the original misplaced-hall hypothesis without another test.
 var rows:Array=[];var ok:bool=true;var h:Node3D=w.home.house
 for q:Vector2 in [Vector2(6.40,3.78),Vector2(3.35,8.35),Vector2(9.92,5.20),Vector2(13.10,5.10)]:
  var p:Vector3=h.to_global(h.at(q.x,q.y,2.78))
  var actual:=holder(w,p,"hall")
  if not actual.ok:ok=false;rows.append(actual);continue
  var sources:=light_rows(actual.entries)
  ok=ok and actual.entries.size()==2 and actual.meshes.size()==3
  rows.append({"ok":actual.entries.size()==2 and actual.meshes.size()==3,"holder_id":actual.holder_id,"actual_transform":actual.actual_transform,"path":str(actual.node.get_path()),"plan_position":str(q),"actual_sources":sources,"actual_fixture_meshes":actual.meshes})
 var layout_proof:Dictionary=w.proof_lights
 ok=ok and rows.size()==4 and layout_proof.get("hall_4_lamps_reallocated",false) and layout_proof.get("external_source_transforms_unchanged",false) and layout_proof.get("r4_lounge_existing_fixture_relocated",false)
 return {"ok":ok,"actual_layout_proof":layout_proof,"rows":rows,"original_s37_legacy_assumption_not_used":true,"no_transform_mutation":true}
static func capture(w:Node,sample_tag:String)->Dictionary:
 var x:=expected(sample_tag);var sample:Dictionary=w.simulation_climate.sample();var check:Array=[]
 if x.is_empty():return {"ok":false,"reason":"unknown moon sample tag"}
 var cal:Dictionary=sample.calendar
 if int(sample.seed)!=SEED or int(sample.source_index)!=x.source_index or int(sample.source_year)!=2023 or int(cal.year)!=2027 or int(cal.month)!=x.month or int(cal.day)!=x.day or int(cal.hour)!=x.hour or int(cal.minute)!=0 or int(w.simulation_climate.clock.state().elapsed_game_ms)!=x.elapsed_game_ms or absf(float(sample.nominal_local_unix)-float(x.nominal_local_unix))>.001 or absf(float(sample.cloud_cover_pct)-x.cloud)>.001 or float(sample.rain_mm_per_hr)!=0. or float(sample.solar_wm2)!=0.:check.append("exact historical source clock/cloud/rain/solar")
 var celestial:Variant=w.climate_director.get("celestial_binding110")
 if celestial==null:return {"ok":false,"reason":"actual celestial binding missing"}
 var last:Dictionary=celestial.last
 var moon:Dictionary=last.lunar;var display:Dictionary=last.lunar_display;var dir:Vector3=moon.direction
 var sun:DirectionalLight3D=w.geometry.sun
 if last.primary_body!="moon" or not sun.global_basis.z.is_equal_approx(dir) or not last.actual_primary_direction.is_equal_approx(dir) or not last.moon_sky_direction.is_equal_approx(dir) or absf(sun.light_energy-float(display.energy))>.0000001 or absf(float(last.actual_primary_energy)-sun.light_energy)>.0000001:check.append("actual primary moon source/disk direction or energy")
 if x.moon_up:
  if absf(float(moon.elevation_deg)-60.417716707418)>.005 or absf(float(moon.illumination_fraction)-.990290880203247)>.0005 or absf(float(display.energy)-.00149407954128535)>.0000001 or not bool(last.actual_disk_visible):check.append("exact moon-up low-cloud model binding")
 elif dir.y>=0. or absf(float(display.energy))>.0000001 or bool(last.actual_disk_visible):check.append("exact moon-down model binding")
 var far:Node=w.tree_light_a122;var p:Dictionary=far.proof()
 var source_rows:Array=[];var material_ok:bool=p.actual_material_slots==44 and p.latest.night_emission_zero and absf(float(p.latest.source_day_weight))<.000001 and absf(float(p.latest.actual_primary_energy)-sun.light_energy)<.0000001
 for e in far.shaders:
  var m:ShaderMaterial=e.material;var a:float=m.get_shader_parameter("baked_day_weight")
  material_ok=material_ok and absf(a)<.000001
  source_rows.append({"family":e.family,"material_id":m.get_instance_id(),"shader":m.shader.resource_path,"baked_day_weight":a})
 for e in far.standard:
  var m:ShaderMaterial=e.material;var a:float=m.get_shader_parameter("baked_day_weight")
  var owner_exact:bool=e.node.material_override==m and m.get_shader_parameter("canopy")==e.source.albedo_texture
  material_ok=material_ok and absf(a)<.000001 and owner_exact
  source_rows.append({"family":e.family,"material_id":m.get_instance_id(),"shader":m.shader.resource_path,"baked_day_weight":a,"actual_owner_exact":owner_exact})
 if not material_ok or source_rows.size()!=44:check.append("A122 exact four families all decoded night emission zero / owners")
 var h:Node3D=w.home.house;var fac:Dictionary=h.facade_a55_proof();var white:StandardMaterial3D=h.mats.plaster
 if fac.solid_wall_meshes!=108 or fac.white_gable_panels!=4 or not fac.all_wall_surfaces_exact_material or w.use_a56_facade() or white.albedo_color.to_html()!="e9e1d6ff" or w.lights_a55.fixture_count!=45 or w.lights_a55.entries.size()!=75:check.append("A55 exact white facade + 45/75 sources")
 var r:=ray_gate(w,sample_tag)
 if not r.ok:check.append("actual porch/kitchen exact owner binding")
 var hall:=actual_r4_hall_owners(w)
 if not hall.ok:check.append("actual R4 reallocated hall owner identity")
 return {"ok":check.is_empty(),"failures":check,"sample_tag":sample_tag,"expected":x,"actual_weather":sample,"actual_celestial":{"last":last,"sun_id":sun.get_instance_id(),"sun_direction":str(sun.global_basis.z),"sun_energy":sun.light_energy,"sun_color":sun.light_color.to_html(),"actual_sky_shader":celestial.sky_mat.shader.resource_path},"actual_a122":{"proof":p,"materials":source_rows,"far_owner_frustum":card_witness(w,far.standard)},"actual_facade":{"solid_wall_meshes":fac.solid_wall_meshes,"white_gables":fac.white_gable_panels,"plaster":white.albedo_color.to_html(),"fixtures":w.lights_a55.fixture_count,"sources":w.lights_a55.entries.size()},"physical_rays":r,"actual_r4_hall_owners":hall,"actual_native_frame_required":true,"photoreal_or_lux_claimed":false}
