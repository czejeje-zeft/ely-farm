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
var photo:StandardMaterial3D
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
 var img:=Image.load_from_file(ROOT+"displacement.jpg")
 if img==null or img.is_empty() or img.get_width()!=1024 or img.get_height()!=1024:return reject("exact source displacement 1024")
 var raw:=PackedFloat32Array()
 # Sample scan across U, average many real source rows. Retain measured relative corrugation profile.
 for i in range(128):
  var x:int=i*8+4;var sum:=0.
  for y in range(16,1024,32):sum+=img.get_pixel(x,y).r
  raw.append(sum/32.)
 var lo:float=1.;var hi:float=0.
 for v in raw:lo=minf(lo,v);hi=maxf(hi,v)
 if hi-lo<.45:return reject("source profile contrast")
 for v in raw:profile.append((v-lo)/(hi-lo))
 photo=StandardMaterial3D.new();photo.albedo_texture=load(ROOT+"diffuse.jpg");photo.roughness_texture=load(ROOT+"rough.jpg");photo.metallic_texture=load(ROOT+"metal.jpg")
 if photo.albedo_texture==null or photo.roughness_texture==null or photo.metallic_texture==null:return reject("source PBR texture absent")
 photo.metallic=1.;photo.roughness=1.;photo.cull_mode=BaseMaterial3D.CULL_DISABLED;photo.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 # Actual silhouette relief used instead of doubling scan's macro normal; no arbitrary repaint.
 return save_json("profile.json",{"scan_span_m":SCALE,"amplitude_assumed_m":DEPTH,"source_image":[1024,1024],"samples":profile,"raw_min":lo,"raw_max":hi,"normal_map_not_double_applied":true})
func displacement(u:float)->float:
 var phase:=fposmod(u/SCALE,1.)*float(profile.size())-.5
 var i:=floori(phase);return DEPTH*lerpf(profile[posmod(i,profile.size())],profile[posmod(i+1,profile.size())],phase-float(i))+.0015*(1.0-smoothstep(0.0,.016,fposmod(u,SCALE)))
func panel_vertex(st:SurfaceTool,base:Vector3,uvec:Vector3,vvec:Vector3,normal:Vector3,u:float,v:float)->void:
 var slope:float=(displacement(u+.001)-displacement(u-.001))/.002
 st.set_normal((normal-uvec*slope).normalized());st.set_uv(Vector2(u/SCALE,v/SCALE));st.add_vertex(base+uvec*u+vvec*v+normal*(.002+displacement(u)))
func sheet(name:String,base:Vector3,uvec:Vector3,vvec:Vector3,normal:Vector3,w:float,h0:float,h1:float)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(photo)
 var count:int=ceili(w/(SCALE/128.));var reverse:=uvec.cross(vvec).dot(normal)>0.;var triangles:=0
 # Segments split across sloped section and clipped gable. No aperture infill.
 for i in range(count):
  var a:float=w*float(i)/count;var b:float=w*float(i+1)/count;var ha:=lerpf(h0,h1,a/w);var hb:=lerpf(h0,h1,b/w)
  var seq:Array[Vector2]=[Vector2(a,0),Vector2(b,0),Vector2(a,ha),Vector2(a,ha),Vector2(b,0),Vector2(b,hb)]
  if reverse:seq=[seq[0],seq[2],seq[1],seq[3],seq[5],seq[4]]
  for ti in [0,3]:
   if absf((seq[ti+1]-seq[ti]).cross(seq[ti+2]-seq[ti]))<.0000001:continue
   for j in range(ti,ti+3):
    var q:=seq[j];panel_vertex(st,base,uvec,vvec,normal,q.x,q.y)
   triangles+=1
 st.index()
 var node:=MeshInstance3D.new();node.name=name;node.mesh=st.commit();detail.add_child(node)
 shell_rows.append({"name":name,"triangles":triangles,"width_m":w,"height_endpoints_m":[h0,h1],"aabb":str(node.mesh.get_aabb())})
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
 if not await frames(2) or not protected(active):return false
 var img:=get_viewport().get_texture().get_image()
 if img==null or img.get_size()!=Vector2i(1280,720) or img.save_png(out.path_join(name+".png"))!=OK:return reject("PNG")
 if not protected(active):return false
 shots.append({"name":name,"camera":str(cam.global_transform),"active":active,"protected_exact":true,"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)})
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
 if not save_json("proof.json",{"source_only":true,"actual_exact_a35_builder":true,"actual_full_estate":false,"physical_android":false,"visual_acceptance":false,"source_reference":expected,"old_ribs":old_ribs.size(),"candidate_shell":shell_rows,"candidate_collision_count":0,"restored_exact":true,"shots":shots}):return
 print("FB01_EXACT_A35_SOURCE_PROFILE_AB_REVIEW_REQUIRED");get_tree().quit(0)
