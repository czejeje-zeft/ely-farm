extends EstateGrassA30
class_name EstateGrassA31
# Actual source grass blade tiles from independently rendered A24. This is
# a bounded moving 3D patch, not a forest of alpha-card clumps.
var bank_meshes:Dictionary={}
var bank_generator:GrassA24Field
var bank_blade_tiles:int=0
func _ready()->void:
 if DisplayServer.get_name()!="headless":
  bank_generator=GrassA24Field.new()
  add_child(bank_generator)
  for variant in range(2):
   for lod in [1,2,3]:
    var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=bank_generator.tile_mesh(variant,lod) if lod<3 else far_impostor();mm.instance_count=2200 if lod==3 else 800;mm.visible_instance_count=0
    var holder:=MultiMeshInstance3D.new();holder.multimesh=mm;holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;holder.layers=PlanarReflectionA29.GROUND_LAYER;add_child(holder);bank_meshes["%d-%d"%[variant,lod]]=mm
 super._ready()
func bank_allowed(p:Vector2)->bool:
 return p.y>.25 and p.y<249.75 and ((p.x>423.25 and p.x<426.65) or (p.x>400.25 and p.x<414.65 and not (p.y>119.45 and p.y<126.55)))
func vegetated(x:float,z:float)->bool:
 if x+200.>400.:return false
 return super.vegetated(x,z)
func rebuild()->void:
 super.rebuild()
 if bank_meshes.is_empty() or not is_instance_valid(player):return
 var pos:=Vector2(player.position.x,player.position.z);var used:Dictionary={};bank_blade_tiles=0
 for key in bank_meshes:used[key]=0
 if pos.x+200.>392.:
  var ix:=floori(pos.x/.5);var iz:=floori(pos.y/.5)
  for i in range(-40,41):
   for j in range(-40,41):
    var p:=Vector2((ix+i)*.5+.25,(iz+j)*.5+.25)
    var d:=p.distance_to(pos)
    if d>19.5 or not bank_allowed(p+Vector2(200.,125.)):continue
    var lod:int=1 if d<3.3 else (2 if d<8.5 else 3);var variant:int=posmod(ix+i+iz+j,2)
    var key:String="%d-%d"%[variant,lod]
    var n:int=used[key];var mm:MultiMesh=bank_meshes[key]
    if n>=mm.instance_count:continue
    var angle:float=float(posmod(ix+i+iz+j,4))*PI*.5
    var h:float=(2.3+noise2(p.x,p.y)*1.4) if lod<3 else (1.35+noise2(p.x,p.y)*.85)
    mm.set_instance_transform(n,Transform3D(Basis(Vector3.UP,angle).scaled(Vector3(1.,h,1.)),Vector3(p.x,-.087,p.y)))
    used[key]=n+1;bank_blade_tiles+=1
 for key in bank_meshes:bank_meshes[key].visible_instance_count=used[key]
# Replace the blocky distant photo tuft within the estate with narrow
# geometric blades; the bank has its own dense A24-derived blade patch.
func far_impostor()->ArrayMesh:
 var prev:bool=lawn_trial;lawn_trial=true
 var m:=fine_tuft(true);lawn_trial=prev
 var mat:=m.surface_get_material(0) as ShaderMaterial
 mat.set_shader_parameter("photo",false)
 return m
