extends Node3D
## Only exact existing authored facial morph weights. No new mesh, shader, bone,
## skin, motor, collider, groom, body motion or identity. QA opt-in only.
const BLINK="AU_45_Blink"
const DOWN="AU_64_EyesDown"
const CLOSE_S=.075
const HOLD_S=.030
const OPEN_S=.130
const CYCLE=[3.80,4.65,5.10]
var mi:MeshInstance3D
var motor
var names:Dictionary={}
var prior:Array=[]
var elapsed:float=0.
var due:float=.8
var order:int=0
var gaze_down:float=0.
var blink:float=0.
var active:bool=false
var ticks:Array=[]
func install(mesh_instance:MeshInstance3D,actual_motor)->bool:
 mi=mesh_instance;motor=actual_motor
 if mi.mesh==null or mi.mesh.get_blend_shape_count()!=175:return false
 for i in range(mi.mesh.get_blend_shape_count()):
  names[str(mi.mesh.get_blend_shape_name(i))]=i;prior.append(mi.get_blend_shape_value(i))
 if not names.has(BLINK) or not names.has(DOWN):return false
 for n in [BLINK,DOWN]:
  if absf(float(prior[names[n]]))>.000001:return false
 process_physics_priority=110
 set_physics_process(false)
 return true
func set_authored(b:float,d:float)->void:
 blink=clampf(b,0.,1.);gaze_down=clampf(d,0.,.11)
 mi.set_blend_shape_value(names[BLINK],blink)
 # Fade directional gaze during eyelid closure. Do not rotate eyes again via bones.
 mi.set_blend_shape_value(names[DOWN],gaze_down*(1.-blink))
func unrelated_exact()->bool:
 for i in range(prior.size()):
  if i not in [names[BLINK],names[DOWN]] and absf(mi.get_blend_shape_value(i)-float(prior[i]))>.000001:return false
 return true
func restore()->void:
 for i in range(prior.size()):mi.set_blend_shape_value(i,float(prior[i]))
 blink=0.;gaze_down=0.;active=false;set_physics_process(false)
func start_route()->void:
 # This is a QA phase of a normal periodic cadence, not a production trigger on input.
 elapsed=0.;due=.8;order=0;gaze_down=0.;ticks.clear();active=true;set_physics_process(true)
func source_blink(t:float)->float:
 if t<0.:return 0.
 if t<CLOSE_S:return smoothstep(0.,CLOSE_S,t)
 if t<CLOSE_S+HOLD_S:return 1.
 if t<CLOSE_S+HOLD_S+OPEN_S:return 1.-smoothstep(CLOSE_S+HOLD_S,CLOSE_S+HOLD_S+OPEN_S,t)
 return 0.
func _physics_process(delta:float)->void:
 if not active:return
 elapsed+=delta
 if elapsed>due+CLOSE_S+HOLD_S+OPEN_S:
  due+=float(CYCLE[order%CYCLE.size()]);order+=1
 var p:float=rad_to_deg(float(motor.pitch))
 # Exact GLB fit: AU64 0.1 -> 2.982deg. AU63 up excluded: source opacity surface moves.
 # Only the player's real camera pitch, not fabricated eye or head motions.
 var d:float=clampf(-p/29.82,0.,.11)
 var alpha:float=1.-exp(-delta/.08)
 var next_d:float=lerpf(gaze_down,d,alpha)
 set_authored(source_blink(elapsed-due),next_d)
 ticks.append({"physics_frame":Engine.get_physics_frames(),"movie_frame":Engine.get_process_frames(),"elapsed_s":elapsed,"actual_player_pitch_deg":p,"blink":blink,"down":mi.get_blend_shape_value(names[DOWN]),"unrelated_exact":unrelated_exact()})
