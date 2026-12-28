extends "res://estate_player_a90_r2.gd"
# Stable original A28 source authored eyelid morph only. Same A90 terrain,
# A79 can, A77 air and original animations. No hand override, gaze/tint/
# eye geometry replacement or first-person arm modification.
const ECO_BLINK="res://assets/avatar-a94-stable/farmer-a28-blink-eco.glb"
const DETAIL_BLINK="res://assets/avatar-a94-stable/farmer-a28-blink-detail.glb"
const BLINK_CLOSE:float=.075
const BLINK_HOLD:float=.032
const BLINK_OPEN:float=.105
# Actual A80 source authored .75 measured closure; stable A28 visual and
# aperture QA must independently confirm this bound before release.
const MAX_BLINK:float=.75
var blink_meshes:Array=[]
var blink_ready:bool=false
var blink_age:float=-1.
var blink_time:float=0.
var next_blink:float=2.70
var blink_count:int=0
var blink_weight:float=0.
var blink_rng:=RandomNumberGenerator.new()
var blink_shape_ticks:int=0
func setup_human_candidate(body:MeshInstance3D,face:MeshInstance3D,path:String="res://assets/generated/human-candidates/farmer-adult-asian-animated.glb")->void:
 var selected:String=path
 if path.ends_with("/farmer-a28-eco.glb") and ResourceLoader.exists(ECO_BLINK):selected=ECO_BLINK
 elif path.ends_with("/farmer-a28-detail.glb") and ResourceLoader.exists(DETAIL_BLINK):selected=DETAIL_BLINK
 super.setup_human_candidate(body,face,selected)
 if not human_candidate or selected not in [ECO_BLINK,DETAIL_BLINK]:return
 blink_meshes.clear()
 for n in human_model.find_children("*","MeshInstance3D",true,false):
  var m:=n as MeshInstance3D
  for i in range(m.get_blend_shape_count()):
   var label:String=str(m.mesh.get_blend_shape_name(i))
   if label in ["eyeBlinkLeft","eyeBlinkRight"]:blink_meshes.append({"mesh":m,"index":i,"name":label})
 blink_ready=blink_meshes.size()>=2
 assert(blink_ready,"actual source authored imported shapes")
 blink_rng.seed=94075
 print("A94_STABLE_SOURCE_AUTHORED_BLINK_READY ",selected)
func _physics_process(delta:float)->void:
 super._physics_process(delta)
 # Preserve parent source timing, contact and grip exactly; blink only after
 # its single source physics callback. Freeze on pause or disabled controls.
 if not blink_ready or not control_enabled:return
 var dt:float=minf(delta,.1);blink_time+=dt
 if blink_age<0. and blink_time>=next_blink:
  blink_age=0.;blink_count+=1;next_blink=blink_time+blink_rng.randf_range(3.2,5.8)
 blink_weight=0.
 if blink_age>=0.:
  blink_age+=dt
  if blink_age<BLINK_CLOSE:blink_weight=MAX_BLINK*smoothstep(0.,BLINK_CLOSE,blink_age)
  elif blink_age<BLINK_CLOSE+BLINK_HOLD:blink_weight=MAX_BLINK
  elif blink_age<BLINK_CLOSE+BLINK_HOLD+BLINK_OPEN:blink_weight=MAX_BLINK*(1.-smoothstep(BLINK_CLOSE+BLINK_HOLD,BLINK_CLOSE+BLINK_HOLD+BLINK_OPEN,blink_age))
  else:blink_age=-1.
 for s in blink_meshes:
  if is_instance_valid(s.mesh):s.mesh.set_blend_shape_value(s.index,blink_weight)
 blink_shape_ticks+=1
func authored_blink_metrics()->Dictionary:
 var weights:Array=[]
 for s in blink_meshes:
  if is_instance_valid(s.mesh):weights.append({"name":s.name,"actual_imported_weight":s.mesh.get_blend_shape_value(s.index)})
 return {"ready":blink_ready,"simulation_seconds":blink_time,"blink_count":blink_count,"weight":blink_weight,"shape_ticks":blink_shape_ticks,"actual_shapes":weights,"actual_source":human_source_path,"first_person_unchanged":true}
