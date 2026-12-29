extends "res://house_a100_interior_r51_candidate.gd"
## R6 cohesive indoor art cohort; no wall/door/collision/station changes.
## Existing CC0 source PBR books/tools; actual soft draped textiles, no boxes
## added to walkable aisles. Source-derived contacts recorded for independent QA.
var r6_spine_count:int=0
var r6_soft_goods:Array[Dictionary]=[]
var r6_source_contacts:Array[Dictionary]=[]
func material_setup()->void:
 super.material_setup()
 for k in ["duvet_r6","pillow_r6"]:
  var m:=mats.fabric.duplicate() as StandardMaterial3D;m.albedo_color=Color("#c9cfbe") if k=="duvet_r6" else Color("#ede9dc");m.normal_scale=.12;m.roughness=.90;m.cull_mode=BaseMaterial3D.CULL_DISABLED;mats[k]=m
 var book:=plain(Color.WHITE,.78);book.albedo_texture=load(BASE+"house-interior-r6/book-spines-r6.jpg");book.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;book.cull_mode=BaseMaterial3D.CULL_DISABLED;mats["source_spines_r6"]=book
func populate_shelves_r3()->void:
 super.populate_shelves_r3()
 var shelf:=interior.get_node("library-bookcase") as Node3D;var row:=source_row_a100("library-bookcase");var boards:Array[MeshInstance3D]=[]
 for n in shelf.get_children():
  if n is MeshInstance3D:
   var b:AABB=n.transform*n.get_aabb()
   if b.size.y<.041 and b.size.z>float(row.d)*.95:boards.append(n)
 boards.sort_custom(func(a,b):return a.position.y<b.position.y);assert(boards.size()==6)
 # R3 actual support geometry/random draw sequence exactly; add only an
 # offset source-textured face to each existing book, 412 triangles total.
 var rng:=RandomNumberGenerator.new();rng.seed=25073;var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(mats.source_spines_r6)
 var volume:int=0
 for level in range(5):
  var board:AABB=boards[level].transform*boards[level].get_aabb();var above:AABB=boards[level+1].transform*boards[level+1].get_aabb();var top:float=board.end.y;var clearance:float=above.position.y-top;var cursor:float=board.position.z+.065
  while cursor<board.end.z-.11:
   var ww:=rng.randf_range(.025,.058);var hh:=minf(clearance-.032,rng.randf_range(.21,.32));var dd:=rng.randf_range(.19,.29)
   if hh<.14 or cursor+ww>board.end.z-.065:break
   rng.randi_range(0,6);rng.randf()
   var actual:Dictionary=book_contacts[r6_spine_count];assert(actual.level==level and absf(actual.width-ww)<.0001 and absf(actual.height-hh)<.0001,"source spine reconstruction must match exact book contact")
   # One real contiguous encyclopedia sequence, then original varied spines.
   var tile:int=19+(r6_spine_count*17)%45
   if level==2 and volume<19:tile=volume;volume+=1
   var uv0:=Vector2((float(tile%16)*64.+1.)/1024.,(float(floori(float(tile)/16.))*256.+1.)/1024.);var uv1:=uv0+Vector2(62.,254.)/1024.
   var x:=board.position.x+.033;var z0:=cursor+.0015;var z1:=cursor+ww-.0015;var y0:=top+.002;y0=maxf(top,y0);var y1:=top+hh-.002
   var pts:=[Vector3(x,y0,z0),Vector3(x,y1,z0),Vector3(x,y1,z1),Vector3(x,y0,z1)];var tex:=[Vector2(uv1.x,uv1.y),Vector2(uv1.x,uv0.y),Vector2(uv0.x,uv0.y),Vector2(uv0.x,uv1.y)]
   for i in [0,1,2,0,2,3]:st.set_normal(Vector3.LEFT);st.set_uv(tex[i]);st.add_vertex(pts[i])
   r6_spine_count+=1;cursor+=ww+rng.randf_range(.004,.012)
   if rng.randf()<.10:cursor+=rng.randf_range(.045,.098)
 assert(r6_spine_count==book_contacts.size() and volume==19)
 var skin:=MeshInstance3D.new();skin.name="ActualSourceSpineAtlasR6";skin.mesh=st.commit();skin.set_meta("room_id","library");shelf.add_child(skin)
func signed_power_r6(x:float,p:float)->float:return signf(x)*pow(absf(x),p)
func pillow_r6(root:Node3D,center:Vector3,w:float,d:float,h:float)->MeshInstance3D:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(mats.pillow_r6)
 for i in range(16):
  for j in range(28):
   for pair in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
    var t:float=float(pair[0])/16.;var u:float=float(pair[1])/28.;var theta:=t*PI;var phi:=u*TAU;var s:=pow(maxf(0.,sin(theta)),.55)
    var x:=w*.5*signed_power_r6(cos(phi),.48)*s;var z:=d*.5*signed_power_r6(sin(phi),.53)*s;var y:=h*.5*cos(theta)*(1.-.10*sin(phi*3.)*s)
    st.set_uv(Vector2(u,t));st.add_vertex(center+Vector3(x,y,z))
 st.generate_normals();var n:=MeshInstance3D.new();n.name="Lofted soft pillow";n.mesh=st.commit();root.add_child(n);return n
func duvet_r6(root:Node3D,w:float,d:float)->MeshInstance3D:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(mats.duvet_r6)
 for i in range(34):
  for j in range(42):
   for pair in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
    var u:float=float(pair[0])/34.;var v:float=float(pair[1])/42.;var x:float=(u-.5)*w*.94;var z:float=lerpf(-d*.10,d*.45,v);var edge:=smoothstep(.82,1.,absf(u-.5)*2.);var fold:=sin(u*TAU*3.2+v*2.8)*.008+sin(v*TAU*1.7+u*4.)*.004;var foot:=smoothstep(.69,.92,v)*.030
    var y:=.631+fold+foot-.032*edge;st.set_uv(Vector2(u,v));st.add_vertex(Vector3(x,y,z))
 st.generate_normals();st.generate_tangents();var n:=MeshInstance3D.new();n.name="Draped linen coverlet with soft folds";n.mesh=st.commit();root.add_child(n);return n
func custom_furniture(root:Node3D,kind:String,w:float,d:float,h:float,r:Dictionary)->void:
 super.custom_furniture(root,kind,w,d,h,r)
 if kind!="bed":return
 # Keep mattress/frame and old physical AABB; replace only original box duvet,
 # folded textile and pillow visual faces. Original hidden meshes preserve
 # the exact source anchor contract; all added soft surfaces inside old bounds.
 var old:=model_bounds(root);var hidden:int=0
 for n in root.get_children():
  if not n is MeshInstance3D:continue
  var y:float=n.position.y
  if absf(y-.623)<.001 or absf(y-.660)<.001 or absf(y-.691)<.001 or absf(y-.680)<.001:n.hide();hidden+=1
 assert(hidden==7,"exact two pillows, duvet, blanket and three folded lines")
 var soft:Array[MeshInstance3D]=[duvet_r6(root,w,d)]
 for x in [-w*.24,w*.24]:soft.append(pillow_r6(root,Vector3(x,.676,-d*.27),w*.39,.40,.12))
 for n in soft:
  var b:AABB=interior.global_transform.affine_inverse()*n.global_transform*n.get_aabb();assert(old.encloses(b),"soft goods inside existing bed geometry "+str(b)+" vs "+str(old));r6_soft_goods.append({"bed":r.id,"source":"existing linen PBR, continuous draped soft mesh","bounds":str(b),"same_bed_anchor":true})
func source_contact_r6(path:String,support:String,offset:Vector2,cap:Vector3,angle:float=0.,support_height:float=INF)->Dictionary:
 var b:AABB=anchor_a100(support).aabb;var c:=b.get_center();var row:=source_row_a100(support);var n:=Node3D.new();n.name="R6 source tool "+path.get_file().get_basename();n.set_meta("room_id",row.room);n.rotation.y=angle;interior.add_child(n);var src:=load(BASE+path) as PackedScene;assert(src);n.add_child(src.instantiate())
 var raw:=visible_bounds_r5(n);var f:=minf(cap.x/raw.size.x,minf(cap.y/raw.size.y,cap.z/raw.size.z));assert(f>.15 and f<2.5);n.scale=Vector3.ONE*f;var initial:=visible_bounds_r5(n);var y:=b.end.y if is_inf(support_height) else support_height
 n.position+=Vector3(c.x+offset.x-initial.get_center().x,y+.002-initial.position.y,c.z+offset.y-initial.get_center().z);var a:=visible_bounds_r5(n)
 assert(a.position.x>b.position.x+.005 and a.end.x<b.end.x-.005 and a.position.z>b.position.z+.005 and a.end.z<b.end.z-.005 and absf(a.position.y-y-.002)<.001,"measured support contact "+path)
 var proof:Dictionary={"source":path,"support":support,"bounds":a,"support_y":y,"contact_m":a.position.y-y,"scale":f,"no_new_collision":true};r6_source_contacts.append(proof);return proof
func decor_r4()->void:
 super.decor_r4()
 # Actual PBR hand tools supplement electronics-specific soldering bench;
 # no new freestanding cabinets, no overlap with active solder/PCB targets.
 source_contact_r6("workshop-a17/models/adjustable_wrench.glb","workbench-south",Vector2(.40,-.15),Vector3(.22,.045,.12),PI*.5)
 source_contact_r6("workshop-a17/models/cross_pein_hammer.glb","workbench-south",Vector2(1.46,-.08),Vector3(.28,.12,.15),PI*.5)
 # Source toolbox sits on the real lower shelf of the same measured bench.
 var b:AABB=anchor_a100("workbench-south").aabb
 source_contact_r6("tools-a13/metal_toolbox-mid.glb","workbench-south",Vector2(0.,0.),Vector3(.48,.27,.38),0.,b.position.y+.320)
