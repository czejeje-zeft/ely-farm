extends RefCounted
class_name AnimalA21Supply
## Test-only bridge from dispatched feed to animal stock. Delivered ledger bins record history.
var forage:=ForageA20State.new()
var herd:AnimalA21Herd
var baseline:Dictionary={}
func setup(h:AnimalA21Herd)->void:
 herd=h
 assert(forage.ledger.add("animal-delivered-silage","wet_silage",50000,0))
 assert(forage.ledger.add("animal-delivered-straw","dry_straw",25000,0))
 assert(forage.ledger.add("poultry-mix-sample","poultry_mix",500,150))
 assert(forage.ledger.add("animal-delivered-poultry","poultry_mix",500,0))
 assert(forage.toggle_seal("silage-1"));assert(forage.move("silage-1",false));assert(forage.toggle_seal("silage-1"));assert(forage.move("hay-bank",false))
 baseline=forage.ledger.totals()
func deliver(kind:String)->bool:
 var from:String;var to:String;var kg:int
 match kind:
  "wet_silage":from="out-silage";to="animal-delivered-silage";kg=25
  "dry_straw":from="out-straw";to="animal-delivered-straw";kg=15
  "poultry_mix":from="poultry-mix-sample";to="animal-delivered-poultry";kg=5
  _:return false
 if not forage.ledger.transfer(from,to,kg):return false
 assert(herd.receive(kind,kg*1000));return valid()
func valid()->bool:
 if not herd.valid_mass() or forage.ledger.totals()!=baseline:return false
 for pair in [["wet_silage","animal-delivered-silage"],["dry_straw","animal-delivered-straw"],["poultry_mix","animal-delivered-poultry"]]:
  var kind:String=pair[0];var delivered:int=forage.ledger.mass(pair[1])*1000
  if delivered!=herd.delivered_g[kind]:return false
  if (int(baseline[kind])*1000-delivered)+herd.feed_g[kind]+herd.consumed_g[kind]!=int(baseline[kind])*1000:return false
 return true
