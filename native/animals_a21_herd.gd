extends RefCounted
class_name AnimalA21Herd
## Game-only deterministic herd state at individual animal identity granularity.
## Feed amounts are illustrative balancing parameters, not veterinary rations.
const SPECIES:Dictionary={
 "cow":{"count":10,"g_per_hour":1000,"water_ml_per_hour":2400,"commodity":"wet_silage"},
 "dorper":{"count":24,"g_per_hour":125,"water_ml_per_hour":200,"commodity":"dry_straw"},
 "hen":{"count":100,"g_per_hour":5,"water_ml_per_hour":12,"commodity":"poultry_mix"},
 "duck":{"count":50,"g_per_hour":7,"water_ml_per_hour":30,"commodity":"poultry_mix"},
 "goose":{"count":20,"g_per_hour":10,"water_ml_per_hour":42,"commodity":"poultry_mix"},
 "turkey":{"count":2,"g_per_hour":15,"water_ml_per_hour":30,"commodity":"poultry_mix"}}
var animals:Dictionary={}
var feed_g:Dictionary={"wet_silage":0,"dry_straw":0,"poultry_mix":0}
var consumed_g:Dictionary={"wet_silage":0,"dry_straw":0,"poultry_mix":0}
var delivered_g:Dictionary={"wet_silage":0,"dry_straw":0,"poultry_mix":0}
var water_ml:int=0
var water_delivered_ml:int=0
var water_consumed_ml:int=0
var hour:int=0
func _init()->void:
 for key in SPECIES:
  var sp:Dictionary=SPECIES[key]
  for i in range(sp.count):
   var id:="%s-%03d"%[key,i+1];animals[id]={"species":key,"fed_g":0,"drunk_ml":0,"hunger":0,"thirst":0,"health":1000}
func receive(commodity:String,grams:int)->bool:
 if not feed_g.has(commodity) or grams<=0 or grams>100000000:return false
 feed_g[commodity]+=grams;delivered_g[commodity]+=grams;return true
func receive_water(ml:int)->bool:
 if ml<=0 or ml>100000000:return false
 water_ml+=ml;water_delivered_ml+=ml;return true
func tick_hour()->void:
 hour+=1
 # Rotate order by hour to avoid fixed-first starvation if a group has scarce feed.
 var ids:Array=animals.keys();var off:=hour%ids.size()
 for n in range(ids.size()):
  var id:String=ids[(n+off)%ids.size()];var a:Dictionary=animals[id];var sp:Dictionary=SPECIES[a.species];var kind:String=sp.commodity
  var feed:=mini(feed_g[kind],sp.g_per_hour);feed_g[kind]-=feed;consumed_g[kind]+=feed;a.fed_g+=feed
  var water:=mini(water_ml,sp.water_ml_per_hour);water_ml-=water;water_consumed_ml+=water;a.drunk_ml+=water
  a.hunger=clampi(int(a.hunger)+roundi(60.*(1.-float(feed)/sp.g_per_hour))-roundi(18.*float(feed)/sp.g_per_hour),0,1000)
  a.thirst=clampi(int(a.thirst)+roundi(80.*(1.-float(water)/sp.water_ml_per_hour))-roundi(26.*float(water)/sp.water_ml_per_hour),0,1000)
  if a.hunger>650 or a.thirst>650:a.health=clampi(int(a.health)-12,0,1000)
  elif a.hunger<100 and a.thirst<100:a.health=clampi(int(a.health)+3,0,1000)
func valid_mass()->bool:
 for key in feed_g:
  if feed_g[key]<0 or consumed_g[key]<0 or feed_g[key]+consumed_g[key]!=delivered_g[key]:return false
 return water_ml>=0 and water_consumed_ml>=0 and water_ml+water_consumed_ml==water_delivered_ml
func state()->Dictionary:
 return {"hour":hour,"feed_g":feed_g.duplicate(),"consumed_g":consumed_g.duplicate(),"delivered_g":delivered_g.duplicate(),"water_ml":water_ml,"water_consumed_ml":water_consumed_ml,"water_delivered_ml":water_delivered_ml,"animals":animals.duplicate(true)}
