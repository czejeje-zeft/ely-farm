extends EstateGrassA40
class_name EstateGrassA43
# All close and mid grass is opaque curved geometry with real leaf photo
# strips, not black-edged cut-out clumps. Stable world tile IDs + explicit
# per-tile frustum culling; far turf stays on the photographic ground layer.
var geom_batches:Dictionary={}
var materials:Array[ShaderMaterial]=[]
var generator:GrassA24Field
var previous_dir:=Vector3.ZERO
var draw_tick:float=0.
var vertices_budget:int=0
var frustum_rejected:int=0
func _ready()->void:
 var t:=load("res://assets/generated/world/vegetation-mask.png") as Texture2D;mask=t.get_image()
 if mask.is_compressed():mask.decompress()
 if DisplayServer.get_name()=="headless":return
 generator=GrassA24Field.new()
 add_child(generator)
 for variant in range(2):
  for lod in range(3):
   var mesh:=generator.tile_mesh(variant,lod)
   var mat:=ShaderMaterial.new();mat.shader=preload("res://grass_a43_blade.gdshader")
   mat.set_shader_parameter("leaf_color",load("res://assets/generated/grass-a24/bermuda-leaf-%d-color.png"%(variant+9)))
   mat.set_shader_parameter("leaf_normal",load("res://assets/generated/grass-a24/bermuda-leaf-%d-normal.png"%(variant+9)))
   mat.set_shader_parameter("shade_map",load("res://assets/generated/world/canopy-shade.png"));mat.set_shader_parameter("lod",float(lod));mesh.surface_set_material(0,mat);materials.append(mat)
   var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=[220,480,1600][lod];mm.visible_instance_count=0
   var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.layers=PlanarReflectionA29.GROUND_LAYER;add_child(n);geom_batches["%d-%d"%[variant,lod]]=mm
 rebuild()
func patch_allowed(p:Vector2)->bool:
 if p.x+200.>400.:return bank_allowed(p+Vector2(200.,125.))
 return vegetated(p.x,p.y)
func rebuild()->void:
 if geom_batches.is_empty() or not is_instance_valid(player):return
 var camera:=get_viewport().get_camera_3d();if camera==null:return
 var center:=Vector2(camera.global_position.x,camera.global_position.z)
 old_pos=player.position;previous_dir=-camera.global_transform.basis.z
 near_count=0;middle_count=0;fill_count=0;far_count=0;vertices_budget=0;frustum_rejected=0
 var used:Dictionary={};for k in geom_batches:used[k]=0
 var ix:=floori(center.x/.50);var iz:=floori(center.y/.50)
 for i in range(-30,31):
  for j in range(-30,31):
   var p:=Vector2((ix+i+.5)*.5,(iz+j+.5)*.5);var d:=p.distance_to(center)
   if d>14.8 or not patch_allowed(p):continue
   var world:=Vector3(p.x,.045 if p.x+200.<400. else -.082,p.y)
   if d>1.2 and not camera.is_position_in_frustum(world):
    var visible_tile:=false
    for c in [Vector3(-.37,.15,-.37),Vector3(-.37,.15,.37),Vector3(.37,.15,-.37),Vector3(.37,.15,.37)]:
     if camera.is_position_in_frustum(world+c):visible_tile=true;break
    if not visible_tile:frustum_rejected+=1;continue
   var rnd:=noise2(p.x,p.y)
   if d>10.2 and rnd<smoothstep(10.2,14.8,d):continue
   var lod:int=0 if d<1.55+rnd*.45 else 1 if d<4.0+rnd*.65 else 2
   var variant:int=posmod(ix+i+iz+j,2);var key:="%d-%d"%[variant,lod];var mm:MultiMesh=geom_batches[key];var index:int=used[key]
   if index>=mm.instance_count:continue
   var wild:=p.x+200.>400.
   var h:float=(1.55+noise2(p.y,p.x)*1.18) if wild else .95+rnd*.70
   if lod==2:h*=1.03
   var angle:float=float(posmod(ix+i+iz+j,4))*PI*.5
   mm.set_instance_transform(index,Transform3D(Basis(Vector3.UP,angle).scaled(Vector3(1.,h,1.)),world));used[key]=index+1
   vertices_budget+=int(generator.mesh_stats[key].triangles)
   if lod==0:near_count+=1
   elif lod==1:middle_count+=1
   else:far_count+=1
 for k in geom_batches:geom_batches[k].visible_instance_count=used[k]
 fill_count=near_count+middle_count
func _process(dt:float)->void:
 if not is_instance_valid(player):return
 draw_tick+=dt;if draw_tick<.16:return
 draw_tick=0.
 var c:=get_viewport().get_camera_3d()
 if c and (player.position.distance_to(old_pos)>.55 or (-c.global_transform.basis.z).dot(previous_dir)<.98):rebuild()
func set_wind_force(strength:float,light:float=1.0)->void:
 for m in materials:m.set_shader_parameter("wind_strength",clampf(strength,.2,3.));m.set_shader_parameter("climate_light",clampf(light,.04,1.))
func stats_a43()->Dictionary:
 return {"near_tiles":near_count,"middle_tiles":middle_count,"far_tiles":far_count,"budget_triangles":vertices_budget,"frustum_rejected_tiles":frustum_rejected}
