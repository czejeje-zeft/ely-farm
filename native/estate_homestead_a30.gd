extends "res://tree_a26_courtyard_lab.gd"
class_name EstateHomesteadA30
# Actual A15/A23-A29 furnished source house at identical Rev07 world footprint.
const POOLS:Array=[Vector4(4.84,13.35,.48,.30),Vector4(2.30,16.65,.52,.29),Vector4(5.40,19.85,.60,.34),Vector4(5.60,23.65,.42,.25)]
const GARAGE:Rect2=Rect2(129.5,49.2,13.,9.6)
var request_detail:bool=false
var ground_wet:ShaderMaterial
var reflection:PlanarReflectionA29
var puddles:Array[MeshInstance3D]=[]
var water_materials:Array[ShaderMaterial]=[]
var wet_stone_materials:Dictionary={}
var placement_changes:Array=[]
var tool_can:EstatePickup
var tool_bucket:EstatePickup
func _ready()->void:
 # Base geometry assigned origin (129,35), while actual 15 x 18 m source is
 # centered at 129.5,35. Terrain top in Rev07 is +0.04 m.
 position+=Vector3(.5,.04,0.);rendered=DisplayServer.get_name()!="headless";high=request_detail;rng.seed=712323
 house=HouseA23Builder.new();add_child(house);house.build();garden=Node3D.new();garden.name="Canonical private courtyard";add_child(garden)
 terrain();stepping_stones()
 if rendered:landscape();lawn()
func terrain()->void:
 ground_wet=ShaderMaterial.new();ground_wet.shader=load("res://courtyard_a30_ground.gdshader")
 for pair in [["lawn_color",A22+"Grass001-color.jpg"],["lawn_normal",A22+"Grass001-normalgl.jpg"],["grass_color",A22+"Grass004-color.jpg"],["grass_normal",A22+"Grass004-normalgl.jpg"],["soil_color","res://assets/generated/courtyard-ground/Ground037/diffuse.jpg"],["soil_normal","res://assets/generated/courtyard-ground/Ground037/nor_gl.jpg"]]:ground_wet.set_shader_parameter(pair[0],load(pair[1]))
 ground_wet.set_shader_parameter("beds",PackedVector4Array(BEDS+NEW_BEDS));ground_wet.set_shader_parameter("water_depressions",PackedVector4Array(POOLS));ground_wet.set_shader_parameter("estate_origin_world",Vector2(global_position.x,global_position.z))
 var n:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(31.,31.5);n.mesh=plane;n.position=Vector3(-2.,.003,-1.25);n.material_override=ground_wet;n.layers=PlanarReflectionA29.GROUND_LAYER;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;garden.add_child(n)
func canonical_site(p:Vector3)->Vector2:
 return Vector2(129.5+p.x,35.+p.z)
func model(path:String,pos:Vector3,height:float,rotation:float,is_tree:bool=false)->void:
 if not is_tree:
  var site:=canonical_site(pos)
  if GARAGE.grow(.8).has_point(site) or not Rect2(112.,18.,31.,34.).has_point(site):return
 super.model(path,pos,height,rotation,is_tree)
func make_tree(species:String,pos:Vector3,height:float,rotation:float)->void:
 super.make_tree(species,pos,height,rotation)
 var t:=dynamic_trees[-1] as TreeA26;var original:=canonical_site(t.position);var site:=original
 if GARAGE.grow(t.trunk_collision_radius+1.).has_point(site):site=Vector2(118.7,53.)
 if site.x<112.8:site.x=112.8
 if site.x>142.:site.x=142.
 if original.distance_to(site)>.001:
  t.position=Vector3(site.x-129.5,t.position.y,site.y-35.);placement_changes.append({"from":[original.x,original.y],"to":[site.x,site.y],"reason":"preserve canonical garage and residence boundary"})
 # Recompute clearance rather than trust a prior local-only courtyard audit.
 var g:Rect2=GARAGE.grow(t.trunk_collision_radius+.5);assert(not g.has_point(site),"tree root must not obstruct canonical garage")
func card_tree(i:int,pos:Vector3,h:float,broadleaf:bool)->void:
 if broadleaf:make_tree("broadleaf",pos,h,float(i)*1.89)
 # No artificial distant decorative cards competing with the canonical 171 source plants.
func bed_mask(p:Vector2)->float:
 var v:float=super.bed_mask(p)
 for q:Vector4 in POOLS:v=maxf(v,1.-smoothstep(.87,1.23,((p-Vector2(q.x,q.y))/Vector2(q.z+.28,q.w+.28)).length()))
 return v
func grass_allowed(p:Vector2)->bool:
 var site:=Vector2(p.x+122.,p.y+26.)
 return Rect2(112.,18.,31.,31.5).has_point(site) and not GARAGE.grow(.30).has_point(site) and super.grass_allowed(p)
func lawn()->void:
 grass_field=GrassA24Field.new();grass_field.position=house.at(4.,10.5,.002);garden.add_child(grass_field)
 grass_field.build(34.,32.,high,func(p:Vector3)->bool:
  var local:Vector3=to_local(grass_field.global_position+p);var site:=Vector2(local.x+7.5,local.z+9.)
  return grass_allowed(site) and bed_mask(site)<.70)
 grass_count=grass_field.sites.size()
 for n in grass_field.find_children("*","MultiMeshInstance3D",true,false):n.layers=PlanarReflectionA29.GROUND_LAYER
func stepping_stones()->void:
 super.stepping_stones()
 if not rendered:return
 for holder in garden.get_children():
  if not holder is Node3D:continue
  var match_stone:bool=false
  for site:Vector3 in stone_positions:
   if holder.position.distance_to(site)<.01:match_stone=true;break
  if not match_stone:continue
  for n in holder.find_children("*","MeshInstance3D",true,false):
   for i in range(n.mesh.get_surface_count()):
    var src:=n.mesh.surface_get_material(i) as StandardMaterial3D
    if src:
     var m:=src.duplicate() as StandardMaterial3D;n.set_surface_override_material(i,m);wet_stone_materials[m]={"color":m.albedo_color,"rough":m.roughness,"specular":m.metallic_specular}
func inside_at(world:Vector3)->bool:
 var p:=to_local(world);var x:=p.x+7.5;var z:=p.z+9.
 return p.y<2.9 and ((x>=0. and x<=15. and z>=0. and z<=9.) or (x>=7. and x<=15. and z>=9. and z<=18.))
func setup_tools(inv:EstateInventory,owner:Node3D)->void:
 var m:Material=house.mats["timber"];house.body_box(garden,Vector3(1.45,.08,.59),house.at(1.32,10.29,.79),m)
 for x in [.68,1.96]:
  for z in [10.05,10.53]:house.body_box(garden,Vector3(.08,.74,.08),house.at(x,z,.37),m)
 tool_can=EstatePickup.new();tool_can.setup(inv,"watering-can","watering_can_metal_01",to_global(house.at(1.05,10.29,.835)));owner.add_child(tool_can)
 tool_bucket=EstatePickup.new();tool_bucket.setup(inv,"wooden-bucket","wooden_bucket_01",to_global(house.at(1.72,10.29,.835)));owner.add_child(tool_bucket)
func setup_reflection(cam:Camera3D)->void:
 if not rendered:return
 var size:=get_viewport().get_visible_rect().size;var w:int=512 if high else 352;reflection=PlanarReflectionA29.new();add_child(reflection);reflection.setup(cam,global_position.y+.012,Vector2i(w,roundi(float(w)*size.y/size.x)));reflection.interval=.25;reflection.max_far=65.;reflection.active=false
 for q:Vector4 in POOLS:
  var n:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(q.z*2.,q.w*2.);n.mesh=mesh;n.position=house.at(q.x,q.y,.012);n.layers=PlanarReflectionA29.WATER_LAYER;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;var m:=ShaderMaterial.new();m.shader=load("res://planar_puddle_a29.gdshader");m.set_shader_parameter("reflected_view",reflection.texture());n.material_override=m;garden.add_child(n);n.hide();puddles.append(n);water_materials.append(m)
func apply_wet(moisture:SurfaceMoistureA29,cam:Camera3D)->void:
 if ground_wet:ground_wet.set_shader_parameter("surface_wetness",moisture.saturation)
 if grass_field:
  for k in grass_field.batches:
   var m:=grass_field.batches[k].mesh.surface_get_material(0) as ShaderMaterial
   if m:m.set_shader_parameter("surface_wetness",moisture.saturation)
 for m:StandardMaterial3D in wet_stone_materials:
  var d:Dictionary=wet_stone_materials[m];m.albedo_color=(d.color as Color).lerp((d.color as Color)*Color(.69,.68,.66,1.),moisture.saturation);m.roughness=lerpf(d.rough,maxf(.48,d.rough*.70),moisture.saturation);m.metallic_specular=lerpf(d.specular,.32,moisture.saturation)
 for i in range(puddles.size()):water_materials[i].set_shader_parameter("wetness",moisture.ponding);puddles[i].visible=moisture.ponding>.25
 if reflection:
  reflection.source_camera=cam;reflection.active=moisture.ponding>.25 and cam.global_position.distance_to(to_global(house.at(3.35,15.0,0.)))<10.
func _process(_dt:float)->void:
 pass
