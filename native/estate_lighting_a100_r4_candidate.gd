extends "res://estate_lighting_a100_interior_candidate.gd"
## Retain actual A55 45 fixtures, shift only interior lounge fixture to the
## new conversational center; no extra facade or duplicate light source.
func apply(rig:EstateLightingA55,home:EstateHomesteadA30)->Dictionary:
 var proof:Dictionary=super.apply(rig,home);var before:=exterior_entries(rig);var h:HouseA15Builder=home.house
 var lounge:=group_holders(rig,"living");assert(lounge.size()==2)
 var old:=h.to_global(h.at(2.0,7.25,2.78))
 lounge.sort_custom(func(a,b):return a.global_position.distance_to(old)<b.global_position.distance_to(old))
 lounge[0].global_position=h.to_global(h.at(1.67,6.32,2.78))
 assert(rig.fixture_count==45 and exterior_entries(rig)==before)
 proof["r4_lounge_existing_fixture_relocated"]=true
 return proof
