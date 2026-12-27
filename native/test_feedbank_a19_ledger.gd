extends SceneTree
func _initialize()->void:
 var led:=FeedBankA19Ledger.sample();var before:=led.totals();var rng:=RandomNumberGenerator.new();rng.seed=1926
 var ids:=led.stores.keys();var passed:=0;var rejected:=0
 for i in range(600):
  var a:String=ids[rng.randi_range(0,ids.size()-1)];var b:String=ids[rng.randi_range(0,ids.size()-1)];var kg:int=rng.randi_range(1,8)*25;var old:=led.state()
  if led.transfer(a,b,kg):passed+=1;assert(led.mass(a)==int(old.masses[a])-kg and led.mass(b)==int(old.masses[b])+kg)
  else:rejected+=1;assert(led.state()==old)
  assert(led.totals()==before)
 var orig:=led.state();assert(not led.transfer("receive-rice","rice-1",-25));assert(not led.transfer("receive-rice","maize-1",25));assert(not led.transfer("rice-1","receive-rice",100000))
 var bad:=orig.duplicate(true);bad.masses["rice-1"]=20001;assert(not led.restore(bad));bad=orig.duplicate(true);bad.masses["rice-1"]=float(bad.masses["rice-1"])+.5;assert(not led.restore(bad));assert(led.state()==orig)
 var path:="user://feedbank-a19-unit.json";assert(led.save(path));var reload:=FeedBankA19Ledger.sample();assert(reload.load_saved(path));assert(reload.state()==orig)
 print("FEEDBANK_A19_CONSERVATION_OK transfers=",passed," rejected=",rejected," totals=",before);quit()
