extends EstateInteractable
class_name CropLogisticsStationS4
## Only explicit nearby station interaction moves goods. One shared ledger.
const FIELD_ZONE="field-maize-159-118"
const CARRIED="house-carried"
var runtime
var actor:EstatePlayer
var role:String=""
var results:Array=[]
var visual_root:Node3D
var crate_mesh:Node3D
var indicator:Label3D
var interaction_height:float=.45
var crate_bounds:AABB
const MAX_REACH=3.8
func setup(shared_runtime,player:EstatePlayer,station_role:String,world_location:Vector3)->bool:
 if shared_runtime==null or not shared_runtime.ready or not station_role in ["seedbank","field-crate","dispatch","feedbank"]:return false
 runtime=shared_runtime;actor=player;role=station_role;position=world_location
 return true
func _ready()->void:
 var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var cs:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(.5,.9,.5);cs.shape=b;cs.position.y=.45;body.add_child(cs)
 if role=="field-crate":
  var pack:=load("res://assets/generated/workshop-a17/models/plastic_crate_01.glb") as PackedScene
  if pack:
   crate_mesh=pack.instantiate() as Node3D;add_child(crate_mesh)
   var first:bool=true
   for node:MeshInstance3D in crate_mesh.find_children("*","MeshInstance3D",true,false):
    var actual:AABB=global_transform.affine_inverse()*node.global_transform*node.get_aabb()
    crate_bounds=actual if first else crate_bounds.merge(actual);first=false
   if crate_mesh is MeshInstance3D:
    crate_bounds=crate_mesh.get_aabb();first=false
   if not first:
    crate_mesh.position-=Vector3(crate_bounds.get_center().x,crate_bounds.position.y,crate_bounds.get_center().z)
    b.size=Vector3(maxf(.15,crate_bounds.size.x),maxf(.15,crate_bounds.size.y),maxf(.15,crate_bounds.size.z))
    interaction_height=b.size.y*.5;cs.position=Vector3.UP*interaction_height
  # Exact ledger stock indicated without inventing visible harvested ears.
  # Real filled crop sack/ear geometry is future art work.
  indicator=Label3D.new();indicator.position.y=maxf(.9,crate_bounds.size.y+.20);indicator.font_size=28;indicator.pixel_size=.004;indicator.modulate=Color.WHITE;indicator.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(indicator)
  refresh_indicator()
func ledger():return runtime.director.goods
func nearby(actor_world:Vector3)->bool:return is_instance_valid(actor) and actor_world.distance_to(global_position)<=MAX_REACH and actor.global_position.distance_to(global_position)<=MAX_REACH
func has_bucket()->bool:
 if not actor.inventory:return false
 var k:String=actor.inventory.equipped
 return not k.is_empty() and actor.inventory.items.has(k) and actor.inventory.items[k].kind=="wooden_bucket_01" and actor.inventory.items[k].location=="inventory"
func tx(prefix:String)->String:return "crop-logistics:"+role+":"+prefix+":"+str(runtime.climate.clock.game_ms)+":"+str(ledger().transactions.size())
func prompt()->String:
 match role:
  "seedbank":return "Collect maize seed packet (20 g)"
  "field-crate":return "Collect maize harvest - equip bucket"
  "dispatch":return "Unload carried maize grain"
  "feedbank":return "Unload carried maize stover"
 return ""
func refresh_indicator()->void:
 if not is_instance_valid(indicator):return
 indicator.text="Field crate\nGrain %.2f kg | Stover %.2f kg"%[float(ledger().stock(FIELD_ZONE,"maize_grain"))/1000.,float(ledger().stock(FIELD_ZONE,"maize_stover"))/1000.]
func _process(_dt:float)->void:
 if is_instance_valid(indicator):refresh_indicator()
func reject(reason:String)->bool:
 last_message=reason;results.append({"ok":false,"reason":reason});return false
func finish(r:Dictionary)->bool:
 if not r.ok:return reject(str(r.get("reason","transaction failed")))
 last_message="Transfer complete";results.append(r.duplicate(true));refresh_indicator();return true
func fit_qty(item:String,available:int)->int:
 var s:Dictionary=ledger().stats(CARRIED);var d:Dictionary=ledger().catalog[item]
 var mass_fit:int=floori(float(int(s.capacity_mg)-int(s.mass_mg))/maxi(1,int(d.mass_mg)))
 var vol_fit:int=floori(float(int(s.capacity_ul)-int(s.volume_ul))/maxi(1,int(d.volume_ul)))
 return maxi(0,mini(available,mini(mass_fit,vol_fit)))
func toggle(actor_world:Vector3)->bool:
 if not nearby(actor_world):return reject("Out of reach")
 match role:
  "seedbank":
   if ledger().stock("seedbank","maize_grain_seed")<20:return reject("Seed bank has no complete packet")
   return finish(ledger().transfer(tx("seed"),"seedbank",CARRIED,"maize_grain_seed",20))
  "field-crate":
   if not has_bucket():return reject("Equip the physical bucket to collect")
   var item:String="maize_grain" if ledger().stock(FIELD_ZONE,"maize_grain")>0 else "maize_stover"
   var available:int=ledger().stock(FIELD_ZONE,item)
   if available<=0:return reject("Field crate empty")
   var quantity:int=fit_qty(item,available)
   if quantity<=0:return reject("Carried storage full - unload first")
   return finish(ledger().transfer(tx("collect"),FIELD_ZONE,CARRIED,item,quantity))
  "dispatch":
   var grain:int=ledger().stock(CARRIED,"maize_grain")
   if grain<=0:return reject("No carried grain")
   return finish(ledger().transfer(tx("unload"),CARRIED,"farm","maize_grain",grain))
  "feedbank":
   var stover:int=ledger().stock(CARRIED,"maize_stover")
   if stover<=0:return reject("No carried stover")
   return finish(ledger().transfer(tx("unload"),CARRIED,"feedbank","maize_stover",stover))
 return reject("Unknown station")
func dispatch_sale(quantity:int,actor_world:Vector3)->Dictionary:
 # Intended for actual merchant UI at dispatch; never sells raw field/carried
 # stock. Runtime currently accepts merchant transaction only at this station.
 if role!="dispatch" or not nearby(actor_world):return {"ok":false,"reason":"Reach dispatch before merchant sale"}
 if quantity<=0 or ledger().stock("farm","maize_grain")<quantity:return {"ok":false,"reason":"Dispatch grain unavailable"}
 return ledger().sell(tx("sale"),"farm","shop","maize_grain",quantity)
