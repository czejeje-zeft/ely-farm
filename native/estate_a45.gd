extends "res://estate_a42.gd"
func create_geometry()->EstateGeometry:return EstateGeometryA45.new()
func create_grass()->EstateGrass:return EstateGrassA45.new()
func a33_path()->String:return "user://elyfarm-a45-pond-qa.json"
func _ready()->void:
 await super._ready()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M2/pond-a45/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | PONDS A45"
 call_deferred("pond_route")
func pond_route()->void:
 var g:=geometry as EstateGeometryA45
 assert(g.pond_meshes.size()==2 and g.pond_banks.size()==2)
 var observations:Array=[]
 for i in range(2):
  var r:Rect2=EstateGeometryA45.PONDS[i]
  var c:=r.get_center();var from:=geometry.v(c.x,c.y,2.)
  var q:=PhysicsRayQueryParameters3D.create(from,from-Vector3.UP*4.,1,[player.get_rid()])
  var hit:=get_world_3d().direct_space_state.intersect_ray(q);assert(not hit.is_empty() and float(hit.position.y)<-.40,"pond floor not actually recessed")
  player.position=geometry.v(c.x,r.end.y+1.6,.08);player.velocity=Vector3.ZERO
  await aim_a30(geometry.v(c.x,c.y,-.1));await wait_ticks(20);await shot_a30("0%d-pond-before-descend"%(i+1))
  await walk_a30(geometry.v(c.x,r.end.y-1.6,-.56),"physical pond bank descent")
  assert(player.position.y<-.15,"player must descend actual slope")
  await shot_a30("0%d-actual-bank-descent"%(i+1))
  observations.append({"rect":[r.position.x,r.position.y,r.size.x,r.size.y],"recessed_floor_y":hit.position.y,"actual_player_y":player.position.y})
  await walk_a30(geometry.v(c.x,r.end.y+1.5,.04),"physical bank climb")
  assert(player.position.y>-.08)
 var proof={"rendered":DisplayServer.get_name()!="headless","actual_ponds":observations,"proxy_removal":g.pond_replacements,"removed_concept_planes":g.removed_concept_planes,"actual_walk_m":travel_m,"renders":evidence_a30,"scope":"physical shallow banks and water surface only; swimming AI and fish simulation not qualified"}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"	"));f.close();print("ESTATE_A45_PONDS_OK ",proof);get_tree().quit()
