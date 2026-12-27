extends SceneTree
func _initialize()->void:
 var s:=ForageA20State.new();var base:=s.ledger.totals()
 assert(not s.move("silage-1",false));assert(not s.toggle_seal("silage-9"))
 assert(s.toggle_seal("silage-1"));assert(s.move("silage-1",false));assert(s.ledger.mass("silage-1")==6750);assert(s.toggle_seal("silage-1"))
 assert(s.move("silage-9",true));assert(s.ledger.mass("silage-9")==250);assert(s.toggle_seal("silage-9"));assert(not s.move("silage-9",true))
 assert(s.move("hay-bank",true));assert(s.move("hay-bank",false));assert(s.ledger.mass("hay-bank")==18000)
 var rng:=RandomNumberGenerator.new();rng.seed=6019;var successful:=0;var rejected:=0
 for i in range(1200):
  var id:="silage-%d"%rng.randi_range(1,9) if i%5!=0 else "hay-bank"
  if i%4==0 and id!="hay-bank":s.toggle_seal(id)
  else:
   var old:=s.state()
   if s.move(id,i%2==0):successful+=1
   else:rejected+=1;assert(old==s.state())
  assert(s.ledger.totals()==base)
 var save:=s.state();var path:="user://forage-a20-unit.json";assert(s.save(path));var r:=ForageA20State.new();assert(r.load_saved(path));assert(r.state()==save)
 var forged:=save.duplicate(true);forged.closed["silage-1"]="yes";assert(not r.restore(forged));assert(r.state()==save)
 forged=save.duplicate(true);forged.stock.masses["silage-1"]=11001;assert(not r.restore(forged));assert(r.state()==save)
 print("FORAGE_A20_CONSERVATION_OK moves=",successful," rejected=",rejected," totals=",base);quit()
