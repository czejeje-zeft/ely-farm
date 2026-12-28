extends EstateInteractable
class_name WaterTreatmentStationS6
## Physical game station on west service strip of existing clean-water cistern.
## NOT an engineering or drinking-water design. 8L abstract treatment cycles.
const BATCH_ML:int=8000
const DESTINATION:String="livestock-water-utility"
var utility
var actor:EstatePlayer
var display:Label3D
var status_lamp:StandardMaterial3D
var last_result:Dictionary={}
var body:StaticBody3D
var actions:int=0
var display_tick:float=0.
func setup(u,player:EstatePlayer)->void:utility=u;actor=player
func material(c:Color,metal:float,rough:float)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.metallic=metal;m.roughness=rough;return m
func box(size:Vector3,p:Vector3,m:Material)->void:
 var mesh:=BoxMesh.new();mesh.size=size;var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;n.position=p;add_child(n)
func cylinder(r:float,h:float,p:Vector3,m:Material,axis:Vector3=Vector3.ZERO)->void:
 var mesh:=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=h;mesh.radial_segments=24
 var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;n.position=p;n.rotation=axis;add_child(n)
func _ready()->void:
 var shell:=material(Color("#687479"),.55,.40);var dark:=material(Color("#263438"),.4,.48);var stainless:=material(Color("#a4b0b0"),.78,.32);var pipe:=material(Color("#416570"),.3,.52)
 # Compact lockable pump cabinet and three vertical housings. Controls
 # face west (service strip); all visual dimensions within 1.3x.8m machine.
 box(Vector3(.56,.14,1.28),Vector3(0.,.07,0.),dark)
 box(Vector3(.53,.92,1.14),Vector3(.02,.60,0.),shell)
 box(Vector3(.035,.80,1.05),Vector3(-.265,.60,0.),dark)
 box(Vector3(.04,.36,.40),Vector3(-.291,.77,-.25),shell)
 box(Vector3(.048,.21,.29),Vector3(-.32,.81,-.25),dark)
 for z in [.12,.46]:
  cylinder(.12,.43,Vector3(.03,.81,z),stainless);cylinder(.135,.06,Vector3(.03,1.05,z),dark)
  cylinder(.042,.57,Vector3(.29,.98,z),pipe,Vector3(0.,0.,PI*.5))
 cylinder(.04,.95,Vector3(.30,1.05,.02),stainless,Vector3(PI*.5,0.,0.))
 status_lamp=material(Color("#3d4b41"),.1,.5);status_lamp.emission_enabled=true;status_lamp.emission=Color("#09140b");status_lamp.emission_energy_multiplier=.25
 cylinder(.034,.032,Vector3(-.34,.72,-.29),status_lamp,Vector3(0.,0.,PI*.5))
 body=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.72,1.13,1.35);col.shape=shape;col.position.y=.565;body.add_child(col)
 display=Label3D.new();display.position=Vector3(-.42,1.30,0.);display.rotation.y=-PI*.5;display.font_size=36;display.pixel_size=.0035;display.double_sided=false;add_child(display)
 refresh()
func refresh()->void:
 var available:bool=utility.raw_ml>=BATCH_ML and utility.battery_wh>=ceili(BATCH_ML*float(utility.profile.treatment_wh_per_ml))
 status_lamp.emission=Color("#0bfc69") if available else Color("#ff6c22")
 display.text="TREATMENT / 8 L\nRaw %.1f L | Battery %.1f kWh"%[float(utility.raw_ml)/1000.,float(utility.battery_wh)/1000.]
func _process(dt:float)->void:
 display_tick+=dt
 if display_tick>=.5:display_tick=0.;refresh()
func prompt()->String:return "Treat 8 L to livestock potable supply"
func toggle(who:Vector3)->bool:
 actions+=1
 if not is_instance_valid(actor) or who.distance_to(global_position)>3.8 or actor.global_position.distance_to(global_position)>3.8:
  last_result={"ok":false,"reason":"Out of treatment reach"};last_message=last_result.reason;return false
 var tx:="physical-treatment:"+str(utility.climate.clock.game_ms)+":"+str(utility.events.size())
 last_result=utility.treat_water(tx,BATCH_ML,DESTINATION)
 last_message="8 L treated to potable supply" if last_result.ok else str(last_result.get("reason","Treatment unavailable"))
 refresh();return last_result.ok
