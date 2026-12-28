extends EstateGeometryA42
class_name EstateGeometryA45
const PONDS:Array=[Rect2(290.,202.,12.,10.),Rect2(330.,203.,10.,8.)]
var pond_meshes:Array[MeshInstance3D]=[]
var pond_banks:Array[MeshInstance3D]=[]
var pond_replacements:Array=[]
var removed_concept_planes:int=0
func plane_rect(x:float,z:float,w:float,d:float,h:float,mat:Material)->MeshInstance3D:
 # The previous architecture builder also drew oversized cyan concept
 # rectangles above the physical pond. Suppress only those exact visuals.
 if is_equal_approx(h,.09) and ((x==288. and z==201. and w==24. and d==12.) or (x==329. and z==201. and w==17. and d==12.)):
  var n:=MeshInstance3D.new();n.name="RemovedConceptPond";add_child(n);removed_concept_planes+=1;return n
 return super.plane_rect(x,z,w,d,h,mat)
func collider(x:float,z:float,w:float,d:float,h:float,base:float=0.)->void:
 if not is_equal_approx(h,.26) or not is_equal_approx(base,-.22):super.collider(x,z,w,d,h,base);return
 var cells:Array=[Rect2(x,z,w,d)]
 for pond in PONDS:
  var result:Array=[]
  for cell in cells:
   var c:Rect2=cell;var a:Rect2=c.intersection(pond)
   if not a.has_area():result.append(c);continue
   for shape in [Rect2(c.position.x,c.position.y,a.position.x-c.position.x,c.size.y),Rect2(a.end.x,c.position.y,c.end.x-a.end.x,c.size.y),Rect2(a.position.x,c.position.y,a.size.x,a.position.y-c.position.y),Rect2(a.position.x,a.end.y,a.size.x,c.end.y-a.end.y)]:
    if shape.has_area():result.append(shape)
  cells=result
 for cell in cells:super.collider(cell.position.x,cell.position.y,cell.size.x,cell.size.y,h,base)
func build_terrain()->void:
 super.build_terrain()
 for mat in terrain_materials:
  var params:Dictionary={}
  for item in mat.shader.get_shader_uniform_list():
   var key:String=item.name;params[key]=mat.get_shader_parameter(key)
  mat.shader=load("res://estate_terrain_a45.gdshader")
  for key in params:
   if params[key]!=null:mat.set_shader_parameter(key,params[key])
func build(progress:Callable)->void:
 await super.build(progress)
 for pond in PONDS:
  var r:Rect2=pond
  var proxy:=EstateProxyReplacementA32.new(r.grow(.29));proxy.min_height=-.10;proxy.max_height=.85
  proxy.apply(roots["farm"],read_data(WM+"models/farm-instances.json"));pond_replacements.append(proxy.audit())
  assert(proxy.cleared_triangles>0 or proxy.cleared_instances>0)
  build_pond(r)
  if DisplayServer.get_name()!="headless":plant_bank(r)
 assert(removed_concept_planes==2);print("A45_RECESSED_PONDS ",pond_replacements," concept planes removed ",removed_concept_planes)
func corners(r:Rect2,y:float)->Array[Vector3]:
 return [v(r.position.x,r.position.y,y),v(r.end.x,r.position.y,y),v(r.end.x,r.end.y,y),v(r.position.x,r.end.y,y)]
func tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
 for p in [a,b,c]:
  st.set_uv(Vector2(p.x,p.z));st.add_vertex(p)
func build_pond(r:Rect2)->void:
 var outer:=corners(r,.04);var inner:=corners(r.grow(-.85),-.56)
 var bank_mat:=hydrography.bank_material.duplicate() as ShaderMaterial
 var params:Dictionary={}
 for u in bank_mat.shader.get_shader_uniform_list():params[u.name]=bank_mat.get_shader_parameter(u.name)
 bank_mat.shader=load("res://pond_bank_a45.gdshader")
 for key in params:bank_mat.set_shader_parameter(key,params[key])
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(bank_mat)
 for i in range(4):
  var j:=(i+1)%4;tri(st,outer[i],outer[j],inner[j]);tri(st,outer[i],inner[j],inner[i])
 tri(st,inner[0],inner[1],inner[2]);tri(st,inner[0],inner[2],inner[3]);st.generate_normals();st.generate_tangents()
 var n:=MeshInstance3D.new();n.mesh=st.commit();n.name="PhysicalPondBed";n.layers=PlanarReflectionA29.GROUND_LAYER;add_child(n);n.create_trimesh_collision();pond_banks.append(n)
 var water:=ShaderMaterial.new();water.shader=load("res://pond_a45.gdshader");water.set_shader_parameter("waves",hydrography.wave_texture);water.set_shader_parameter("flow_map",hydrography.flow_texture);water.set_shader_parameter("panorama",environment_panorama());water.set_shader_parameter("wave_scale",.65);water.set_shader_parameter("water_tint",Color("#435740"));water.set_shader_parameter("pond_rect",Vector4(r.position.x,r.position.y,r.end.x,r.end.y))
 var wet:=r.grow(-.315);var surface:=plane_rect(wet.position.x,wet.position.y,wet.size.x,wet.size.y,-.18,water);surface.name="ShallowPondWater";surface.layers=1<<19;surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;pond_meshes.append(surface)

func plant_bank(r:Rect2)->void:
 # Source CC0 reed clumps visually soften the edges; south bank access
 # is deliberately clear. Do not plant in the physical walking apron.
 var pack:=load("res://assets/generated/crop-a44-native/common-reed-lod1.glb") as PackedScene
 assert(pack)
 var i:int=0
 for pos in [Vector2(r.position.x+.8,r.position.y+.20),Vector2(r.end.x-1.25,r.position.y+.18),Vector2(r.end.x-.18,r.position.y+2.2),Vector2(r.end.x-.18,r.end.y-2.4)]:
  var n:=pack.instantiate() as Node3D;n.name="SourceReedBank";n.position=v(pos.x,pos.y,.045);var k:=.48+float(i%3)*.10;n.scale=Vector3.ONE*k;n.rotation.y=float(i)*1.93;add_child(n);assert(CropA44Material.adapt(n,3.17)>0);i+=1
