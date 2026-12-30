extends EstateInteractable
class_name LivestockWorldPortS5
## Candidate physical transport/collection; all quantities live in S4 ledger.
const Schema=preload("res://sim_livestock_schema_s5.gd")
const CARRIED="house-carried"
const REACH=3.8
const BUCKET_ML=8000 # game container bound; actual tool capacity unmeasured
var sim
var player:EstatePlayer
var role:String
var species:String=""
var identity:String=""
var source:EstateInteractable
var body:PhysicsBody3D
var source_label:Label3D
var custom_size:=Vector3(.24,.20,.05)
var last_result:Dictionary={}
var interaction_calls:int=0
var last_revision:int=-1
var source_transform:Transform3D
var crate_bounds:AABB
var collection_guard:Callable
const EGG_CONTAINER_COUNT:int=12
func setup(herd,actor:EstatePlayer,which:String,sp:String="",id:String="")->void:
 sim=herd;player=actor;role=which;species="hen" if which=="nest" and sp.is_empty() else sp;identity=id
func use_source(old:EstateInteractable)->bool:
 source=old
 for n in old.get_children():
  if n is PhysicsBody3D and n.is_in_group("estate_interactable"):body=n;break
 if not is_instance_valid(body):
  for n in old.get_children():
   if n is PhysicsBody3D:body=n;break
 if not is_instance_valid(body):return false
 for n in old.find_children("*","Label3D",true,false):source_label=n;break
 source_transform=body.global_transform;return true
func _ready()->void:
 if is_instance_valid(body):
  body.reparent(self,true);body.collision_layer=1;body.add_to_group("estate_interactable")
  assert(body.global_transform.is_equal_approx(source_transform))
 else:
  body=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
  var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=custom_size;col.shape=shape;body.add_child(col)
  if role=="holding":
   var p:=load("res://assets/generated/workshop-a17/models/plastic_crate_01.glb") as PackedScene
   assert(p);var obj:=p.instantiate() as Node3D;add_child(obj)
   var first:bool=true
   for node:MeshInstance3D in obj.find_children("*","MeshInstance3D",true,false):
    var box:AABB=global_transform.affine_inverse()*node.global_transform*node.get_aabb();crate_bounds=box if first else crate_bounds.merge(box);first=false
   if not first:
    obj.position-=Vector3(crate_bounds.get_center().x,crate_bounds.position.y,crate_bounds.get_center().z)
    shape.size=Vector3(maxf(.15,crate_bounds.size.x),maxf(.15,crate_bounds.size.y),maxf(.15,crate_bounds.size.z));col.position.y=shape.size.y*.5
  if role=="nest" or role=="holding":
   source_label=Label3D.new();source_label.font_size=36;source_label.pixel_size=.003;source_label.position=Vector3(0,.65 if role=="holding" else .18,.04);source_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(source_label)
 refresh_label()
func _process(_dt:float)->void:
 if not is_instance_valid(source_label):return
 var rev:int=sim.goods.transactions.size()
 if rev!=last_revision:refresh_label()
func refresh_label()->void:
 if not is_instance_valid(source_label):return
 last_revision=sim.goods.transactions.size()
 match role:
  "feed":source_label.text=species.to_upper()+"\nCANONICAL FEED/WATER"
  "water":source_label.text="POTABLE WATER\n%.1f L"%(float(sim.goods.stock(Schema.WATER_ZONE,Schema.WATER_ITEM))/1000.)
  "ration":source_label.text="RATION DISPATCH\n"+species.capitalize()
  "nest":source_label.text=species.to_upper()+" NESTS\nCOLLECTION"
  "holding":source_label.text="LIVESTOCK HOLDING\nRAW MILK / SPECIES EGGS"
func bind_collection_guard(guard:Callable)->void:collection_guard=guard
func collection_allowed()->bool:
 return collection_guard.is_valid() and bool(collection_guard.call())
func carried_egg_count()->int:
 var count:int=0
 for sp in Schema.EGG_PROFILES:count+=sim.goods.stock(CARRIED,Schema.egg_item(sp))
 return count
func carried_product()->String:
 if sim.goods.stock(CARRIED,"milk-raw")>0:return "milk-raw"
 for sp in Schema.EGG_PROFILES:
  var item:String=Schema.egg_item(sp)
  if sim.goods.stock(CARRIED,item)>0:return item
 return ""
func near(actor_world:Vector3)->bool:
 return is_instance_valid(player) and actor_world.distance_to(global_position)<=REACH and player.global_position.distance_to(global_position)<=REACH
func bucket_equipped()->bool:
 if not is_instance_valid(player) or not player.inventory:return false
 var id:String=player.inventory.equipped
 return not id.is_empty() and player.inventory.items.has(id) and player.inventory.items[id].location=="inventory" and player.inventory.items[id].kind=="wooden_bucket_01"
func fit(item:String,qty:int)->int:
 var s:Dictionary=sim.goods.stats(CARRIED);var d:Dictionary=sim.goods.catalog[item]
 return maxi(0,mini(qty,mini(floori(float(int(s.capacity_mg)-int(s.mass_mg))/maxi(1,int(d.mass_mg))),floori(float(int(s.capacity_ul)-int(s.volume_ul))/maxi(1,int(d.volume_ul))))))
func tx()->String:return "livestock-physical:"+role+":"+species+":"+identity+":"+str(sim.clock.game_ms)+":"+str(sim.goods.transactions.size())
func reject(reason:String)->bool:
 last_message=reason;last_result={"ok":false,"reason":reason};return false
func accept(r:Dictionary)->bool:
 if not r.ok:return reject(str(r.get("reason","interaction rejected")))
 last_result=r;last_message="Actual transfer complete";refresh_label();return true
func prompt()->String:
 if role in ["nest","milk","holding"] and not collection_allowed():return "Livestock collection unavailable"
 match role:
  "feed":
   var item:String=Schema.PROFILES[species].ration
   return "Deliver carried "+species+" ration" if sim.goods.stock(CARRIED,item)>0 else "Deliver carried drinking water to "+species if sim.goods.stock(CARRIED,Schema.WATER_ITEM)>0 else "No carried feed/water for "+species
  "water":return "Fill equipped bucket from actual potable utility"
  "ration":return "Collect "+species+" complete ration"
  "milk":return "Collect raw milk from "+identity if bucket_equipped() and int(sim.animals[identity].milk_pending_ml)>0 else "Inspect "+identity
  "nest":return "Collect available "+species+" eggs - equipped bucket"
  "holding":return "Unload carried milk or eggs to holding"
 return ""
func toggle(actor_world:Vector3)->bool:
 interaction_calls+=1
 if not near(actor_world):return reject("Out of reach")
 if role in ["nest","milk","holding"] and not collection_allowed():return reject("Livestock arrival or interaction guard not satisfied")
 var g=sim.goods
 match role:
  "feed":
   var item:String=Schema.PROFILES[species].ration;var amount:int=g.stock(CARRIED,item)
   if amount>0:return accept(sim.deliver_carried_feed(tx(),species,amount))
   amount=g.stock(CARRIED,Schema.WATER_ITEM)
   if amount>0 and bucket_equipped():return accept(sim.deliver_carried_water(tx(),species,amount))
   return reject("Carry correct verified ration or equip bucket with potable water")
  "water":
   if not bucket_equipped():return reject("Equip actual bucket")
   if not carried_product().is_empty():return reject("Unload livestock products before water")
   var amount:int=fit(Schema.WATER_ITEM,mini(g.stock(Schema.WATER_ZONE,Schema.WATER_ITEM),maxi(0,BUCKET_ML-g.stock(CARRIED,Schema.WATER_ITEM))))
   if amount<=0:return reject("Potable utility empty or bucket/carry full")
   return accept(g.transfer(tx(),Schema.WATER_ZONE,CARRIED,Schema.WATER_ITEM,amount))
  "ration":
   if not Schema.PROFILES.has(species):return reject("Select species first")
   var item:String=Schema.PROFILES[species].ration
   var amount:int=fit(item,g.stock("feedbank",item))
   if amount<=0 or not sim.valid_ration_fifo("feedbank",item,amount):return reject("No qualified complete ration or carry full")
   return accept(g.transfer(tx(),"feedbank",CARRIED,item,amount))
  "milk":
   if not bucket_equipped() or int(sim.animals[identity].milk_pending_ml)<=0:
    var a:Dictionary=sim.animals[identity];last_message="%s | welfare %d | hunger %d | thirst %d"%[identity,a.healthy,a.hunger,a.thirst];last_result={"ok":true,"inspection_only":true};return true
   var cap:int=fit("milk-raw",maxi(0,BUCKET_ML-g.stock(CARRIED,"milk-raw")))
   # No mixing raw milk with drinking water in same physical bucket.
   if g.stock(CARRIED,Schema.WATER_ITEM)>0 or carried_egg_count()>0:return reject("Unload water or eggs before raw milk")
   if cap<=0:return reject("Collection bucket full")
   return accept(sim.collect_bounded(tx(),[identity],"milk-raw",CARRIED,cap))
  "nest":
   if not bucket_equipped():return reject("Equip actual collection container")
   if g.stock(CARRIED,"milk-raw")>0 or g.stock(CARRIED,Schema.WATER_ITEM)>0:return reject("Empty liquid bucket before eggs")
   if not Schema.EGG_PROFILES.has(species):return reject("Invalid poultry nest species")
   var item:String=Schema.egg_item(species);var ids:Array=[]
   for id in sim.animals:
    if sim.animals[id].species==species:ids.append(id)
   var cap:int=fit(item,maxi(0,EGG_CONTAINER_COUNT-carried_egg_count()))
   if cap<=0:return reject("Collection container full")
   return accept(sim.collect_bounded(tx(),ids,item,CARRIED,cap))
  "holding":
   var item:String=carried_product()
   if item.is_empty():return reject("No carried livestock product")
   var amount:int=g.stock(CARRIED,item)
   if amount<=0:return reject("No carried livestock product")
   return accept(g.transfer(tx(),CARRIED,Schema.OUTPUT_ZONE,item,amount))
 return reject("Unknown role")
