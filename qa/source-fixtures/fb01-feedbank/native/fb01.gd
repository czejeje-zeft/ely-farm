extends Node3D
const ORIGIN:=Vector3(-20.,.04,17.)
const SCALE:=1.12
const DEPTH:=.018
const ROOT:="res://assets/generated/workshop-a17/materials/corrugated_iron-"
var bank:FeedBankA19Builder
var cam:Camera3D
var out:String
var detail:Node3D
var old_ribs:Array[MultiMeshInstance3D]=[]
var lod_materials:Array[ShaderMaterial]=[]
var baked_tiles:Array[Dictionary]=[]
var detail_mesh:MeshInstance3D
var selected_lod:Dictionary={}
const PROFILE_BAKE=preload("res://fb01r2_profile.gd")
var profile:=PackedFloat32Array()
var expected:Dictionary
var shots:Array=[]
var shell_rows:Array=[]
var failed:=false
func _ready()->void:
 out=OS.get_environment("ELY_FB01_OUT")
 if DisplayServer.get_name()=="headless" or "--fb01-exact-source-shed-ab" not in OS.get_cmdline_user_args() or out.is_empty():
  reject("explicit native flag/output required");return
 if DirAccess.make_dir_recursive_absolute(out)!=OK:reject("output directory");return
 call_deferred("run")
func reject(msg:String)->bool:
 if not failed:failed=true;printerr("FB01_REJECTED ",msg);get_tree().quit(1)
 return false
func save_json(name:String,v:Variant)->bool:
 var f:=FileAccess.open(out.path_join(name),FileAccess.WRITE)
 if f==null:return reject("receipt "+name)
 f.store_string(JSON.stringify(v,"\t"));f.close();return true
func sha(v:Variant)->String:return var_to_bytes(v).hex_encode().sha256_text()
func material(m:Material)->Variant:
 if m==null:return null
 if m is StandardMaterial3D:return [m.get_instance_id(),str(m.albedo_color),m.roughness,m.metallic,str(m.albedo_texture),str(m.normal_texture),str(m.roughness_texture),m.transparency]
 return m.get_instance_id()
func source_snapshot()->Dictionary:
 var vis:Array=[];var multi:Array=[];var collisions:Array=[];var states:Dictionary={}
 for item in bank.find_children("*","MeshInstance3D",true,false):
  var n:=item as MeshInstance3D
  if n.mesh==null:continue
  vis.append([str(n.get_path()),str(n.global_transform),n.visible,n.mesh.get_instance_id(),material(n.material_override)])
 for item in bank.find_children("*","MultiMeshInstance3D",true,false):
  var n:=item as MultiMeshInstance3D;var m:=n.multimesh
  if m==null:continue
  # Two exact old side rib batches are the only allowed visibility substitutions.
  multi.append([str(n.get_path()),str(n.global_transform),true if n in old_ribs else n.visible,m.get_instance_id(),m.mesh.get_instance_id(),m.instance_count,m.visible_instance_count,sha(m.buffer)])
 for item in bank.find_children("*","CollisionShape3D",true,false):
  var n:=item as CollisionShape3D;var s:Shape3D=n.shape
  var geometry:Variant=null
  if s is BoxShape3D:geometry=str(s.size)
  elif s is ConcavePolygonShape3D:geometry=sha(s.get_faces())
  collisions.append([str(n.get_path()),str(n.global_transform),n.disabled,s.get_instance_id() if s else 0,geometry])
 for id in bank.ports:states[id]=bank.ports[id].state()
 return {"source_dims_m":[10,20],"source_origin":str(bank.position),"ledger":bank.ledger.state(),"capacities":bank.ledger.stores.duplicate(true),"placements":bank.placements.duplicate(true),"ports":states,"shutter":bank.shutter.state(),"shutter_fraction":bank.shutter.fraction,"visual_count":vis.size(),"visual_sha":sha(vis),"multi_count":multi.size(),"multi_sha":sha(multi),"collider_count":collisions.size(),"collider_sha":sha(collisions)}
func frames(n:int)->bool:
 var k:Array[int]=[0];var cb:=func():k[0]+=1
 RenderingServer.frame_post_draw.connect(cb);var due:=Time.get_ticks_msec()+90000
 while k[0]<n:
  await get_tree().process_frame
  if Time.get_ticks_msec()>due:RenderingServer.frame_post_draw.disconnect(cb);return reject("frame timeout")
 RenderingServer.frame_post_draw.disconnect(cb);return true
func load_profile()->bool:
 profile=PackedFloat32Array(PROFILE_BAKE.SAMPLES)
 if profile.size()!=128:return reject("exact baked profile count")
 var context:=HashingContext.new();context.start(HashingContext.HASH_SHA256);context.update(profile.to_byte_array())
 if context.finish().hex_encode()!=PROFILE_BAKE.FLOAT32_SHA256:return reject("baked profile byte parity")
 var shader:Shader=preload("res://fb01r2_metal.gdshader")
 var tex:Array=[]
 for name in ["diffuse","rough","metal","nor_gl"]:
  var t:Texture2D=load(ROOT+name+".jpg")
  if t==null:return reject("exact scan map missing "+name)
  tex.append(t)
 for tier in range(3):
  var m:=ShaderMaterial.new();m.shader=shader
  m.set_shader_parameter("diffuse_scan",tex[0]);m.set_shader_parameter("rough_scan",tex[1]);m.set_shader_parameter("metal_scan",tex[2]);m.set_shader_parameter("normal_scan",tex[3])
  m.set_shader_parameter("normal_strength",[0.,.32,.55][tier]);m.set_shader_parameter("rough_floor",[.46,.64,.74][tier]);lod_materials.append(m)
 return save_json("profile.json",{"scan_span_m":SCALE,"amplitude_assumed_m":DEPTH,"baked_exact_source":true,"source_displacement_sha256":PROFILE_BAKE.SOURCE_SHA256,"original_profile_receipt_sha256":PROFILE_BAKE.PROOF_SHA256,"profile_float32_sha256":PROFILE_BAKE.FLOAT32_SHA256,"samples":profile,"lod_threshold_m":[4.,6.5],"roughness_floors":[.46,.64,.74],"normal_strength":[0.,.32,.55],"normal_map_not_double_applied_near":true})
func displacement(u:float,tier:int,a:float,b:float)->float:
 if tier==2:return 0.
 var phase:=fposmod(u/SCALE,1.)*float(profile.size())-.5
 var i:=floori(phase)
 var value:=lerpf(profile[posmod(i,profile.size())],profile[posmod(i+1,profile.size())],phase-float(i))
 # Shared edge fade prevents gaps across neighboring LOD tile joins; intact original inner shell remains.
 var fade:=smoothstep(0.,.035,minf(u-a,b-u))
 return [DEPTH,.007,0.][tier]*value*fade
func bake_vertex(st:SurfaceTool,base:Vector3,uvec:Vector3,vvec:Vector3,normal:Vector3,u:float,v:float,tier:int,a:float,b:float)->void:
 var slope:float=(displacement(minf(b,u+.001),tier,a,b)-displacement(maxf(a,u-.001),tier,a,b))/.002
 st.set_normal((normal-uvec*slope).normalized());st.set_uv(Vector2(u/SCALE,v/SCALE));st.add_vertex(base+uvec*u+vvec*v+normal*(.002+displacement(u,tier,a,b)))
func bake_tile(base:Vector3,uvec:Vector3,vvec:Vector3,normal:Vector3,a:float,b:float,w:float,h0:float,h1:float,tier:int)->Array:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count:int=ceili((b-a)/(SCALE/float([128,64,1][tier])));var reverse:=uvec.cross(vvec).dot(normal)>0.
 for i in range(maxi(1,count)):
  var u0:float=lerpf(a,b,float(i)/count);var u1:float=lerpf(a,b,float(i+1)/count);var ha:=lerpf(h0,h1,u0/w);var hb:=lerpf(h0,h1,u1/w)
  var seq:Array[Vector2]=[Vector2(u0,0),Vector2(u1,0),Vector2(u0,ha),Vector2(u0,ha),Vector2(u1,0),Vector2(u1,hb)]
  if reverse:seq=[seq[0],seq[2],seq[1],seq[3],seq[5],seq[4]]
  for ti in [0,3]:
   if absf((seq[ti+1]-seq[ti]).cross(seq[ti+2]-seq[ti]))<.0000001:continue
   for j in range(ti,ti+3):
    var q:=seq[j];bake_vertex(st,base,uvec,vvec,normal,q.x,q.y,tier,a,b)
 st.index();st.generate_tangents()
 return st.commit_to_arrays()
func sheet(name:String,base:Vector3,uvec:Vector3,vvec:Vector3,normal:Vector3,w:float,h0:float,h1:float)->void:
 var count:=ceili(w/SCALE);var totals:Array[int]=[0,0,0]
 for k in range(count):
  var a:=float(k)*SCALE;var b:=minf(w,float(k+1)*SCALE)
  var variants:Array=[]
  var ha:=lerpf(h0,h1,a/w);var hb:=lerpf(h0,h1,b/w)
  for tier in range(3):
   var arr:=bake_tile(base,uvec,vvec,normal,a,b,w,h0,h1,tier);variants.append(arr)
   totals[tier]+=int(arr[Mesh.ARRAY_INDEX].size()/3)
  baked_tiles.append({"name":name+"-"+str(k),"base":base,"uvec":uvec,"vvec":vvec,"normal":normal,"a":a,"b":b,"height":maxf(ha,hb),"variants":variants})
 shell_rows.append({"name":name,"width_m":w,"height_endpoints_m":[h0,h1],"tiles":count,"lod_triangles":totals})
func choose_lod(pos:Vector3)->bool:
 # The fixture selects immutable pre-built tile arrays only on camera change, then merges each tier into one surface.
 # Production streaming and transition behavior still require separate native acceptance.
 var group:Array=[[],[],[]];var counts:Array[int]=[0,0,0];var tri:Array[int]=[0,0,0]
 for tile in baked_tiles:
  var rel:Vector3=pos-tile.base
  var u:float=clampf(rel.dot(tile.uvec),tile.a,tile.b)
  var v:float=clampf(rel.dot(tile.vvec),0.,tile.height)
  var nearest:Vector3=tile.base+tile.uvec*u+tile.vvec*v
  var d:float=pos.distance_to(nearest)
  var tier:int=0 if d<=4. else (1 if d<=6.5 else 2)
  group[tier].append(tile.variants[tier]);counts[tier]+=1
 var merged:=ArrayMesh.new()
 for tier in range(3):
  if group[tier].is_empty():continue
  var verts:=PackedVector3Array();var norms:=PackedVector3Array();var uv:=PackedVector2Array();var tang:=PackedFloat32Array();var ids:=PackedInt32Array()
  for arr in group[tier]:
   var start:int=verts.size()
   verts.append_array(arr[Mesh.ARRAY_VERTEX]);norms.append_array(arr[Mesh.ARRAY_NORMAL]);uv.append_array(arr[Mesh.ARRAY_TEX_UV]);tang.append_array(arr[Mesh.ARRAY_TANGENT])
   for i in arr[Mesh.ARRAY_INDEX]:ids.append(i+start)
  var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=norms;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_TANGENT]=tang;arrays[Mesh.ARRAY_INDEX]=ids
  merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);merged.surface_set_material(merged.get_surface_count()-1,lod_materials[tier]);tri[tier]=int(ids.size()/3)
 detail_mesh.mesh=merged
 selected_lod={"counts":counts,"triangles":tri,"total_triangles":tri[0]+tri[1]+tri[2],"surfaces":merged.get_surface_count(),"tile_count":baked_tiles.size(),"camera":str(pos),"baked_selection":true}
 if selected_lod.total_triangles>3500 or selected_lod.surfaces>3:return reject("LOD budget "+str(selected_lod))
 return true
func install()->bool:
 if not load_profile():return false
 detail=Node3D.new();detail.name="FB01ExteriorOnlyScanProfile";detail.position=ORIGIN;add_child(detail)
 var roofs:Array[MeshInstance3D]=[]
 for n in bank.architecture.find_children("*","MultiMeshInstance3D",true,false):
  if n.multimesh and n.multimesh.instance_count==132 and n.multimesh.mesh is BoxMesh and n.multimesh.mesh.size.is_equal_approx(Vector3(.045,4.78,.033)):old_ribs.append(n)
 for n in bank.architecture.find_children("*","MeshInstance3D",true,false):
  if n.mesh is BoxMesh and n.mesh.size.is_equal_approx(Vector3(5.68,.09,21.3)):roofs.append(n)
 if old_ribs.size()!=2 or roofs.size()!=2:return reject("exact two side rib batches and roof slabs")
 # Side panels remain original planar inner shells/colliders; new scan-profile exterior inside old rib envelope.
 for s in [-1.,1.]:
  sheet("Side"+str(s),Vector3(s*5.075,.14,-10),Vector3.BACK,Vector3.UP,Vector3(s,0,0),20.,4.90,4.90)
 # Exact rear and front wing dimensions. Keep 4.56 m opening, original shutter and controls.
 sheet("Rear",Vector3(-5,.14,-10.075),Vector3.RIGHT,Vector3.UP,Vector3.FORWARD,10.,4.9,4.9)
 for x in [-5.,2.28]:sheet("FrontWing"+str(x),Vector3(x,.14,10.075),Vector3.RIGHT,Vector3.UP,Vector3.BACK,2.72,4.9,4.9)
 sheet("FrontHeader",Vector3(-2.28,3.56,10.08),Vector3.RIGHT,Vector3.UP,Vector3.BACK,4.56,1.48,1.48)
 for z in [-10.,10.]:
  var normal:=Vector3(0,0,signf(z))
  sheet("Gable"+str(z)+"L",Vector3(-5,5.04,z+signf(z)*.075),Vector3.RIGHT,Vector3.UP,normal,5.,0.,1.15)
  sheet("Gable"+str(z)+"R",Vector3(0,5.04,z+signf(z)*.075),Vector3.RIGHT,Vector3.UP,normal,5.,1.15,0.)
 for r in roofs:
  var t:=r.transform
  sheet("Roof"+str(r.position.x),t*Vector3(-2.84,.045,-10.65),t.basis.z.normalized(),t.basis.x.normalized(),t.basis.y.normalized(),21.3,5.68,5.68)
 # Retain original building shell, add only narrow conventional folded roof edge caps within 21.3m depth.
 var trim:=bank.plain(Color("#8d9390"),.56,.72)
 var ridge:=MeshInstance3D.new();var m:=BoxMesh.new();m.size=Vector3(.20,.035,21.28);ridge.mesh=m;ridge.material_override=trim;ridge.position=Vector3(0,6.326,0);ridge.name="RidgeFlashing";detail.add_child(ridge)
 detail_mesh=MeshInstance3D.new();detail_mesh.name="MergedSelectedBakedLOD";detail.add_child(detail_mesh)
 detail.visible=false
 return true
func apply(active:bool)->void:
 detail.visible=active
 for r in old_ribs:r.visible=not active
func protected(active:bool)->bool:
 if source_snapshot()!=expected:return reject("original collision, ledger, shutter or visual source drift")
 if detail.visible!=active or detail.find_children("*","CollisionShape3D",true,false).size()!=0:return reject("candidate state/collision")
 for r in old_ribs:
  if r.visible==active:return reject("old rib owner visibility")
 return true
func shot(name:String,pos:Vector3,target:Vector3,active:bool)->bool:
 cam.global_position=ORIGIN+pos;cam.look_at(ORIGIN+target)
 if active and not choose_lod(pos):return false
 if not await frames(2) or not protected(active):return false
 var img:=get_viewport().get_texture().get_image()
 if img==null or img.get_size()!=Vector2i(1280,720) or img.save_png(out.path_join(name+".png"))!=OK:return reject("PNG")
 if not protected(active):return false
 shots.append({"name":name,"camera":str(cam.global_transform),"active":active,"protected_exact":true,"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"lod":selected_lod.duplicate(true) if active else {}})
 return save_json("capture-progress.json",shots)
func make_lab()->void:
 var e:=Environment.new();e.background_mode=Environment.BG_SKY;var sky:=Sky.new();var sm:=ProceduralSkyMaterial.new()
 sm.sky_top_color=Color("#7398bf");sm.sky_horizon_color=Color("#d5e2e8");sm.ground_bottom_color=Color("#64665a");sm.ground_horizon_color=Color("#a8b0a1");sky.sky_material=sm;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d4e1eb");e.ambient_light_energy=.60
 var env:=WorldEnvironment.new();env.environment=e;add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-52.,-37.,0.);sun.light_color=Color("#fff1dc");sun.light_energy=1.15;sun.shadow_enabled=true;sun.directional_shadow_max_distance=60.;add_child(sun)
 var ground:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(45,45);ground.mesh=mesh;ground.position=ORIGIN+Vector3(0,-.04,0)
 var mat:=StandardMaterial3D.new();mat.albedo_texture=load("res://assets/generated/terrain/lawn_v5_diff.jpg");mat.normal_enabled=true;mat.normal_texture=load("res://assets/generated/terrain/lawn_v5_normal.jpg");mat.uv1_triplanar=true;mat.uv1_world_triplanar=true;mat.uv1_scale=Vector3.ONE*.62;mat.roughness=.92;ground.material_override=mat;add_child(ground)
 cam=Camera3D.new();cam.fov=54.;cam.near=.04;cam.far=125.;add_child(cam);cam.make_current()
func run()->void:
 get_window().size=Vector2i(1280,720);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X;Engine.max_fps=10
 make_lab()
 bank=FeedBankA19Builder.new();bank.name="ExactR5GrainFeedBank";bank.estate_mode=true;bank.position=ORIGIN;add_child(bank);bank.build(true)
 for id in ["receive-rice","receive-maize","out-rice","out-maize"]:
  if not bank.sack_batches.has(id) or bank.sack_batches[id].is_empty():reject("exact source sack visual batch missing "+id);return
 if not bank.shutter.restore({"version":1,"open":true}):reject("source open pose");return
 bank.shutter.set_physics_process(false)
 cam.global_position=ORIGIN+Vector3(13,4.,18.);cam.look_at(ORIGIN+Vector3(0,2.7,3.))
 if not await frames(3):return
 if not install():return
 expected=source_snapshot()
 if expected.placements.size()!=10 or expected.ports.size()!=12 or expected.ledger.totals!=bank.ledger.totals() or expected.source_origin!=str(ORIGIN):reject("source cardinality");return
 for i in range(3):
  if bank.ledger.capacity("rice-%d"%(i+1))!=20000 or bank.ledger.capacity("maize-%d"%(i+1))!=20000:reject("six original 20t cells");return
 if not save_json("source-before.json",expected):return
 for active in [false,true]:
  apply(active);var suffix:String="-candidate" if active else "-original"
  if not await shot("exterior"+suffix,Vector3(13,4.,18.),Vector3(0,2.7,3.),active):return
  if not await shot("entry-close"+suffix,Vector3(6.8,2.4,12.8),Vector3(3.7,2.6,9.8),active):return
  if not await shot("roof"+suffix,Vector3(9.2,8.3,12.9),Vector3(0,4.9,0),active):return
 apply(false)
 if not await frames(2) or not protected(false):return
 if not save_json("proof.json",{"source_only":true,"actual_exact_a35_builder":true,"actual_full_estate":false,"physical_android":false,"visual_acceptance":false,"source_reference":expected,"old_ribs":old_ribs.size(),"candidate_shell":shell_rows,"baked_tile_count":baked_tiles.size(),"source_profile_prebaked":true,"candidate_collision_count":0,"restored_exact":true,"shots":shots}):return
 print("FB01R2_EXACT_A35_SOURCE_BAKED_LOD_AB_REVIEW_REQUIRED");get_tree().quit(0)
