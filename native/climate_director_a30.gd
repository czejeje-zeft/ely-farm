extends ClimateDirector
class_name ClimateDirectorA30
var home:EstateHomesteadA30
var source_lights:Array[OmniLight3D]=[]
var source_energy:Array[float]=[]
func build_practical_lights(world:EstateGeometry)->void:
 if not home:return
 for n in home.house.interior.find_children("*","OmniLight3D",true,false):source_lights.append(n);source_energy.append(n.light_energy)
func apply_sample()->void:
 super.apply_sample()
 if not candidate or not home:return
 var daylight:float=last_sample.daylight;var inside:bool=home.inside_at(subject.global_position);var near_home:bool=subject.global_position.distance_to(home.global_position)<16.
 for i in range(source_lights.size()):source_lights[i].light_energy=source_energy[i]*(.30+.70*(1.-smoothstep(.1,.65,daylight)))
 if inside and audio_target_db>-70.:audio_target_db-=14.
 if is_instance_valid(rain):
  if near_home:
   rain.emission_box_extents=Vector3(3.,.7,3.15);rain.global_position=home.to_global(home.house.at(3.35,15.,6.55))
  else:rain.emission_box_extents=Vector3(8.,3.,8.)
  (rain.mesh as QuadMesh).size=Vector2(.0055,.22);var m:StandardMaterial3D=rain.mesh.material;m.albedo_color=Color(.70,.82,.89,.07+.11*daylight)
