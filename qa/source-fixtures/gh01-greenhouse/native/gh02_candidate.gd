extends "res://gh01_baseline.gd"
## Source-only opt-in roof material and film fastening details. No collision or structure replacement.
var owners:Array[MeshInstance3D]=[]
var details:Node3D
var replacement:ShaderMaterial
var detail_mats:Array[StandardMaterial3D]=[]
var detail_nodes:Array[MultiMeshInstance3D]=[]
var protection:Dictionary
func _ready()->void:
 start_ms=Time.get_ticks_msec();out=OS.get_environment("ELY_GH01_OUT")
 if DisplayServer.get_name()=="headless" or "--gh02-exact-source-roof-ab" not in OS.get_cmdline_user_args() or out.is_empty():
  reject("explicit GH02 Native render flag/output required");return
 if DirAccess.make_dir_recursive_absolute(out)!=OK:reject("output directory");return
 call_deferred("run")
func non_target_snapshot()->String:
 var rows:Array=[]
 for item in gh.find_children("*","MeshInstance3D",true,false):
  var v:=item as MeshInstance3D
  if v.mesh==null or v in owners:continue
  var mats:Array=[]
  for si in range(v.mesh.get_surface_count()):mats.append(mat_stamp(v.mesh.surface_get_material(si)))
  rows.append([str(v.get_path()),str(v.global_transform),v.mesh.get_instance_id(),v.visible,v.layers,v.cast_shadow,mat_stamp(v.material_override),mats])
 return JSON.stringify(rows).sha256_text()
func batch(name:String,mesh:Mesh,m:StandardMaterial3D,rows:Array[Transform3D])->void:
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=rows.size()
 for i in range(rows.size()):mm.set_instance_transform(i,rows[i])
 var n:=MultiMeshInstance3D.new();n.name=name;n.multimesh=mm;n.material_override=m;details.add_child(n);detail_nodes.append(n)
func strip(rows:Array[Transform3D],size:Vector3,p:Vector3,rotation_z:float=0.)->void:
 rows.append(Transform3D(Basis(Vector3.FORWARD,rotation_z).scaled(size),p))
func sloped_strip(rows:Array[Transform3D],a:Vector3,b:Vector3,width:float,thickness:float)->void:
 var along:Vector3=(b-a).normalized();var across:=Vector3(0,0,1);var up:=across.cross(along).normalized()
 rows.append(Transform3D(Basis(along*a.distance_to(b),up*thickness,across*width),(a+b)*.5))
func install_details()->bool:
 for item in gh.find_children("*","MeshInstance3D",true,false):
  var v:=item as MeshInstance3D
  if v.mesh==null:continue
  for s in range(v.mesh.get_surface_count()):
   if v.mesh.surface_get_material(s)==gh.film:
    if v.material_override!=null:return reject("source film override unexpectedly set")
    owners.append(v);break
 if owners.size()!=20:return reject("exact twenty source film meshes")
 protection={"snapshot":snapshot(),"non_roof":non_target_snapshot()}
 replacement=ShaderMaterial.new();replacement.shader=preload("res://gh02_film.gdshader")
 details=Node3D.new();details.name="GH02RoofFasteningVisualOnly";details.position=ORIGIN;add_child(details)
 var channel:=gh.mat(Color("#a4a9a5"),.46,.78);var gasket:=gh.mat(Color("#747a72"),.72,.05)
 var fastener:=gh.mat(Color("#b2b8b5"),.43,.8)
 detail_mats=[channel,gasket,fastener]
 var metal_rows:Array[Transform3D]=[];var hem_rows:Array[Transform3D]=[];var bolts:Array[Transform3D]=[]
 # Eave aluminum locking track: bottom bed + two raised lips. Film remains between lips.
 for s in [-1.,1.]:
  strip(metal_rows,Vector3(.060,.009,25.),Vector3(s*4.95,2.715,0))
  for dx in [-.027,.027]:strip(metal_rows,Vector3(.008,.015,25.),Vector3(s*4.95+dx,2.727,0))
  strip(hem_rows,Vector3(.027,.012,25.),Vector3(s*4.95,2.724,0))
  # Wrapped PE edge under retaining bead, not a fictional operable roll-up vent.
  strip(hem_rows,Vector3(.018,.018,25.),Vector3(s*4.982,2.704,0))
  # Independent shallow ridge lock along each opposing roof sheet.
  strip(metal_rows,Vector3(.042,.009,25.),Vector3(s*.035,4.195,0))
  for dx in [-.018,.018]:strip(metal_rows,Vector3(.006,.014,25.),Vector3(s*.035+dx,4.206,0))
  strip(hem_rows,Vector3(.022,.010,25.),Vector3(s*.035,4.205,0))
  for k in range(51):
   var z:float=-12.45+24.9*float(k)/50.
   bolts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.012,.008,.012)),Vector3(s*4.936,2.737,z)))
   bolts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.011,.007,.011)),Vector3(s*.035,4.215,z)))
 # End rafters get the same folded lock detail; no added cross bars through open roof.
 for z in [-12.48,12.48]:
  for s in [-1.,1.]:
   var a:=Vector3(s*4.95,2.727,z);var b:=Vector3(s*.035,4.217,z)
   sloped_strip(metal_rows,a,b,.045,.012)
   sloped_strip(hem_rows,a+Vector3(0,.009,0),b+Vector3(0,.009,0),.019,.007)
 var box:=BoxMesh.new();box.size=Vector3.ONE
 batch("AluminiumLockTracks",box,channel,metal_rows)
 batch("RetainedFilmHems",box,gasket,hem_rows)
 var hex:=CylinderMesh.new();hex.top_radius=.5;hex.bottom_radius=.5;hex.height=1.;hex.radial_segments=6;hex.rings=1
 batch("LockTrackFasteners",hex,fastener,bolts)
 details.visible=false
 return true
func detail_stamp()->Dictionary:
 var rows:Array=[]
 for n in detail_nodes:rows.append([str(n.name),n.multimesh.instance_count,var_to_bytes(n.multimesh.buffer).hex_encode().sha256_text(),mat_stamp(n.material_override)])
 return {"nodes":detail_nodes.size(),"rows":rows,"collision_shapes":details.find_children("*","CollisionShape3D",true,false).size()}
func apply_candidate(active:bool)->void:
 for v in owners:v.material_override=replacement if active else null
 details.visible=active
func protected(candidate:bool)->bool:
 var current:Dictionary=snapshot();var original:Dictionary=protection.snapshot
 for key in original.keys():
  if key=="source_visual_sha":continue
  if current[key]!=original[key]:return reject("protected source "+str(key))
 if non_target_snapshot()!=protection.non_roof:return reject("non-roof original visibility/material drift")
 if not candidate and current!=original:return reject("original restore exact")
 for v in owners:
  if v.material_override!=(replacement if candidate else null):return reject("target film override")
 if details.visible!=candidate or detail_stamp().collision_shapes!=0:return reject("detail state or collision")
 return true
func candidate_shot(name:String,pos:Vector3,target:Vector3,active:bool)->bool:
 cam.global_position=ORIGIN+pos;cam.look_at(ORIGIN+target)
 if not await settle_frames(2,90000):return false
 if not protected(active):return false
 var image:=get_viewport().get_texture().get_image()
 if image==null or image.get_size()!=Vector2i(1280,720):return reject("image dimensions")
 if image.save_png(out.path_join(name+".png"))!=OK:return reject("PNG write")
 if not protected(active):return false
 shot_rows.append({"name":name,"candidate":active,"camera":str(cam.global_transform),"viewport":[1280,720],"protected_exact":true,"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)})
 return save_receipt("capture-progress.json",shot_rows)
func run()->void:
 get_window().size=Vector2i(1280,720);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X;Engine.max_fps=10
 make_lab()
 gh=GreenhouseA33Builder.new();gh.name="ExactR5GreenhouseBay01";gh.estate_mode=true;gh.bay_index=0;gh.position=ORIGIN;add_child(gh);gh.build(true)
 gh.set_process(false);gh.valve.set_physics_process(false);gh.door_front.set_physics_process(false);gh.door_back.set_physics_process(false)
 cam.global_position=ORIGIN+Vector3(9.7,3.2,17.7);cam.look_at(ORIGIN+Vector3(0,2.,4.5))
 if not await settle_frames(3,90000):return
 if not install_details():return
 var r:Dictionary=protection.snapshot
 if r.plant_instances!=243 or r.plant_batches!=45 or r.beds.size()!=4 or r.roof_count!=20 or r.roof_triangles!=1280 or r.collider_count!=26:reject("exact GH01 source cardinality");return
 if not save_receipt("source-before.json",r):return
 var details_before:=detail_stamp()
 for active in [false,true]:
  apply_candidate(active)
  var suffix:String="-candidate" if active else "-original"
  if not await candidate_shot("exterior"+suffix,Vector3(9.7,3.2,17.7),Vector3(0,2.,4.5),active):return
  if not await candidate_shot("eave-close"+suffix,Vector3(6.35,3.55,1.65),Vector3(4.4,2.75,0.50),active):return
 apply_candidate(false)
 if not await settle_frames(2,90000):return
 if not protected(false) or details_before!=detail_stamp():reject("restore/detail drift");return
 if not save_receipt("proof.json",{"source_only":true,"actual_exact_a33_builder":true,"actual_full_estate":false,"physical_android":false,"native_raster":true,"visual_acceptance":false,"neutral_fixture_lighting_not_estate_sky":true,"source_reference":r,"detail":details_before,"candidate_shader_sha":replacement.shader.code.sha256_text(),"candidate_owners":owners.size(),"restored_exact":true,"shots":shot_rows}):return
 print("GH02_EXACT_ROOF_SOURCE_AB_REVIEW_REQUIRED");get_tree().quit(0)
