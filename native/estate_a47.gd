extends "res://estate_a46.gd"
func create_geometry()->EstateGeometry:return EstateGeometryA47.new()
func a33_path()->String:return "user://elyfarm-a47-crop-qa.json"
func _ready()->void:
 await super._ready()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M2/crop-a47/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | CROPS A47"
 call_deferred("crop_route")
func crop_route()->void:
 var field:CropFieldA47=(geometry as EstateGeometryA47).source_crops
 var views:Array=[]
 for a in [["young-maize",Vector2(4.2,8.),geometry.v(13.,15.,.50)],["mature-maize",Vector2(46.,4.2),geometry.v(52.,11.,1.2)],["dry-maize",Vector2(312.,4.2),geometry.v(321.,10.,1.2)],["forage",Vector2(5.,132.),geometry.v(12.,137.,.30)],["pumpkin-vine",Vector2(263.,66.),geometry.v(269.,71.,.2)]]:
  var p:Vector2=a[1];player.position=geometry.v(p.x,p.y,.08);player.velocity=Vector3.ZERO;await aim_a30(a[2]);await wait_ticks(30);field.refresh();await shot_a30(a[0]);views.append({"site":a[0],"actual_lod":field.metrics()})
 assert(field.source_count>8000 and geometry.crop_sites.size()==14805)
 var proof={"rendered":DisplayServer.get_name()!="headless","exact_canonical_points":geometry.crop_sites.size(),"replaced_crop_points":field.source_count,"logical_rows":field.rows.size(),"views":views,"renders":evidence_a30,"limitations":"Initial sample stage cohorts, source field geometry and far native-baked impostors only; actual harvest economics and full agronomic cycle not completed."}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"	"));f.close();print("ESTATE_A47_CROPS_OK ",proof);get_tree().quit()
