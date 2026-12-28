extends SceneTree
const Candidate=preload("res://opaque_mips_a103_candidate.gd")
func _initialize()->void:
 var paths:Array=[["house-a15/materials/white_plaster_02/clean-plaster.jpg",false],["house-a15/materials/white_plaster_02/nor_gl.jpg",true],["house-a15/materials/white_plaster_02/rough.jpg",false],["house-a15/materials/wood_floor/diffuse.jpg",false],["house-a15/materials/wood_floor/nor_gl.jpg",true],["house-a15/materials/marble_01/diffuse.jpg",false],["house-a15/materials/marble_01/nor_gl.jpg",true],["ground-a58/gravel_road/diffuse.jpg",false],["ground-a58/gravel_road/normal.jpg",true],["ground-a58/gravel_road/roughness.jpg",false],["ground-a58/gravel_road/ao.jpg",false],["house-materials/brown_planks_08/diffuse.jpg",false]]
 var rows:Array=[]
 for entry in paths:
  var t:Texture2D=load("res://assets/generated/"+str(entry[0]))
  var p:Dictionary=Candidate.prepare_image(t,bool(entry[1]));assert(p.ok,str(entry))
  if entry[0].begins_with("house-materials/"):assert(p.already_mips)
  else:
   assert(not p.already_mips and p.base_identical and p.levels>=10)
   p.erase("image")
  p["path"]=entry[0];rows.append(p)
 print("A103_ACTUAL_SOURCE_MIP_QA_PASS ",JSON.stringify(rows))
 quit()
