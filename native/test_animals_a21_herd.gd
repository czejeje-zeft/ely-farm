extends SceneTree
func _initialize()->void:
 var h:=AnimalA21Herd.new();assert(h.animals.size()==206)
 assert(h.receive("wet_silage",250000));assert(h.receive("dry_straw",85000));assert(h.receive("poultry_mix",35000));assert(h.receive_water(900000));assert(not h.receive("wrong",100));assert(not h.receive("wet_silage",-100))
 for i in range(96):h.tick_hour();assert(h.valid_mass())
 for a in h.animals.values():assert(a.health<1000);assert(a.hunger>0);assert(a.thirst>0)
 var sum_g:Dictionary={"wet_silage":0,"dry_straw":0,"poultry_mix":0};var sum_water:=0
 for a in h.animals.values():sum_g[AnimalA21Herd.SPECIES[a.species].commodity]+=a.fed_g;sum_water+=a.drunk_ml
 assert(sum_g==h.consumed_g and sum_water==h.water_consumed_ml)
 assert(h.receive("wet_silage",1000000));assert(h.receive("dry_straw",300000));assert(h.receive("poultry_mix",200000));assert(h.receive_water(3500000))
 for i in range(24):h.tick_hour();assert(h.valid_mass())
 print("ANIMAL_A21_HERD_OK count=",h.animals.size()," hours=",h.hour," consumed=",h.consumed_g," water_ml=",h.water_consumed_ml);quit()
