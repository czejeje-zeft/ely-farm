extends EstateGeometryA46
class_name EstateGeometryA47
var source_crops:CropFieldA47
func build_crops()->void:
 # Retain exact canonical plan/point arrays. Only replace crop categories
 # with reviewed source in A44; other crop classes remain explicit proxies.
 var old:Array=crop_sites;var remaining:Array=[];var replaced:Array=[]
 for p in old:
  if p[2] in ["feedcrop","grass","solarforage","sela_feed","pumpkin"]:replaced.append(p)
  else:remaining.append(p)
 crop_sites=remaining;super.build_crops();crop_sites=old
 source_crops=CropFieldA47.new();source_crops.name="ActualMaizeForageAndYoungPumpkinFields";add_child(source_crops);source_crops.build(replaced);assert(source_crops.source_count+remaining.size()==old.size())
func update_weather_appearance(sample:Dictionary)->void:
 super.update_weather_appearance(sample)
 if is_instance_valid(source_crops):source_crops.set_climate(sample)

func build_terrain()->void:
 super.build_terrain()
 var mask:=Image.create_empty(1600,1000,false,Image.FORMAT_L8);mask.fill(Color.BLACK)
 for site in crop_sites:
  if site[2] not in ["feedcrop","pumpkin"]:continue
  var x:int=roundi(float(site[0])*4.);var z:int=roundi(float(site[1])*4.)
  mask.fill_rect(Rect2i(x-5,z-5,11,11),Color.WHITE)
 mask.generate_mipmaps();var cultivated:=ImageTexture.create_from_image(mask)
 for mat in terrain_materials:
  var params:Dictionary={}
  for item in mat.shader.get_shader_uniform_list():params[item.name]=mat.get_shader_parameter(item.name)
  mat.shader=load("res://estate_terrain_a47.gdshader")
  for key in params:
   if params[key]!=null:mat.set_shader_parameter(key,params[key])
  mat.set_shader_parameter("cultivated_mask",cultivated);mat.set_shader_parameter("cultivated_enabled",true)
