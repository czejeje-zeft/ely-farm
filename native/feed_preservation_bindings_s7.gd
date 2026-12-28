extends Node3D
class_name FeedPreservationBindingsS7
## One actual source bunker path, all sixteen measured storage readouts.
## Existing crop seed/dispatch/feed receiving and dairy ration ports retained.
const Port=preload("res://feed_preservation_bunker_port_s7.gd")
const Sim=preload("res://sim_feed_preservation_s7.gd")
var sim:Sim
var grain:FeedBankA19Builder
var forage:ForageA20Builder
var bunker:ForageA20Bunker
var ports:Dictionary={}
var source_proof:Array=[]
var labels:Dictionary={}
var last_revision:int=-1
var last_minute:int=-1
func install(g:FeedBankA19Builder,f:ForageA20Builder,p:EstatePlayer,processor:Sim,guard:Callable)->bool:
 grain=g;forage=f;sim=processor;bunker=f.bunkers["silage-1"]
 if not is_instance_valid(bunker) or f.bunkers.size()!=9:return false
 for role in ["in","seal","out"]:
  var old:ForageA20Port=bunker.ports[role];var port=Port.new();port.name="CanonicalPreservationSilage1_"+role
  if not port.setup(old,role,sim,p,guard):return false
  var before:Transform3D=port.original_transform;var id:int=port.body.get_instance_id();port.position=old.global_position;add_child(port);port.global_transform=old.global_transform;port.body.global_transform=before
  assert(port.body.get_parent()==port and port.body.get_instance_id()==id and port.body.global_transform.is_equal_approx(before))
  ports[role]=port;source_proof.append({"role":role,"body_id":id,"source_transform":str(before),"source_path":str(old.get_path())});port.refresh()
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
  l.text=stats_text(id)+("\nSOURCE PORT PENDING" if id!="silage-1" else "")
 var status:String="EMPTY / LOAD"
 var active:Dictionary={};var fraction:float=0.;var covered:bool=false
 if not sim.jobs.is_empty():
  active=sim.jobs.values()[0];fraction=float(int(active.qty)*int(sim.goods.catalog[Sim.FORM_ID+":"+Sim.ITEM].volume_ul))/float(sim.goods.zones[Sim.BIN].capacity_ul)
  covered=active.phase=="curing"
  status="LOADED %.2f kg / SEAL"%[float(active.qty)/1000.]
  if covered:
   var left:float=maxf(0.,float(int(active.due_ms)-sim.clock.game_ms)/86400000.)
   status="SEALED / %.2f d REMAIN"%left if left>0. else "CURED / CHECK"
 else:
  var s:Dictionary=sim.goods.stats(Sim.BIN);fraction=float(s.volume_ul)/float(s.capacity_ul);covered=fraction>0.
  if covered:status="CURED / INGREDIENT ONLY"
 labels[Sim.BIN].text=stats_text(Sim.BIN)+"\n"+status
 # Actual source pile/tarp shape, scaled uniformly by occupied volume;
 # avoids showing a 10kg batch as a full-width 11t bunker. No extra asset.
 var scale:float=pow(clampf(fraction,0.,1.),1./3.)
 bunker.pile.visible=fraction>0. and not covered;bunker.pile.scale=Vector3.ONE*maxf(.001,scale)
 bunker.tarp.visible=fraction>0. and covered;bunker.tarp.scale=Vector3.ONE*maxf(.001,scale);bunker.tarp.position=Vector3(0,.16,0)
 bunker.tires.visible=fraction>.25 and covered
 var sh:=bunker.mass_collision.shape as BoxShape3D
 sh.size=Vector3(4.65,.79,3.53)*maxf(.001,scale);bunker.mass_collision.position=Vector3(0,.16+sh.size.y*.5,0);bunker.mass_collision.set_deferred("disabled",fraction<=0.)
func _process(_dt:float)->void:
 if is_instance_valid(bunker) and (last_revision!=sim.goods.transactions.size() or last_minute!=floori(float(sim.clock.game_ms)/60000.)):refresh()
func proof()->Dictionary:
 return {"physical_source_controls":source_proof.duplicate(true),"canonical_readout_labels":labels.size(),"actual_bunker_source":"silage-1","other_storage_ports_pending":15,"canonical_volume_scaled_pile":true,"legacy_bunker_ledger_not_used":true}
