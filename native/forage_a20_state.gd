extends RefCounted
class_name ForageA20State
## Game-only closed-loop mass reconciliation, inventory and sealing state.
signal changed
var ledger:=FeedBankA19Ledger.sample()
var sealed:Dictionary={}
var last_error:String=""
func _init()->void:
 assert(ledger.add("receive-straw","dry_straw",2400,900))
 assert(ledger.add("out-straw","dry_straw",1800,0))
 assert(ledger.add("receive-silage","wet_silage",4000,3000))
 assert(ledger.add("out-silage","wet_silage",2000,0))
 for i in range(9):sealed["silage-%d"%(i+1)]=i<6
 ledger.changed.connect(_ledger_changed)
func _ledger_changed()->void:changed.emit()
func bind_shared(feed:FeedBankA19Ledger)->bool:
 # One estate ledger, not two duplicate stocks. Create only the additional
 # receiving/dispatch ports; hay and silo cells already exist in the feed bank.
 if feed==null:return false
 var extra:Array=[["receive-straw","dry_straw",2400,900],["out-straw","dry_straw",1800,0],["receive-silage","wet_silage",4000,3000],["out-silage","wet_silage",2000,0]]
 for r in extra:
  if feed.stores.has(r[0]):
   if feed.stores[r[0]].kind!=r[1] or feed.capacity(r[0])!=r[2]:return false
  else:
   if not feed.add(r[0],r[1],r[2],r[3]):return false
 if ledger.changed.is_connected(_ledger_changed):ledger.changed.disconnect(_ledger_changed)
 ledger=feed
 if not ledger.changed.is_connected(_ledger_changed):ledger.changed.connect(_ledger_changed)
 return true
func toggle_seal(id:String)->bool:
 if not sealed.has(id):last_error="Unknown bunker";return false
 if not sealed[id] and ledger.mass(id)==0:last_error="Cannot seal empty bunker";return false
 sealed[id]=not sealed[id];last_error="";changed.emit();return true
func move(id:String,deposit:bool)->bool:
 if id=="hay-bank":
  var ok:=ledger.transfer("receive-straw" if deposit else id,id if deposit else "out-straw",150);last_error=ledger.last_error;return ok
 if not sealed.has(id):last_error="Unknown bunker";return false
 if sealed[id]:last_error="Open cover first";return false
 var ok:=ledger.transfer("receive-silage" if deposit else id,id if deposit else "out-silage",250);last_error=ledger.last_error;return ok
func state()->Dictionary:return {"version":1,"closed":sealed.duplicate(),"stock":ledger.state()}
func restore(data:Dictionary)->bool:
 if data.get("version")!=1 or not data.get("closed") is Dictionary or not data.get("stock") is Dictionary:return false
 var incoming:Dictionary=data.closed
 if incoming.size()!=sealed.size():return false
 # Clone the actual shared schema, including integrated delivery archive
 # bins. A fresh isolated sample cannot validate an extended estate ledger.
 var candidate:=FeedBankA19Ledger.new()
 for id in ledger.stores:
  var r:Dictionary=ledger.stores[id]
  assert(candidate.add(id,r.kind,int(r.capacity),int(r.mass)))
 if not candidate.restore(data.stock):return false
 for id in sealed:
  if not incoming.has(id) or typeof(incoming[id])!=TYPE_BOOL or (incoming[id] and candidate.mass(id)==0):return false
 for id in sealed:sealed[id]=incoming[id]
 assert(ledger.restore(data.stock));changed.emit();return true
func save(path:String)->bool:
 var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if f==null:return false
 f.store_string(JSON.stringify(state()));f.flush();f.close();return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK
func load_saved(path:String)->bool:
 if not FileAccess.file_exists(path):return false
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path));return d is Dictionary and restore(d)
