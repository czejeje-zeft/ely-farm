extends RefCounted
## Existing A55 probe only. Source-plan area and actual material diffuse
## reflectance provide a conservative, well-mixed, window-fed cavity estimate.
## Not a ray-traced GI solver. No global environment/light/material writes.
var probe:ReflectionProbe
var house:Node3D
var home:Node3D
var original:Dictionary={}
var room:Dictionary={}
var latest:Dictionary={}
var installed:=false
static func texture_reflectance(m:StandardMaterial3D)->float:
 assert(m and m.albedo_texture,"actual material and albedo required")
 var im:=m.albedo_texture.get_image()
 assert(im and not im.is_empty())
 if im.is_compressed():assert(im.decompress()==OK)
 var tint:=m.albedo_color.srgb_to_linear()
 var total:=0.
 for y in range(24):
  for x in range(24):
   var px:=mini(im.get_width()-1,int((float(x)+.5)*float(im.get_width())/24.))
   var py:=mini(im.get_height()-1,int((float(y)+.5)*float(im.get_height())/24.))
   var c:Color=im.get_pixel(px,py).srgb_to_linear()*tint
   total+=.2126*c.r+.7152*c.g+.0722*c.b
 return clampf(total/576.,0.,1.)
static func cavity(plan:Dictionary,plaster_rho:float,wood_rho:float,source_glass_alpha:float,door_open:bool=false)->Dictionary:
 var liv:Dictionary={}
 for r in plan.rooms:
  if r.id=="living":liv=r;break
 assert(not liv.is_empty() and liv.rects.size()==2)
 var a:Array=liv.rects[0];var b:Array=liv.rects[1]
 # R4 living+dining L shares the short edge, actual source union (not 2x area).
 assert(is_equal_approx(float(a[0])+float(a[2]),float(b[0])) and is_equal_approx(float(a[1]),float(b[1])) and float(b[3])<=float(a[3]))
 var area:float=float(a[2])*float(a[3])+float(b[2])*float(b[3])
 var perimeter:float=2.*(float(a[2])+float(a[3])+float(b[2])+float(b[3])-float(b[3]))
 var walls:float=perimeter*float(plan.wall_height)
 var glass_net:=0.;var gross:=0.;var door_area:=0.;var matched:Array=[]
 for w in plan.walls:
  for o in w.openings:
   if o.id in ["living-glass-west","living-glass-east","living-west"]:
    var wid:float=float(o.end)-float(o.start);var height:=float(o.height)
    gross+=wid*height;glass_net+=(wid-.07)*(height-.07);matched.append(o.id) # exact frame margin in source build_window().
   elif o.id=="front-entry":door_area=(float(o.end)-float(o.start))*float(o.height)
 assert(matched.size()==3 and door_area>0. and glass_net>0. and walls>glass_net)
 var open_area:float=door_area if door_open else 0.
 var internal_surface:=2.*area+walls
 # Area fraction is a diffuse escape proxy (upper bound, ignores overhang,
 # furnishings and connected rooms). Alpha proxy is the actual source
 # scene's glass transmission, not a measured optical property.
 var F:float=(glass_net+open_area)/internal_surface
 var T:float=(glass_net*(1.-source_glass_alpha)+open_area)/internal_surface
 var opaque_wall:=walls-glass_net-open_area
 var rho:float=(plaster_rho*(opaque_wall+area)+wood_rho*area)/(opaque_wall+2.*area)
 var ratio:float=clampf(T/maxf(.001,1.-rho*(1.-F)),0.,1.)
 return {"room_area_m2":area,"room_perimeter_m":perimeter,"wall_area_m2":walls,"cavity_surface_m2":internal_surface,"gross_glazing_m2":gross,"net_glazing_m2":glass_net,"front_door_m2":door_area,"door_open":door_open,"escape_fraction":F,"transmitted_fraction":T,"plaster_diffuse_reflectance":plaster_rho,"wood_diffuse_reflectance":wood_rho,"area_weighted_reflectance":rho,"local_ambient_ratio":ratio,"glass_alpha_proxy":source_glass_alpha,"actual_source_windows":matched,"approximation":"well-mixed diffuse cavity; ignores overhang, furniture and adjacent rooms"}
func install(existing_probe:ReflectionProbe,actual_home:Node3D)->Dictionary:
 assert(not installed and is_instance_valid(existing_probe) and is_instance_valid(actual_home))
 probe=existing_probe;home=actual_home;house=home.get("house")
 var plan:Dictionary=house.get("plan");var mats:Dictionary=house.get("mats")
 assert(mats.plaster is StandardMaterial3D and mats.wood is StandardMaterial3D and mats.glass is StandardMaterial3D)
 var plaster:=texture_reflectance(mats.plaster);var wood:=texture_reflectance(mats.wood);var a:float=mats.glass.albedo_color.a
 room={"closed":cavity(plan,plaster,wood,a,false),"open":cavity(plan,plaster,wood,a,true)}
 original={"transform":probe.global_transform,"size":probe.size,"interior":probe.interior,"blend":probe.blend_distance,"ambient_mode":probe.ambient_mode,"ambient_color":probe.ambient_color,"ambient_energy":probe.ambient_color_energy,"update_mode":probe.update_mode,"intensity":probe.intensity}
 var living:Dictionary={}
 for r in plan.rooms:
  if r.id=="living":living=r;break
 var p:Array=living.rects[0]
 assert(is_equal_approx(float(p[0]),0.) and is_equal_approx(float(p[1]),4.5) and is_equal_approx(float(p[2]),8.5) and is_equal_approx(float(p[3]),4.5) and is_equal_approx(float(plan.floor_level),.12) and is_equal_approx(float(plan.wall_height),2.8))
 # Tight room primary rectangle. Probe faces lie within wall solids at
 # west x=.015 and courtyard z=8.98, not on exterior faces x=-.10/z=9.10.
 # Actual floor finish y=.134, ceiling underside y=2.925. Margin within
 # wall/floor/ceiling makes indoor faces active without leaking outdoors.
 var minp:=Vector3(float(p[0])+.015,float(plan.floor_level)-.065,float(p[1]))
 var maxp:=Vector3(float(p[0])+float(p[2]),float(plan.roof_level)-.11,float(p[1])+float(p[3])-.02)
 var center:Vector3=(minp+maxp)*.5
 probe.global_transform=Transform3D(home.global_basis.orthonormalized(),home.to_global(house.call("at",center.x,center.z,center.y)))
 probe.size=maxp-minp;probe.interior=true;probe.blend_distance=.055;probe.update_mode=ReflectionProbe.UPDATE_ONCE;probe.ambient_mode=ReflectionProbe.AMBIENT_COLOR
 room["probe_min_plan_xyz"]=minp;room["probe_max_plan_xyz"]=maxp;room["probe_size"]=probe.size;room["probe_blend_m"]=probe.blend_distance
 room["actual_material_paths"]={"plaster":mats.plaster.albedo_texture.resource_path,"wood":mats.wood.albedo_texture.resource_path}
 installed=true;return room.duplicate(true)
func apply(s:Dictionary,env:Environment)->Dictionary:
 assert(installed and is_instance_valid(probe) and env)
 var doors:Dictionary=house.get("doors");var door:Variant=doors.get("front-entry")
 var open:bool=is_instance_valid(door) and bool(door.get("opened"))
 var data:Dictionary=room.open if open else room.closed
 # Same current environment energy and palette are retained. GLES3 custom
 # probe RGB is used in linear space, multiplied by the existing global
 # ambient energy; this factor attenuates only room diffuse ambient.
 var amount:float=smoothstep(.12,.72,float(s.daylight))
 var energy:float=lerpf(1.,float(data.local_ambient_ratio),amount)
 probe.ambient_color=env.ambient_light_color.srgb_to_linear()
 probe.ambient_color_energy=energy
 latest={"door_open":open,"daylight":s.daylight,"local_ambient_ratio":data.local_ambient_ratio,"applied_local_ratio":energy,"global_ambient_energy_unchanged":env.ambient_light_energy,"global_ambient_color_unchanged":env.ambient_light_color.to_html(),"probe_ambient_mode":probe.ambient_mode,"fixture_or_material_writes":false}
 return latest.duplicate(true)
func restore()->void:
 if not installed:return
 probe.global_transform=original.transform;probe.size=original.size;probe.interior=original.interior;probe.blend_distance=original.blend
 probe.ambient_mode=original.ambient_mode;probe.ambient_color=original.ambient_color;probe.ambient_color_energy=original.ambient_energy;probe.update_mode=original.update_mode;probe.intensity=original.intensity
 installed=false
