extends RefCounted
class_name RiceSplitPortS11
## Only an exact authenticated swath authority can submit a registered rice
## cycle transaction into the one existing canonical S7D ledger.
const Proof=preload("res://rice_swath_proof_s11.gd")
var canonical
var registry
var authority_ref:WeakRef
var pending_proof:Dictionary={}
var goods:
 get:return canonical.goods
var crops:
 get:return canonical.crops
var last_game_ms:int:
 get:return canonical.last_game_ms
func configure(runtime,authority)->bool:
 if runtime==null or not runtime.ready or runtime.registry==null or not runtime.director.goods.zones.get(Proof.TANK,{}).get("private_station",false) or not runtime.director.goods.zones.has(Proof.STRAW):return false
 canonical=runtime.director;registry=runtime.registry;authority_ref=weakref(authority);return true
func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func harvest(tx:String,uid:String,method:String,work_seconds:float,capacity:float,destination:String,reserve_seed:bool)->Dictionary:
 var authority=authority_ref.get_ref() if authority_ref!=null else null
 if authority==null or not authority.in_finish or pending_proof.is_empty() or canonical==null or method!="combine" or reserve_seed or destination!=Proof.TANK or tx.is_empty() or canonical.events.has(tx):return fail("no authenticated source swath")
 if registry.active(registry.RICE)!=uid or not crops.plots.has(uid) or crops.plots[uid].crop!="rice_inpari32" or absf(float(crops.plots[uid].area)-Proof.AREA)>.00001:return fail("only exact active rice cycle")
 if capacity!=Proof.CAPACITY or absf(work_seconds*1000.-float(pending_proof.get("work_game_ms",-1)))>.001 or not Proof.check_proof(pending_proof,uid,canonical.climate.clock.game_ms):return fail("source work proof rejected")
 var old_crop:Dictionary=crops.state();var old_goods:Dictionary=goods.state()
 var h:Dictionary=crops.harvest(uid,tx+":crop",method,work_seconds,capacity,false)
 if not h.ok:return h
 var grain:Array=[];var straw:Array=[];var total:int=0;var loss:int=0
 for lot in h.lots:
  total+=int(lot.dry_g)
  match lot.item_id:
   "rice_grain":grain.append(lot)
   "rice_straw":straw.append(lot)
   "harvest_loss":loss+=int(lot.dry_g)
   _:
    assert(crops.restore(old_crop));return fail("unexpected output")
 if grain.is_empty() or straw.is_empty():
  assert(crops.restore(old_crop));return fail("missing biological output")
 var g:Dictionary=goods.produce_bundle(tx+":grain",Proof.TANK,grain,canonical.climate.clock.local_unix(),"crop:"+str(h.event_id))
 var s:Dictionary={}
 if g.ok:s=goods.produce_bundle(tx+":straw",Proof.STRAW,straw,canonical.climate.clock.local_unix(),"crop:"+str(h.event_id))
 if not g.ok or not s.get("ok",false):
  assert(crops.restore(old_crop) and goods.restore(old_goods));return fail("both grain/straw storage and crop rolled back")
 return canonical._public_event(tx,"harvest",{"crop_receipt":h,"storage_receipt":g,"field_residue_receipt":s,"destination":Proof.TANK,"residue_destination":Proof.STRAW,"total_dry_g":total,"loss_dry_g":loss,"machine_authority":pending_proof.duplicate(true)})
