extends RefCounted
## Six actual local scene directional captures, mapped using each camera's
## actual basis to equirectangular world directions. Not an additional probe.
const FACE:=128
const W:=512
const H:=256
const SHADER=preload("res://metal_local_s32.gdshader")
var texture:ImageTexture
var proof:Dictionary={}
var failure:String=""
func fail(s:String)->bool:failure=s;print("S32_REFLECTION_REJECT ",s);return false
static func direction(x:float,y:float)->Vector3:
 var lon:float=(x/float(W)-.5)*TAU;var polar:float=y/float(H)*PI
 return Vector3(sin(polar)*cos(lon),cos(polar),sin(polar)*sin(lon))
static func coordinates(d:Vector3,basis:Basis)->Vector2:
 var f:Vector3=-basis.z
 var depth:float=f.dot(d)
 return Vector2((basis.x.dot(d)/depth+1.)*.5,(1.-basis.y.dot(d)/depth)*.5)
func capture(w:Node,b:RefCounted,label:String,out:String)->bool:
 if not b.verify_active() or b.sink_groups.is_empty():return fail("actual new visible sink groups")
 var h:Node3D=w.home.house
 var point:Vector3=h.to_global(h.at(7.4,10.58,1.205))
 var main:=w.get_viewport().get_camera_3d()
 if not main:return fail("main actual camera")
 var player_view:Node3D=w.player.first_view_root
 var old_player_vis:bool=player_view.visible if is_instance_valid(player_view) else false
 if is_instance_valid(player_view):player_view.hide()
 for n:MeshInstance3D in b.sink_groups:
  if not n.is_visible_in_tree():return fail("sink pre-capture actual visibility")
  n.hide()
 var vp:=SubViewport.new();vp.name="S32 local actual world capture";vp.size=Vector2i(FACE,FACE);vp.world_3d=w.get_world_3d();vp.own_world_3d=false;vp.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS;vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;vp.positional_shadow_atlas_size=512;vp.msaa_3d=Viewport.MSAA_DISABLED;w.add_child(vp)
 var cam:=Camera3D.new();cam.fov=90.;cam.near=.04;cam.far=50.;cam.keep_aspect=Camera3D.KEEP_HEIGHT;cam.cull_mask=main.cull_mask;cam.attributes=main.attributes;vp.add_child(cam);cam.make_current();cam.global_position=point
 if vp.world_3d!=w.get_world_3d():return fail("same actual World3D required")
 var faces:Array=[];var rows:Array=[];var hit_count:int=0;var image_shas:Dictionary={}
 var specs:Array=[["px",Vector3.RIGHT,Vector3.UP],["nx",Vector3.LEFT,Vector3.UP],["py",Vector3.UP,Vector3.BACK],["ny",Vector3.DOWN,Vector3.FORWARD],["pz",Vector3.BACK,Vector3.UP],["nz",Vector3.FORWARD,Vector3.UP]]
 for spec in specs:
  cam.look_at(point+spec[1],spec[2]);var basis:Basis=cam.global_transform.basis
  if cam.project_ray_normal(Vector2(FACE*.5,FACE*.5)).dot(spec[1])<.999:return fail("actual face ray basis "+str(spec[0]))
  var align:float=0.;var hits:Array=[]
  for xy in [Vector2(16,16),Vector2(112,16),Vector2(16,112),Vector2(112,112),Vector2(64,64)]:
   var d:=cam.project_ray_normal(xy);var uv:=coordinates(d,basis);align=maxf(align,uv.distance_to(xy/float(FACE)))
   var q:=PhysicsRayQueryParameters3D.create(point,point+d*5.);q.exclude=[w.player.get_rid()]
   var hit:Dictionary=w.get_world_3d().direct_space_state.intersect_ray(q)
   if not hit.is_empty():hits.append(str(hit.collider.get_path()));hit_count+=1
  if align>.002:return fail("actual pixel-direction transform "+str(align))
  print("S32_PROGRESS REFLECTION_FACE "+label+" "+spec[0])
  vp.render_target_update_mode=SubViewport.UPDATE_ONCE
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  var im:=vp.get_texture().get_image()
  if not im or im.get_size()!=Vector2i(FACE,FACE):return fail("missing actual local face "+str(spec[0]))
  im.convert(Image.FORMAT_RGB8)
  if im.save_png(out.path_join(label+"-local-"+spec[0]+".png"))!=OK:return fail("actual face save")
  var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(im.get_data());var sha:=ctx.finish().hex_encode();image_shas[sha]=true
  faces.append({"basis":basis,"image":im,"name":spec[0]})
  rows.append({"name":spec[0],"view_basis":str(basis),"pixel_ray_uv_max_error":align,"actual_near_world_rays":hits,"rgb_sha":sha})
 vp.get_parent().remove_child(vp);vp.free()
 for n:MeshInstance3D in b.sink_groups:n.show()
 if is_instance_valid(player_view):player_view.visible=old_player_vis
 if image_shas.size()<4 or hit_count<12 or not b.verify_active():return fail("actual local world face diversity/hit guard "+str([image_shas.size(),hit_count]))
 var im:=Image.create_empty(W,H,false,Image.FORMAT_RGB8)
 for y in range(H):
  for x in range(W):
   var d:=direction(float(x)+.5,float(y)+.5);var best:float=-1.;var selected:Dictionary={}
   for face in faces:
    var f:Vector3=-face.basis.z;var score:float=f.dot(d)
    if score>best:best=score;selected=face
   var uv:=coordinates(d,selected.basis)
   var px:=clampi(floori(uv.x*FACE),0,FACE-1);var py:=clampi(floori(uv.y*FACE),0,FACE-1)
   im.set_pixel(x,y,selected.image.get_pixel(px,py))
 if im.save_png(out.path_join(label+"-local-panorama.png"))!=OK:return fail("source panorama")
 var ok:=im.generate_mipmaps()
 if ok!=OK:return fail("roughness mip generation")
 texture=ImageTexture.create_from_image(im)
 if not texture:return fail("local directional texture")
 proof={"actual_world_instance":w.get_world_3d().get_instance_id(),"origin":str(point),"face_size":FACE,"faces":rows,"near_actual_world_hit_count":hit_count,"distinct_face_count":image_shas.size(),"panorama_size":[W,H],"mip_count":im.get_mipmap_count(),"source_capture":"actual native shared-world LDR RGB8; not a ray-traced/parallax-corrected/HDR reflection","scope":"only new candidate sink groups hidden for capture; no new ReflectionProbe, no global scene changes"}
 return true
func apply_to(b:RefCounted)->bool:
 if not texture or b.metal_groups.is_empty():return fail("new metal groups absent")
 var rows:Array=[]
 for row in b.metal_groups:
  var n:MeshInstance3D=row.node;var original:StandardMaterial3D=row.original
  if not n.is_visible_in_tree() or n.get_active_material(0)!=original or original.metallic<.8:return fail("exact new metallic visible group")
  var m:=ShaderMaterial.new();m.shader=SHADER;m.set_shader_parameter("actual_local_radiance",texture);m.set_shader_parameter("metal_base",original.albedo_color);m.set_shader_parameter("metal_fraction",original.metallic);m.set_shader_parameter("roughness_value",original.roughness);n.material_override=m
  if n.get_active_material(0)!=m:return fail("actual local metal shader binding")
  rows.append({"node":str(n.get_path()),"original_pbr":original.get_instance_id(),"original_metallic":original.metallic,"original_roughness":original.roughness,"visible_shader":m.get_instance_id(),"texture":texture.get_instance_id()})
 proof["metal_groups"]=rows
 return true
