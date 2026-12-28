extends EstateGeometryA41
class_name EstateGeometryA42
var animals:AnimalA21Manager
var supply:AnimalA42Supply
var feeders:Dictionary={}
var water_station:AnimalA42Water
const SPECIES_MODELS:=[ "cow","sheep","hen","duck","goose","turkey" ]
func batch_model(n:String,sites:Array)->void:
 if n in SPECIES_MODELS:return
 super.batch_model(n,sites)
func create_animal_manager()->AnimalA21Manager:return AnimalA21Manager.new()
func build(progress:Callable)->void:
 await super.build(progress)
 animals=create_animal_manager();animals.name="CanonicalLivingHerd";animals.position=v(245.,185.,.04);animals.estate_mode=true;animals.near_limit=8;animals.high_limit=1;add_child(animals)
 animals.build(DisplayServer.get_name()!="headless")
 supply=AnimalA42Supply.new();assert(supply.bind(animals.herd,forage.stock))
 # On service sides, not in animal sleeping areas. Feed deliveries draw from
 # dispatch bins; all six species use a common simulation supply system.
 for s in [["cow",171.5,185.5],["dorper",182.8,190.],["hen",262.8,145.],["duck",282.8,200.],["goose",322.8,200.],["turkey",237.8,192.]]:
  var f:=AnimalA21Feeder.new();f.setup(supply,s[0]);f.position=v(s[1],s[2],.04);add_child(f);feeders[s[0]]=f
 water_station=AnimalA42Water.new();water_station.herd=animals.herd;water_station.name="LivestockWaterSupply";water_station.position=v(171.5,188.,.04);add_child(water_station)
 print("A42_LIVING_HERD ",animals.summary())

