extends Node3D
class_name LivestockWorldBindingsS5
## A100 candidate integration, no changes to animal source meshes/rigs/movement.
const Port=preload("res://livestock_world_port_s5.gd")
const NestAnchors=preload("res://poultry_nest_anchors_s23.gd")
var collection_guard:Callable
var poultry_nest_receipts:Dictionary={}
var manager:AnimalA21Manager
var sim
var actor:EstatePlayer
var ports:Dictionary={}
var milk_ports:Dictionary={}
var source_bodies:Array=[]
var source_identity_count:int=0
func install(geometry:EstateGeometryA42,shared_herd,player:EstatePlayer,ration_source:EstateInteractable,guard:Callable=Callable())->bool:
 collection_guard=guard;sim=shared_herd;actor=player;manager=geometry.animals
 if not is_instance_valid(manager) or manager.agents.size()!=206:return false
 for a in manager.agents:
  if not sim.animals.has(a.id) or sim.animals[a.id].species!=a.species:return false
 source_identity_count=manager.agents.size()
 for key in geometry.feeders:
  if not rebind(geometry.feeders[key],"feed",str(key)):return false
 if not rebind(geometry.water_station,"water"):return false
 if is_instance_valid(ration_source):
  if ration_source is ForageA20Port and ration_source.system.changed.is_connected(ration_source.refresh):ration_source.system.changed.disconnect(ration_source.refresh)
  if not rebind(ration_source,"ration","cow"):return false
 # R5 A46 built physical poultry nest boards in all four shelters.
 # Derive the same middle-box face and reject instead of inventing a target
 # if any of its original source boxes are missing.
 if not geometry is EstateGeometryA46:return false
 var exact_geometry:=geometry as EstateGeometryA46
 for sp in NestAnchors.SHELTERS:
  var spec:Array=NestAnchors.SHELTERS[sp]
  var pen:Node3D=exact_geometry.pens.get(spec[4])
  if not is_instance_valid(pen):return false
  var center:=pen.to_local(geometry.v(float(spec[0])+float(spec[2])*.5,float(spec[1])+float(spec[3])*.5,.04))
  var proof:Dictionary=NestAnchors.verified(pen,sp,center)
  if proof.is_empty():return false
  var nest=Port.new();nest.name="ActualPoultryNest_"+sp;nest.setup(sim,actor,"nest",sp);nest.bind_collection_guard(collection_guard)
  nest.position=to_local(pen.to_global(proof.target_local));nest.custom_size=proof.target_size;add_child(nest)
  poultry_nest_receipts[sp]={"source_nest_index":proof.source_nest_index,"source_box_count":proof.source_box_count,"rendered_multimesh_verified":proof.rendered_multimesh_verified,"position":str(nest.global_position)}
  ports["nest" if sp=="hen" else "nest-"+sp]=nest
 # Candidate holding at cow service side, not cooler claim. Actual source
 # crate, one canonical output holding zone (no duplicated distant store).
 var holding=Port.new();holding.name="LivestockHolding";holding.setup(sim,actor,"holding");holding.bind_collection_guard(collection_guard);holding.position=geometry.v(173.6,188.6,.05);add_child(holding);ports["holding"]=holding
 sync_visual_inspection()
 return source_bodies.size()==8 if is_instance_valid(ration_source) else source_bodies.size()==7
func rebind(old:EstateInteractable,role:String,species:String="")->bool:
 var n=Port.new();n.name="CanonicalLivestock_"+role+"_"+species;n.setup(sim,actor,role,species);n.position=old.global_position
 if not n.use_source(old):return false
 var body:PhysicsBody3D=n.body;var before:Transform3D=body.global_transform
 add_child(n);n.global_transform=old.global_transform;body.global_transform=before
 assert(body.get_parent()==n and body.global_transform.is_equal_approx(before))
 source_bodies.append({"role":role,"species":species,"old_path":str(old.get_path()),"body_id":body.get_instance_id(),"transform":str(before)})
 ports[species if role=="feed" else role]=n
 return true
func sync_visual_inspection()->void:
 # Old A21 inspectors still reference their old display dictionary. Mirror
 # canonical welfare only (not old economic counters); root must retire A42
 # tick by last_feed_hour=-1 before consuming actual S5 receipts.
 for id in sim.animals:
  var actual:Dictionary=sim.animals[id];var visual:Dictionary=manager.herd.animals[id]
  visual.hunger=actual.hunger;visual.thirst=actual.thirst;visual.health=actual.healthy
func bind_near_cow_collectors()->void:
 for id in milk_ports.keys():
  if not is_instance_valid(milk_ports[id]):milk_ports.erase(id)
 for id in manager.visual_nodes:
  if not sim.animals.has(id) or sim.animals[id].species!="cow":continue
  var node:Node3D=manager.visual_nodes[id].node
  if milk_ports.has(id) and is_instance_valid(milk_ports[id]) and milk_ports[id].get_parent()==node:continue
  for old in node.find_children("*","AnimalA21Inspect",true,false):
   if old.identity!=id:continue
   var p=Port.new();p.name="ActualCowMilk_"+id;p.setup(sim,actor,"milk","cow",id);p.bind_collection_guard(collection_guard);p.position=old.position
   if not p.use_source(old):p.free();continue
   var source_body:PhysicsBody3D=p.body;var before:Transform3D=source_body.global_transform
   node.add_child(p);p.global_transform=old.global_transform;source_body.global_transform=before
   assert(source_body.get_parent()==p and source_body.global_transform.is_equal_approx(before))
   milk_ports[id]=p;break
func _process(_dt:float)->void:
 if is_instance_valid(manager):bind_near_cow_collectors()
func consume_receipt(receipt:Dictionary,hours:Dictionary)->Dictionary:
 var r:Dictionary=sim.process_receipt(receipt,hours)
 if r.ok:sync_visual_inspection()
 return r
func proof()->Dictionary:
 return {"exact_source_identities":source_identity_count,"source_bodies_reused":source_bodies,"near_cow_collectors":milk_ports.size(),"new_nest_and_holding_targets":5,"poultry_nest_source_proofs":poultry_nest_receipts.duplicate(true),"legacy_welfare_mirror_only":true}
