extends CharacterBody3D
## Source-locked FIELD-ONLY combine candidate; header permanently coupled.
## No road transport, no detached header/cart and no user input integration yet.
const Rig=preload("res://machinery_articulation_a111_r2.gd")
const Cab=preload("res://machinery_cab_glass_a111_r2.gd")
const SourceAttest=preload("res://farm_import_attestation_s14.gd")
const ASSET_SHA="7fb5e84f802dddf2f7b4917384b2857a4fb531c80cfbe0e8ed112c997d043515"
const ID="combine-harvester"
const CUT_SIZE=Vector3(7.5458324025,.0259834149,.1809393686)
const CUT_CENTER_HEADER=Vector3(.0021258544,-1.3197574477,3.969870823)
const CAB_MIN=Vector3(-1.786439565,-.049265862,-5.720000267)
const CAB_MAX=Vector3(1.816866625,4.139920825,2.339999914)
const HEADER_MIN=Vector3(-3.87,.185048627,.560193686)
const HEADER_MAX=Vector3(3.87,2.281418762,5.509806068)
class HeaderGate extends Area3D:
 var vehicle
 func source_id()->String:return "combine-harvester"
 func is_coupled()->bool:return is_instance_valid(vehicle) and is_instance_valid(vehicle.header_node) and vehicle.header_node.is_ancestor_of(self) and vehicle.is_ancestor_of(vehicle.header_node) and is_instance_valid(vehicle.header_collision) and not vehicle.header_collision.disabled
 func is_working()->bool:return is_coupled() and vehicle.engine_running and vehicle.pto and absf(vehicle.header_angle)<.001 and vehicle.has_driver() and absf(global_position.y-vehicle.field_ground_y-.33024)<.015
var model:Node3D
var header_node:Node3D
var header_collision:CollisionShape3D
var head:HeaderGate
var blade:CollisionShape3D
var cargo:Area3D
var rig
var mounted:bool=false
var engine_running:bool=false
var pto:bool=false
var header_angle:float=0.
var actual_driven_speed:float=0.
var reel_angle:float=0.
var previous_physics_frame:int=-1
var asset_path:String
var asset_attested_s14:=false
# Proof coordinates retain the legacy field-local vertical datum (ground=0).
# Actual estate collision uses a verified world floor and a 2mm hull clearance.
var field_ground_y:float=0.
var parked_world_position:Vector3
var field_grounded:bool=false
func set_grounded_start(ground_y:float)->bool:
 if field_grounded or not asset_attested_s14 or mounted or engine_running or not is_finite(ground_y):return false
 field_ground_y=ground_y
 parked_world_position=Vector3(global_position.x,ground_y+maxf(.05,-CAB_MIN.y+.002),global_position.z)
 global_position=parked_world_position;force_update_transform();field_grounded=true;return true
func proof_local_y()->float:return global_position.y-field_ground_y
func verified_source_asset_s14(path:String,sha:String)->bool:return asset_attested_s14 and path==asset_path and sha==ASSET_SHA and is_instance_valid(model)
func box(parent:Node3D,size:Vector3,center:Vector3)->CollisionShape3D:
 var c:=CollisionShape3D.new()
 var b:=BoxShape3D.new();b.size=size;c.shape=b;c.position=center
 parent.add_child(c)
 return c
func configure(file:String)->bool:
 if model!=null or not SourceAttest.SOURCES.has(file) or SourceAttest.SOURCES[file]!=ASSET_SHA:return false
 if FileAccess.file_exists(file):
  if FileAccess.get_sha256(file)!=ASSET_SHA:return false
  var document:=GLTFDocument.new()
  var state:=GLTFState.new()
  if document.append_from_file(file,state)!=OK:return false
  model=document.generate_scene(state) as Node3D
 else:
  model=SourceAttest.verified_import(file,ASSET_SHA,SourceAttest.read_receipt())
 if model==null:return false
 add_child(model)
 var proof:Dictionary=Cab.apply(model,ID)
 if not proof.ok:return false
 rig=Rig.new()
 if not rig.setup(ID,self,model):return false
 header_node=rig.parts.header
 box(self,CAB_MAX-CAB_MIN,(CAB_MIN+CAB_MAX)*.5)
 header_collision=box(self,HEADER_MAX-HEADER_MIN,(HEADER_MIN+HEADER_MAX)*.5)
 head=HeaderGate.new();head.vehicle=self;header_node.add_child(head)
 head.position=CUT_CENTER_HEADER
 blade=box(head,CUT_SIZE,Vector3.ZERO)
 cargo=Area3D.new();cargo.collision_layer=2;cargo.collision_mask=0
 add_child(cargo)
 # Dock gate, not tank measurement. Its local extent is a gameplay receiver sensor.
 box(cargo,Vector3(1.,1.,1.),Vector3(0,2.,-1.))
 asset_path=file;asset_attested_s14=true;parked_world_position=global_position;motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
 return true
func set_header_angle(angle:float)->bool:
 # Fixed field-side header can physically lift at the true pivot, no detachment.
 if not is_finite(angle) or angle<deg_to_rad(-12.) or angle>0. or absf(actual_driven_speed)>.05:return false
 var rot:=Basis(Vector3.RIGHT,angle)
 var pivot:Vector3=rig.rest.header.origin
 rig._rotation("header",Vector3.RIGHT,angle)
 header_collision.transform=Transform3D(rot,pivot+rot*((HEADER_MIN+HEADER_MAX)*.5-pivot))
 header_angle=angle
 return true
func has_driver()->bool:return mounted
func drive_tick(command:float,dt:float)->Dictionary:
 if not is_finite(command) or dt<=0. or dt>.1 or previous_physics_frame==Engine.get_physics_frames():return {"ok":false}
 previous_physics_frame=Engine.get_physics_frames()
 var speed:float=clampf(command,-1.0,1.5) if mounted and engine_running else 0.
 velocity=global_basis.z*speed
 move_and_slide()
 actual_driven_speed=get_position_delta().dot(global_basis.z)/dt
 var sampled:Dictionary=rig.sample_actual_motion(previous_physics_frame,dt,0.)
 # Animation of the real reel/auger only under a working-header gate.
 if head.is_working():
  reel_angle=fposmod(reel_angle+dt*2.5,TAU)
  rig._rotation("reel",Vector3.RIGHT,reel_angle)
  rig._rotation("header_auger",Vector3.RIGHT,reel_angle*2.)
 return sampled

