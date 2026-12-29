extends RefCounted
class_name RiceSwathProofS11
## Save consistency verification for source-backed physical authority log.
## Tick position Y is field-local above verified ground (historical fixtures used ground=0).
## The exact legacy Y tolerance and XZ cutter/coverage checks remain unchanged.
const SOURCE_SHA="829f37c442d66de2b8ccee8af3864e4597e920141636f81b194b5d21bdf889a8"
const MACHINE_SHA="7fb5e84f802dddf2f7b4917384b2857a4fb531c80cfbe0e8ed112c997d043515"
const PLAN_SHA="e5947d4948a4ebfdcd5f22c506683b715099b477a232e482429d4661f4733f7a"
const FIELD=Rect2(-153.,-74.,6.,4.)
const CAPACITY=2200.
const AREA=24.
const TANK="combine-a115-rice-grain-tank"
const STRAW="field-rice-a115-50-53-straw"
const CAB_MIN=Vector3(-1.786439565,-.049265862,-5.720000267)
const CAB_MAX=Vector3(1.816866625,4.139920825,2.339999914)
const HEADER_MIN=Vector3(-3.87,.185048627,.560193686)
const HEADER_MAX=Vector3(3.87,2.281418762,5.509806068)
const CUT_CENTER=Vector2(.0021258544,4.6798708616)
const CUT_SIZE=Vector2(7.5458324025,.1809393686)
static func exact_tiles()->Array:
 var a:Array=[]
 for i in range(40):
  var z:float=-74.+i*.1
  a.append(PackedVector2Array([Vector2(-153.,z),Vector2(-147.,z),Vector2(-147.,z+.1),Vector2(-153.,z+.1)]))
 return a
static func point_in(poly:PackedVector2Array,tile:PackedVector2Array)->bool:
 for v in tile:
  if not Geometry2D.is_point_in_polygon(v,poly):return false
 return true
static func check_proof(proof:Dictionary,uid:String,clock_ms:int)->bool:
 if proof.get("source_sha")!=SOURCE_SHA or proof.get("plan_sha")!=PLAN_SHA or proof.get("machine_sha")!=MACHINE_SHA or proof.get("cycle_uid")!=uid or int(proof.get("tile_count",-1))!=40 or float(proof.get("area_m2",-1.))!=AREA or float(proof.get("capacity_m2_game_h",-1.))!=CAPACITY:return false
 if not proof.get("ticks") is Array or proof.ticks.is_empty() or proof.ticks.size()>2000:return false
 var tiles:=exact_tiles();var got:Dictionary={};var last:int=-1;var last_frame:int=-1;var last_pos:=Vector3.INF;var total:int=0;var distance:float=0.
 for tick in proof.ticks:
  if not tick is Dictionary or not tick.get("pos") is Array or tick.pos.size()!=3 or not tick.get("foot") is Array or tick.foot.size()!=4 or not tick.get("new_tiles") is Array:return false
  var start:int=int(tick.get("from_ms",-1));var finish:int=int(tick.get("to_ms",-1));var dt:float=float(tick.get("dt",-1.));var forward:float=float(tick.get("distance_m",-1.))
  if start<0 or finish<=start or finish>clock_ms or start<last or not is_finite(dt) or dt<=0. or dt>.1 or absf(float(finish-start)-dt*10000.)>1.1 or not is_finite(forward) or forward<=.001 or forward/dt>1.52:return false
  var pos:=Vector3(float(tick.pos[0]),float(tick.pos[1]),float(tick.pos[2]))
  var frame:int=int(tick.get("physics_frame",-1))
  if frame<=last_frame:return false
  if last>=0:
   if pos.z<=last_pos.z:return false
   if start==last and frame==last_frame+1 and absf((pos.z-last_pos.z)-forward)>.005:return false
  last_frame=frame;last_pos=pos
  if not pos.is_finite() or absf(pos.x+150.)>.005 or absf(pos.y-.05)>.015 or pos.z<-84.001 or pos.z>-67.509:return false
  # Source controller fixed orientation and coupled actual blade local extent.
  var center:=Vector2(pos.x,pos.z)+CUT_CENTER
  var half:=CUT_SIZE*.5;var expected:=PackedVector2Array([center+Vector2(-half.x,-half.y),center+Vector2(half.x,-half.y),center+half,center+Vector2(-half.x,half.y)])
  var poly:=PackedVector2Array()
  for i in range(4):
   var pair=tick.foot[i]
   if not pair is Array or pair.size()!=2:return false
   var p:=Vector2(float(pair[0]),float(pair[1]))
   if not p.is_finite() or p.distance_to(expected[i])>.005:return false
   poly.append(p)
  var inter:=false
  for q in Geometry2D.intersect_polygons(PackedVector2Array([FIELD.position,Vector2(FIELD.end.x,FIELD.position.y),FIELD.end,Vector2(FIELD.position.x,FIELD.end.y)]),poly):
   if absf(Geometry2D.triangulate_polygon(q).size())>0:inter=true;break
  if not inter:return false
  var newly:Array=[]
  for i in range(tiles.size()):
   if not got.has(i) and point_in(poly,tiles[i]):newly.append(i);got[i]=true
  var claimed:Array=[];for ix in tick.new_tiles:claimed.append(int(ix))
  if claimed!=newly:return false
  total+=finish-start;distance+=forward;last=finish
 if got.size()!=40 or total!=int(proof.get("work_game_ms",-1)) or absf(distance-float(proof.get("distance_m",-99)))>.001 or float(total)/3600000.*CAPACITY+.00001<AREA:return false
 return true
static func verify_saved(director,registry)->bool:
 for ev in director.events.values():
  if ev.get("kind")!="harvest":continue
  var d:Dictionary=ev.get("details",{});var crop:Dictionary=d.get("crop_receipt",{})
  if crop.get("method")!="combine":continue
  var uid:String=str(crop.get("plot_id",""));var owned:=false
  for c in registry.cycles(registry.RICE):
   if c.cycle_uid==uid:owned=true;break
  # Unrelated other machine source routes are not yet authorized in this candidate.
  if not owned or crop.get("crop_id")!="rice_inpari32" or not check_proof(d.get("machine_authority",{}),uid,director.climate.clock.game_ms):return false
  if director.crops.receipts.get(crop.get("event_id",""),{})!=crop:return false
  var g:Dictionary=director.goods.transactions.get(str(ev.event_id)+":grain",{})
  var s:Dictionary=director.goods.transactions.get(str(ev.event_id)+":straw",{})
  if g!=d.get("storage_receipt") or s!=d.get("field_residue_receipt") or g.get("details",{}).get("zone")!=TANK or s.get("details",{}).get("zone")!=STRAW:return false
  var dry:int=0;var loss:int=0;var grain:Array=[];var straw:Array=[]
  for lot in crop.lots:
   dry+=int(lot.dry_g)
   match lot.item_id:
    "harvest_loss":loss+=int(lot.dry_g)
    "rice_grain":grain.append(lot)
    "rice_straw":straw.append(lot)
    _:return false
  if g.get("kind")!="produce_bundle" or s.get("kind")!="produce_bundle" or grain.is_empty() or straw.is_empty():return false
  if g.details.get("harvest_lots")!=grain or s.details.get("harvest_lots")!=straw or g.details.get("source")!="crop:"+str(crop.event_id) or s.details.get("source")!="crop:"+str(crop.event_id):return false
  if dry!=int(d.get("total_dry_g",-1)) or loss!=int(d.get("loss_dry_g",-1)):return false
 return true
