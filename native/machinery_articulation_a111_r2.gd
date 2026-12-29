extends RefCounted
## Isolated source candidate. This is visual telemetry/socket validation, not a hitch joint,
## vehicle physics controller, PTO authority, crop transaction or certified work receipt.
## The owning physical controller supplies its actual post-move body, once per physics tick.
const STEER_LIMIT_DEG := 26.0 # calibrated initial cap; not manufacturer specification.
const SOCKET_POSITION_TOL_M := 0.025
const SOCKET_YAW_TOL_DEG := 4.0
const SOCKET_SPEED_TOL_MPS := 0.05
const TRACTOR_PIN:=Vector3(0.0,0.4301,-1.62)
const BALER_EYE:=Vector3(0.0,0.46,2.05)
const TRAILER_EYE:=Vector3(0.0,0.46,4.225)
const TRACTOR_LINK_PINS: Array[Vector3]=[Vector3(-0.435,0.44,-2.02),Vector3(0.435,0.44,-2.02),Vector3(0.0,0.92,-1.97)]
const PLOUGH_LINK_PINS: Array[Vector3]=[Vector3(-0.48,0.44,3.095),Vector3(0.48,0.44,3.095),Vector3(0.0,0.98,3.095)]
var model:Node3D
var body:CharacterBody3D
var parts:Dictionary={}
var rest:Dictionary={}
var last_tick:int=-1
var last_position:Vector3
var wheel_angles:Dictionary={}
var asset_id:String
var signed_travel_m:float=0.0
var latest_speed_mps:float=0.0

func setup(id:String, actual_body:CharacterBody3D, source_model:Node3D) -> bool:
 if model!=null or not is_instance_valid(actual_body) or not is_instance_valid(source_model):
  return false
 if not actual_body.is_ancestor_of(source_model) or not actual_body.is_inside_tree(): return false
 var required:Array=[]
 match id:
  "combine-harvester": required=["wheel_FL","wheel_FR","wheel_RL","wheel_RR","steer_RL","steer_RR","header","reel","header_auger","unloading_auger","door"]
  "round-baler": required=["wheel_L","wheel_R","pickup","tailgate","bale_plain","bale_wrapped"]
  "plough": required=["depth_wheel","turnover","turnover_ram_barrel","turnover_ram_rod"]
  _: return false
 var checked:Dictionary={}
 for key:String in required:
  var matches:=source_model.find_children(key,"Node3D",true,false)
  if matches.size()!=1:return false
  checked[key]=matches[0]
 model=source_model
 body=actual_body
 asset_id=id
 parts=checked
 for key:String in parts:
  rest[key]=parts[key].transform
 last_position=body.global_position
 if id=="round-baler":
  # Source ornamental bales are not physical cargo; only a ledger-approved spawned bale may appear.
  parts.bale_plain.hide()
  parts.bale_wrapped.hide()
 return true

func _rotation(key:String,axis:Vector3,angle:float)->void:
 var t:Transform3D=rest[key]
 t.basis=t.basis*Basis(axis,angle)
 parts[key].transform=t

func _roll(key:String,radius_m:float,delta_m:float)->void:
 var angle:float=wheel_angles.get(key,0.0)+delta_m/radius_m
 wheel_angles[key]=fposmod(angle,TAU)
 _rotation(key,Vector3.RIGHT,wheel_angles[key])

func sample_actual_motion(physics_tick:int,dt_s:float,steer_requested_deg:float)->Dictionary:
 if not is_instance_valid(body) or dt_s<=0.0 or physics_tick<=last_tick:return {"ok":false,"reason":"invalid body, delta or duplicate physics tick"}
 # Measured from the actual body rather than commanded throttle/velocity.
 var travel:Vector3=body.global_position-last_position
 var forward:Vector3=body.global_basis.z.normalized()
 var distance:float=travel.dot(forward)
 var physical_speed:float=travel.length()/dt_s
 # Guard external relocation/teleport, not vehicle motion. Owner resets by constructing new adapter.
 if physical_speed>35.0:return {"ok":false,"reason":"untrusted relocation / excessive source motion"}
 last_tick=physics_tick
 last_position=body.global_position
 signed_travel_m+=distance
 latest_speed_mps=physical_speed
 if asset_id=="combine-harvester":
  var steer:=deg_to_rad(clampf(steer_requested_deg,-STEER_LIMIT_DEG,STEER_LIMIT_DEG))
  _rotation("steer_RL",Vector3.UP,steer)
  _rotation("steer_RR",Vector3.UP,steer)
  # Source measured geometric outer radii, exact mesh tread; effective loaded roll/slip still to be calibrated actual collider.
  _roll("wheel_FL",0.9800623858,distance)
  _roll("wheel_FR",0.9800623858,distance)
  _roll("wheel_RL",0.6950651356,distance)
  _roll("wheel_RR",0.6950651356,distance)
 elif asset_id=="round-baler":
  _roll("wheel_L",0.4740399561,distance)
  _roll("wheel_R",0.4740399561,distance)
 # Plough wheel visual remains unchanged pending exact radius measurement.
 return {"ok":true,"physical_speed_mps":physical_speed,"forward_travel_m":distance,"total_forward_travel_m":signed_travel_m,"source_only":true,"crop_authority":false}

static func measure_drawbar_socket(tractor:Transform3D,implement:Transform3D,kind:String,tractor_speed_mps:float,implement_speed_mps:float)->Dictionary:
 if kind!="round-baler" and kind!="grain-trailer":
  return {"eligible":false,"reason":"unapproved drawbar source"}
 var eye:=BALER_EYE if kind=="round-baler" else TRAILER_EYE
 var pin_world:Vector3=tractor*TRACTOR_PIN
 var eye_world:Vector3=implement*eye
 var residual:Vector3=pin_world-eye_world
 # A horizontal ring lies above lower support socket; pin cylinder passes through ring.
 # Check lateral centering separately from actual eye thickness/pin longitudinal overlap.
 var local:Vector3=tractor.basis.inverse()*residual
 var planar:=Vector2(local.x,local.z).length()
 var yaw:=rad_to_deg(tractor.basis.z.normalized().angle_to(implement.basis.z.normalized()))
 var vertical_overlap:bool=absf(local.y)<=0.07
 var stationary:bool=absf(tractor_speed_mps)<=SOCKET_SPEED_TOL_MPS and absf(implement_speed_mps)<=SOCKET_SPEED_TOL_MPS
 return {"eligible":stationary and yaw<=SOCKET_YAW_TOL_DEG and planar<=SOCKET_POSITION_TOL_M and vertical_overlap,"planar_residual_m":planar,"pin_eye_vertical_delta_m":absf(local.y),"yaw_deg":yaw,"stationary":stationary,"coupled":false,"physics_joint_required":true}

static func measure_three_point_socket(tractor:Transform3D,plough:Transform3D)->Dictionary:
 # These source reference pin positions are not articulated ball joints. Expose errors to
 # future linkage solver rather than claiming a fixed root alignment is a valid attachment.
 var errors:Array[float]=[]
 for i:int in 3:
  errors.append((tractor*TRACTOR_LINK_PINS[i]).distance_to(plough*PLOUGH_LINK_PINS[i]))
 return {"pin_center_residual_m":errors,"eligible":false,"coupled":false,"reason":"actual three-link ball joint solver and collider contact proof required"}
