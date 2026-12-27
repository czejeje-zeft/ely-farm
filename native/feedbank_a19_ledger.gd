extends RefCounted
class_name FeedBankA19Ledger
## Integer-kilogram state for separately identified feed compartments.
## Transfers are atomic, capacity- and commodity-checked; no fabricated mass.
signal changed
var stores:Dictionary={}
var last_error:String=""
func add(id:String,commodity:String,capacity:int,initial:int=0)->bool:
 if id.is_empty() or commodity.is_empty() or stores.has(id) or capacity<=0 or initial<0 or initial>capacity:return false
 stores[id]={"kind":commodity,"capacity":capacity,"mass":initial};return true
func mass(id:String)->int:return int(stores[id].mass) if stores.has(id) else 0
func capacity(id:String)->int:return int(stores[id].capacity) if stores.has(id) else 0
func transfer(from_id:String,to_id:String,kg:int)->bool:
 last_error=""
 if kg<=0 or from_id==to_id or not stores.has(from_id) or not stores.has(to_id):last_error="Invalid transfer";return false
 var a:Dictionary=stores[from_id];var b:Dictionary=stores[to_id]
 if a.kind!=b.kind:last_error="Commodity mismatch";return false
 if int(a.mass)<kg:last_error="Insufficient stock";return false
 if int(b.mass)+kg>int(b.capacity):last_error="Destination full";return false
 a.mass=int(a.mass)-kg;b.mass=int(b.mass)+kg;changed.emit();return true
func totals()->Dictionary:
 var t:Dictionary={}
 for r in stores.values():t[r.kind]=int(t.get(r.kind,0))+int(r.mass)
 return t
func state()->Dictionary:
 var masses:Dictionary={}
 for id in stores:masses[id]=int(stores[id].mass)
 return {"version":1,"masses":masses,"totals":totals()}
func restore(data:Dictionary)->bool:
 if data.get("version")!=1 or not data.get("masses") is Dictionary or not data.get("totals") is Dictionary:return false
 var incoming:Dictionary=data.masses
 if incoming.size()!=stores.size():return false
 var sums:Dictionary={}
 for id in stores:
  if not incoming.has(id):return false
  var v:Variant=incoming[id]
  if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(v)) or float(v)!=roundf(float(v)) or v<0 or v>stores[id].capacity:return false
  var kind:String=stores[id].kind;sums[kind]=int(sums.get(kind,0))+int(v)
 # This candidate is a closed transfer system: a restored save cannot invent stock.
 if sums!=totals() or sums.size()!=data.totals.size():return false
 for kind in sums:
  var reported:Variant=data.totals.get(kind)
  if typeof(reported) not in [TYPE_INT,TYPE_FLOAT] or float(reported)!=float(sums[kind]):return false
 for id in stores:stores[id].mass=int(incoming[id])
 changed.emit();return true
func save(path:String)->bool:
 var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if f==null:return false
 f.store_string(JSON.stringify(state()));f.flush();f.close();return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK
func load_saved(path:String)->bool:
 if not FileAccess.file_exists(path):return false
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path));return d is Dictionary and restore(d)
static func sample()->FeedBankA19Ledger:
 # Explicit simulation starter, not actual harvest/animal ration calculation.
 var led:=FeedBankA19Ledger.new()
 for kind in ["rice","maize"]:
  assert(led.add("receive-"+kind,kind,2000,1000));assert(led.add("out-"+kind,kind,1000,0))
 for i in range(3):
  assert(led.add("rice-%d"%(i+1),"rice",20000,[12500,18000,8000][i]));assert(led.add("maize-%d"%(i+1),"maize",20000,[16000,10000,7000][i]))
 assert(led.add("hay-bank","dry_straw",24000,18000))
 for i in range(9):assert(led.add("silage-%d"%(i+1),"wet_silage",11000,7000 if i<6 else 0))
 return led
