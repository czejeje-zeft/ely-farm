extends Node3D
class_name FishA52School
# Five independent stocked sample cells, not a production stocking or ration
# recommendation. All individual motion and feed mass persist without
# instancing fish in the wrong species compartment.
const NAMES={"Sepat":"sepat","Lele":"lele","Gabus":"gabus","Gurame":"gurame","Nila":"nila"}
const BASE:="res://assets/generated/fish-a52/"
var cells:Dictionary={}
var fish:Array=[]
var batches:Dictionary={}
var rng:=RandomNumberGenerator.new()
var rendered:bool=false
var tick:float=0.
var refresh:float=0.
var initial_feed_g:int=20000
var feed_stock_g:int=20000
var consumed_g:int=0
var moved_m:float=0.
var visible_count:int=0
var visible_by_species:Dictionary={}
var geometry_triangles:Dictionary={}
var optimized_visuals:bool=false
var outside_visuals:bool=false
var out_of_range_fast_frames:int=0
func build(plan:Array)->void:
 rng.seed=520120;rendered=DisplayServer.get_name()!="headless"
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BASE+"manifest.json"))
 for entry in plan:
  var name_id:String=NAMES[entry[0]];var start:float=entry[2];var span:float=entry[3];var rect:=Rect2(1.48,start+.55,1.04,span-1.1) if entry[1]=="west" else Rect2(start+.55,1.48,span-1.1,1.04)
  cells[name_id]={"rect":rect,"edge":entry[1],"feed_g":0,"feed_delivered_g":0,"feed_consumed_g":0,"feed_site":rect.get_center(),"count":12}
  var spec:Dictionary={};for e in manifest.entries:
   if e.id==name_id:spec=e;break
  assert(not spec.is_empty())
  for i in range(12):
   var p:=Vector2(rng.randf_range(rect.position.x+.18,rect.end.x-.18),rng.randf_range(rect.position.y+.18,rect.end.y-.18))
   if i<4:p=rect.get_center()+Vector2((i-1.5)*.65,0.) if entry[1]=="north" else rect.get_center()+Vector2(0.,(i-1.5)*.65)
   var goal:=Vector2(rng.randf_range(rect.position.x+.18,rect.end.x-.18),rng.randf_range(rect.position.y+.18,rect.end.y-.18));fish.append({"id":name_id+"-%02d"%i,"species":name_id,"position":p,"goal":goal,"depth":rng.randf_range(-.70,-.51),"heading":rng.randf_range(0.,TAU),"phase":rng.randf(),"speed":rng.randf_range(.14,.32),"distance":0.})
  if rendered:build_mesh(name_id,str(spec.lod_file),float(spec.nominal_length_m),12)
 print("A52_FISH_CELL_COUNT ",cells.size()," fish ",fish.size())
func build_mesh(id:String,file:String,len:float,count:int)->void:
 var model:Node3D=(load(BASE+file) as PackedScene).instantiate();add_child(model);var all:=ArrayMesh.new();var tris:int=0
 for n in model.find_children("*","MeshInstance3D",true,false):
  var mesh:Mesh=n.mesh;var transform:Transform3D=global_transform.affine_inverse()*n.global_transform
  for i in range(mesh.get_surface_count()):
   var a:Array=mesh.surface_get_arrays(i);tris+=a[Mesh.ARRAY_INDEX].size()/3;var pos:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   for j in range(pos.size()):pos[j]=transform*pos[j];normals[j]=(transform.basis*normals[j]).normalized()
   a[Mesh.ARRAY_VERTEX]=pos;a[Mesh.ARRAY_NORMAL]=normals;all.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);var src:=mesh.surface_get_material(i) as StandardMaterial3D
   var mat:=ShaderMaterial.new();var fin:bool=src and src.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED;mat.shader=preload("res://fish_a52_fin.gdshader") if fin else preload("res://fish_a52_swim.gdshader");mat.set_shader_parameter("length_m",len)
   if src:
    mat.set_shader_parameter("base_color",src.albedo_color);mat.set_shader_parameter("has_texture",src.albedo_texture!=null);mat.set_shader_parameter("color_map",src.albedo_texture)
    if not fin:mat.set_shader_parameter("has_normal",src.normal_enabled and src.normal_texture!=null);mat.set_shader_parameter("normal_map",src.normal_texture);mat.set_shader_parameter("roughness_value",src.roughness)
   all.surface_set_material(all.get_surface_count()-1,mat)
 model.queue_free();var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=all;mm.instance_count=count;mm.visible_instance_count=0
 var node:=MultiMeshInstance3D.new();node.multimesh=mm;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.name="Swimming_"+id;add_child(node);batches[id]=mm;geometry_triangles[id]=tris
func feed(id:String,grams:int=300)->bool:
 if not cells.has(id) or grams<1 or feed_stock_g<grams:return false
 feed_stock_g-=grams;cells[id].feed_g+=grams;cells[id].feed_delivered_g+=grams;assert(valid());return true
func valid()->bool:
 var pending:int=0;var delivered:int=0;var used:int=0
 for c in cells.values():
  if c.feed_g<0 or c.feed_delivered_g!=c.feed_g+c.feed_consumed_g:return false
  pending+=int(c.feed_g);delivered+=int(c.feed_delivered_g);used+=int(c.feed_consumed_g)
 return feed_stock_g>=0 and delivered+feed_stock_g==initial_feed_g and used==consumed_g and feed_stock_g+pending+used==initial_feed_g
func _physics_process(dt:float)->void:
 tick+=dt;refresh+=dt
 if tick>=.08:
  var time:=tick;tick=0.;step(time)
 if rendered and refresh>=.10:refresh=0.;update_visuals()
func step(dt:float)->void:
 for a in fish:
  var c:Dictionary=cells[a.species];var rect:Rect2=c.rect
  if c.feed_g>0 and a.position.distance_to(c.feed_site)>.35:a.goal=c.feed_site
  var diff:Vector2=a.goal-a.position;var distance:float=minf(diff.length(),float(a.speed)*dt)
  if distance>.0001:a.position+=diff.normalized()*distance;a.heading=lerp_angle(a.heading,atan2(diff.x,diff.y),minf(1.,dt*4.));a.distance+=distance;moved_m+=distance
  if diff.length()<.10:
   if c.feed_g>0 and a.position.distance_to(c.feed_site)<.40:
    var take:int=mini(c.feed_g,1);c.feed_g-=take;c.feed_consumed_g+=take;consumed_g+=take
   a.goal=Vector2(rng.randf_range(rect.position.x+.15,rect.end.x-.15),rng.randf_range(rect.position.y+.15,rect.end.y-.15)) if c.feed_g==0 else c.feed_site+Vector2(rng.randf_range(-.10,.1),rng.randf_range(-.1,.1))
  a.phase=fposmod(float(a.phase)+dt*.75,1.);assert(rect.has_point(a.position) and rect.has_point(a.goal))
 assert(valid())
func update_visuals()->void:
 var cam:=get_viewport().get_camera_3d();if not cam:return
 if optimized_visuals:
  var plan_pos:=Vector2(cam.global_position.x+200.,cam.global_position.z+125.);var eligible:=false
  for c in cells.values():
   var r:Rect2=c.rect;var closest:=plan_pos.clamp(r.position,r.end)
   if closest.distance_squared_to(plan_pos)<=14.*14.:eligible=true;break
  if not eligible:
   if not outside_visuals:
    visible_by_species.clear()
    for id in batches:batches[id].visible_instance_count=0;visible_by_species[id]=0
   visible_count=0;outside_visuals=true;out_of_range_fast_frames+=1;return
  outside_visuals=false
 else:outside_visuals=false
 var indices:Dictionary={};for id in batches:indices[id]=0
 for a in fish:
  var pos:=Vector3(a.position.x-200.,a.depth+.012*sin(float(a.phase)*TAU),a.position.y-125.)
  if cam.global_position.distance_to(pos)>14.:continue
  var mm:MultiMesh=batches[a.species];var i:int=indices[a.species];mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,a.heading),pos));mm.set_instance_custom_data(i,Color(a.phase,0,0,1));indices[a.species]+=1
 visible_by_species=indices.duplicate();visible_count=0;for id in batches:batches[id].visible_instance_count=indices[id];visible_count+=int(indices[id])
func metrics()->Dictionary:
 var counts:Dictionary={};for id in cells:counts[id]=0
 for a in fish:counts[a.species]+=1
 return {"actual_count_by_species":counts,"simulation_count":fish.size(),"visually_drawn":visible_count,"actual_visible_by_species":visible_by_species,"native_lod_triangles_per_species":geometry_triangles,"actual_swim_m":moved_m,"feed_stock_g":feed_stock_g,"feed_consumed_g":consumed_g,"mass_conserved":valid()}
func state()->Dictionary:
 var states:Dictionary={};for id in cells:states[id]={"feed_g":cells[id].feed_g,"feed_delivered_g":cells[id].feed_delivered_g,"feed_consumed_g":cells[id].feed_consumed_g}
 var agents:Array=[];for a in fish:agents.append({"id":a.id,"species":a.species,"position":[a.position.x,a.position.y],"goal":[a.goal.x,a.goal.y],"depth":a.depth,"heading":a.heading,"phase":a.phase,"speed":a.speed,"distance":a.distance})
 return {"version":1,"rng":str(rng.state),"feed_stock_g":feed_stock_g,"consumed_g":consumed_g,"cells":states,"fish":agents}
func restore(d:Dictionary)->bool:
 if d.get("version")!=1 or not d.get("rng") is String or not d.rng.is_valid_int() or not d.get("fish") is Array or d.fish.size()!=fish.size() or not d.get("cells") is Dictionary or d.cells.size()!=cells.size():return false
 for key in ["feed_stock_g","consumed_g"]:
  if typeof(d.get(key)) not in [TYPE_INT,TYPE_FLOAT] or d[key]<0:return false
 for id in cells:
  if not d.cells.has(id):return false
  for key in ["feed_g","feed_delivered_g","feed_consumed_g"]:
   if typeof(d.cells[id].get(key)) not in [TYPE_INT,TYPE_FLOAT] or d.cells[id][key]<0:return false
 for i in range(fish.size()):
  var a:Dictionary=fish[i];var r:Dictionary=d.fish[i];if r.get("id")!=a.id or r.get("species")!=a.species:return false
  var rect:Rect2=cells[a.species].rect
  for key in ["position","goal"]:
   if not AnimalA42Motion.vec(r.get(key)) or not rect.has_point(Vector2(r[key][0],r[key][1])):return false
  for key in ["depth","heading","phase","speed","distance"]:
   if typeof(r.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(r[key])):return false
  if r.depth>-.43 or r.depth<-.77 or r.phase<0. or r.phase>1. or r.speed<.1 or r.speed>.5 or r.distance<0.:return false
 rng.state=int(d.rng);feed_stock_g=int(d.feed_stock_g);consumed_g=int(d.consumed_g);moved_m=0.
 for id in cells:
  for key in ["feed_g","feed_delivered_g","feed_consumed_g"]:cells[id][key]=int(d.cells[id][key])
 for i in range(fish.size()):
  var a:Dictionary=fish[i];var r:Dictionary=d.fish[i];a.position=Vector2(r.position[0],r.position[1]);a.goal=Vector2(r.goal[0],r.goal[1]);for key in ["depth","heading","phase","speed","distance"]:a[key]=float(r[key])
  moved_m+=a.distance
 return valid()
