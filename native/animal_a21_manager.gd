extends Node3D
class_name AnimalA21Manager
## Candidate-level 206 individual agents. Near rigs + distant actual baked poses.
const ORIGIN:=Vector2(245,185)
const TYPE_MAP:Dictionary={"cow":"cow","sheep":"dorper","hen":"hen","duck":"duck","goose":"goose","turkey":"turkey"}
const PREFIX:Dictionary={"cow":"tevy-cow","dorper":"rigged-dorper-sheep","hen":"rigged-rhode-island-red-chicken","duck":"rigged-farm-duck","goose":"rigged-farm-goose","turkey":"rigged-turkey"}
const SPEED:Dictionary={"cow":1.1,"dorper":.453629,"hen":.249051,"duck":.185266,"goose":.292339,"turkey":.275374}
const PERIOD:Dictionary={"cow":1.3,"dorper":.96,"hen":.68,"duck":.74,"goose":.80,"turkey":.82}
const RADIUS:Dictionary={"cow":1.12,"dorper":.48,"hen":.20,"duck":.25,"goose":.35,"turkey":.40}
const BODY_H:Dictionary={"cow":1.35,"dorper":.85,"hen":.38,"duck":.38,"goose":.60,"turkey":.65}
var herd:=AnimalA21Herd.new()
var agents:Array=[]
var visual_nodes:Dictionary={}
var far_batches:Dictionary={}
var near_scene_cache:Dictionary={}
var rendered:bool
var estate_mode:bool=false
var culled_current:int=0
var tick:float=0.
var draw_tick:float=0.
var selection_tick:float=0.
var elapsed:float=0.
var phase_changes:int=0
var moved_distance:float=0.
var near_limit:int=18
var high_limit:int=4
var near_current:int=0
var near_high:int=0
var max_near:int=0
var far_current:int=0
var far_pose_count:int=0
var focus:Vector3=Vector3.ZERO
var focus_override:bool=false
var active:bool=false
var player_ref:Node3D
# Optional A52 controller; older candidate routes still use the same ordinary wander.
var aquatic_controller:Node3D
var rng:=RandomNumberGenerator.new()
var optimized_visuals:bool=false
var outside_visuals:bool=false
var out_of_range_fast_frames:int=0
func build(is_rendered:bool)->void:
 rendered=is_rendered;rng.seed=192604
 var sites:Array=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/world/animal-sites.json"));var counts:Dictionary={}
 for s in sites:
  var kind:String=TYPE_MAP[s.type];counts[kind]=int(counts.get(kind,0))+1;var id:="%s-%03d"%[kind,counts[kind]]
  assert(herd.animals.has(id));var home:=Vector2(float(s.x),float(s.z))-ORIGIN
  agents.append({"id":id,"species":kind,"home":home,"position":home,"goal":home,"heading":float(s.rot),"mode":"idle","phase":rng.randf(),"timer":rng.randf_range(.1,2.8),"radius":.7,"distance":0.})
 assert(agents.size()==206)
 for i in range(agents.size()):
  var a:Dictionary=agents[i];var closest:=INF
  for b in agents:
   if a.id!=b.id and a.species==b.species:closest=minf(closest,a.home.distance_to(b.home))
  a.radius=clampf((closest-2.*float(RADIUS[a.species]))*.42,.24,2.4 if a.species=="cow" else 1.25)
 if rendered:
  for kind in PREFIX:
   var src:=load("res://assets/generated/animals-a21/"+PREFIX[kind]+"-lod2.glb") as PackedScene;var tmp:=src.instantiate() as Node3D;add_child(tmp)
   var feed_name:="graze" if kind in ["cow","dorper"] else "peck";var ap:AnimationPlayer=tmp.find_children("*","AnimationPlayer",true,false)[0]
   assert(ap.has_animation("idle") and ap.has_animation("walk") and ap.has_animation(feed_name))
   var specs:Array=[["idle",.16],["idle",.66],[feed_name,.4],[feed_name,.8],["walk",.0],["walk",.25],["walk",.5],["walk",.75]]
   for i in range(specs.size()):
    var mesh:=AnimalA21Bake.make_pose(tmp,specs[i][0],specs[i][1]);var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=counts[kind];mm.visible_instance_count=0
    var n:=MultiMeshInstance3D.new();n.name=kind+"_pose_"+str(i);n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n);far_batches[kind+"-"+str(i)]=mm;far_pose_count+=1
   tmp.queue_free()
   for lod in [0,1]:near_scene_cache[kind+"-"+str(lod)]=load("res://assets/generated/animals-a21/"+PREFIX[kind]+"-lod"+str(lod)+".glb")
 active=true;update_visuals(true)
func current_focus()->Vector3:
 var camera:=get_viewport().get_camera_3d()
 return focus if focus_override or camera==null else to_local(camera.global_position)
func _physics_process(dt:float)->void:
 if not active:return
 elapsed+=dt;tick+=dt
 if tick>=.05:
  var delta:=tick;tick=0.;step(delta)
 draw_tick+=dt;selection_tick+=dt
 if rendered and draw_tick>=.10:
  var refresh:bool=selection_tick>=.45;draw_tick=0.
  if refresh:selection_tick=0.
  update_visuals(refresh)
func step(dt:float)->void:
 var have_player:=is_instance_valid(player_ref);var player_pos:=Vector2.ZERO
 if have_player:
  var local_player:=to_local(player_ref.global_position);player_pos=Vector2(local_player.x,local_player.z)
 for a in agents:
  if is_instance_valid(aquatic_controller) and aquatic_controller.handles(a):aquatic_controller.step_agent(a,dt,self);continue
  a.timer=float(a.timer)-dt;var kind:String=a.species
  if a.mode=="walk" and have_player and player_pos.distance_to(a.position)<float(RADIUS[kind])+.55:
   a.mode="idle";a.timer=1.3
  if a.mode=="walk":
   var diff:Vector2=a.goal-a.position;var travel:float=minf(diff.length(),float(SPEED[kind])*dt)
   if travel>.001:a.heading=lerp_angle(a.heading,atan2(diff.x,diff.y),minf(1.,dt*5.));a.position+=diff.normalized()*travel;a.distance+=travel;moved_distance+=travel
   if diff.length()<.045 or a.timer<=0.:a.mode="feed" if rng.randf()<.56 else "idle";a.timer=rng.randf_range(2.3,5.5)
  elif a.timer<=0.:
   var ang:=rng.randf_range(0.,TAU);var rad:=rng.randf_range(.15,a.radius);a.goal=a.home+Vector2(sin(ang),cos(ang))*rad;a.mode="walk";a.timer=maxf(1.,a.position.distance_to(a.goal)/SPEED[kind]+.25)
  var duration:float=PERIOD[kind] if a.mode=="walk" else 2.5 if a.mode=="feed" else 4.
  a.phase=fposmod(float(a.phase)+dt/duration,1.)
  assert(a.position.distance_to(a.home)<=a.radius+.03)
func update_visuals(select:bool)->void:
 if not rendered:return
 var point:=current_focus()
 if optimized_visuals and estate_mode and not focus_override and get_viewport().get_camera_3d():
  # Exact planar lower bound from current agent positions (not stale homes).
  var planar:=Vector2(point.x,point.z);var eligible:=false
  for a in agents:
   if planar.distance_squared_to(a.position)<=88.*88.:eligible=true;break
  if not eligible:
   if not outside_visuals:
    for id in visual_nodes:visual_nodes[id].node.queue_free()
    visual_nodes.clear()
    for mm:MultiMesh in far_batches.values():phase_changes+=mm.visible_instance_count;mm.visible_instance_count=0
   near_current=0;near_high=0;far_current=0;culled_current=agents.size();outside_visuals=true;out_of_range_fast_frames+=1;return
  if outside_visuals:select=true;outside_visuals=false
 elif outside_visuals:select=true;outside_visuals=false
 if select:
  var distances:Array=[]
  for i in range(agents.size()):
   var a:Dictionary=agents[i];var dist:float=Vector2(point.x,point.z).distance_to(a.position)
   if dist<(10. if estate_mode else 20.):distances.append([dist,i])
  distances.sort_custom(func(a,b):return a[0]<b[0]);var selected:Dictionary={};near_high=0
  for j in range(mini(near_limit,distances.size())):
   var hit:Array=distances[j];var a:Dictionary=agents[hit[1]];var lod:int=0 if hit[0]<6.0 and near_high<high_limit else 1
   if lod==0:near_high+=1
   selected[a.id]=[a,lod]
  for id in visual_nodes.keys():
   if not selected.has(id) or visual_nodes[id].lod!=selected[id][1]:
    var n:Node3D=visual_nodes[id].node;n.queue_free();visual_nodes.erase(id)
  for id in selected:
   if visual_nodes.has(id):continue
   var a:Dictionary=selected[id][0];var lod:int=selected[id][1];var pack:PackedScene=near_scene_cache[a.species+"-"+str(lod)];var n:=pack.instantiate() as Node3D;add_child(n)
   var it:=AnimalA21Inspect.new();it.setup(herd,a.id,RADIUS[a.species],BODY_H[a.species]);n.add_child(it)
   var ap:AnimationPlayer=n.find_children("*","AnimationPlayer",true,false)[0];var clip:="graze" if a.species in ["cow","dorper"] else "peck";visual_nodes[id]={"node":n,"lod":lod,"animation":ap,"feed":clip,"mode":""}
  near_current=visual_nodes.size();max_near=maxi(max_near,near_current)
 var indices:Dictionary={}
 culled_current=0
 var cam:=get_viewport().get_camera_3d()
 for key in far_batches:indices[key]=0
 for a in agents:
  var aquatic:bool=is_instance_valid(aquatic_controller) and aquatic_controller.handles(a)
  var y:float=aquatic_controller.local_height(a) if aquatic else 0.
  var moving:bool=aquatic_controller.is_moving(a) if aquatic else a.mode=="walk"
  var origin:=Vector3(a.position.x,y,a.position.y);var basis:=Basis(Vector3.UP,a.heading);var transform:=Transform3D(basis,origin)
  if visual_nodes.has(a.id):
   var v:Dictionary=visual_nodes[a.id];var n:Node3D=v.node;n.transform=transform;var ap:AnimationPlayer=v.animation
   var clip:String="walk" if moving else v.feed if a.mode=="feed" else "idle"
   if v.mode!=clip:
    ap.play(clip,.13);ap.seek(ap.get_animation(clip).length*a.phase,true);ap.speed_scale=1.;v.mode=clip
   elif not ap.is_playing():ap.play(clip);ap.seek(ap.get_animation(clip).length*a.phase,true)
  else:
   if estate_mode and cam:
    var world:=to_global(origin);var distance:=cam.global_position.distance_to(world);var radius:float=RADIUS[a.species];var height:float=BODY_H[a.species]
    if distance>88.:
     culled_current+=1;continue
    if distance>10. and not cam.is_position_in_frustum(world+Vector3.UP*height*.5):
     var inside:=false
     for delta in [Vector3(radius,height,0),Vector3(-radius,height,0),Vector3(0,height,radius),Vector3(0,height,-radius)]:
      if cam.is_position_in_frustum(world+delta):inside=true;break
     if not inside:culled_current+=1;continue
   var pose:int=4+mini(3,int(float(a.phase)*4.)) if moving else 2+mini(1,int(float(a.phase)*2.)) if a.mode=="feed" else mini(1,int(float(a.phase)*2.))
   var k:String=a.species+"-"+str(pose);var mm:MultiMesh=far_batches[k];mm.set_instance_transform(indices[k],transform);indices[k]=int(indices[k])+1
 far_current=0
 for key in far_batches:
  var mm:MultiMesh=far_batches[key];var visible:int=indices[key];phase_changes+=absi(mm.visible_instance_count-visible);mm.visible_instance_count=visible;far_current+=visible
 assert(far_current+near_current+culled_current==agents.size())
func summary()->Dictionary:
 var maxwander:=0.;var active_moving:=0;var distances:Dictionary={}
 for a in agents:
  maxwander=maxf(maxwander,a.position.distance_to(a.home))
  if a.mode=="walk":active_moving+=1
  distances[a.species]=float(distances.get(a.species,0.))+float(a.distance)
 return {"individuals":agents.size(),"moving_now":active_moving,"all_walk_distance_m":moved_distance,"walk_distance_by_species":distances,"max_wander_m":maxwander,"near":near_current,"near_high":near_high,"far":far_current,"culled_visual_only":culled_current,"max_near":max_near,"far_pose_meshes":far_pose_count,"far_pose_batch_changes":phase_changes}
