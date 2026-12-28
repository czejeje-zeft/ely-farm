extends "res://house_a100_interior_r4_candidate.gd"
## R5.1 selective accepted source visuals; retain R4 dining table and pendant/lighting. R4 room layout and ALL
## Existing physical colliders unchanged. Actual source model fits within
## existing visual/physics AABB; source provenance in generated manifest.
var r5_source_proofs:Array[Dictionary]=[]
var r51_curtain_records:Array[Dictionary]=[]

func visible_bounds_r5(root:Node3D)->AABB:
 var first:bool=true;var out:=AABB()
 for n in root.find_children("*","MeshInstance3D",true,false):
  var mi:=n as MeshInstance3D
  if not mi.is_visible_in_tree():continue
  var b:AABB=interior.global_transform.affine_inverse()*mi.global_transform*mi.get_aabb()
  out=b if first else out.merge(b);first=false
 assert(not first);return out

func fit_visual_r5(path:String,target:AABB,angle:float,exact:bool,remove_cloth:bool=false)->Dictionary:
 var root:=Node3D.new();root.name="ReviewedSourceVisualR5";root.rotation.y=angle;root.set_meta("room_id","living");interior.add_child(root)
 var scene:=load(path) as PackedScene;assert(scene);root.add_child(scene.instantiate())
 var cloth:int=0
 for n in root.find_children("*","MeshInstance3D",true,false):
  var mi:=n as MeshInstance3D
  if remove_cloth and "cloth" in str(mi.name).to_lower():mi.hide();cloth+=1
  for i in range(mi.mesh.get_surface_count()):
   var mat:=mi.mesh.surface_get_material(i) as StandardMaterial3D
   if mat:
    var copy_mat:=mat.duplicate() as StandardMaterial3D;copy_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;mi.set_surface_override_material(i,copy_mat)
 if remove_cloth:assert(cloth==1,"actual source table cloth mesh must be separately identifiable")
 var b:=visible_bounds_r5(root);var fit:=target.size/b.size
 if not exact:fit=Vector3.ONE*minf(fit.x,minf(fit.y,fit.z))
 assert(fit.x>.45 and fit.x<1.6 and fit.y>.45 and fit.y<1.6 and fit.z>.45 and fit.z<1.6)
 # Fit in house-aligned axes, retain source local geometry/UV. Basis has
 # world-axis scale applied before source yaw, as in existing prop helper.
 root.basis=Basis.from_scale(fit)*Basis(Vector3.UP,angle)
 b=visible_bounds_r5(root);root.position+=Vector3(target.get_center().x-b.get_center().x,target.position.y-b.position.y,target.get_center().z-b.get_center().z)
 b=visible_bounds_r5(root)
 assert(b.position.x>=target.position.x-.002 and b.end.x<=target.end.x+.002 and b.position.z>=target.position.z-.002 and b.end.z<=target.end.z+.002 and absf(b.position.y-target.position.y)<.002)
 if exact:assert(b.size.distance_to(target.size)<.003 and absf(b.end.y-target.end.y)<.002)
 return {"node":root,"bounds":b,"fit":fit,"cloth_removed":cloth}

func furnish(r:Dictionary)->void:
 var old:Array[Node]=interior.get_children()
 super.furnish(r)
 var id:String=r.id
 if id=="family-chair":
  var b:AABB=anchor_a100(id).aabb
  for n in interior.get_children():
   if old.has(n) or n is StaticBody3D:continue
   for v in n.find_children("*","MeshInstance3D",true,false):v.hide()
  var path:String=BASE+"house-interior-r5/modern-armchair-r5-exact.glb"
  var r5:=fit_visual_r5(path,b,-PI*.5,false,false)
  r5_source_proofs.append({"id":id,"source":path,"actual_new_bounds":str(r5.bounds),"old_anchor_bounds":str(b),"old_collision_unchanged":true,"scale":str(r5.fit),"cloth_removed":r5.cloth_removed})
 elif id=="family-media-screen":
  # Wall-mounted original 65-inch unbranded panel, proper rear mount + vent
  # geometry. Existing cabinet and all player collisions remain untouched.
  var old_screen:=interior.get_node(id) as Node3D
  for n in old_screen.find_children("*","MeshInstance3D",true,false):n.hide()
  var n:=Node3D.new();n.name="Original65inWallDisplayR5";var cabinet:AABB=anchor_a100("family-media").aabb;n.position=at(float(r.x),4.564,maxf(.72,cabinet.end.y+.18));n.set_meta("room_id","living");interior.add_child(n)
  mats["tv_frame_r5"]=plain(Color("#1c2122"),.36,.21)
  mats["tv_panel_r5"]=plain(Color("#101619"),.16,.06)
  mats["tv_back_r5"]=plain(Color("#303638"),.63)
  cub(n,.47,.36,.018,0,.40,.010,"metal",.004)
  for x in [-.17,.17]:cub(n,.042,.48,.034,x,.42,.028,"steel",.005)
  cub(n,1.452,.827,.035,0,.4135,.062,"tv_frame_r5",.010)
  cub(n,1.439,.809,.003,0,.414,.081,"tv_panel_r5",.002)
  cub(n,.94,.35,.045,0,.23,.033,"tv_back_r5",.008)
  for i in range(24):cub(n,.018,.0015,.004,-.405+.034*float(i),.412,.010,"dark",0.)
  cub(n,.018,.004,.002,.64,.011,.081,"steel",.001)
  var b:=visible_bounds_r5(n);assert(b.size.x>1.44 and b.size.x<1.46 and absf(b.position.z-(4.565-9.))<.002 and b.position.y-cabinet.end.y>=.12 and b.position.y-cabinet.end.y<=.35)
  record_anchor(id,n,r)
  r5_source_proofs.append({"id":id,"source":"original unbranded metric wall-mounted 65 inch display","actual_new_bounds":str(b),"old_collision_unchanged":true,"wall_contact":true,"mount_wall_gap_m":b.position.z-(4.565-9.),"cabinet_top_m":cabinet.end.y,"tv_bottom_m":b.position.y,"cabinet_tv_gap_m":b.position.y-cabinet.end.y})

func decor_r4()->void:
 super.decor_r4()
 # Swap repetitive triptych art for original framed botanical study on the
 # same approved solid north wall. No new furniture/obstructions.
 var old:=interior.get_node_or_null("Original woodland triptych") as Node3D
 if old:old.hide()
 var art:=Node3D.new();art.name="Original framed botanical study R5";art.position=at(3.75,4.59,1.68);art.set_meta("room_id","living");interior.add_child(art)
 cub(art,1.18,.78,.035,0,0,0,"timber",.008);cub(art,1.13,.73,.008,0,0,.020,"artpaper_r4",.003)
 var mat:=plain(Color.WHITE,.87);mat.albedo_texture=load(BASE+"house-interior-r5/original-botanical-study-r5.jpg");mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 var quad:=QuadMesh.new();quad.size=Vector2(.99,.66);quad.material=mat
 var mesh:=MeshInstance3D.new();mesh.mesh=quad;mesh.position=Vector3(0,0,.026);art.add_child(mesh)
 # Window-side open linen drapes, leaving the center garden view unobscured.
 # Actual continuous curved cloth mesh, no box curtain proxies.
 living_curtain_r5(.19,5.91,6.30);living_curtain_r5(.19,8.11,8.48)
 pipe(interior,at(.18,5.84,2.74),at(.18,8.54,2.74),.014,mats.metal)

func living_curtain_r5(x:float,z0:float,z1:float)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var mat:=mats.fabric.duplicate() as StandardMaterial3D;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.albedo_color=Color("#d8d0c0");mat.normal_scale=.05;mat.roughness=.91;mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;st.set_material(mat)
 for i in range(32):
  for j in range(30):
   for v in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
    var u:float=float(v[0])/32.;var t:float=float(v[1])/30.;var wave:float=sin(u*TAU*3.+.18*sin(t*PI))*lerpf(.035,.022,t)
    st.set_uv(Vector2(u,t));st.add_vertex(at(x+wave,lerpf(z0,z1,u),lerpf(floor_y+.045,2.74,t)))
 st.generate_normals();st.generate_tangents();var n:=MeshInstance3D.new();n.name="Open linen folded curtain R5";n.mesh=st.commit();n.set_meta("room_id","living");interior.add_child(n)
 var b:AABB=interior.global_transform.affine_inverse()*n.global_transform*n.get_aabb();var min_plan:=Vector2(b.position.x+7.5,b.position.z+9.);var max_plan:=Vector2(b.end.x+7.5,b.end.z+9.)
 assert(min_plan.x>.13 and max_plan.x<.26 and absf(min_plan.y-z0)<.002 and absf(max_plan.y-z1)<.002 and absf(b.end.y-2.74)<.002)
 r51_curtain_records.append({"actual_bounds":str(b),"wall_inner_x":.10,"minimum_wall_gap_m":min_plan.x-.10,"rod_center_y":2.74,"fabric_top_y":b.end.y,"floor_gap_m":b.position.y-(floor_y+.014),"opening_z_interval":[z0,z1],"clear_center_window_width_m":1.81})
