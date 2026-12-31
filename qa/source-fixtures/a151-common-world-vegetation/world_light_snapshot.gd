extends RefCounted
# QA-only; no renderer/material mutation. Constructor retains exact authority identity.
const SCHEMA = "world_light_v1"
const AUTHORITY = "A121R2_A55_QA"
const META = "world_light_snapshot_qa"
const SKY_KEYS = ["clear_panorama","cloudy_panorama","photo_clear","photo_sparse","cloud_mix","daylight","twilight","rain_amount","solar_direction","solar_disk_visibility","solar_anchor_u","cloud_drift_u","sky_irradiance_ratio"]
const MOON_KEYS = ["moon_direction","moon_north","moon_radius","moon_visibility","solar_direction","daylight","sky_distance"]
var _world:WeakRef
var _director:WeakRef
var _sample:Dictionary
var _ordinal:int
var _payload:Dictionary
var _hash:String

static func normalized(v:Variant)->Variant:
 match typeof(v):
  TYPE_DICTIONARY:
   var out:Dictionary={}
   for k in v:out[str(k)]=normalized(v[k])
   return out
  TYPE_ARRAY:
   var arr:Array=[]
   for item in v:arr.append(normalized(item))
   return arr
  TYPE_VECTOR2:return [v.x,v.y]
  TYPE_VECTOR3:return [v.x,v.y,v.z]
  TYPE_VECTOR4:return [v.x,v.y,v.z,v.w]
  TYPE_COLOR:return [v.r,v.g,v.b,v.a]
  TYPE_BASIS:return [normalized(v.x),normalized(v.y),normalized(v.z)]
  TYPE_OBJECT:
   if v is Resource:return {"path":v.resource_path,"id":str(v.get_instance_id())}
   return null
  TYPE_FLOAT,TYPE_INT,TYPE_BOOL,TYPE_STRING,TYPE_NIL:return v
  _:return str(v)

static func digest(v:Variant)->String:
 return JSON.stringify(normalized(v),"",true,true).sha256_text()

static func read_live(w:Object,d:Object,s:Dictionary)->Dictionary:
 if not is_instance_valid(w) or not is_instance_valid(d):return {}
 if w.get("climate_director")!=d:return {}
 var g:Object=w.get("geometry")
 if not is_instance_valid(g):return {}
 var e:Environment=g.get("world_environment")
 var sun:DirectionalLight3D=g.get("sun")
 var sky:ShaderMaterial=d.get("sky_shader")
 var binding:Object=d.get("celestial_binding110")
 if not is_instance_valid(e) or not is_instance_valid(sun) or not is_instance_valid(sky) or not is_instance_valid(binding):return {}
 if not sun.is_inside_tree():return {}
 if not binding.get("photo_enabled") or sky.shader.resource_path!="res://climate_sky_a121r2_photo_candidate.gdshader":return {}
 var disk:ShaderMaterial=binding.get("disk_material")
 var moon:MeshInstance3D=binding.get("moon_mesh")
 if not is_instance_valid(disk) or not is_instance_valid(moon):return {}
 var sky_values:Dictionary={}
 for k in SKY_KEYS:sky_values[k]=sky.get_shader_parameter(k)
 var moon_values:Dictionary={}
 for k in MOON_KEYS:moon_values[k]=disk.get_shader_parameter(k)
 var env:Dictionary={}
 for k in ["background_mode","background_energy_multiplier","ambient_light_source","ambient_light_color","ambient_light_energy","ambient_light_sky_contribution","reflected_light_source","tonemap_mode","tonemap_exposure","tonemap_white","adjustment_enabled","adjustment_brightness","adjustment_contrast","adjustment_saturation","fog_enabled","fog_light_color","fog_light_energy","fog_density","fog_sky_affect","volumetric_fog_enabled","volumetric_fog_density"]:
  env[k]=e.get(k)
 var lights:Dictionary={"basis":sun.global_basis,"energy":sun.light_energy,"color":sun.light_color,"shadow_enabled":sun.shadow_enabled,"shadow_blur":sun.shadow_blur,"angular_distance":sun.light_angular_distance,"shadow_mode":sun.directional_shadow_mode,"shadow_max_distance":sun.directional_shadow_max_distance}
 return normalized({"sample":s,"binding":binding.get("last"),"environment":env,"primary":lights,"sky":sky_values,"moon":moon_values,"moon_visible":moon.visible,"renderer":RenderingServer.get_current_rendering_method(),"sky_shader":sky.shader,"environment_id":str(e.get_instance_id()),"sun_id":str(sun.get_instance_id()),"world_id":str(w.get_instance_id()),"director_id":str(d.get_instance_id())})

static func capture_authoritative(w:Object,d:Object,ordinal:int):
 if ordinal<=0 or not is_instance_valid(w) or not is_instance_valid(d):return null
 var s:Dictionary=d.get("last_sample").duplicate(true)
 if not s.has_all(["daylight","rain","cloud","solar","nominal_local_unix"]):return null
 var values:Dictionary=read_live(w,d,s)
 if values.is_empty():return null
 var wanted_energy:float=lerpf(.105,.37,float(s.daylight))*lerpf(1.,.88,float(s.rain))
 var wanted_color:Color=Color("#8192b7").lerp(Color("#e6e6e5"),float(s.daylight))
 var e:Environment=w.get("geometry").get("world_environment")
 if e.ambient_light_source!=Environment.AMBIENT_SOURCE_COLOR or not is_equal_approx(e.ambient_light_energy,wanted_energy) or not e.ambient_light_color.is_equal_approx(wanted_color):return null
 var obj=load("res://qa/world-light/world_light_snapshot.gd").new()
 obj._world=weakref(w);obj._director=weakref(d);obj._sample=s;obj._ordinal=ordinal;obj._payload=values;obj._hash=digest(values)
 return obj

func sample()->Dictionary:return _sample.duplicate(true)
func payload()->Dictionary:return _payload.duplicate(true)
func receipt()->Dictionary:
 return {"schema":SCHEMA,"authority":AUTHORITY,"snapshot_instance_id":str(get_instance_id()),"sample_id":_ordinal,"fingerprint_sha256":_hash}
func verify_authoritative(w:Object)->bool:
 if _world==null or _director==null or _world.get_ref()!=w:return false
 if not is_instance_valid(w) or not w.has_meta(META) or w.get_meta(META)!=self:return false
 var d:Object=_director.get_ref()
 if not is_instance_valid(d) or w.get("climate_director")!=d or d.get("current_snapshot_qa")!=self:return false
 var s:Dictionary=d.get("last_sample")
 if digest(s)!=digest(_sample):return false
 var actual:Dictionary=read_live(w,d,s)
 return not actual.is_empty() and digest(actual)==_hash
