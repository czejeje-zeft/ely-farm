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
 print("S34_REJECT ",s);get_tree().quit(1)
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
func create_lights(kind:String)->bool:
 if is_instance_valid(group):group.free()
 lights.clear();group=Node3D.new();group.name="Nine"+kind;add_child(group)
 for i in range(9):
  var theta:float=TAU*float(i)/9.;var l:Light3D
  if kind=="omni":
   var a:=OmniLight3D.new();a.omni_range=4.5*.82;a.omni_attenuation=1.5;a.light_specular=.35;l=a
  else:
   var b:=SpotLight3D.new();b.spot_range=4.5;b.spot_angle=58.;b.spot_attenuation=.8;b.spot_angle_attenuation=.72;b.light_specular=.45;b.shadow_blur=1.7;l=b
  l.name="Source_%02d"%i;l.light_color=Color("#fff0d4");l.light_energy=INITIAL[i];l.shadow_enabled=false;l.light_cull_mask=1;l.shadow_caster_mask=1
  l.position=Vector3(2.15*cos(theta),1.65,2.15*sin(theta));group.add_child(l)
  if l is SpotLight3D:l.look_at(Vector3.ZERO,Vector3.UP)
  if not world_box(l).intersects(world_box(receiver)):return false
  lights.append(l)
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
 return {"receiver_aabb":str(b),"receiver_aabb_numeric":numeric_box(b),"receiver_layer":receiver.layers,"receiver_transform":str(receiver.global_transform),"camera":str(cam.global_transform),"viewport":str(get_viewport().get_visible_rect()),"lights":values,"ranked":ranks,"predicted_top8":predicted}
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
func shot(id:String)->Dictionary:
 await frames()
 var im:=get_viewport().get_texture().get_image()
 if not im or im.get_size()!=Vector2i(720,540):return {}
 im.convert(Image.FORMAT_RGB8)
 if im.save_png(out.path_join(id+".png"))!=OK:return {}
 var val:=sample(im)
 if val.size()!=9:return {}
 var row:Dictionary={"id":id,"actual_native":true,"values":val,"state":state(),"observed_ids":observed(val),"size":[im.get_width(),im.get_height()],"pixel_centers":pixel_centers(),"pixel_format":"RGB8"}
 receipt.append(row);print("S34_CAPTURE ",id," observed=",row.observed_ids," predicted=",row.state.predicted_top8);return row
func only_energy(before:Dictionary,after:Dictionary)->bool:
 if before.receiver_aabb!=after.receiver_aabb or before.camera!=after.camera or before.receiver_layer!=after.receiver_layer:return false
 for i in range(9):
  var a:Dictionary=before.lights[i].duplicate();var b:Dictionary=after.lights[i].duplicate();a.erase("energy");b.erase("energy");a.erase("score");b.erase("score")
  if a!=b:return false
 return true
func test_kind(kind:String)->bool:
 if not create_lights(kind):return false
 zero=[];single=[]
 visibility(-2);var blank:=await shot(kind+"-zero")
 if blank.is_empty():return false
 zero=blank.values
 if zero.any(func(x):return x>.025):return false
 var controls:Array=[]
 for i in range(9):
  visibility(i);var r:=await shot(kind+"-single-%02d"%i)
  if r.is_empty():return false
  single.append(r.values[i]);controls.append(r)
  for j in range(9):
   if j==i:
    if r.values[j]-zero[j]<.05:return false
   elif absf(r.values[j]-zero[j])>.025:return false
 # Exact 9 individually visible signatures; all on must enforce top8.
 visibility(-1);var initial:=await shot(kind+"-initial-all")
 if initial.is_empty() or initial.state.predicted_top8!=[0,1,2,3,4,5,6,7]:return false
 if initial.observed_ids!=initial.state.predicted_top8:problems.append(kind+": initial ranking discrepancy")
 var transitions:Array=[]
 for step in range(1,6):
  for i in range(9):lights[i].light_energy=lerpf(INITIAL[i],FINAL[i],float(step)/5.)
  var row:=await shot(kind+"-energy-only-%d"%step)
  if row.is_empty() or not only_energy(initial.state,row.state):return false
  if row.observed_ids.size()!=8:problems.append(kind+": energy-only signature cardinality")
  row["selection_class"]="fresh" if row.observed_ids==row.state.predicted_top8 else ("initial-stale" if row.observed_ids==initial.observed_ids else "other")
  transitions.append(row.selection_class)
  if row.selection_class=="other":problems.append(kind+": unclassified energy-only selection")
 # Explicit mask dirty and exact restore: remove strongest candidate only on diagnostic receiver.
 var latest:Dictionary=receipt[-1];var strong:int=-1
 if latest.state.predicted_top8!=[1,2,3,4,5,6,7,8]:return false
 for x in latest.state.ranked:
  if x.id==8:strong=8;break
 if strong!=8:return false
 lights[8].light_cull_mask=2
 var masked:=await shot(kind+"-mask8-out")
 if masked.is_empty():return false
 if 8 in masked.observed_ids or masked.observed_ids!=masked.state.predicted_top8:problems.append(kind+": explicit mask discrepancy")
 lights[8].light_cull_mask=1
 var restore:=await shot(kind+"-mask8-restored")
 if restore.is_empty():return false
 if restore.observed_ids!=restore.state.predicted_top8:problems.append(kind+": dirty restore discrepancy")
 if not restore.is_empty() and not only_energy(latest.state,restore.state):return false
 # A final independent isolated visibility/range/cone control at same final energy.
 visibility(8);var control:=await shot(kind+"-final-single8")
 if control.is_empty() or control.observed_ids!=[8]:problems.append(kind+": final signature control discrepancy")
 if kind=="spot":
  var l:=lights[8] as SpotLight3D;var orig:Transform3D=l.global_transform;l.look_at(l.global_position*2.,Vector3.UP)
  var turn:=await shot(kind+"-cone-away")
  if turn.is_empty() or not turn.observed_ids.is_empty():problems.append(kind+": cone visibility discrepancy")
  l.global_transform=orig
 else:
  var l:=lights[8] as OmniLight3D;var reach:=l.omni_range;l.omni_range=.1
  var turn:=await shot(kind+"-range-away")
  if turn.is_empty() or not turn.observed_ids.is_empty():problems.append(kind+": range visibility discrepancy")
  l.omni_range=reach
 var recovered:=await shot(kind+"-final-single8-restored")
 if recovered.is_empty() or recovered.observed_ids!=[8]:problems.append(kind+": cone/range restoration discrepancy")
 if kind=="spot":
  # An independent actual SpotLight3D shadow control at its own signature
  # band, away from camera's receiver. This is not the estate's lighting.
  var l:=lights[8] as SpotLight3D;l.shadow_enabled=true
  var clear:=await shot(kind+"-single8-real-shadow-clear")
  if clear.is_empty() or clear.observed_ids!=[8]:return false
  var block:=MeshInstance3D.new();block.name="MeasuredShadowControl";var bm:=BoxMesh.new();bm.size=Vector3(.55,.35,.55);block.mesh=bm;block.layers=1;block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  add_child(block);block.global_position=l.global_position.lerp(Vector3(.40,0,0),.5)
  var occulted:=await shot(kind+"-single8-real-shadow-blocked")
  if occulted.is_empty():return false
  var delta:float=float(occulted.values[8])-float(zero[8])
  if 8 in occulted.observed_ids or delta>maxf(.025,(float(clear.values[8])-float(zero[8]))*.15):problems.append("spot: real shadow did not witness blocked receiver")
  block.free()
  var reopened:=await shot(kind+"-single8-real-shadow-restored")
  if reopened.is_empty() or reopened.observed_ids!=[8]:problems.append("spot: real shadow restoration failed")
  l.shadow_enabled=false
 proof[kind]={"single_controls":controls.size(),"initial":initial.observed_ids,"predicted_initial":initial.state.predicted_top8,"energy_only_classifications":transitions,"final_observed":latest.observed_ids,"final_rank":latest.state.predicted_top8,"dirty_restore":restore.observed_ids,"masked":masked.observed_ids,"initial_source_identity_preserved_except_energies":true}
 return true
func run()->void:
 var args:=OS.get_cmdline_user_args();out=OS.get_environment("ELY_S34_OUT")
 if DisplayServer.get_name()=="headless" or out.is_empty() or not "--s34-native-ranking-only" in args:
  print("S34_EXPLICIT_NATIVE_ONLY_GUARD");get_tree().quit(2);return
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
 scene_setup();proof={"renderer":method,"driver":driver,"adapter":adapter,"vendor":vendor,"api":api,"adapter_type":adapter_type,"rendering_device_present":RenderingServer.get_rendering_device()!=null,"force_vertex_shading":bool(ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading")),"gl_max_per_object":ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object"),"engine":Engine.get_version_info(),"source_only":true,"fixture_not_estate":true,"no_production_changes":true,"fixture_lights_per_kind":9}
 for kind in ["omni","spot"]:
  if not await test_kind(kind):
   problems.append(kind+": control/fixture guard failed");break
 proof["captures"]=receipt;proof["failures"]=problems
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
 if not f:fail("proof write");return
 f.store_string(JSON.stringify(proof,"  ")+"\n");f.close()
 if not problems.is_empty():fail(str(problems));return
 print("S34_ACTUAL_NATIVE_NINE_LIGHT_RANK_CALIBRATION_COMPLETE")
 get_tree().quit(0)
