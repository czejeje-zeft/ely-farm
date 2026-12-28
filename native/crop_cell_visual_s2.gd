extends EstateInteractable
class_name CropCellVisualS2
## One exact paired A47 maize work cell. Runtime-only isolated replacement.
## Seedling and stubble are original geometry; young/ripe/dry use original A44 CC0 sources.
signal harvest_ready(receipt:Dictionary)
const BASE="res://assets/generated/crop-a44-native/"
const SITE_A=Vector2(157.823,118.101)
const SITE_B=Vector2(159.982,117.836)
const PLOT_ID="maize-159-118-paired-cell"
const AREA_M2=8.0 # illustrative local 2m spacing × two canonical sites, not surveyed plot
const CAPACITY_M2_H=120.0 # fixture capacity, not mechanized or agronomic claim
const MAX_REACH=3.8
var crop
var ledger_director
var destination:String="field"
var last_work_receipt_ms:int=-1
var field:CropFieldA47
var actor:EstatePlayer
var exact_row:Dictionary={}
var phase_root:Node3D
var phase_name:String=""
var work_active:bool=false
var worked_seconds:float=0.0
var harvested_receipt:Dictionary={}
var node_count:int=0
var triangles:int=0
var input_calls:int=0
var source_before:int=0
var preserved_other_rows:int=0
var material_green:StandardMaterial3D
var material_straw:StandardMaterial3D
func setup(src:CropFieldA47,simulation:RefCounted,player:EstatePlayer,local_unix:int,director=null,output_zone:String="field")->bool:
 field=src;crop=simulation;actor=player;ledger_director=director;destination=output_zone
 var expected:Vector3=Vector3((SITE_A.x+SITE_B.x)*.5-200.,.05,(SITE_A.y+SITE_B.y)*.5-125.)
 source_before=field.source_count
 for row in field.rows:
  if row.point.distance_to(expected)<.002 and int(row.points)==2 and row.model=="corn-row":exact_row=row;break
 if exact_row.is_empty():return false
 if ledger_director!=null:
  if not crop.plots.has(PLOT_ID) or crop.plots[PLOT_ID].crop!="maize_lamuru" or absf(float(crop.plots[PLOT_ID].area)-AREA_M2)>.0001:return false
 elif not crop.sow(PLOT_ID,"maize_lamuru",AREA_M2,local_unix,false,[3.,1.2,3.]):return false
 position=exact_row.point
 field.rows.erase(exact_row)
 for key in field.spatial:
  field.spatial[key].erase(exact_row)
 preserved_other_rows=field.rows.size()
 var sum:int=0
 for row in field.rows:sum+=int(row.points)
 assert(sum+2==source_before and field.source_count==source_before)
 if field.rendered:field.refresh()
 return true
func _ready()->void:
 assert(not exact_row.is_empty())
 phase_root=Node3D.new();phase_root.name="ActualCropCellGeometry";add_child(phase_root)
 var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var collider:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.38,.60,.38);collider.shape=shape;collider.position=Vector3(0,.30,0);body.add_child(collider)
 material_green=StandardMaterial3D.new();material_green.albedo_color=Color("#597c28");material_green.roughness=.78;material_green.cull_mode=BaseMaterial3D.CULL_DISABLED
 material_straw=StandardMaterial3D.new();material_straw.albedo_color=Color("#9d8157");material_straw.roughness=.94;material_straw.cull_mode=BaseMaterial3D.CULL_DISABLED
 # Use exact staged source texture if available; source crop is separate asset and not modified.
 var leaf=load(BASE+"young-corn-row-lod0_corn_young_color.png") as Texture2D
 if leaf:
  # The existing texture is an atlas, not a full-leaf UV. Sample its actual
  # green texels instead of stretching irrelevant atlas regions over new leaves.
  var img:Image=leaf.get_image();var color_sum:=Vector3.ZERO;var count:int=0
  if img and not img.is_empty():
   for y in range(0,img.get_height(),8):
    for x in range(0,img.get_width(),8):
     var col:Color=img.get_pixel(x,y)
     if col.a>.8 and col.g>col.r*1.12 and col.g>col.b*1.2:
      color_sum+=Vector3(col.r,col.g,col.b);count+=1
  if count>0:
   var sampled:Vector3=color_sum/float(count);material_green.albedo_color=Color(sampled.x,sampled.y,sampled.z)
 sync_visual()
func selected_phase()->String:
 var q:Dictionary=crop.plots[PLOT_ID]
 if q.ended:return "harvested"
 var d:float=float(q.dev)
 if d<7.:return "sown"
 if d<18.:return "seedling"
 if d<48.:return "vegetative"
 if d<84.:return "reproductive"
 return "mature"
func clear_phase()->void:
 for n in phase_root.get_children():phase_root.remove_child(n);n.queue_free()
 node_count=0;triangles=0
func source_row(kind:String)->void:
 var pack:=load(BASE+kind+"-lod0.glb") as PackedScene
 assert(pack)
 var model:=pack.instantiate() as Node3D;phase_root.add_child(model)
 var ns:Array[Node]=model.find_children("*","MeshInstance3D",true,false)
 if model is MeshInstance3D:ns.push_front(model)
 assert(ns.size()==1)
 var mesh:=ns[0] as MeshInstance3D;var box:AABB=global_transform.affine_inverse()*mesh.global_transform*mesh.mesh.get_aabb()
 # Bounds measured from exact source mesh relative to work cell.

 CropA44Material.adapt(model,box.size.y)
 model.position-=Vector3(box.get_center().x,box.position.y,box.get_center().z)
 model.scale=exact_row.scale
 node_count=1
 for i in range(mesh.mesh.get_surface_count()):triangles+=mesh.mesh.surface_get_array_len(i)/3 if mesh.mesh.surface_get_array_index_len(i)==0 else mesh.mesh.surface_get_array_index_len(i)/3
func blade(st:SurfaceTool,center:Vector3,angle:float,height:float,width:float)->void:
 var direction:=Vector3(cos(angle),0,sin(angle));var side:=Vector3(-direction.z,0,direction.x)
 for k in range(5):
  var t:float=float(k)/5.;var n:float=float(k+1)/5.
  var a:Vector3=center+direction*(t*t*height*.72)+Vector3.UP*(sin(t*PI*.66)*height)
  var b:Vector3=center+direction*(n*n*height*.72)+Vector3.UP*(sin(n*PI*.66)*height)
  var wa:float=width*sin(PI*t)*.5;var wb:float=width*sin(PI*n)*.5
  for v in [[a-side*wa,Vector2(0,t)],[a+side*wa,Vector2(1,t)],[b+side*wb,Vector2(1,n)],[a-side*wa,Vector2(0,t)],[b+side*wb,Vector2(1,n)],[b-side*wb,Vector2(0,n)]]:
   st.set_uv(v[1]);st.add_vertex(v[0])
func early_or_residue(residue:bool)->void:
 # Each exact canonical A47 site represents a cluster; model 4 stems per site
 # in original 8 m² work cell. These are not a measured planting density.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng:=RandomNumberGenerator.new();rng.seed=820102
 var stems:Array[Vector3]=[]
 for s in [SITE_A,SITE_B]:
  var root:=Vector3(s.x-200.-position.x,.01,s.y-125.-position.z)
  for i in range(4):
   var c:=root+Vector3((float(i)-1.5)*.26,0.,rng.randf_range(-.12,.12));stems.append(c)
   if not residue:
    for j in range(3):blade(st,c,float(j)*2.09+rng.randf_range(-.2,.2),rng.randf_range(.11,.22),.024)
   else:
    for j in range(2):blade(st,c+Vector3(rng.randf_range(-.2,.2),.012,rng.randf_range(-.14,.14)),float(j)*PI+rng.randf(),.018,.036)
 st.generate_normals();var leaves:=MeshInstance3D.new();leaves.mesh=st.commit();leaves.material_override=material_straw if residue else material_green;phase_root.add_child(leaves);triangles=stems.size()*(20 if residue else 30);node_count=1
 if residue:
  var mesh:=CylinderMesh.new();mesh.top_radius=.012;mesh.bottom_radius=.017;mesh.height=.14;mesh.radial_segments=6;mesh.rings=0;mesh.material=material_straw
  var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=mesh;multi.instance_count=stems.size()
  for i in range(stems.size()):multi.set_instance_transform(i,Transform3D(Basis.IDENTITY,stems[i]+Vector3.UP*.07))
  var mm:=MultiMeshInstance3D.new();mm.multimesh=multi;phase_root.add_child(mm);node_count+=1;triangles+=stems.size()*24
func sync_visual()->void:
 var next:=selected_phase()
 if next==phase_name:return
 phase_name=next;clear_phase()
 match next:
  "sown":pass # seeds underground, existing cultivated terrain remains visible
  "seedling":early_or_residue(false)
  "vegetative":source_row("young-corn-row")
  "reproductive":source_row("corn-row")
  "mature":source_row("dry-corn-row")
  "harvested":early_or_residue(true)
func bucket_equipped()->bool:
 if not is_instance_valid(actor) or not actor.inventory:return false
 var id:String=actor.inventory.equipped
 if id.is_empty() or not actor.inventory.items.has(id):return false
 var item:Dictionary=actor.inventory.items[id]
 return item.location=="inventory" and item.kind=="wooden_bucket_01"
func in_reach()->bool:return is_instance_valid(actor) and actor.global_position.distance_to(global_position)<MAX_REACH
func prompt()->String:
 if phase_name=="harvested":return "Harvested maize cell - stubble remains"
 if phase_name!="mature" or crop.stage(PLOT_ID)!="harvestable":return "Maize: "+phase_name
 if work_active:return "Harvesting maize (%.0f%%)"%(worked_seconds/(AREA_M2/CAPACITY_M2_H*3600.)*100.)
 return "Harvest maize - equip wooden bucket"
func toggle(actor_world:Vector3)->bool:
 input_calls+=1;last_message=""
 if actor_world.distance_to(global_position)>MAX_REACH or not in_reach() or not bucket_equipped():
  last_message="Reach the crop and equip wooden bucket";return false
 if phase_name!="mature" or crop.stage(PLOT_ID)!="harvestable" or not harvested_receipt.is_empty():
  last_message="Crop is not ready";return false
 work_active=not work_active
 last_message="Harvest started; stay beside crop with bucket" if work_active else "Harvest paused"
 return true
func interaction_animation()->String:return "Interact"
func interaction_audio()->String:return "grass"
func consume_live_receipt(receipt:Dictionary,explicit_sleep:bool=false)->void:
 # Actual live clock receipts only. Sleep advances growth but never manual work.
 sync_visual()
 var before:int=int(receipt.get("from_ms",-1));var after:int=int(receipt.get("to_ms",-1))
 if before<0 or after<=before or after<=last_work_receipt_ms:return
 # Never count replayed or overlapping receipt time as new physical labour.
 var elapsed:int=after-maxi(before,last_work_receipt_ms)
 last_work_receipt_ms=after
 if not work_active or explicit_sleep:return
 if not in_reach() or not bucket_equipped():work_active=false;return
 if float(receipt.elapsed_game_ms)<=0.:return
 worked_seconds+=float(elapsed)/1000.
 if worked_seconds+1e-6<AREA_M2/CAPACITY_M2_H*3600.:return
 var tx:String=PLOT_ID+":harvest:"+str(crop.plots[PLOT_ID].seed_day)
 var accepted:Dictionary={}
 if ledger_director!=null:
  var result:Dictionary=ledger_director.harvest(tx,PLOT_ID,"manual",worked_seconds,CAPACITY_M2_H,destination,false)
  if not result.ok:work_active=false;last_message=str(result.get("reason","harvest storage rejected"));return
  accepted=result.details.crop_receipt
 else:accepted=crop.harvest(PLOT_ID,tx,"manual",worked_seconds,CAPACITY_M2_H)
 if accepted.ok:
  harvested_receipt=accepted;work_active=false;sync_visual();harvest_ready.emit(accepted)
func proof()->Dictionary:
 return {"canonical_sites":[[SITE_A.x,SITE_A.y],[SITE_B.x,SITE_B.y]],"original_source_count":source_before,"unchanged_other_rows":preserved_other_rows,"source_count_preserved":field.source_count==source_before,"phase":phase_name,"phase_mesh_nodes":node_count,"phase_triangles":triangles,"manual_work_seconds":worked_seconds,"interaction_calls":input_calls,"harvested":not harvested_receipt.is_empty(),"bucket_equipped":bucket_equipped()}
