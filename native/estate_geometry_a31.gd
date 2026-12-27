extends EstateGeometryA30
class_name EstateGeometryA31
# Keep measured 400 x 250 coordinates identical. New road and vegetation
# materials replace only the flat prior look; no hidden terrain or structures.
var card_shaders:Array[ShaderMaterial]=[]
var road_materials:Array[ShaderMaterial]=[]
var surface_cache:Dictionary={}
func surface(key:String)->ShaderMaterial:
 if surface_cache.has(key):return surface_cache[key]
 var m:=ShaderMaterial.new();m.shader=preload("res://road_surface_a31.gdshader")
 var path:="res://assets/generated/road-a31/" if key=="asphalt" else "res://assets/generated/crop-a16/"
 var diffuse:="asphalt-diffuse.jpg" if key=="asphalt" else "gravel_ground_01-diffuse.jpg"
 var normal:="asphalt-nor_gl.jpg" if key=="asphalt" else "gravel_ground_01-nor_gl.jpg"
 var rough:="asphalt-rough.jpg" if key=="asphalt" else "gravel_ground_01-rough.jpg"
 if key=="verge" or key=="outer":
  path="res://assets/generated/terrain/";diffuse="lawn_v5_diff.jpg";normal="lawn_v5_normal.jpg";rough="lawn_v5_rough.jpg"
 var rough_tex:Texture2D=load(path+rough) if ResourceLoader.exists(path+rough) else load("res://assets/generated/crop-a16/gravel_ground_01-rough.jpg")
 m.set_shader_parameter("surface_color",load(path+diffuse));m.set_shader_parameter("surface_normal",load(path+normal));m.set_shader_parameter("surface_rough",rough_tex)
 m.set_shader_parameter("verge_color",load("res://assets/generated/terrain-scans/mud_forest/diffuse.jpg"));m.set_shader_parameter("scale_m",2. if key=="asphalt" else 1.4);m.set_shader_parameter("is_asphalt",key=="asphalt");m.set_shader_parameter("is_verge",key in ["verge","outer"]);surface_cache[key]=m;road_materials.append(m);return m
func plane_rect(x:float,z:float,w:float,d:float,h:float,mat:Material)->MeshInstance3D:
 if is_equal_approx(x,416.) and is_equal_approx(w,6.) and d>=500.:mat=surface("asphalt")
 elif (is_equal_approx(x,415.) or is_equal_approx(x,422.)) and is_equal_approx(w,1.) and d>=500.:mat=surface("gravel")
 elif is_equal_approx(x,415.) and is_equal_approx(w,12.) and d>=200.:mat=surface("verge")
 elif is_equal_approx(x,400.) and is_equal_approx(w,15.) and d>=250.:mat=surface("verge")
 elif h<-.085 and (w>=400. or d>=500.) and mat is StandardMaterial3D:mat=surface("outer")
 return super.plane_rect(x,z,w,d,h,mat)
func build_trees()->void:
 super.build_trees()
 for original in foliage.card_mats:
  var m:=ShaderMaterial.new();m.shader=preload("res://forest_card_a31.gdshader")
  m.set_shader_parameter("canopy",original.albedo_texture);m.set_shader_parameter("tint",Color("#e8f0d7"));card_shaders.append(m)
 for card in foliage.cards:
  var old:=card.multimesh.mesh.surface_get_material(0)
  # The batch uses an override of the original StandardMaterial3D.
  if card.material_override:old=card.material_override
  var i:=foliage.card_mats.find(old)
  if i>=0:card.material_override=card_shaders[i]
func update_weather_appearance(sample:Dictionary)->void:
 var humidity:float=clampf(float(sample.rain),0.,1.);var light:float=lerpf(.1,1.,float(sample.daylight))*lerpf(1.,.72,humidity)
 for m in card_shaders:
  m.set_shader_parameter("humidity",humidity);m.set_shader_parameter("climate_light",light)
 for m in road_materials:m.set_shader_parameter("wetness",float(sample.wetness))

func build_terrain()->void:
 super.build_terrain()
 # A30 left a 13 cm open side between the exterior ground plane (-.09)
 # and the river bank top (.04). Connect both exact cross-section ends.
 for edge in [427.,447.]:
  var toward:float=-1. if edge==427. else 1.
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var a:=v(edge+toward*.55,-500.,-.092);var b:=v(edge,-500.,.04);var c:=v(edge,750.,.04);var d:=v(edge+toward*.55,750.,-.092)
  for pt in ([a,b,c,a,c,d] if toward<0. else [a,c,b,a,d,c]):st.set_uv(Vector2(pt.x,pt.z));st.add_vertex(pt)
  st.generate_normals();st.generate_tangents()
  var lip:=MeshInstance3D.new();lip.mesh=st.commit();lip.material_override=surface("verge");lip.layers=PlanarReflectionA29.GROUND_LAYER;lip.name="ContinuousRiverBankLip";add_child(lip)
