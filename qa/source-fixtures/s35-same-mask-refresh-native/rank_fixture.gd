extends Node3D
## Tiny source-only calibration. No actual estate scene, no gameplay, no A55 mutation.
const SIG=preload("res://rank_signature.gdshader")
const INITIAL=[.78,.80,.82,.84,.86,.88,.90,.92,.12]
const FINAL=[.12,.80,.82,.84,.86,.88,.90,.92,1.40]
var out:String
var cam:Camera3D
var receiver:MeshInstance3D
var group:Node3D
var lights:Array[Light3D]=[]
var proof:Dictionary={}
var receipt:Array=[]
var zero:Array=[]
var single:Array=[]
var problems:Array[String]=[]
func _ready()->void:call_deferred("run")
func fail(s:String)->void:
 print("S35_REJECT ",s);get_tree().quit(1)
func frames(n:int=4)->void:
 for i in range(n):await RenderingServer.frame_post_draw
func world_box(n:VisualInstance3D)->AABB:return n.global_transform*n.get_aabb()
func v3(v:Vector3)->Array:return [v.x,v.y,v.z]
func numeric_box(b:AABB)->Dictionary:return {"position":v3(b.position),"size":v3(b.size)}
func light_range(l:Light3D)->float:return (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
func scene_setup()->void:
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color.BLACK;env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED;env.tonemap_mode=Environment.TONE_MAPPER_LINEAR;env.tonemap_exposure=1.;env.glow_enabled=false
 var e:=WorldEnvironment.new();e.environment=env;add_child(e)
 cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.2;cam.near=.03;cam.far=10.;add_child(cam);cam.global_position=Vector3(0,5,0);cam.look_at(Vector3.ZERO,Vector3.FORWARD);cam.make_current()
 receiver=MeshInstance3D.new();receiver.name="ExactNineSignatureReceiver";var m:=PlaneMesh.new();m.size=Vector2(.9,.45);receiver.mesh=m
 var mat:=ShaderMaterial.new();mat.shader=SIG;receiver.material_override=mat;receiver.layers=1;receiver.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(receiver)
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
func create_lights(kind:String)->bool:
 if is_instance_valid(group):group.free()
 lights.clear();group=Node3D.new();group.name="Nine"+kind;add_child(group)
 for i in range(9):
  var theta:float=TAU*float(i)/9.;var l:Light3D
  if kind=="omni":
   var a:=OmniLight3D.new();a.omni_range=4.5*.82;a.omni_attenuation=1.5;a.light_specular=.35;l=a
  else:
   var b:=SpotLight3D.new();b.spot_range=4.5;b.spot_angle=58.;b.spot_attenuation=.8;b.spot_angle_attenuation=.72;b.light_specular=.45;b.shadow_blur=1.7;l=b
  l.name="Source_%02d"%i;l.light_color=Color("#fff0d4");l.light_energy=INITIAL[i];l.shadow_enabled=(kind=="spot" and i in [0,8]);l.light_cull_mask=1;l.shadow_caster_mask=1
  l.position=Vector3(2.15*cos(theta),1.65,2.15*sin(theta));group.add_child(l)
  if l is SpotLight3D:l.look_at(Vector3.ZERO,Vector3.UP)
  if not world_box(l).intersects(world_box(receiver)):return false
  lights.append(l)
 if kind=="spot":
  for i in [0,8]:
   # Exactly two fixed, off-receiver casters. No visibility or mask toggles
   # once the experiment starts. Their bounds intersect corresponding light.
   var block:=MeshInstance3D.new();block.name="FixedShadowCaster_%02d"%i;var bm:=BoxMesh.new();bm.size=Vector3(.18,.18,.18);block.mesh=bm;block.layers=1;block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
   group.add_child(block);block.global_position=lights[i].global_position+Vector3(.18,-.28,.17)
   if not world_box(lights[i]).intersects(world_box(block)):return false
 return lights.size()==9
func visibility(which:int)->void:
 for i in range(9):lights[i].visible=(which<0 and which!=-2) or (i==which)
func state()->Dictionary:
 var values:Array=[];var ranks:Array=[];var b:=world_box(receiver)
 for i in range(9):
  var l:Light3D=lights[i];var bb:=world_box(l);var score:float=b.get_center().distance_to(bb.get_center())/maxf(.01,light_range(l)*l.light_energy)
  values.append({"id":i,"type":l.get_class(),"position":str(l.global_position),"transform":str(l.global_transform),"local_aabb":str(l.get_aabb()),"world_aabb":str(bb),"world_aabb_numeric":numeric_box(bb),"actual_AABB_overlap":bb.intersects(b),"mask":l.light_cull_mask,"caster_mask":l.shadow_caster_mask,"energy":l.light_energy,"color":l.light_color.to_html(),"range":light_range(l),"spot_angle":(l as SpotLight3D).spot_angle if l is SpotLight3D else 0.,"visible":l.visible,"shadow":l.shadow_enabled,"score":score})
  if l.visible and bb.intersects(b) and l.light_cull_mask&receiver.layers:ranks.append({"id":i,"score":score})
 ranks.sort_custom(func(a,b):return a.score<b.score)
 var predicted:Array=[]
 for i in range(mini(8,ranks.size())):predicted.append(ranks[i].id)
 predicted.sort()
 var casters:Array=[]
 for x:MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
  casters.append({"id":str(x.name),"layer":x.layers,"visible":x.visible,"shadow":x.cast_shadow,"transform":str(x.global_transform),"aabb":numeric_box(world_box(x))})
 return {"fixed_shadow_casters":casters,"receiver_aabb":str(b),"receiver_aabb_numeric":numeric_box(b),"receiver_layer":receiver.layers,"receiver_transform":str(receiver.global_transform),"camera":str(cam.global_transform),"viewport":str(get_viewport().get_visible_rect()),"lights":values,"ranked":ranks,"predicted_top8":predicted}
func pixel_centers()->Array:
 var points:Array=[]
 for i in range(9):
  var w:=Vector3(-.45+(i+.5)*.1,0,0);var p:=cam.unproject_position(w);points.append([roundi(p.x),roundi(p.y)])
 return points
func sample(im:Image)->Array:
 var result:Array=[]
 for p in pixel_centers():
  var cx:int=p[0];var cy:int=p[1]
  if cx<3 or cy<3 or cx>=im.get_width()-3 or cy>=im.get_height()-3:return []
  var sum:float=0.
  for x in range(cx-2,cx+3):
   for y in range(cy-2,cy+3):
    var c:=im.get_pixel(x,y);sum+=(c.r+c.g+c.b)/3.
  result.append(sum/25.)
 return result
func observed(v:Array)->Array:
 var ids:Array=[]
 if zero.size()!=9 or single.size()!=9 or v.size()!=9:return ids
 for i in range(9):
  var span:float=float(single[i])-float(zero[i])
  if span>.03 and float(v[i])-float(zero[i])>span*.5:ids.append(i)
 return ids
func timing()->Dictionary:
 var rid:RID=get_viewport().get_viewport_rid()
 return {"frame_setup_cpu_ms":RenderingServer.get_frame_setup_time_cpu(),"viewport_cpu_ms":RenderingServer.viewport_get_measured_render_time_cpu(rid),"viewport_gpu_ms":RenderingServer.viewport_get_measured_render_time_gpu(rid),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)}
func shot(id:String,n:int=4)->Dictionary:
 var started:=Time.get_ticks_usec();await frames(n)
 var timing_row:=timing();timing_row["frame_await_us"]=Time.get_ticks_usec()-started;timing_row["frames_waited"]=n
 var im:=get_viewport().get_texture().get_image()
 if not im or im.get_size()!=Vector2i(720,540):return {}
 im.convert(Image.FORMAT_RGB8)
 if im.save_png(out.path_join(id+".png"))!=OK:return {}
 var val:=sample(im)
 if val.size()!=9:return {}
 var row:Dictionary={"id":id,"actual_native":true,"values":val,"state":state(),"observed_ids":observed(val),"size":[im.get_width(),im.get_height()],"pixel_centers":pixel_centers(),"pixel_format":"RGB8","timing":timing_row}
 receipt.append(row);print("S35_CAPTURE ",id," observed=",row.observed_ids," predicted=",row.state.predicted_top8);return row
func only_energy(before:Dictionary,after:Dictionary)->bool:
 if before.receiver_aabb!=after.receiver_aabb or before.camera!=after.camera or before.receiver_layer!=after.receiver_layer or before.fixed_shadow_casters!=after.fixed_shadow_casters:return false
 for i in range(9):
  var a:Dictionary=before.lights[i].duplicate();var b:Dictionary=after.lights[i].duplicate();a.erase("energy");b.erase("energy");a.erase("score");b.erase("score")
  if a!=b:return false
 return true
func rank_delta(current:Array,predicted:Array,s:Dictionary)->Dictionary:
 var added:Array=[];var removed:Array=[]
 for i in predicted:
  if not current.has(i):added.append(i)
 for i in current:
  if not predicted.has(i):removed.append(i)
 if added.size()!=1 or removed.size()!=1:return {}
 var old:float=s.lights[removed[0]].score;var fresh:float=s.lights[added[0]].score
 if old<=0:return {}
 return {"new":added[0],"old":removed[0],"ratio":fresh/old}
func idle_timings(n:int)->Array:
 var out_rows:Array=[]
 for i in range(n):
  var t:=Time.get_ticks_usec();await frames(1);var row:=timing();row["frame_await_us"]=Time.get_ticks_usec()-t;out_rows.append(row)
 return out_rows
func test_kind(kind:String)->bool:
 if not create_lights(kind):return false
 zero=[];single=[]
 visibility(-2);var blank:=await shot(kind+"-zero")
 if blank.is_empty():return false
 zero=blank.values
 if zero.any(func(x):return x>.025):return false
 for i in range(9):
  visibility(i);var r:=await shot(kind+"-single-%02d"%i)
  if r.is_empty():return false
  single.append(r.values[i])
  for j in range(9):
   if j==i:
    if r.values[j]-zero[j]<.05:return false
   elif absf(r.values[j]-zero[j])>.025:return false
 # End one-at-a-time calibration. Exactly nine visible lights from here
 # through both directions; no visibility or mask value changes.
 visibility(-1);var initial:=await shot(kind+"-initial-all")
 if initial.is_empty() or initial.state.predicted_top8!=[0,1,2,3,4,5,6,7] or initial.observed_ids!=initial.state.predicted_top8:return false
 var idle:=await idle_timings(12);var idle_start:=await shot(kind+"-baseline-idle")
 if idle_start.is_empty() or idle_start.observed_ids!=initial.observed_ids:return false
 var current:Array=initial.observed_ids.duplicate();var events:Array=[];var checks:Array=[]
 for direction in ["forward","reverse"]:
  var candidate_id:int=-1;var consecutive:int=0;var calls:int=0
  for step in range(1,6):
   for i in range(9):
    lights[i].light_energy=lerpf(INITIAL[i] if direction=="forward" else FINAL[i],FINAL[i] if direction=="forward" else INITIAL[i],float(step)/5.)
   var row:=await shot(kind+"-"+direction+"-energy-%d"%step)
   if row.is_empty() or not only_energy(initial.state,row.state) or row.observed_ids!=current:return false
   var d:=rank_delta(current,row.state.predicted_top8,row.state)
   if not d.is_empty() and float(d.ratio)<=.90:
    if candidate_id==int(d.new):consecutive+=1
    else:candidate_id=int(d.new);consecutive=1
   else:
    candidate_id=-1;consecutive=0
   var fire:bool=consecutive>=2
   checks.append({"direction":direction,"step":step,"predicted":row.state.predicted_top8,"observed_before":row.observed_ids,"rank_delta":d,"candidate_consecutive":consecutive,"same_value_setter_fired":fire})
   if not fire:continue
   if calls!=0 or candidate_id!=(8 if direction=="forward" else 0):return false
   var before:=state();var l:Light3D=lights[candidate_id];var mask:int=l.light_cull_mask;var t:=Time.get_ticks_usec()
   # Exact public setter on the already-existing value. No zero mask,
   # no toggled layer, no visible/invisible transition.
   l.set_cull_mask(mask)
   var setter_us:int=Time.get_ticks_usec()-t;var after:=state()
   if before!=after or l.light_cull_mask!=mask:return false
   var first:=await shot(kind+"-"+direction+"-first-refresh",1)
   if first.is_empty() or before!=first.state or first.observed_ids!=before.predicted_top8:return false
   var stable:=await shot(kind+"-"+direction+"-stable-after")
   if stable.is_empty() or stable.state!=first.state or stable.observed_ids!=first.observed_ids:return false
   events.append({"direction":direction,"step":step,"changed_source_id":candidate_id,"setter_value_before":mask,"setter_value_after":l.light_cull_mask,"same_source_state_before_after_first_stable":true,"all_visible":true,"setter_us":setter_us,"before":row.observed_ids,"after_first":first.observed_ids,"after_stable":stable.observed_ids,"first_frame_timing":first.timing,"stable_timing":stable.timing})
   current=first.observed_ids.duplicate();calls+=1;candidate_id=-1;consecutive=0
  if calls!=1 or current!=([1,2,3,4,5,6,7,8] if direction=="forward" else [0,1,2,3,4,5,6,7]):return false
 idle.append_array(await idle_timings(12))
 var final:=await shot(kind+"-final-idle")
 if final.is_empty() or final.observed_ids!=initial.observed_ids or final.state!=initial.state:return false
 var cpu:Array=[]
 for t in idle:cpu.append(float(t.frame_setup_cpu_ms))
 cpu.sort();var idle_p95:float=cpu[ceili(float(cpu.size())*.95)-1]
 var event_cpu:Array=[]
 for e in events:event_cpu.append(float(e.first_frame_timing.frame_setup_cpu_ms))
 event_cpu.sort();var event_p95:float=event_cpu[ceili(float(event_cpu.size())*.95)-1]
 var extra:float=maxf(0.,event_p95-idle_p95)
 # Strict software diagnostic setup-CPU gate, not a mobile/estate frame budget.
 if extra>1.:problems.append(kind+": incremental fixture setup CPU budget >1ms")
 proof[kind]={"initial":initial.observed_ids,"final":final.observed_ids,"source_mask_values_never_changed_after_controls":true,"visibility_never_changed_after_controls":true,"checks":checks,"same_value_events":events,"idle_timing_samples":idle,"idle_setup_cpu_p95_ms":idle_p95,"event_setup_cpu_p95_ms":event_p95,"incremental_setup_cpu_ms":extra,"source_fixed_shadow_enabled_count":2 if kind=="spot" else 0,"fixed_shadow_caster_count":2 if kind=="spot" else 0,"no_estate_performance_claim":true}
 return true
func run()->void:
 var args:=OS.get_cmdline_user_args();out=OS.get_environment("ELY_S35_OUT")
 if DisplayServer.get_name()=="headless" or out.is_empty() or not "--s35-native-same-mask-refresh" in args:
  print("S35_EXPLICIT_NATIVE_ONLY_GUARD");get_tree().quit(2);return
 var method:=RenderingServer.get_current_rendering_method();var driver:=RenderingServer.get_current_rendering_driver_name()
 if not ((method=="mobile" and driver=="vulkan" and "--expect-mobile" in args) or (method=="gl_compatibility" and driver=="opengl3" and "--expect-compatibility" in args)):
  fail("actual renderer identity/fallback rejected "+method+" "+driver);return
 if FileAccess.file_exists(out.path_join("proof.json")) or DirAccess.make_dir_recursive_absolute(out)!=OK:
  fail("fresh output");return
 if bool(ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading")):
  fail("forced vertex shading invalidates signature");return
 var adapter:String=RenderingServer.get_video_adapter_name();var vendor:String=RenderingServer.get_video_adapter_vendor();var api:String=RenderingServer.get_video_adapter_api_version();var adapter_type:int=RenderingServer.get_video_adapter_type()
 if not ("llvmpipe" in adapter.to_lower() or "lavapipe" in adapter.to_lower()) or vendor.is_empty() or api.is_empty() or (method=="mobile" and adapter_type!=4):
  fail("actual software adapter not verified "+adapter+" "+vendor+" "+api);return
 scene_setup();proof={"renderer":method,"driver":driver,"adapter":adapter,"vendor":vendor,"api":api,"adapter_type":adapter_type,"rendering_device_present":RenderingServer.get_rendering_device()!=null,"force_vertex_shading":bool(ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading")),"gl_max_per_object":ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object"),"engine":Engine.get_version_info(),"source_only":true,"fixture_not_estate":true,"no_production_changes":true,"fixture_lights_per_kind":9,"only_same_value_setter_at_two_tick_rank_crossing":true,"ratio_threshold":.90,"required_consecutive_ticks":2,"fixture_incremental_setup_cpu_ms_budget":1.0}
 for kind in ["omni","spot"]:
  if not await test_kind(kind):
   problems.append(kind+": control/fixture guard failed");break
 proof["captures"]=receipt;proof["failures"]=problems
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
 if not f:fail("proof write");return
 f.store_string(JSON.stringify(proof,"  ")+"\n");f.close()
 if not problems.is_empty():fail(str(problems));return
 print("S35_ACTUAL_NATIVE_SAME_MASK_REFRESH_COMPLETE")
 get_tree().quit(0)
