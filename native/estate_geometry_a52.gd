extends EstateGeometryA51
class_name EstateGeometryA52
var aquatic:AquaticA52Controller
var fish_school:FishA52School
var sluices:Dictionary={}
var fish_feeders:Dictionary={}
func build(progress:Callable)->void:
 await super.build(progress)
 aquatic=AquaticA52Controller.new();animals.add_child(aquatic);aquatic.configure(animals)
 fish_school=FishA52School.new();fish_school.name="FiveSeparateFishCellStocks";add_child(fish_school);fish_school.build(plan.fish)
 # Make actual water visually transmissive only in the five assigned cells;
 # existing perimeter channel collision and exact plan remain unchanged.
 for index in [0,2]:
  var mat:ShaderMaterial=hydrography.water_materials[index]
  var params:Dictionary={};for item in mat.shader.get_shader_uniform_list():params[item.name]=mat.get_shader_parameter(item.name)
  mat.shader=load("res://estate_water_a52.gdshader");for key in params:
   if params[key]!=null:mat.set_shader_parameter(key,params[key])
  mat.render_priority=1
 for entry in plan.fish:
  var id:String=FishA52School.NAMES[entry[0]];var west:bool=entry[1]=="west";var start:float=entry[2];var length:float=entry[3];sluices[id]=[]
  for i in [0,1]:
   var p:float=start if i==0 else start+length;var g:=SluiceA52.new();g.cell_id=id;g.end_id="inlet" if i==0 else "outlet";g.inside_sign=1. if west else -1.;g.position=v(2.,p,.04) if west else v(p,2.,.04);g.rotation.y=0. if west else PI*.5;add_child(g);sluices[id].append(g)
  var station:=FishFeedA52.new();station.school=fish_school;station.species=id;station.position=v(3.75,start+length*.5,.04) if west else v(start+length*.5,3.75,.04);add_child(station);fish_feeders[id]=station
 assert(sluices.size()==5 and fish_feeders.size()==5);print("A52_FISH_AND_WATERFOWL ",aquatic.metrics(animals))
