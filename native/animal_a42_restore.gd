extends RefCounted
class_name AnimalA42Restore
static func nonnegative_int(v:Variant,limit:int=100000000000)->bool:
 return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==roundf(float(v)) and v>=0 and v<=limit
static func restore(h:AnimalA21Herd,d:Dictionary)->bool:
 if not nonnegative_int(d.get("hour"),1000000) or not d.get("animals") is Dictionary or d.animals.size()!=h.animals.size():return false
 for key in ["feed_g","consumed_g","delivered_g"]:
  if not d.get(key) is Dictionary or not d[key].size()==3:return false
  for k in h.feed_g:
   if not nonnegative_int(d[key].get(k)):return false
 for k in h.feed_g:
  if int(d.feed_g[k])+int(d.consumed_g[k])!=int(d.delivered_g[k]):return false
 for k in ["water_ml","water_consumed_ml","water_delivered_ml"]:
  if not nonnegative_int(d.get(k)):return false
 if int(d.water_ml)+int(d.water_consumed_ml)!=int(d.water_delivered_ml):return false
 var consumed:Dictionary={"wet_silage":0,"dry_straw":0,"poultry_mix":0};var water:int=0
 for id in h.animals:
  var a:Variant=d.animals.get(id)
  if not a is Dictionary or a.get("species")!=h.animals[id].species:return false
  for k in ["hunger","thirst","health"]:
   if not nonnegative_int(a.get(k),1000):return false
  for k in ["fed_g","drunk_ml"]:
   if not nonnegative_int(a.get(k)):return false
  consumed[AnimalA21Herd.SPECIES[a.species].commodity]+=int(a.fed_g);water+=int(a.drunk_ml)
 for k in consumed:
  if consumed[k]!=int(d.consumed_g[k]):return false
 if water!=int(d.water_consumed_ml):return false
 h.hour=int(d.hour);h.feed_g=d.feed_g.duplicate();h.consumed_g=d.consumed_g.duplicate();h.delivered_g=d.delivered_g.duplicate()
 for k in h.feed_g:h.feed_g[k]=int(h.feed_g[k]);h.consumed_g[k]=int(h.consumed_g[k]);h.delivered_g[k]=int(h.delivered_g[k])
 h.water_ml=int(d.water_ml);h.water_consumed_ml=int(d.water_consumed_ml);h.water_delivered_ml=int(d.water_delivered_ml);h.animals=d.animals.duplicate(true)
 return h.valid_mass()
