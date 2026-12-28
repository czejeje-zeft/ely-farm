extends Node3D
class_name CropFieldA47
const BASE:="res://assets/generated/crop-a44-native/"
const ATLAS:="res://assets/generated/crop-a47-impostors/"
const KINDS:=[ "corn-row","young-corn-row","dry-corn-row","meadow-grass-patch","young-pumpkin-vine" ]
const TRIANGLES:={"corn-row":[13936,3520,1880],"young-corn-row":[7328,1912,1074],"dry-corn-row":[14416,3840,2240],"meadow-grass-patch":[11024,2030,304],"young-pumpkin-vine":[340,180,140]}
var rows:Array=[]
var source_count:int=0
var batches:Dictionary={}
var card_mats:Array[ShaderMaterial]=[]
var geometry_triangles:int=0
var visible_counts:Array=[0,0,0,0]
var culled:int=0
var rendered:bool=false
var last_pos:=Vector3.INF
var last_dir:=Vector3.ZERO
var update_time:float=0.
var refresh_ms:float=0.
var spatial:Dictionary={}
var card_count:int=0
var candidate_triangle_counts:Dictionary={}
func audited_triangles(kind:String,lod:int)->int:return int(candidate_triangle_counts.get(kind,TRIANGLES[kind])[lod])
func build(points:Array)->void:
 var maize:Dictionary={}
 for p in points:
  var kind:String=p[2];var x:float=p[0];var z:float=p[1]
  if kind=="feedcrop":
   source_count+=1;var zkey:int=roundi(z/2.);if not maize.has(zkey):maize[zkey]=[]
   maize[zkey].append(p)
  elif kind in ["grass","solarforage","sela_feed","pumpkin"]:
   source_count+=1
   var model:="young-pumpkin-vine" if kind=="pumpkin" else "meadow-grass-patch"
   var scale:=Vector3.ONE
   if model=="meadow-grass-patch":scale=Vector3(1.72,.56 if kind=="solarforage" else .90,1.72)
   rows.append({"model":model,"point":Vector3(x-200.,.05,z-125.),"scale":scale,"yaw":p[4],"points":1})
 for key in maize:
  var fruits:Array=maize[key];fruits.sort_custom(func(a,b):return a[0]<b[0]);var i:int=0
  while i<fruits.size():
   var a:Array=fruits[i];var paired:bool=i+1<fruits.size() and absf(float(fruits[i+1][0])-float(a[0])-2.)<.45
   var b:Array=fruits[i+1] if paired else a
   var x:float=(a[0]+b[0])*.5;var z:float=(a[1]+b[1])*.5
   # Cohorts on the north-west plots show recognizable early and late stages;
   # these are explicit initial test crop states, not a certified crop calendar.
   var model:String="young-corn-row" if x<44. and z<36. else "dry-corn-row" if x>310. and z<24. else "corn-row"
   rows.append({"model":model,"point":Vector3(x-200.,.05,z-125.),"scale":Vector3(1. if paired else .5,1.,1.),"yaw":0.,"points":2 if paired else 1})
   i+=2 if paired else 1
 var tally:int=0
 for row in rows:tally+=int(row.points)
 assert(tally==source_count)
 for row in rows:
  var p:Vector3=row.point;var cell:=Vector2i(floori(p.x/20.),floori(p.z/20.))
  if not spatial.has(cell):spatial[cell]=[]
  spatial[cell].append(row)
 rendered=DisplayServer.get_name()!="headless"
 if not rendered:return
 var atlas:Array=JSON.parse_string(FileAccess.get_file_as_string(ATLAS+"atlas.json"))
 for kind in KINDS:
  var count:int=0
  for row in rows:
   if row.model==kind:count+=1
  if count==0:continue
  for lod in [0,1,2]:
   add_geometry_batch(kind,lod,count)
  for entry in atlas:
   if entry.kind==kind:add_card_batch(kind,entry,count)
 print("A47_CROP_SOURCE_ROWS ",rows.size()," exact source point count ",source_count)
func add_geometry_batch(kind:String,lod:int,count:int)->void:
 var packed:=load(BASE+"%s-lod%d.glb"%[kind,lod]) as PackedScene;assert(packed)
 var model:=packed.instantiate() as Node3D;add_child(model)
 var list:=model.find_children("*","MeshInstance3D",true,false);if model is MeshInstance3D:list.push_front(model)
 assert(list.size()==1,"source should have one mesh")
 var n:=list[0] as MeshInstance3D;var aabb:=n.global_transform*n.mesh.get_aabb();assert(CropA44Material.adapt(model,aabb.size.y)>0)
 var m:=n.mesh.duplicate() as ArrayMesh;assert(m)
 for i in range(m.get_surface_count()):
  if n.get_surface_override_material(i):
   var sm:=n.get_surface_override_material(i) as ShaderMaterial
   sm.set_shader_parameter("field_saturation",.76 if kind=="dry-corn-row" else .64)
   sm.set_shader_parameter("field_value",.84 if kind=="dry-corn-row" else .90)
   m.surface_set_material(i,sm)
 var tx:=n.global_transform;tx.origin-=Vector3(aabb.get_center().x,aabb.position.y,aabb.get_center().z)
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=m;mm.instance_count=count;mm.visible_instance_count=0
 var obj:=MultiMeshInstance3D.new();obj.multimesh=mm;obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(obj);batches["%s-%d"%[kind,lod]]=[mm,tx];model.queue_free()
func add_card_batch(kind:String,entry:Dictionary,count:int)->void:
 var q:=QuadMesh.new();q.size=Vector2(entry.world_width_m,entry.world_height_m)
 var m:=ShaderMaterial.new();m.shader=preload("res://crop_a47_impostor.gdshader");m.set_shader_parameter("color_map",load(ATLAS+entry.file));q.material=m;card_mats.append(m)
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=q;mm.instance_count=count;mm.visible_instance_count=0
 var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n)
 var tx:=Transform3D(Basis(Vector3.UP,PI*.5 if entry.side=="side" else 0.),Vector3(0,entry.center_y_m,0))
 batches[kind+"-3-"+entry.side]=[mm,tx]
func _process(dt:float)->void:
 if not rendered:return
 update_time+=dt;if update_time<.32:return
 update_time=0.;var cam:=get_viewport().get_camera_3d();if not cam:return
 var dir:Vector3=-cam.global_transform.basis.z
 if cam.global_position.distance_to(last_pos)>.75 or dir.dot(last_dir)<.992:refresh()
func refresh()->void:
 if not rendered:return
 var cam:=get_viewport().get_camera_3d();if not cam:return
 var t0:=Time.get_ticks_usec();last_pos=cam.global_position;last_dir=-cam.global_transform.basis.z
 var used:Dictionary={};for k in batches:used[k]=0
 var visible:Array=[];culled=rows.size();visible_counts=[0,0,0,0];geometry_triangles=0;card_count=0
 var local_rows:Array=[]
 var cell:=Vector2i(floori(last_pos.x/20.),floori(last_pos.z/20.))
 for i in range(-5,6):
  for j in range(-5,6):
   if spatial.has(cell+Vector2i(i,j)):local_rows.append_array(spatial[cell+Vector2i(i,j)])
 for row in local_rows:
  var at:Vector3=row.point;var dist:float=Vector2(at.x,at.z).distance_to(Vector2(last_pos.x,last_pos.z))
  if dist>100.:continue
  if dist>6. and not cam.is_position_in_frustum(at+Vector3.UP*.7):
   var ok:=false
   for delta in [Vector3(-2.8,1.6,-1.),Vector3(2.8,1.6,-1.),Vector3(-2.8,1.6,1.),Vector3(2.8,1.6,1.)]:
    if cam.is_position_in_frustum(at+delta):ok=true;break
   if not ok:continue
  visible.append([dist,row]);culled-=1
 visible.sort_custom(func(a,b):return a[0]<b[0])
 var spent:Array=[0,0,0];var cap:Array=[85000,85000,110000]
 for v in visible:
  var distance:float=v[0];var row:Dictionary=v[1];var kind:String=row.model;var lod:int=0 if distance<3.2 else 1 if distance<9. else 2 if distance<22. else 3
  while lod<2 and spent[lod]+audited_triangles(kind,lod)>cap[lod]:lod+=1
  if lod==2 and distance>14.0 and spent[2]+audited_triangles(kind,2)>cap[2]:lod=3
  if lod<3:spent[lod]+=audited_triangles(kind,lod);geometry_triangles+=audited_triangles(kind,lod)
  var root:=Transform3D(Basis(Vector3.UP,float(row.yaw)).scaled_local(row.scale),row.point)
  if lod<3:place("%s-%d"%[kind,lod],root,used)
  else:
   var view:Vector3=root.basis.inverse()*(last_pos-row.point)
   place(kind+"-3-front" if absf(view.z)>=absf(view.x) else kind+"-3-side",root,used);card_count+=1
  visible_counts[lod]+=1
 for key in batches:
  var mm:MultiMesh=batches[key][0];mm.visible_instance_count=used[key]
 refresh_ms=float(Time.get_ticks_usec()-t0)/1000.
func place(key:String,root:Transform3D,used:Dictionary)->void:
 var r:Array=batches[key];var mm:MultiMesh=r[0];var index:int=used[key];assert(index<mm.instance_count);mm.set_instance_transform(index,root*r[1]);used[key]=index+1
func set_climate(sample:Dictionary)->void:
 var light:=lerpf(.14,1.,float(sample.daylight))*lerpf(1.,.74,float(sample.rain))
 for m in card_mats:m.set_shader_parameter("climate_light",light)
func metrics()->Dictionary:return {"source_sites":source_count,"logical_rows_or_groups":rows.size(),"visible_lod0_1_2_3":visible_counts,"geometry_triangles":geometry_triangles,"culled_visual_only":culled,"refresh_ms":refresh_ms,"actual_card_count":card_count}
