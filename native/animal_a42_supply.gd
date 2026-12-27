extends AnimalA21Supply
class_name AnimalA42Supply
# Archive bins account for real dispatched mass, not inventory available for
# re-use. Poultry feed is only a sample game grain blend, not a full ration.
func bind(h:AnimalA21Herd,f:ForageA20State)->bool:
 herd=h;forage=f
 for s in [["animal-delivered-silage","wet_silage",45000],["animal-delivered-straw","dry_straw",18900],["animal-blend-rice","rice",39500],["animal-blend-maize","maize",34000]]:
  if not forage.ledger.add(s[0],s[1],s[2],0):return false
 baseline=forage.ledger.totals();return true
func deliver(kind:String)->bool:
 if kind=="poultry_mix":
  var l:=forage.ledger
  if l.mass("out-rice")<2 or l.mass("out-maize")<3 or l.mass("animal-blend-rice")+2>l.capacity("animal-blend-rice") or l.mass("animal-blend-maize")+3>l.capacity("animal-blend-maize"):return false
  assert(l.transfer("out-rice","animal-blend-rice",2))
  assert(l.transfer("out-maize","animal-blend-maize",3))
  assert(herd.receive("poultry_mix",5000))
 elif kind=="wet_silage":
  if not forage.ledger.transfer("out-silage","animal-delivered-silage",25):return false
  assert(herd.receive(kind,25000))
 elif kind=="dry_straw":
  if not forage.ledger.transfer("out-straw","animal-delivered-straw",15):return false
  assert(herd.receive(kind,15000))
 else:return false
 return valid()
func valid()->bool:
 if not herd.valid_mass() or forage.ledger.totals()!=baseline:return false
 if forage.ledger.mass("animal-delivered-silage")*1000!=herd.delivered_g.wet_silage:return false
 if forage.ledger.mass("animal-delivered-straw")*1000!=herd.delivered_g.dry_straw:return false
 if (forage.ledger.mass("animal-blend-rice")+forage.ledger.mass("animal-blend-maize"))*1000!=herd.delivered_g.poultry_mix:return false
 return true
