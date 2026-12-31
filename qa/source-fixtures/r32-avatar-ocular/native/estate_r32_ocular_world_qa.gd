extends "res://estate_r26r2_groom_world_qa.gd"
## One exact R26 groom/rig on established live motor route, native A/B + normal-speed movie.
const OCULAR=preload("res://r32_ocular_motion.gd")
var ocular
var receipts:Array=[]
var clock_frames:Array=[]
var mode_name:String="close"
var owner_probes:int=0
var capture_done:bool=false
var route_started:bool=false
var intervals:Array=[]
var identity:Array=[]
func a33_path()->String:return "user://ely-r32-ocular-qa-save.json"
func settings_path()->String:return "user://ely-r32-ocular-qa-settings.json"
func control_path()->String:return "user://ely-r32-ocular-qa-controls.json"
func same_colliders()->Array:
 var rows:Array=[]
 for c in player.find_children("*","CollisionShape3D",true,false):
  var x:=c as CollisionShape3D;rows.append([str(x.get_path()),x.shape.get_instance_id(),x.disabled,str(x.transform)])
 return rows
func setup_camera(which:String)->bool:
 var r:Skeleton3D=candidate.rig;var li:int=r.find_bone("Bip01 LEye");var ri:int=r.find_bone("Bip01 REye")
 if li<0 or ri<0:return false
 var eyes:Array=[r.to_global(r.get_bone_global_pose(li).origin),r.to_global(r.get_bone_global_pose(ri).origin)]
 var center:Vector3=(eyes[0]+eyes[1])*.5
 var f:Vector3=candidate.model.global_basis*Vector3.BACK;var side:Vector3=candidate.model.global_basis*Vector3.RIGHT
 if which=="close":
  camera_r21.fov=35.;camera_r21.global_position=center+f*.82+side*.30+Vector3.UP*.02;camera_r21.look_at(center-Vector3.UP*.055)
 else:
  camera_r21.fov=48.;camera_r21.global_position=player.global_position+f*2.1+side*1.8+Vector3.UP*.95;camera_r21.look_at(player.global_position+Vector3.UP*.92)
 camera_r21.make_current()
 var exclude:Array[RID]=[player.get_rid()]
 for eye in eyes:
  var q:Vector3=eye
  if camera_r21.is_position_behind(q):return false
  var pix:Vector2=camera_r21.unproject_position(q)
  if pix.x<32. or pix.x>1248. or pix.y<32. or pix.y>688.:return false
  var ray:=PhysicsRayQueryParameters3D.create(camera_r21.global_position,q,1,exclude)
  ray.hit_from_inside=true
  if not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return false
 return true
func snapshot_source()->Dictionary:
 var row:Dictionary=state_r21()
 # The sole allowed change in this diagnostic is the 2 declared mesh morph weights.
 row["collider_identity_exact"]=same_colliders()==identity
 return row
func raster()->Image:
 for n in range(2):await RenderingServer.frame_post_draw
 return get_viewport().get_texture().get_image()
func contrast(a:Color,b:Color)->float:return maxf(maxf(absf(a.r-b.r),absf(a.g-b.g)),absf(a.b-b.b))
func eye_mask(a:Image,b:Image,c:Image)->Dictionary:
 if a==null or b==null or c==null or a.get_size()!=Vector2i(1280,720) or a.get_size()!=b.get_size() or a.get_size()!=c.get_size():return {"ok":false}
 var rig:Skeleton3D=candidate.rig;var l:int=rig.find_bone("Bip01 LEye");var r:int=rig.find_bone("Bip01 REye")
 var p:Vector2=camera_r21.unproject_position(rig.to_global(rig.get_bone_global_pose(l).origin));var q:Vector2=camera_r21.unproject_position(rig.to_global(rig.get_bone_global_pose(r).origin))
 var sep:float=p.distance_to(q);var x0:int=maxi(0,floori(minf(p.x,q.x)-sep*.65));var x1:int=mini(1280,ceili(maxf(p.x,q.x)+sep*.65));var y0:int=maxi(0,floori(minf(p.y,q.y)-sep*.60));var y1:int=mini(720,ceili(maxf(p.y,q.y)+sep*.60))
 var changed:int=0;var unexpected:int=0;var unstable:int=0
 for y in range(0,720,2):
  for x in range(0,1280,2):
   var pa:Color=a.get_pixel(x,y);var pb:Color=b.get_pixel(x,y);var pc:Color=c.get_pixel(x,y)
   if contrast(pa,pc)>.02:unstable+=1;continue
   if contrast(pa,pb)>.04:
    if x>=x0 and x<x1 and y>=y0 and y<y1:changed+=1
    else:unexpected+=1
 return {"ok":changed>=12 and unexpected<=maxi(8,ceili(float(changed)*.05)),"eye_local_changed":changed,"outside_changed":unexpected,"unstable_samples":unstable,"eye_centers_px":[[p.x,p.y],[q.x,q.y]],"eye_rect_px":[x0,y0,x1,y1],"eye_separation_px":sep}
func capture_matched(which:String)->bool:
 if not setup_camera(which):return false
 var old:bool=get_tree().paused;get_tree().paused=true
 var stamp:int=simulation_climate.clock.game_ms
 var before:Dictionary=snapshot_source();var clean:Image;var closed:Image;var restored:Image
 var sole_open:Dictionary=candidate.contact_sample()
 ocular.set_authored(0.,0.);clean=await raster()
 ocular.set_authored(.5,.055);var half:Image=await raster()
 ocular.set_authored(1.,0.);closed=await raster()
 var sole_closed:Dictionary=candidate.contact_sample()
 ocular.set_authored(0.,.105);var gaze:Image=await raster()
 ocular.set_authored(0.,0.);restored=await raster()
 var after:Dictionary=snapshot_source()
 var sole_restored:Dictionary=candidate.contact_sample()
 var sole_exact:bool=sole_open==sole_closed and sole_open==sole_restored and int(sole_open.actual_native_ray_hits)>100
 var gate:Dictionary=eye_mask(clean,closed,restored)
 var gaze_gate:Dictionary=eye_mask(clean,gaze,restored)
 var matches:bool=before==after and int(simulation_climate.clock.game_ms)==stamp and adapter.unchanged() and ocular.unrelated_exact() and sole_exact
 var files:Array=[]
 for row in [["open",clean],["half",half],["closed",closed],["gaze",gaze],["restored",restored]]:
  var filename:String=which+"-"+str(row[0])+".png";var im:Image=row[1]
  if im==null or im.is_empty() or im.save_png(out_r21.path_join(filename))!=OK:get_tree().paused=old;return false
  files.append(filename)
 receipts.append({"mode":which,"clock_unchanged":int(simulation_climate.clock.game_ms)==stamp,"source_state_exact":matches,"same_weighted_sole":sole_exact,"sole_witness":sole_open,"blink_pixel_gate":gate,"gaze_pixel_gate":gaze_gate,"files":files})
 write_r21("r32-matched-ocular.json",receipts)
 get_tree().paused=old
 return matches and gate.ok and (gaze_gate.ok if which=="close" else true)
func route_walk(target:Vector3,label:String,which:String)->bool:
 var initial:Vector3=player.global_position;var distance:float=Vector2(target.x-initial.x,target.z-initial.z).length()
 var count:int=0;var first:float=candidate.travelled;var lim:int=ceili(distance/1.45*60.*1.8)+120
 var begin_frame:int=Engine.get_process_frames()
 Input.action_press("forward")
 for i in range(lim):
  var d:Vector3=target-player.global_position;d.y=0.
  if d.length()<.115:break
  player.set_orientation(atan2(-d.x,-d.z),-.055)
  if capture_done and not setup_camera(which):Input.action_release("forward");return false
  await get_tree().physics_frame;count+=1
  if not capture_done and candidate.valid_walk and candidate.travelled-first>.35:
   # Prior R26R2 exact source-lawn capture pose validated. These are frozen stills,
   # intentionally outside the subsequent continuous movie chapter.
   if not await capture_matched("close") or not await capture_matched("medium"):
    Input.action_release("forward");return false
   capture_done=true;ocular.start_route();route_started=true;begin_frame=Engine.get_process_frames();setup_camera(which)
  if route_started:
   clock_frames.append({"physics_frame":Engine.get_physics_frames(),"movie_frame":Engine.get_process_frames(),"clock_ms":simulation_climate.clock.game_ms,"mode":which,"position":xyz(player.global_position),"phase_s":candidate.phase_seconds,"actual_walk":candidate.valid_walk,"collider_exact":same_colliders()==identity,"source_unchanged":adapter.unchanged(),"unrelated_morphs_exact":ocular.unrelated_exact()})
 Input.action_release("forward")
 for tick in range(6):
  setup_camera(which);await get_tree().physics_frame
 var error:float=Vector2(target.x-player.position.x,target.z-player.position.z).length()
 intervals.append({"label":label,"mode":which,"movie_frame_begin":begin_frame,"movie_frame_end":Engine.get_process_frames(),"walk_m":candidate.travelled-first,"endpoint_error_m":error,"input_ticks":count})
 return error<.48
func run_r21()->void:
 if Engine.physics_ticks_per_second!=60 or not is_equal_approx(Engine.time_scale,1.):fail_r21("R32 real 60Hz");return
 if not adapter.mode("R26-near"):fail_r21("R32 exact R26 groom source");return
 ocular=OCULAR.new();candidate.add_child(ocular)
 if not ocular.install(adapter.mi,player):fail_r21("R32 exact 175 authored face morphs");return
 identity=same_colliders()
 player.set_pov(false);player.human_model.hide();candidate.show()
 await wait_ticks(12)
 if not await route_walk(home_target(3.9,15.),"source-lawn","close"):fail_r21("R32 actual close route or matched visual gate");return
 if not await route_walk(home_target(3.35,11.7),"source-ramp","medium"):fail_r21("R32 actual medium route");return
 if not await route_walk(home_target(3.35,10.14),"source-deck","medium"):fail_r21("R32 actual medium deck route");return
 if not capture_done or ocular.ticks.size()<240:fail_r21("R32 insufficient real ocular route");return
 var ticks:Array=ocular.ticks.duplicate(true);ocular.restore()
 var restored:bool=ocular.unrelated_exact() and adapter.mode("R21") and adapter.evidence().original_R21_restored
 candidate.hide();player.human_model.show();player.set_pov(true)
 write_r21("r32-native-route.json",{"intervals":intervals,"frames":clock_frames,"ocular_ticks":ticks,"original_restored":restored,"same_colliders":same_colliders()==identity,"native_matched_receipts":receipts,"visual_acceptance":false,"production_install":false})
 if not restored:fail_r21("R32 exact restoration");return
 print("R32_ACTUAL_SOURCE_OCULAR_QA_COMPLETE")
 get_tree().quit()
