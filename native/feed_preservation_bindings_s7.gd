extends Node3D
class_name FeedPreservationBindingsS7
## Nine actual source bunker paths, all sixteen measured storage readouts.
## Existing crop seed/dispatch/feed receiving and dairy ration ports retained.
const GrainPort=preload("res://feed_preservation_grain_port_s7d.gd")
const HayPort=preload("res://feed_preservation_hay_port_s7c.gd")
const Port=preload("res://feed_preservation_bunker_port_s7.gd")
const Sim=preload("res://sim_feed_preservation_s7.gd")
var sim:Sim
var grain:FeedBankA19Builder
var forage:ForageA20Builder
var bunker:ForageA20Bunker
var active_bunkers:Dictionary={}
var hay_port:HayPort
var grain_ports:Dictionary={}
var grain_source_proof:Array=[]
var ports:Dictionary={}
var source_proof:Array=[]
var labels:Dictionary={}
var last_revision:int=-1
var last_minute:int=-1
func install(g:FeedBankA19Builder,f:ForageA20Builder,p:EstatePlayer,processor:Sim,guard:Callable)->bool:
 grain=g;forage=f;sim=processor;bunker=f.bunkers["silage-1"]
 if not is_instance_valid(bunker) or f.bunkers.size()!=9:return false
 for n in range(1,10):
  var destination:String="silage-"+str(n);var selected:ForageA20Bunker=f.bunkers.get(destination)
  if not is_instance_valid(selected):return false
  active_bunkers[destination]=selected
  for role in ["in","seal","out"]:
   var old:ForageA20Port=selected.ports[role];var port=Port.new();port.name="CanonicalPreservationSilage"+str(n)+"_"+role
   if not port.setup(old,role,sim,p,guard):return false
   var before:Transform3D=port.original_transform;var id:int=port.body.get_instance_id();port.position=old.global_position;add_child(port);port.global_transform=old.global_transform;port.body.global_transform=before
   assert(port.body.get_parent()==port and port.body.get_instance_id()==id and port.body.global_transform.is_equal_approx(before))
   var key:String=role if n==1 else destination+":"+role
   ports[key]=port;source_proof.append({"role":role,"destination":destination,"body_id":id,"source_transform":str(before),"source_path":str(old.get_path())});port.refresh()
 # Source hay-in and hay-out are existing canonical crop/ration controls.
 # New explicit dry-hay control adjacent to original hay-in, not a rebind.
 var hay_source:ForageA20Port=f.ports.get("hay-in")
 if not is_instance_valid(hay_source):return false
 hay_port=HayPort.new();hay_port.name="CanonicalDryHayProcessorS7C"
 if not hay_port.setup(hay_source,sim,p,guard):return false
 var source_transform:Transform3D=hay_source.global_transform
 add_child(hay_port);hay_port.global_transform=source_transform*Transform3D(Basis.IDENTITY,HayPort.OFFSET)
 if not hay_source.global_transform.is_equal_approx(source_transform):return false
 # Actual retired maize-1 source controls, distinct from maize-2 seed and
 # dispatch. Reuse existing colliders at exact original world transforms.
 for role in ["in","out"]:
  var old:FeedBankA19Port=g.ports.get("maize-1-"+role);var port=GrainPort.new();port.name="CanonicalMaizeDry1_"+role
  if not port.setup(old,role,sim,p,guard):return false
  var before:Transform3D=port.original_transform;var body_id:int=port.body.get_instance_id();port.position=old.global_position;add_child(port);port.global_transform=old.global_transform;port.body.global_transform=before
  assert(port.body.get_parent()==port and port.body.get_instance_id()==body_id and port.body.global_transform.is_equal_approx(before))
  grain_ports[role]=port;grain_source_proof.append({"role":role,"destination":Sim.GRAIN_BANK,"body_id":body_id,"source_transform":str(before),"source_path":str(old.get_path())});port.refresh()
 # Real bin heading labels, never the retired fake 20t value.
 for type in ["rice","maize"]:
  for n in range(1,4):
   var id:String=type+"-"+str(n);var gauge:Node3D=grain.gauges[id]
   for l in gauge.get_parent().find_children("*","Label3D",true,false):
    if l.text.begins_with(id.to_upper()+"  /"):
     labels["grain-"+id]=l;break
 labels["dry-bale-bank"]=forage.hay_label
 for id in forage.bunkers:labels[id]=forage.bunkers[id].label
 if labels.size()!=16:return false
 refresh();return true
func stats_text(id:String)->String:
 var s:Dictionary=sim.goods.stats(id)
 return "%s | %.2f/%.2f m3\n%.2f kg wet / %.2f kg DM"%[id.to_upper(),float(s.volume_ul)/1e9,float(s.capacity_ul)/1e9,float(s.mass_mg)/1e6,sum_dm(s.known_dry_g)/1000.]
func sum_dm(d:Dictionary)->float:
 var n:float=0.
 for v in d.values():n+=float(v)
 return n
func refresh()->void:
 last_revision=sim.goods.transactions.size();last_minute=floori(float(sim.clock.game_ms)/60000.)
 for id in labels:
  var l:Label3D=labels[id]
  l.text=stats_text(id)+("\nSOURCE PORT PENDING" if not active_bunkers.has(id) and not id in [Sim.HAY_BANK,Sim.GRAIN_BANK] else "")
 for destination in active_bunkers:
  refresh_bunker(destination,active_bunkers[destination])
 refresh_hay()
 refresh_grain()
func refresh_grain()->void:
 var tx:String=sim.active_tx(Sim.GRAIN_BANK);var status:String="DRY MAIZE / INGREDIENT ONLY"
 if not tx.is_empty():
  var j:Dictionary=sim.jobs[tx];var left:float=maxf(0.,float(int(j.due_ms)-sim.clock.game_ms)/86400000.)
  status="PROCESS %.2f kg / %.2f d"%[float(j.qty)/1000.,left] if left>0. else "DRYING COMPLETE / STORE"
 labels[Sim.GRAIN_BANK].text=stats_text(Sim.GRAIN_BANK)+"\n"+status
 for port in grain_ports.values():port.refresh()
func refresh_hay()->void:
 if not is_instance_valid(hay_port):return
 var tx:String=sim.active_tx(Sim.HAY_BANK);var status:String="DRY HAY / INGREDIENT ONLY"
 if not tx.is_empty():
  var j:Dictionary=sim.jobs[tx];var left:float=maxf(0.,float(int(j.due_ms)-sim.clock.game_ms)/86400000.)
  status="PROCESS %.2f kg / %.2f d"%[float(j.qty)/1000.,left] if left>0. else "DRYING COMPLETE / STORE"
 labels[Sim.HAY_BANK].text=stats_text(Sim.HAY_BANK)+"\n"+status
 hay_port.refresh()
func refresh_bunker(destination:String,selected:ForageA20Bunker)->void:
 var status:String="EMPTY / LOAD"
 var active:Dictionary={};var fraction:float=0.;var covered:bool=false
 var tx:String=sim.active_tx(destination)
 if not tx.is_empty():
  active=sim.jobs[tx]
  fraction=float(int(active.qty)*int(sim.goods.catalog[Sim.ITEM].volume_ul))/float(sim.goods.zones[destination].capacity_ul)
  covered=active.phase=="curing"
  if covered:fraction=float(int(active.out_qty)*int(sim.goods.catalog[Sim.FORM_ID+":"+Sim.ITEM].volume_ul))/float(sim.goods.zones[destination].capacity_ul)
  status="LOADED %.2f kg / SEAL"%[float(active.qty)/1000.]
  if covered:
   var left:float=maxf(0.,float(int(active.due_ms)-sim.clock.game_ms)/86400000.)
   status="SEALED / %.2f d REMAIN"%left if left>0. else "CURED / CHECK"
 else:
  var stats:Dictionary=sim.goods.stats(destination);fraction=float(stats.volume_ul)/float(stats.capacity_ul);covered=fraction>0.
  if covered:status="CURED / INGREDIENT ONLY"
 labels[destination].text=stats_text(destination)+"\n"+status
 var scale:float=pow(clampf(fraction,0.,1.),1./3.)
 selected.pile.visible=fraction>0. and not covered;selected.pile.scale=Vector3.ONE*maxf(.001,scale)
 selected.tarp.visible=fraction>0. and covered;selected.tarp.scale=Vector3.ONE*maxf(.001,scale);selected.tarp.position=Vector3(0,.16,0)
 selected.tires.visible=fraction>.25 and covered
 var sh:=selected.mass_collision.shape as BoxShape3D
 sh.size=Vector3(4.65,.79,3.53)*maxf(.001,scale);selected.mass_collision.position=Vector3(0,.16+sh.size.y*.5,0);selected.mass_collision.set_deferred("disabled",fraction<=0.)
func _process(_dt:float)->void:
 if is_instance_valid(bunker) and (last_revision!=sim.goods.transactions.size() or last_minute!=floori(float(sim.clock.game_ms)/60000.)):refresh()
func proof()->Dictionary:
 return {"physical_source_controls":source_proof.duplicate(true),"canonical_readout_labels":labels.size(),"actual_bunker_source":"silage-1","actual_bunker_sources":active_bunkers.keys(),"other_storage_ports_pending":5,"grain_physical_source_controls":grain_source_proof.duplicate(true),"total_reused_source_controls":source_proof.size()+grain_source_proof.size(),"source_hay_bank":hay_port.proof(),"additional_physical_hay_controls":1,"canonical_volume_scaled_pile":true,"legacy_bunker_ledger_not_used":true}

