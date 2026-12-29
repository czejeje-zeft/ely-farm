extends EstateInteractable
class_name RicePlotInteractionS12
## Actual source plot E/touch interaction; no synthetic seed or passive work.
const Manual=preload("res://rice_manual_source_s11.gd")
var manual:Manual
var runtime
var actor:EstatePlayer
var serial:int=0
var input_body:StaticBody3D
func setup(shared,p:EstatePlayer)->bool:
 runtime=shared;actor=p;manual=Manual.new()
 if not manual.setup(shared,p):return false
 input_body=StaticBody3D.new();input_body.collision_layer=1;input_body.collision_mask=0;add_child(input_body);input_body.add_to_group("estate_interactable")
 var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.65,.85,.65);c.shape=box;c.position.y=.425;input_body.add_child(c)
 return true
func prompt()->String:
 var q:Dictionary=runtime.registry.active_record(runtime.registry.RICE)
 if q.is_empty() or (q.get("ended",false) and runtime.registry.prepared(q.id)):return "Sow rice | 60g carried seed + spade"
 if q.get("ended",false):return "Prepare same source plot | spade"
 var stage:String=runtime.director.crops.stage(q.id)
 return "Rice source plot | "+stage+" | field combine required"
func toggle(caller:Vector3)->bool:
 if not is_instance_valid(actor) or caller.distance_to(actor.global_position)>.1 or not manual.authorized():last_message="Reach source plot with physical spade";return false
 var q:Dictionary=runtime.registry.active_record(runtime.registry.RICE)
 if q.is_empty() or (q.get("ended",false) and runtime.registry.prepared(q.id)):
  var tx:="rice-world-sow:"+str(runtime.climate.clock.game_ms)+":"+str(serial);serial+=1
  var r:Dictionary=manual.sow(tx,"rice_inpari32")
  last_message="Rice sown" if r.ok else str(r.get("reason","Sow rejected"));return r.ok
 if q.get("ended",false):
  if manual.mode:manual.mode=false;last_message="Preparation paused";return true
  if manual.start_prepare():last_message="Preparation started";return true
 last_message="Existing crop; field combine required";return false
