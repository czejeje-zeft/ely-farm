extends Node3D
class_name VehicleLodA51Baseline
# Source-authored, separately rendered LOD tiers. Collision and interaction
# remain in the high source regardless of which visual is displayed.
const BASE:="res://assets/generated/vehicle-lod-a51/"
const TRIANGLES={"flagship-luxury-saloon":[176403,67565,20076],"luxury-suv":[183103,70387,19618],"desert-performance-pickup":[177287,73666,20774],"race-sport-bike":[93504,35367,5618],"jump-dirt-bike":[79582,32199,4280],"grand-touring-bike":[94232,35210,6413]}
var vehicle:Node3D
var high:Node3D
var id:String
var lows:Array[Node3D]=[]
var current:int=-1
var forced:int=-1
var changes:int=0
var timer:float=0.
func configure(v:Node3D,h:Node3D,name_id:String)->void:vehicle=v;high=h;id=name_id
func _ready()->void:
 for lod in [1,2]:
  var n:Node3D=(load(BASE+id+"-lod"+str(lod)+".glb") as PackedScene).instantiate();n.name="ReviewedLOD"+str(lod);n.transform=high.transform;high.get_parent().add_child(n);n.hide();lows.append(n)
 select(0)
func _process(dt:float)->void:
 timer+=dt;if timer<.20:return
 timer=0.;refresh()
func refresh()->void:
 if forced>=0:select(forced);return
 if vehicle.has_driver():select(0);return
 var cam:=get_viewport().get_camera_3d();if not cam:return
 var d:float=vehicle.global_position.distance_to(cam.global_position)
 for p in get_tree().get_nodes_in_group("estate_player"):d=minf(d,vehicle.global_position.distance_to(p.global_position))
 var is_bike:bool=id in PrivateBikeA51.SPECS;var near_limit:float=4.5 if is_bike else 5.7;var mid_limit:float=17. if is_bike else 24.
 var extra:float=3. if GameState.quality>0 else 0.
 var next:int=0 if d<near_limit+extra else 1 if d<mid_limit+extra else 2 if d<105. else 3
 # Hysteresis reduces flicker at the near and mid transition.
 if absf(d-(near_limit+extra))<.45 and current in [0,1]:next=current
 if absf(d-(mid_limit+extra))<1.0 and current in [1,2]:next=current
 select(next)
func select(lod:int)->void:
 if current==lod:return
 assert(lod>=0 and lod<=3);current=lod;changes+=1;high.visible=lod==0
 for i in range(lows.size()):lows[i].visible=(lod==i+1)
 if lod in [1,2] and vehicle is PrivateCarA50:
  for key in vehicle.panels:
   var pivot:=lows[lod-1].find_child(key+"_LOD"+str(lod),true,false) as Node3D
   if pivot:pivot.quaternion=vehicle.panels[key].panel.quaternion
func metrics()->Dictionary:return {"id":id,"lod":current,"native_triangles":TRIANGLES[id][current] if current>=0 and current<3 else 0,"switches":changes}
