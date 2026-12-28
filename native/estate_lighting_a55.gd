extends Node3D
class_name EstateLightingA55
# Meter-scale fixture plan: diffuse practicals, actual downward light and
# limited active shadows. Clock-driven daylight/night fades, not fake window sprites.
var home:EstateHomesteadA30
var world:EstateGeometry
var clock:WorldClimate
var entries:Array[Dictionary]=[]
var legacy:Array[OmniLight3D]=[]
var fixture_count:int=0
var timer:float=0.
var shadow_budget:int=3
var optimized_mode:bool=false
var dark_trim:StandardMaterial3D
var metal_trim:StandardMaterial3D
var shade:StandardMaterial3D
var current_sample:Dictionary={}
func make_material(c:Color,r:float,m:float=0.)->StandardMaterial3D:
 var s:=StandardMaterial3D.new();s.albedo_color=c;s.roughness=r;s.metallic=m;return s
func setup(h:EstateHomesteadA30,g:EstateGeometry,c:WorldClimate)->void:
 home=h;world=g;clock=c;dark_trim=make_material(Color("#302d27"),.52,.35);metal_trim=make_material(Color("#887151"),.45,.55);shade=make_material(Color("#e4dfcc"),.82)
 for n in home.house.interior.find_children("*","OmniLight3D",true,false):legacy.append(n);n.hide()
 # 17 individually planned rooms; fixture positions match the canonical plan.
 for room in home.house.plan.rooms:
  var id:String=room.id;var category:String=room.category;var best:Array=room.rects[0]
  for r in room.rects:
   if r[2]*r[3]>best[2]*best[3]:best=r
  if id=="living":
   ceiling("living-lounge",home.house.at(2.0,7.25,2.78),Color("#ffdaa6"),1.00,4.5,"living")
   ceiling("dining-fill",home.house.at(6.85,7.30,2.78),Color("#ffdfb8"),.70,3.6,"living")
   pendant("dining-pendant",home.house.at(5.42,7.22,2.04),Color("#ffdca5"),1.3,4.1)
  elif id=="kitchen":
   ceiling("kitchen-ceiling",home.house.at(8.7,10.3,2.78),Color("#fff0d4"),1.1,4.5,"food");pendant("kitchen-counter",home.house.at(8.7,11.62,2.04),Color("#fff0d7"),.95,3.7)
  elif id=="bakery" or id=="workshop":
   for x in [float(best[0])+float(best[2])*.30,float(best[0])+float(best[2])*.72]:ceiling(id+"-task",home.house.at(x,best[1]+best[3]*.5,2.78),Color("#f2f5f0"),1.25,4.7,"work")
  elif id=="hall":
   for x in [2.0,6.0,10.0,13.5]:ceiling("hall-recessed",home.house.at(x,4.68,2.78),Color("#ffe1b2"),.48,2.8,"hall")
  elif id=="library":
   ceiling("library-warm",home.house.at(10.0,7.1,2.78),Color("#ffdfb1"),.88,4.,"library")
  elif id=="office":
   ceiling("office-ceiling",home.house.at(13.1,2.0,2.78),Color("#f9ebd3"),.90,4.3,"office")
  else:
   var col:=Color("#ffe0b0") if id in ["master","bed2","bed3"] else Color("#fff1dc");var power:float=.78 if id in ["master","bed2","bed3"] else .92 if room.category=="wet" else .62
   ceiling(id+"-ceiling",home.house.at(best[0]+best[2]*.5,best[1]+best[3]*.5,2.78),col,power,clampf(maxf(best[2],best[3])*.95+1.4,2.2,4.8),id)
 # Actual original bedside and desk fixtures now have practical light sources.
 for p in [[2.20,3.08],[5.20,2.75],[8.68,2.75]]:practical("bedside",home.house.at(p[0],p[1],.81),Color("#ffcd93"),.19,2.1,"bedside")
 practical("desk-lamp",home.house.at(13.85,.65,1.36),Color("#fff0da"),.26,2.1,"office")
 # Three actual living room windows. These modest wide lights approximate
 # diffuse daylight through openings on the lightweight renderer, not GI.
 daylight_window(home.house.at(.19,7.20,1.84),Vector3(1.,-.28,0.),Color("#d9e8ef"),.31)
 daylight_window(home.house.at(1.48,8.83,1.82),Vector3(.08,-.30,-1.),Color("#e5eced"),.31)
 daylight_window(home.house.at(5.33,8.83,1.82),Vector3(-.10,-.30,-1.),Color("#e5eced"),.30)
 # External warm fixtures: real geometry, light on steps/deck, no direct glare
 # into livestock pens. Bollards stand outside the measured walking path.
 for x in [.52,6.50]:sconce("porch-wall",home.house.at(x,9.24,2.12),Vector3(0.,-1.,.12),Color("#ffd19a"),.82,3.7)
 for x in [1.1,5.9]:ceiling("deck-recessed",home.house.at(x,10.40,2.68),Color("#ffe0b7"),.55,3.4,"outside")
 for i in range(6):
  var z:float=12.35+float(i)*2.20;var x:float=home.path_x(z)+(1.02 if i%2==0 else -1.02);bollard("path-"+str(i),home.house.at(x,z,.02))
 for p in [[8.0,14.7],[13.1,14.7]]:bollard("roof-terrace",home.house.at(p[0],p[1],3.12))
 # Meter-scale industrial task lights in service/loading zones, shielded beam.
 for spec in [["garage",136.,59.1,3.05],["workshop",341.7,39.0,3.6],["feed-bank",191.5,153.0,3.7],["main-gate",398.5,119.1,2.7]]:
  floodlight(str(spec[0]),world.v(spec[1],spec[2],spec[3]))
 apply(clock.sample());print("A55_LIGHT_RIG fixtures=",fixture_count," sources=",entries.size()," old_hidden=",legacy.size())
func fixture_material(color:Color)->StandardMaterial3D:
 var m:=make_material(color,.52);m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=0.;return m
func cylinder_at(parent:Node3D,at:Vector3,top:float,bottom:float,height:float,mat:Material)->MeshInstance3D:
 var n:=MeshInstance3D.new();var mesh:=CylinderMesh.new();mesh.top_radius=top;mesh.bottom_radius=bottom;mesh.height=height;mesh.radial_segments=20;mesh.material=mat;n.mesh=mesh;n.position=at;parent.add_child(n);return n
func box_at(parent:Node3D,at:Vector3,size:Vector3,mat:Material)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;b.material=mat;n.mesh=b;n.position=at;parent.add_child(n)
func local_holder(id:String,pos:Vector3)->Node3D:
 var n:=Node3D.new();n.name=id;add_child(n);n.global_position=home.to_global(pos);return n
func spot_at(holder:Node3D,pos:Vector3,dir:Vector3,col:Color,power:float,reach:float,group:String,mat:Material=null,shadow:bool=true)->void:
 var l:=SpotLight3D.new();l.position=pos;l.light_color=col;l.light_energy=0.;l.spot_range=reach;l.spot_angle=58. if group!="daylight" else 63.;l.spot_attenuation=.8;l.spot_angle_attenuation=.72;l.shadow_enabled=false;l.shadow_blur=1.7;l.light_specular=.45;holder.add_child(l);l.look_at(l.global_position+dir,Vector3.FORWARD if absf(dir.normalized().dot(Vector3.UP))>.94 else Vector3.UP)
 entries.append({"light":l,"power":power,"group":group,"material":mat,"shadow":shadow})
func omni_at(holder:Node3D,pos:Vector3,col:Color,power:float,reach:float,group:String,mat:Material=null,aux:bool=false)->void:
 var l:=OmniLight3D.new();l.position=pos;l.light_color=col;l.light_energy=0.;l.omni_range=reach;l.omni_attenuation=1.5;l.light_specular=.35;l.shadow_enabled=false;holder.add_child(l);entries.append({"light":l,"power":power,"group":group,"material":mat,"shadow":false,"aux":aux})
func ceiling(id:String,pos:Vector3,col:Color,power:float,reach:float,group:String)->void:
 var n:=local_holder(id,pos);var m:=fixture_material(col);cylinder_at(n,Vector3.ZERO,.115,.125,.036,dark_trim);cylinder_at(n,Vector3(0,-.026,0),.105,.105,.022,m);cylinder_at(n,Vector3(0,-.018,0),.122,.122,.012,metal_trim);fixture_count+=1;spot_at(n,Vector3(0,-.055,0),Vector3.DOWN,col,power,reach,group,m);omni_at(n,Vector3(0,-.07,0),col,power*.34,reach*.82,group,null,true)
func pendant(id:String,pos:Vector3,col:Color,power:float,reach:float)->void:
 # Existing actual pendant source mesh is retained; add actual emitting bulb.
 var n:=local_holder(id,pos);var m:=fixture_material(col);cylinder_at(n,Vector3(0,.025,0),.075,.075,.035,m);fixture_count+=1;spot_at(n,Vector3(0,-.055,0),Vector3.DOWN,col,power,reach,"pendant",m);omni_at(n,Vector3(0,-.08,0),col,power*.30,reach*.80,"pendant",null,true)
func practical(id:String,pos:Vector3,col:Color,power:float,reach:float,group:String)->void:
 var n:=local_holder(id,pos);var m:=fixture_material(col);var bulb:=SphereMesh.new();bulb.radius=.035;bulb.height=.07;bulb.material=m;var mi:=MeshInstance3D.new();mi.mesh=bulb;n.add_child(mi);fixture_count+=1;omni_at(n,Vector3.ZERO,col,power,reach,group,m)
func daylight_window(pos:Vector3,dir:Vector3,col:Color,power:float)->void:
 var n:=local_holder("Window bounce approximation",pos);spot_at(n,Vector3.ZERO,dir,col,power,5.8,"daylight",null,true)
func sconce(id:String,pos:Vector3,dir:Vector3,col:Color,power:float,reach:float)->void:
 var n:=local_holder(id,pos);var m:=fixture_material(col);box_at(n,Vector3(0,.045,0),Vector3(.15,.15,.11),dark_trim);cylinder_at(n,Vector3(0,-.04,.035),.043,.049,.024,m);fixture_count+=1;spot_at(n,Vector3(0,-.08,.035),dir,col,power,reach,"outside",m)
func bollard(id:String,pos:Vector3)->void:
 var n:=local_holder(id,pos);var col:=Color("#ffcb88");var m:=fixture_material(col);cylinder_at(n,Vector3(0,.28,0),.052,.061,.56,dark_trim);cylinder_at(n,Vector3(0,.58,0),.052,.052,.08,m);cylinder_at(n,Vector3(0,.63,0),.072,.072,.035,metal_trim);fixture_count+=1;omni_at(n,Vector3(0,.59,0),col,.28,2.35,"outside",m)
func floodlight(id:String,p:Vector3)->void:
 var n:=Node3D.new();n.name=id+"-shielded-service-light";add_child(n);n.global_position=p;var col:=Color("#ffe0b5");var m:=fixture_material(col);box_at(n,Vector3(0,.05,-.43),Vector3(.085,.085,.86),dark_trim);box_at(n,Vector3(0,0,0),Vector3(.26,.15,.13),dark_trim);box_at(n,Vector3(0,-.074,0),Vector3(.22,.015,.10),m);fixture_count+=1;spot_at(n,Vector3(0,-.085,0),Vector3(0.,-1.,.15),col,1.3,7.2,"service",m)
func apply(s:Dictionary)->void:
 current_sample=s.duplicate();var sun:float=float(s.daylight);var night:float=1.-smoothstep(.12,.78,sun);var cloud:float=float(s.cloud);var rain:float=float(s.rain);var cam:=get_viewport().get_camera_3d();var rank:Array=[]
 for e in entries:
  var l:Light3D=e.light;var factor:float=night
  match e.group:
   "daylight":factor=sun*(.78+.22*cloud)*(1.-rain*.25)
   "outside","service":factor=night
   "bedside":factor=night*.70
   _:factor=.14+.86*night
  var d:float=cam.global_position.distance_to(l.global_position) if cam else 0.
  if optimized_mode and e.group not in ["daylight","outside","service","bedside"]:
   # Turn off redundant artificial lamps in full daylight; retain task light inside.
   var task:float=.11 if e.group in ["food","work","office"] and cam and home.inside_at(cam.global_position) else 0.
   factor=maxf(night,task)
  if optimized_mode and bool(e.get("aux",false)):factor*=1.-smoothstep(12.,24.,d)
  var fade:float=1.-smoothstep(26.,38.,d) if e.group!="service" else 1.-smoothstep(30.,45.,d)
  l.light_energy=float(e.power)*factor*fade;l.visible=factor>.025 and fade>.005;
  if e.shadow and l.visible and l.light_energy>.12 and d<18.:rank.append({"light":l,"score":d/l.light_energy})
  if e.material is StandardMaterial3D:e.material.emission_energy_multiplier=factor*2.0
 rank.sort_custom(func(a,b):return a.score<b.score)
 var selected:Dictionary={}
 for i in range(mini(shadow_budget,rank.size())):selected[rank[i].light.get_instance_id()]=true
 for e in entries:
  var l:Light3D=e.light;var enabled:bool=selected.has(l.get_instance_id());if l.shadow_enabled!=enabled:l.shadow_enabled=enabled
 # Old fixtures remain visible but unlit; avoid competing duplicate lights.
 for l in legacy:l.hide()
func _process(dt:float)->void:
 timer+=dt
 if timer>.23:
  timer=0.
  if clock:apply(clock.sample())
func metrics()->Dictionary:
 var active:int=0;var shadows:int=0;var power:float=0.;var groups:Dictionary={}
 for e in entries:
  var l:Light3D=e.light;var group:String=e.group;if not groups.has(group):groups[group]={"sources":0,"active":0,"total_energy":0.}
  groups[group].sources+=1
  if l.visible:active+=1;groups[group].active+=1;groups[group].total_energy+=l.light_energy;power+=l.light_energy
  if l.shadow_enabled:shadows+=1
 return {"fixture_count":fixture_count,"sources":entries.size(),"visible_local_sources":active,"active_shadows":shadows,"active_energy":power,"groups":groups,"time":current_sample.get("time"),"daylight":current_sample.get("daylight")}
