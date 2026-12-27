extends "res://grass_a24_courtyard_lab.gd"
# Actual A24 geometry retained, optimize source-tree shadow and distance submission
# plus conservative physical-wall occluders. No fake hidden geometry.
var dynamic_trees:Array[TreeA25]=[]
var occluder_count:int=0
var occlusion_enabled:bool=true
var lighting_revision:bool=false
var mobile_profile:bool=false
var optimization_reports:Dictionary={}
var report_key:String=""
func _ready()->void:
 occlusion_enabled="--a25-no-occlusion" not in OS.get_cmdline_user_args()
 lighting_revision="--a25-light" in OS.get_cmdline_user_args()
 mobile_profile="--a25-mobile" in OS.get_cmdline_user_args()
 super._ready()
 var suffix:String=("detail" if high else "eco")+("-unculled" if not occlusion_enabled else "")+("-light" if lighting_revision else "")+("-mobile" if mobile_profile else "")+("-wide" if "--a25-wide" in OS.get_cmdline_user_args() else "")
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/tree-a25/courtyard-"+suffix);DirAccess.make_dir_recursive_absolute(out)
 build_occluders()
 get_viewport().use_occlusion_culling=occlusion_enabled
 if mobile_profile:
  get_viewport().scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
  get_viewport().scaling_3d_scale=.80
  for node in get_children():
   if node is DirectionalLight3D:node.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS;node.directional_shadow_max_distance=22.
 if lighting_revision:
  for node in get_children():
   if node is WorldEnvironment:
    var e:Environment=node.environment;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d8e0d0");e.ambient_light_energy=.39 if high else .46;e.ambient_light_sky_contribution=.72
   if node is DirectionalLight3D:node.light_energy=.72;node.light_angular_distance=1.25
func model(path:String,pos:Vector3,height:float,rotation:float,is_tree:bool=false)->void:
 if is_tree:
  make_tree("jacaranda" if path.contains("jacaranda") else "broadleaf",pos,height,rotation);tree_count+=1
 else:super.model(path,pos,height,rotation,false)
func card_tree(i:int,pos:Vector3,h:float,broadleaf:bool)->void:
 if broadleaf:make_tree("broadleaf",pos,h,float(i)*1.89)
 else:super.card_tree(i,pos,h,false)
func make_tree(species:String,pos:Vector3,height:float,rotation:float)->void:
 var t:=TreeA25.new();t.position=pos;t.rotation.y=rotation;garden.add_child(t);t.build(species,height,high);dynamic_trees.append(t)
func wall_section(w:Dictionary,a:float,b:float,y:float,h:float)->void:
 if b-a<.14 or h<.14:return
 var x_axis:bool=w["axis"]=="x";var thick:float=w["thickness"]
 var sz:=Vector3(b-a,h,thick) if x_axis else Vector3(thick,h,b-a);sz-=Vector3(.035,.035,.035)
 if minf(sz.x,minf(sz.y,sz.z))<=.01:return
 var center:=house.at((a+b)*.5,float(w.fixed),house.floor_y+y+h*.5) if x_axis else house.at(float(w.fixed),(a+b)*.5,house.floor_y+y+h*.5)
 var box:=BoxOccluder3D.new();box.size=sz;var node:=OccluderInstance3D.new();node.occluder=box;node.position=center;node.visible=occlusion_enabled;node.set_meta("section",{"wall":str(w.id),"a":a+.0175,"b":b-.0175,"y":y+.0175,"top":y+h-.0175});add_child(node);occluder_count+=1
func build_occluders()->void:
 # Exact opaque wall sections; no box across a window, door, or open passage.
 for w in house.plan.walls:
  var start:float=w.start;var h:float=house.plan.wall_height;var openings:Array=w.openings.duplicate();openings.sort_custom(func(a,b):return float(a.start)<float(b.start))
  for o in openings:
   var a:float=o.start;var b:float=o.end;wall_section(w,start,a,0.,h)
   if o.kind=="window":
    var sill:float=o.sill;var height:float=o.height;wall_section(w,a,b,0.,sill);wall_section(w,a,b,sill+height,h-sill-height)
   else:
    var hh:float=o.height;wall_section(w,a,b,hh,h-hh)
   start=b
  wall_section(w,start,w.end,0.,h)
func _process(dt:float)->void:
 super._process(dt)
 if not is_instance_valid(camera) or not camera.current:return
 var p:=camera.position;var key:="%0.1f,%0.1f,%0.1f"%[p.x,p.y,p.z]
 if key==report_key:return
 report_key=key
 var list:Array=[];var visual_tris:int=0;var shadow_tris:int=0
 for t in dynamic_trees:
  t.update_state(camera.global_position.distance_to(t.global_position+Vector3.UP*t.height*.28),true);var stats:Dictionary=t.metrics();list.append(stats);visual_tris+=stats.visible_triangles;shadow_tris+=stats.shadow_triangles
 optimization_reports[key]={"occlusion_enabled":get_viewport().use_occlusion_culling,"wall_occluders":occluder_count,"dynamic_tree_count":dynamic_trees.size(),"tree_visible_triangles":visual_tris,"tree_shadow_triangles":shadow_tris,"trees":list,"renderer":RenderingServer.get_current_rendering_method(),"internal_scale":get_viewport().scaling_3d_scale,"mobile_profile":mobile_profile,"lighting_revision":lighting_revision,"output_size":Array([get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y])}
 var f:=FileAccess.open(out.path_join("optimization-metrics.json"),FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(optimization_reports,"\t"));f.close()
