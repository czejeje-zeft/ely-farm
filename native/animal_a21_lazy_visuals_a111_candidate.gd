extends AnimalA21Manager
## A111 deferred livestock visual allocation. Year1 logical roster exists
## exactly as before, but absent animals do not load 18 imported scenes or
## CPU-bake 48 skin poses. Actual arrival loads the original assets and
## animation pose algorithm, no proxy or changed simulation.
var requested_render:bool=false
var building_logical:bool=false
var visuals_ready:bool=false
var build_ms:int=0
var first_visual_ms:int=0
var visual_species:Array[String]=[]
func build(is_rendered:bool)->void:
 var started:int=Time.get_ticks_msec()
 requested_render=is_rendered;building_logical=true
 super.build(false)
 building_logical=false
 # A106+ initial absent-state binding uses these same logical agents and
 # supply/inspection dictionaries. Never render before canonical arrival.
 active=false;visible=false;rendered=false
 build_ms=Time.get_ticks_msec()-started
 assert(agents.size()==206 and far_batches.is_empty() and near_scene_cache.is_empty() and visual_nodes.is_empty())
 print("A111_LIVESTOCK_LOGICAL_ONLY ",JSON.stringify(stream_metrics()))
var visual_preparing:bool=false
signal visual_progress(done:int,total:int,species:String)
func load_species_visuals(kind:String,count:int)->void:
 assert(not visual_species.has(kind))
 var src:=load("res://assets/generated/animals-a21/"+PREFIX[kind]+"-lod2.glb") as PackedScene
 assert(src)
 var tmp:=src.instantiate() as Node3D;add_child(tmp);tmp.hide()
 var feed_name:="graze" if kind in ["cow","dorper"] else "peck"
 var ap:AnimationPlayer=tmp.find_children("*","AnimationPlayer",true,false)[0]
 assert(ap.has_animation("idle") and ap.has_animation("walk") and ap.has_animation(feed_name))
 var specs:Array=[["idle",.16],["idle",.66],[feed_name,.4],[feed_name,.8],["walk",.0],["walk",.25],["walk",.5],["walk",.75]]
 for i in range(specs.size()):
  var mesh:=AnimalA21Bake.make_pose(tmp,specs[i][0],specs[i][1])
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=count;mm.visible_instance_count=0
  var n:=MultiMeshInstance3D.new();n.name=kind+"_pose_"+str(i);n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n);far_batches[kind+"-"+str(i)]=mm;far_pose_count+=1
 tmp.queue_free()
 for lod in [0,1]:
  var pack:=load("res://assets/generated/animals-a21/"+PREFIX[kind]+"-lod"+str(lod)+".glb") as PackedScene;assert(pack)
  near_scene_cache[kind+"-"+str(lod)]=pack
 visual_species.append(kind)
func finish_visuals(started:int)->void:
 assert(far_pose_count==48 and far_batches.size()==48 and near_scene_cache.size()==12)
 rendered=true;visuals_ready=true;visual_preparing=false;first_visual_ms=Time.get_ticks_msec()-started
 print("A111_LIVESTOCK_EXACT_VISUALS_LOADED ",JSON.stringify(stream_metrics()))
func roster_counts()->Dictionary:
 var counts:Dictionary={}
 for a in agents:counts[a.species]=int(counts.get(a.species,0))+1
 assert(counts.size()==PREFIX.size())
 return counts
func prepare_original_visuals_staged()->bool:
 # The arrival controller must invoke this BEFORE committing an approved
 # arrival, while input/time are paused and a real progress view is shown.
 # S7 currently refuses arrival; no automatic call from Year1 startup.
 if visuals_ready or not requested_render:return true
 if visual_preparing or active or visible:return false
 visual_preparing=true;var started:int=Time.get_ticks_msec();var counts:=roster_counts()
 for kind in PREFIX:
  visual_progress.emit(visual_species.size(),PREFIX.size(),kind)
  await get_tree().process_frame
  load_species_visuals(kind,counts[kind])
  visual_progress.emit(visual_species.size(),PREFIX.size(),kind)
  if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
  else:await get_tree().process_frame
  assert(not active and not visible,"canonical activation must wait for original visual preparation")
 finish_visuals(started);return true
func ensure_original_visuals()->void:
 # Existing approved arrival/restore synchronous fallback; no hidden
 # intermediate simulation frames or asset substitutes.
 if visuals_ready or not requested_render:return
 assert(not visual_preparing)
 var started:int=Time.get_ticks_msec();var counts:=roster_counts()
 for kind in PREFIX:load_species_visuals(kind,counts[kind])
 finish_visuals(started)
func update_visuals(select:bool)->void:
 if building_logical or not active or not visible or not requested_render:return
 ensure_original_visuals()
 super.update_visuals(select)
func stream_metrics()->Dictionary:
 return {"logical_roster":agents.size(),"active":active,"visible":visible,"requested_native":requested_render,"visuals_ready":visuals_ready,"near_scene_resources":near_scene_cache.size(),"far_pose_meshes":far_pose_count,"near_visual_nodes":visual_nodes.size(),"logical_build_ms":build_ms,"first_visual_build_ms":first_visual_ms,"loaded_species":visual_species.duplicate(),"canonical_presence_gate":true}

