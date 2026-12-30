extends "res://fixture.gd"
# Source-only topology proof. Shadow-off is a controlled diagnostic, never production.
var splits:Array=[]
func state(a:bool,d:bool,shadow:bool)->Dictionary:
 var p:=lighting(a,d,false)
 sun.shadow_enabled=shadow
 p["shadow_enabled"]=sun.shadow_enabled
 assert(p.shadow_enabled==shadow)
 return p
func shadow_control_cards()->Dictionary:
 # No animals, surfaces, collision objects, or occluders remain. The cards face
 # the exact actual solar direction, not the earlier near-grazing camera.
 var target:=Vector3(0.,2.,0.)
 var direction:=vec(receipt.sky_parameters.solar_direction)
 cam.global_position=target+direction*3.;cam.look_at(target,Vector3.UP)
 assert(cam.global_basis.z.dot(direction)>.99999)
 var holder:=Node3D.new();add_child(holder);holder.global_transform=cam.global_transform
 var ms:Array[MeshInstance3D]=[];var mats:Array[StandardMaterial3D]=[];var inputs:Array=[]
 var colors:Array=[Color(1.,0.,1.),Color(0.,1.,1.),Color(1.,.08,0.)]
 for i in range(3):
  var m:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(.38,.38);m.mesh=q;holder.add_child(m);m.position=Vector3(-.48+i*.48,0.,-3.)
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;m.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  assert(m.global_basis.z.dot(direction)>.99999)
  var im:=Image.create(4,4,false,Image.FORMAT_RGB8);var code:int=[118,188,243][i];var v:=float(code)/255.;im.fill(Color(v,v,v))
  var t:=ImageTexture.create_from_image(im)
  var mat:=StandardMaterial3D.new();mat.albedo_texture=t;mat.albedo_color=Color.WHITE;mat.roughness=1.;mat.metallic=0.;mat.metallic_specular=0.;mat.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT
  var mark:=StandardMaterial3D.new();mark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mark.albedo_color=colors[i];m.material_override=mark
  ms.append(m);mats.append(mat)
  inputs.append({"srgb8":code,"linear_nominal":[.18,.5,.9][i],"normal_dot_sun":m.global_basis.z.dot(direction),"center":str(m.global_position),"texture_sha":bytes_sha(im.get_data()),"material":"Lambert metal0 spec0 rough1","no_shadow_caster":true,"no_gi":true})
 # Card owner markers plus all individual and combined contributions. Same camera.
 lighting(true,true,true);sun.shadow_enabled=true
 await snap("cards-marker")
 for i in range(3):ms[i].material_override=mats[i]
 var probes:Dictionary={}
 for shadow in [true,false]:
  for k in ["000","100","010","110"]:
   var key:String=("on-" if shadow else "off-")+str(k)
   probes[key]=state(k[0]=="1",k[1]=="1",shadow);await snap("cards-"+key)
 state(true,true,true);await snap("cards-restored-110")
 for i in range(3):
  var u:=mats[i].duplicate() as StandardMaterial3D;u.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;ms[i].material_override=u
 await snap("cards-unshaded")
 holder.free()
 lighting(true,true,true);sun.shadow_enabled=true
 return {"inputs":inputs,"probes":probes,"camera":str(cam.global_transform),"unobstructed":true,"all_owner_lighting_controls_restored":sun.shadow_enabled}
func run()->void:
 out=OS.get_environment("ELY_LIVESTOCK_FACTORIAL_OUT");assert(not out.is_empty() and DisplayServer.get_name()!="headless")
 DirAccess.make_dir_recursive_absolute(out)
 receipt=JSON.parse_string(FileAccess.get_file_as_string("res://source-receipt.json"));setup_lighting()
 cam=Camera3D.new();cam.fov=60.;add_child(cam);cam.current=true;get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 var sites:Array=JSON.parse_string(FileAccess.get_file_as_string("res://animal-sites.json"));assert(sites.size()==206)
 var rng:=RandomNumberGenerator.new();rng.seed=192604;var first:Dictionary={}
 for site in sites:
  var ph:=rng.randf();var timer:=rng.randf_range(.1,2.8)
  if site.type in ["cow","sheep"] and not first.has(site.type):first[site.type]={"site":site,"phase":ph,"timer":timer}
 get_tree().paused=true
 for tag in ["cow","dorper"]:
  var e:Dictionary=first["cow" if tag=="cow" else "sheep"];var site:Dictionary=e.site
  var f:String="tevy-cow-lod0" if tag=="cow" else "rigged-dorper-sheep-lod0"
  var packed:PackedScene=load("res://assets/generated/animals-a21/"+f+".glb");var animal:=packed.instantiate() as Node3D;add_child(animal)
  var home:=Vector2(float(site.x),float(site.z))-Vector2(245,185)
  animal.global_position=Vector3(45.,.04,60.)+Vector3(home.x,0.,home.y);animal.rotation.y=site.rot
  var ap:AnimationPlayer=animal.find_children("*","AnimationPlayer",true,false)[0];ap.play("idle",.13);ap.seek(ap.get_animation("idle").length*float(e.phase),true);ap.speed_scale=0.;ap.advance(0.)
  var sk:Skeleton3D=animal.find_children("*","Skeleton3D",true,false)[0];sk.force_update_all_bone_transforms()
  var mesh:MeshInstance3D=animal.find_children("*","MeshInstance3D",true,false)[0];assert(mesh.mesh.get_surface_count()==1 and mesh.get_surface_override_material(0)==null)
  var source:=inspect_original(mesh,tag)
  var target:=animal.global_position+Vector3.UP*(.78 if tag=="cow" else .51)
  var distance:float=3.2 if tag=="cow" else 2.4;var height:float=1.56 if tag=="cow" else 1.1;var rise:float=height-target.y;var rad:=sqrt(distance*distance-rise*rise);var angle:float=float(site.rot)+1.2
  cam.global_position=target+Vector3(sin(angle)*rad,rise,cos(angle)*rad);cam.look_at(target,Vector3.UP)
  assert(str(cam.global_transform)==receipt.rows[tag].camera)
  var mat:=mesh.get_active_material(0) as StandardMaterial3D;var canonical_state:Dictionary={"111":lighting(true,true,true)};sun.shadow_enabled=true
  await marker(tag,mesh);await snap(tag+"-111")
  var u:=mat.duplicate() as StandardMaterial3D;u.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mesh.set_surface_override_material(0,u);await snap(tag+"-unshaded");mesh.set_surface_override_material(0,null)
  if tag=="cow":await neutral()
  var probes:Dictionary={}
  for shadow in [true,false]:
   var key:="on-110" if shadow else "off-110"
   probes[key]=state(true,true,shadow);await snap(tag+"-"+key)
  var full_off:=lighting(true,true,true);sun.shadow_enabled=false;full_off["shadow_enabled"]=sun.shadow_enabled;assert(not sun.shadow_enabled);await snap(tag+"-off-111")
  lighting(true,true,true);sun.shadow_enabled=true;await snap(tag+"-restored")
  assert(mesh.get_active_material(0)==mat and inspect_original(mesh,tag)==source and sun.shadow_enabled)
  receipts.append({"species":tag,"source":source,"original_pose":"idle","phase":e.phase,"anim_position":ap.current_animation_position,"camera":str(cam.global_transform),"lighting_states":canonical_state,"restore_exact_resources":true})
  splits.append({"species":tag,"probes":probes,"full_shadow_off_111":full_off,"source_material_geometry_restore":true})
  animal.free()
 var controls:=await shadow_control_cards()
 var nf:=FileAccess.open(out.path_join("native-receipt.json"),FileAccess.WRITE);nf.store_string(JSON.stringify({"mode":"baseline","rows":receipts,"engine":Engine.get_version_info(),"renderer":RenderingServer.get_current_rendering_method(),"source_only":true},"  "));nf.close()
 var f:=FileAccess.open(out.path_join("shadow-control-receipt.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"animal_splits":splits,"card_control":controls,"source_only":true},"  "));f.close()
 print("LIVESTOCK_SHADOW_TOPOLOGY_NATIVE_COMPLETE");get_tree().quit(0)
