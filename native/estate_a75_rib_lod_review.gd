extends "res://estate_a71.gd"
## Isolated actual runtime transition check. No additional production material changes.
const LOD=preload("res://architecture_a75_rib_lod.gd")
var lod75:Node
var records75:Array=[]
func a33_path()->String:return "user://elyfarm-a75-runtime-ribs.json"
func _ready()->void:
 await super._ready()
 lookdev_mode=true;climate.running=false;climate_director.process_mode=Node.PROCESS_MODE_DISABLED;player.set_pov(false)
 get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/architecture-a75/runtime-lod");DirAccess.make_dir_recursive_absolute(out_a30)
 lod75=LOD.new();geometry.add_child(lod75);lod75.install(geometry as EstateGeometryA52)
 call_deferred("review_ribs")
func cap_ribs(site:String,at:Vector2,target:Vector3,far:bool)->void:
 set_time_a55(1935.);await staged_view(at,target);lawn_a54.refresh(true);stream_a54.refresh(true);gm66.refresh(true);gravel66.refresh(true);(geometry as EstateGeometryA47).source_crops.refresh()
 lod75.refresh()
 for i in range(8):await RenderingServer.frame_post_draw
 var data:Dictionary=lod75.metrics()
 assert(data.rib_batches==2 and data.physical_ribs_retained==264 and data.visual_batches.size()==2)
 assert(not data.geometry_collision_material_changed)
 var resolved:int=0
 for b in data.visual_batches:
  assert(b.instances==132)
  if far:assert(not b.visible and b.projected_rib_px<data.threshold_hide_px)
  if b.visible and b.projected_rib_px>data.threshold_show_px:resolved+=1
 if not far:assert(resolved>=1,"actual near side rib geometry must reappear")
 var image_file:=site+".png";assert(get_viewport().get_texture().get_image().save_png(out_a30.path_join(image_file))==OK)
 data["site"]=site;data["far_expected"]=far;data["file"]=image_file;data["camera"]=str(get_viewport().get_camera_3d().global_position);data["output_size"]=[get_viewport().size.x,get_viewport().size.y];data["fixed_scale"]=get_viewport().scaling_3d_scale
 records75.append(data);print("A75_RIB_TRANSITION ",JSON.stringify(data))
func review_ribs()->void:
 assert(DisplayServer.get_name()!="headless" and living.process_mode!=Node.PROCESS_MODE_DISABLED and fish_school.process_mode!=Node.PROCESS_MODE_DISABLED)
 await cap_ribs("01-far",Vector2(123.,127.),geometry.v(125.,130.,.25),true)
 await cap_ribs("02-west-near",Vector2(173.,143.3),geometry.v(175.,143.3,2.7),false)
 await cap_ribs("03-east-near",Vector2(186.5,130.8),geometry.v(184.7,134.,2.5),false)
 await cap_ribs("04-return-far",Vector2(123.,127.),geometry.v(125.,130.,.25),true)
 assert(lights_a55.fixture_count==45 and not use_a56_facade())
 var f:=FileAccess.open(out_a30.path_join("transitions.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"fixed_scale":.8,"actors_active":true,"all_physical_ribs_retained":264,"facade":"A55 unchanged","records":records75},"\t"));f.close()
 print("A75_DYNAMIC_RIB_TRANSITIONS_PASS ",records75.size());get_tree().quit()
