extends Node
func _ready()->void:
 var runner:=Runner.new();runner.name="InteriorS30ReviewRunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 const MENU="res://menu_integrated_a124_farm_life_review.tscn"
 const WORLD="res://estate_integrated_a124_farm_life_review.tscn"
 const SAVE="user://elyfarm-a124-farm-life-review-save.json"
 const PLAN="res://assets/generated/house-interior-a100/house-plan-r4.json"
 const PLAN_HASH={"baseline":"9ca6adb3596a375aaa67f02bdc9b92e0a0fdd76c60077f1b6343d472da568985","candidate":"9c412fafd39a193d7479dee5d7ad1be496fe437a1a968ca893abfb8fe63988f4"}
 var out:String
 var variant:String
 var mode:String
 var report:Dictionary
 func _ready()->void:process_mode=Node.PROCESS_MODE_ALWAYS;call_deferred("run")
 func fail(s:String)->bool:print("S30_REJECTED ",s);push_error(s);get_tree().quit(1);return false
 func frames(n:int)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int)->void:
  for i in range(n):await get_tree().physics_frame
 func wait_scene(path:String)->Node:
  var deadline:=Time.get_ticks_msec()+180000
  while Time.get_ticks_msec()<deadline:
   var w:=get_tree().current_scene
   if is_instance_valid(w) and w.scene_file_path==path:
    if path==MENU:await frames(4);return w
    if not str(w.get("simulation_fault")).is_empty():fail(str(w.get("simulation_fault")));return null
    if w.get("source_ready8")==true and w.get("source_ready12")==true and w.get("needs_ready")==true:await frames(4);return w
   await get_tree().process_frame
  fail("scene readiness "+path);return null
 func key(k:int)->void:
  var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;Input.parse_input_event(e);await ticks(4)
  e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;Input.parse_input_event(e);await ticks(4);await frames(2)
 func click(b:Button)->bool:
  if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:return fail("button unavailable")
  var p:=b.get_global_rect().get_center();var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;get_viewport().push_input(m,true)
  for down in [true,false]:
   var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=p;e.global_position=p;get_viewport().push_input(e,true);await frames(3)
  return true
 func find_button(n:Node,t:String)->Button:
  for b:Button in n.find_children("*","Button",true,false):
   if b.text==t and b.is_visible_in_tree():return b
  return null
 func eq(a:Variant,b:Variant)->bool:return JSON.parse_string(JSON.stringify(a))==JSON.parse_string(JSON.stringify(b))
 func pt(w:Node,x:float,z:float,y:float=.15)->Vector3:return w.home.house.to_global(w.home.house.at(x,z,y))
 func material_receipt(m:StandardMaterial3D)->Dictionary:
  return {"color":m.albedo_color.to_html(),"albedo":m.albedo_texture.resource_path if m.albedo_texture else "","normal":m.normal_texture.resource_path if m.normal_texture else "","normal_scale":m.normal_scale,"roughness":m.roughness}
 func add_segment(h:Node3D,expect:Array,w:Dictionary,a:float,b:float,y:float,ht:float)->void:
  if b-a<.002 or ht<.002:return
  var size:=Vector3(b-a,ht,w.thickness) if w.axis=="x" else Vector3(w.thickness,ht,b-a)
  var center:Vector3=h.at((a+b)*.5,w.fixed,h.floor_y+y+ht*.5) if w.axis=="x" else h.at(w.fixed,(a+b)*.5,h.floor_y+y+ht*.5)
  expect.append({"id":w.id,"pos":h.to_global(center),"size":size})
 func exterior(h:Node3D)->Array:
  var expected:Array=[];var rows:Array=[];var wh:float=h.plan.wall_height
  for w in h.plan.walls:
   if not w.external:continue
   var start:float=w.start
   var opens:Array=w.openings.duplicate()
   opens.sort_custom(func(a,b):return a.start<b.start)
   for o in opens:
    add_segment(h,expected,w,start,o.start,0.,wh)
    if o.kind=="window":
     add_segment(h,expected,w,o.start,o.end,0.,o.sill);add_segment(h,expected,w,o.start,o.end,o.sill+o.height,wh-o.sill-o.height)
    else:add_segment(h,expected,w,o.start,o.end,o.height,wh-o.height)
    start=o.end
   add_segment(h,expected,w,start,w.end,0.,wh)
  if expected.size()!=58:return []
  var used:Array=[]
  for e in expected:
   var found:Array=[]
   for m:MeshInstance3D in h.facade_wall_surfaces:
    if m.mesh is BoxMesh and m.global_position.distance_to(e.pos)<.001 and m.mesh.size.distance_to(e.size)<.001 and m.get_active_material(0)==h.mats.plaster:found.append(m)
   if found.size()!=1 or used.has(found[0]):return []
   var m:MeshInstance3D=found[0];used.append(m);var body:=m.get_parent() as StaticBody3D;var collision:CollisionShape3D=null
   if not body:return []
   for c in body.get_children():
    if c is CollisionShape3D:collision=c;break
   if not collision or not collision.shape is BoxShape3D or collision.shape.size.distance_to(e.size)>.001 or collision.disabled:return []
   rows.append({"role":e.id,"world_transform":str(m.global_transform),"mesh_size":str(m.mesh.size),"collider_transform":str(collision.global_transform),"collider_size":str(collision.shape.size),"layer":body.collision_layer,"white_material":material_receipt(h.mats.plaster)})
  return rows
 func contracts(w:Node)->Dictionary:
  var h:Node3D=w.home.house;var d:Dictionary=h.facade_a55_proof();var expected_count:int=108 if variant=="baseline" else 107
  if d.solid_wall_meshes!=expected_count or d.white_gable_panels!=4 or not d.all_wall_surfaces_exact_material or w.use_a56_facade() or w.lights_a55.fixture_count!=45:return {}
  var ext:=exterior(h)
  if ext.size()!=58:return {}
  var gables:Array=[]
  for m:MeshInstance3D in h.facade_gables:
   if m.get_active_material(0)!=h.mats.plaster:return {}
   var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(var_to_bytes(m.mesh.surface_get_arrays(0)))
   gables.append({"transform":str(m.global_transform),"aabb":str(m.mesh.get_aabb()),"arrays_sha":ctx.finish().hex_encode(),"white_material":material_receipt(h.mats.plaster)})
  var anchors:Dictionary={}
  for id in h.source_anchors:
   var a:Dictionary=h.source_anchors[id];anchors[id]={"position":str(a.position),"basis":str(a.basis),"aabb":str(a.aabb),"plan_center":str(a.plan_center),"asset":a.source_asset,"mesh_count":a.actual_mesh_count}
  if anchors.size()!=51 or h.mats.plaster.albedo_color.to_html()!="e9e1d6ff":return {}
  var door:EstateDoor=h.doors.get("ensuite-door")
  var src:String="res://estate_pocket_door_a100.gd" if variant=="baseline" else "res://estate_door.gd"
  var expected:=pt(w,1.8,1.54,h.floor_y+.006) if variant=="baseline" else pt(w,1.13,2.2,h.floor_y+.006)
  if not door or door.get_script().resource_path!=src or door.global_position.distance_to(expected)>.001:return {}
  var others:Dictionary={}
  for id in h.doors:
   if id!="ensuite-door":others[id]=str(h.doors[id].global_transform)
  return {"wall_total":expected_count,"exterior":ext,"gables":gables,"white":material_receipt(h.mats.plaster),"trim":material_receipt(h.mats.timber),"fixture_count":45,"anchors":anchors,"other_doors":others,"door_id":"ensuite-door","door_source":src,"door_transform":str(door.global_transform),"plan_sha":FileAccess.get_sha256(PLAN),"source_footprint":h.plan.footprint_rects}
 func exact_clock(w:Node)->bool:
  w.simulation_climate.running=false
  var st:Dictionary=w.simulation_climate.clock.state()
  var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":11,"minute":30,"second":0}))
  st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=false
  if not w.simulation_climate.clock.restore(st):return false
  w.simulation_climate._sync();w.climate_director.apply_sample();w.apply_a55_sample(w.simulation_climate.sample())
  return true
 func pose(w:Node,x:float,z:float)->void:
  w.player.global_position=pt(w,x,z,w.home.house.floor_y+.030);w.player.velocity=Vector3.ZERO;await ticks(8)
 func route(w:Node,label_:String,points:Array)->bool:
  var records:Array=[]
  for p in points:
   var target:=pt(w,float(p[0]),float(p[1]));var previous:Vector3=w.player.global_position;var travel:float=0.;var used:int=0
   var deadline:=Time.get_ticks_msec()+25000;var stuck:int=0
   Input.action_press("forward")
   for i in range(600):
    var d:Vector3=target-w.player.global_position;d.y=0.
    if d.length()<.10:break
    w.player.set_orientation(atan2(-d.x,-d.z),0.)
    await get_tree().physics_frame;used+=1
    var moved:float=w.player.global_position.distance_to(previous);travel+=moved;previous=w.player.global_position
    stuck=stuck+1 if moved<.0001 else 0
    if Time.get_ticks_msec()>deadline or stuck>60:break
   Input.action_release("forward");await ticks(6)
   var d:Vector3=target-w.player.global_position;d.y=0.
   records.append({"target":[p[0],p[1]],"error_m":d.length(),"motion_input_frames":used,"actual_travel_m":travel,"actual_position":str(w.player.global_position)})
   if d.length()>.14:return fail("actual route "+label_+" "+str(records))
  report.routes.append({"label":label_,"points":records});print("S30_PROGRESS ROUTE "+label_);return true
 func panel_overlap(w:Node,door:EstateDoor)->Array:
  var shapes:=door.panel.find_children("*","CollisionShape3D",true,false)
  if shapes.size()!=1:return ["unexpected panel shape count"]
  var c:CollisionShape3D=shapes[0]
  var exclude:Array[RID]=[w.player.get_rid()]
  for body:CollisionObject3D in door.find_children("*","CollisionObject3D",true,false):exclude.append(body.get_rid())
  var q:=PhysicsShapeQueryParameters3D.new();q.shape=c.shape;q.transform=c.global_transform;q.collision_mask=1;q.exclude=exclude;q.margin=.0001
  var hits:Array=[]
  for row in w.get_world_3d().direct_space_state.intersect_shape(q,32):hits.append(str(row.collider.get_path()))
  return hits
 func e_door(w:Node,door:EstateDoor,open_:bool)->bool:
  var target:Vector3=door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0)) if open_ else door.to_global(Vector3(.495,1.2,0))
  await w.aim_a30(target);await ticks(4)
  if w.player.hit_interactable()!=door or w.player.focused_interactable!=door:return fail("actual ray did not focus ensuite door "+str(open_))
  if not door.safe(w.player.global_position):return fail("actor in actual door sweep")
  var e:=InputEventKey.new();e.physical_keycode=KEY_E;e.keycode=KEY_E;e.pressed=true;Input.parse_input_event(e)
  var samples:int=0;var all_hits:Array=[];var transforms:Array=[]
  for i in range(120):
   await get_tree().physics_frame
   if i==1:e=InputEventKey.new();e.physical_keycode=KEY_E;e.keycode=KEY_E;e.pressed=false;Input.parse_input_event(e)
   samples+=1;var hits:=panel_overlap(w,door)
   if not hits.is_empty():all_hits.append_array(hits)
   if not transforms.has(str(door.panel.transform)):transforms.append(str(door.panel.transform))
   if i>=4 and not door.moving:break
  if door.opened!=open_ or door.moving or samples<5 or transforms.size()<3 or not all_hits.is_empty():return fail("actual E/sweep "+str({"opened":door.opened,"moving":door.moving,"hits":all_hits,"samples":samples}))
  report.door_sweeps.append({"open":open_,"actual_ray":true,"actual_input_E":true,"samples":samples,"unique_transforms":transforms.size(),"unrelated_collision_hits":all_hits,"state":door.state()})
  print("S30_PROGRESS DOOR "+str(open_));return true
 func physical(w:Node)->bool:
  report["contracts_new"]=contracts(w)
  if report.contracts_new.is_empty() or not exact_clock(w):return fail("source contract or clock")
  w.player.set_pov(false);w.player.set_control(true)
  await pose(w,2.35,3.15)
  var approach:Array=[[2.2,2.65],[2.2,1.54]] if variant=="baseline" else [[2.0,2.85]]
  if not await route(w,"master-dressing-to-ensuite",approach):return false
  var door:EstateDoor=w.home.house.doors["ensuite-door"]
  if not await e_door(w,door,true):return false
  var crossing:Array=[[1.35,1.54]] if variant=="baseline" else [[1.18,2.85],[1.18,2.3],[1.18,1.55]]
  if not await route(w,"actual-ensuite-cross",crossing):return false
  var pos:Vector3=w.player.global_position;var state:Dictionary=door.state();var goods:Dictionary=w.shared_runtime.director.goods.state()
  await key(KEY_ESCAPE)
  if not w.pause_ui.visible or not await click(find_button(w.pause_ui,"Save & Main Menu")):return fail("actual save menu")
  var m:=await wait_scene(MENU)
  if not m:return false
  var saved:Dictionary=GameState.read_json(SAVE)
  if m.continue_game.disabled or not eq(saved.doors["ensuite-door"],state) or int(saved.version)!=2 or not eq(saved.farm_runtime_s4.director.goods,goods):return fail("save schema/state")
  report["saved_door_state"]=saved.doors["ensuite-door"];report["saved_position"]=saved.position
  print("S30_PROGRESS SAVED_MENU")
  if not await click(m.continue_game):return false
  w=await wait_scene(WORLD)
  if not w:return false
  door=w.home.house.doors["ensuite-door"]
  var after:=contracts(w)
  if not GameState.resume_requested or not eq(after,report.contracts_new) or not eq(door.state(),state) or pos.distance_to(w.player.global_position)>.25 or not eq(goods,w.shared_runtime.director.goods.state()):return fail("Continue source/position/door/ledger parity")
  report["contracts_continue"]=after;report["continue_door_state"]=door.state()
  print("S30_PROGRESS CONTINUE_READY")
  w.player.set_control(true);w.player.set_pov(false)
  var reverse:Array=[[2.2,1.54]] if variant=="baseline" else [[1.18,2.3],[1.18,2.85],[2.0,2.85]]
  if not await route(w,"actual-ensuite-exit-continue",reverse):return false
  if not await e_door(w,door,false):return false
  report["physical_success"]=true;report["legacy_migration_claimed"]=false
  return true
 func capture(w:Node,id:String,at:Vector2,target:Vector3)->bool:
  print("S30_PROGRESS VISUAL "+id)
  get_tree().paused=false;await pose(w,at.x,at.y);await w.aim_a30(pt(w,target.x,target.z,target.y))
  w.lawn_a54.refresh(true);w.stream_a54.refresh(true);get_tree().paused=true
  for i in range(2):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image()
  if not im or im.get_width()<1280 or im.get_height()<720 or im.save_png(out.path_join(id+".png"))!=OK:return fail("actual capture "+id)
  report.views.append({"name":id,"camera":str(get_viewport().get_camera_3d().global_transform),"size":[im.get_width(),im.get_height()],"actual_staged_view":true,"clock":w.simulation_climate.clock.calendar_label(),"door_state":w.home.house.doors["ensuite-door"].state()})
  get_tree().paused=false;return true
 func visual(w:Node)->bool:
  var physical_path:=OS.get_environment("S30_PHYSICAL_PROOF")
  var proof:Dictionary=GameState.read_json(physical_path)
  if not proof.get("physical_success",false) or proof.get("variant")!=variant or proof.get("plan_sha")!=PLAN_HASH[variant]:return fail("actual physical proof required for rendered open state")
  report["contracts_visual"]=contracts(w)
  if report.contracts_visual.is_empty() or not exact_clock(w):return fail("source visual contracts")
  w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;w.player.set_pov(false);w.player.set_control(false)
  get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X
  if variant=="baseline":
   for r in [{"id":"entry-living","at":Vector2(3.35,8.4),"target":Vector3(1.8,1.6,5.35)},{"id":"private-vestibule","at":Vector2(6.8,4.18),"target":Vector3(6.35,1.6,3.15)},{"id":"kitchen-service-sightline","at":Vector2(8.45,9.65),"target":Vector3(8.1,1.6,12.8)}]:
    if not await capture(w,r.id,r.at,r.target):return false
  var door:EstateDoor=w.home.house.doors["ensuite-door"]
  if not await capture(w,"master-closed",Vector2(2.35,3.15),Vector3(1.3,1.5,1.8)):return false
  if not door.restore(proof.saved_door_state) or not door.opened:return fail("render exact proven saved state")
  if not await capture(w,"master-open",Vector2(2.35,3.15),Vector3(1.3,1.5,1.8)):return false
  report["visual_success"]=true;report["rendered_actual_staged_not_recorded_continuous_play"]=true
  return true
 func run()->void:
  out=OS.get_environment("ELY_S30_OUT");mode=OS.get_environment("S30_MODE");variant=OS.get_environment("S30_VARIANT")
  if not "--a100-interior-s30-review" in OS.get_cmdline_user_args() or not PLAN_HASH.has(variant) or mode not in ["physical","visual"] or out.is_empty() or FileAccess.file_exists(SAVE) or FileAccess.file_exists(out.path_join("proof.json")) or FileAccess.get_sha256(PLAN)!=PLAN_HASH[variant] or ProjectSettings.get_setting("application/run/main_scene")!=MENU:fail("explicit review guard");return
  if (mode=="physical")!=(DisplayServer.get_name()=="headless"):fail("wrong native mode");return
  if DirAccess.make_dir_recursive_absolute(out)!=OK:fail("output");return
  GameState.render_quality=0 if mode=="physical" else 1;GameState.adaptive_resolution=false;GameState.resume_requested=false
  report={"base":"2dec8ab1d2245c1d79e648ec31b449958afd55cb","variant":variant,"mode":mode,"plan_sha":PLAN_HASH[variant],"routes":[],"door_sweeps":[],"views":[]}
  print("S30_PROGRESS MENU_START "+variant+" "+mode)
  get_tree().change_scene_to_file(MENU);var m:=await wait_scene(MENU)
  if not m or not m.continue_game.disabled or not await click(m.new_game):return
  var w:=await wait_scene(WORLD)
  if not w:return
  print("S30_PROGRESS NEW_READY")
  var ok:bool=false
  if mode=="physical":ok=await physical(w)
  else:ok=await visual(w)
  if not ok:return
  var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
  if not f:fail("proof output");return
  f.store_string(JSON.stringify(report,"  ")+"\n");f.close();print("S30_ACTUAL_"+mode.to_upper()+"_PASS "+variant);get_tree().quit(0)
