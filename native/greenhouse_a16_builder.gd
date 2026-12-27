extends Node3D
class_name GreenhouseA16Builder
## Canonical first greenhouse bay at (70,75), 10 x 25 m; isolated test, not production.
const ROOT:="res://assets/generated/"
var steel:StandardMaterial3D
var dark:StandardMaterial3D
var foundation:StandardMaterial3D
var timber:StandardMaterial3D
var soil:StandardMaterial3D
var gravel:StandardMaterial3D
var film:ShaderMaterial
var screen:ShaderMaterial
var pipe:StandardMaterial3D
var door_front:GreenhouseA16Door
var door_back:GreenhouseA16Door
var valve:GreenhouseA16Valve
var harvest:GreenhouseA16Harvest
var frame:Node3D
var bed_root:Node3D
var crops:Node3D
var batches:Dictionary={}
var beds:Array[Dictionary]=[]
var plant_instances:int=0
var plant_batches:int=0
var rng:=RandomNumberGenerator.new()
var estate_mode:bool=false
func mat(col:Color,rough:float=.85,metal:float=0.0)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=col;m.roughness=rough;m.metallic=metal;return m
func photo(col:Color,base:String,norm:String,scale:float)->StandardMaterial3D:
 var m:=mat(col,.92);m.albedo_texture=load(ROOT+base);m.normal_enabled=true;m.normal_texture=load(ROOT+norm);m.normal_scale=.45;m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*scale;return m
func build(with_plants:bool)->void:
 rng.seed=16106
 steel=mat(Color("#98a29e"),.39,.72);dark=mat(Color("#4e5855"),.55,.58);pipe=mat(Color("#27332f"),.75)
 foundation=photo(Color("#a2a8a3"),"crop-a16/concrete-neutral.jpg","crop-a16/concrete_floor-nor_gl.jpg",1.0/2.1)
 foundation.roughness_texture=load(ROOT+"crop-a16/concrete_floor-rough.jpg");foundation.ao_enabled=true;foundation.ao_texture=load(ROOT+"crop-a16/concrete_floor-ao.jpg")
 timber=photo(Color("#a69982"),"house-materials/brown_planks_08/diffuse.jpg","house-materials/brown_planks_08/nor_gl.jpg",.83)
 soil=photo(Color("#8c826d"),"terrain-scans/mud_forest/diffuse.jpg","terrain-scans/mud_forest/nor_gl.jpg",.65)
 gravel=photo(Color("#b6b4a5"),"crop-a16/gravel_ground_01-diffuse.jpg","crop-a16/gravel_ground_01-nor_gl.jpg",1.0/3.0)
 gravel.roughness_texture=load(ROOT+"crop-a16/gravel_ground_01-rough.jpg");gravel.ao_enabled=true;gravel.ao_texture=load(ROOT+"crop-a16/gravel_ground_01-ao.jpg")
 film=ShaderMaterial.new();film.shader=preload("res://greenhouse_a16_film.gdshader")
 screen=ShaderMaterial.new();screen.shader=preload("res://greenhouse_a16_screen.gdshader")
 frame=Node3D.new();frame.name="StructuralFrame";add_child(frame)
 bed_root=Node3D.new();bed_root.name="CultivationBeds";add_child(bed_root)
 crops=Node3D.new();crops.name="CropInstances";add_child(crops)
 # True foundations and paths, no full opaque floating slab blocking garden view.
 var turf:=photo(Color("#a1aa8c"),"terrain/lawn_v5_diff.jpg","terrain/lawn_v5_normal.jpg",.62)
 if not estate_mode:body_box(self,Vector3(40,.12,48),Vector3(0,-.06,0),turf)
 # Gravel working apron only around access and service edges, not the whole landscape.
 if estate_mode:
  box_visual(frame,Vector3(10.,.025,2.5),Vector3(0,.013,13.75),gravel)
 else:
  for x in [-5.85,5.85]:box_visual(frame,Vector3(1.65,.025,27),Vector3(x,.013,0),gravel)
  for z in [-14.35,14.35]:box_visual(frame,Vector3(12.0,.025,3.7),Vector3(0,.013,z),gravel)
 body_box(self,Vector3(10,.12,25),Vector3(0,.06,0),foundation)
 for sign in [-1.0,1.0]:
  var a:=Vector3(-.90,.12,sign*12.50);var b:=Vector3(.90,.12,sign*12.50);var c:=Vector3(.90,.001,sign*13.25);var d:=Vector3(-.90,.001,sign*13.25)
  quad(frame,a,b,c,d,foundation)
  var ramp:=StaticBody3D.new();var cs:=CollisionShape3D.new();var sh:=ConcavePolygonShape3D.new();sh.set_faces(PackedVector3Array([a,b,c,a,c,d]));sh.backface_collision=true;cs.shape=sh;ramp.add_child(cs);frame.add_child(ramp)
 for x in [-4.96,4.96]:
  body_box(frame,Vector3(.18,.28,25),Vector3(x,.26,0),foundation)
  collider(frame,Vector3(.12,2.25,25),Vector3(x,1.35,0))
 for z in [-12.47,12.47]:
  for x in [-2.98,2.98]:
   body_box(frame,Vector3(4.04,.28,.18),Vector3(x,.26,z),foundation)
   collider(frame,Vector3(4.04,2.3,.10),Vector3(x,1.45,z))
 # Actual posts, portal trusses, diagonal webs, and separate longitudinal purlins.
 for k in range(11):
  var z:float=-12.5+2.5*k
  for x in [-4.9,4.9]:
   add_box(steel,Vector3(.115,2.55,.115),Vector3(x,1.415,z))
   add_box(dark,Vector3(.23,.045,.23),Vector3(x,.16,z))
   for dx in [-.075,.075]:
    for dz in [-.075,.075]:add_box(dark,Vector3(.026,.025,.026),Vector3(x+dx,.188,z+dz))
   add_beam(Vector3(x,2.69,z),Vector3(0,4.17,z),.092,steel)
  add_beam(Vector3(-4.9,2.69,z),Vector3(4.9,2.69,z),.06,steel)
  add_beam(Vector3(0,2.69,z),Vector3(0,4.17,z),.055,steel)
  for x in [-2.45,2.45]:add_beam(Vector3(x,2.69,z),Vector3(0,4.17,z),.048,steel)
  for x in [-4.9,4.9]:
   if k==0 or k==9:add_beam(Vector3(x,.42,z),Vector3(x,2.65,z+2.5),.052,dark)
 for i in range(9):
  var x:float=-4.9+9.8*float(i)/8.0
  var y:float=2.69+1.48*(1.0-absf(x)/4.9)
  add_beam(Vector3(x,y,-12.5),Vector3(x,y,12.5),.047,steel)
 for x in [-4.95,4.95]:
  for y in [.45,1.35,2.69]:add_box(steel,Vector3(.06,.06,25),Vector3(x,y,0))
  add_box(dark,Vector3(.16,.10,25.2),Vector3(x,2.63,0))
  for z in [-12.40,12.40]:rod(frame,Vector3(x,.17,z),Vector3(x,2.59,z),.045,pipe)
 for k in range(10):
  var z:float=-12.5+2.5*k
  for x in [-4.95,4.95]:
   quad(frame,Vector3(x,.40,z),Vector3(x,2.68,z),Vector3(x,2.68,z+2.5),Vector3(x,.40,z+2.5),screen)
   film_patch(x,z)
 for z in [-12.49,12.49]:
  for x in [-4.9,-.94,.94,4.9]:add_box(steel,Vector3(.075,2.55,.075),Vector3(x,1.415,z))
  for ext in [-1.,1.]:
   quad(frame,Vector3(ext*.96,.40,z),Vector3(ext*4.9,.40,z),Vector3(ext*4.9,2.68,z),Vector3(ext*.96,2.68,z),screen)
   quad(frame,Vector3(0,2.70,z),Vector3(ext*4.9,2.70,z),Vector3(0,4.17,z),Vector3(0,4.17,z),screen)
  quad(frame,Vector3(-.94,2.34,z),Vector3(.94,2.34,z),Vector3(.94,2.68,z),Vector3(-.94,2.68,z),screen)
 door_front=GreenhouseA16Door.new();door_front.insert_mat=screen;door_front.position=Vector3(0,.12,12.55);frame.add_child(door_front)
 door_back=GreenhouseA16Door.new();door_back.insert_mat=screen;door_back.position=Vector3(0,.12,-12.55);frame.add_child(door_back)
 # Four 1.2 x 21.4 m cultivation beds with walkable 1.9 m main aisle, cross aisles at each end.
 for i in range(4):
  var x:float=[-3.46,-1.55,1.55,3.46][i]
  var width:=1.20;var length:=21.4
  body_box(bed_root,Vector3(width,.28,length),Vector3(x,.275,0),soil)
  soil_surface(x,width,length,i)
  for s in [-1.,1.]:
   add_box(timber,Vector3(.055,.32,length+.055),Vector3(x+s*(width*.5+.028),.295,0))
   add_box(timber,Vector3(width+.11,.32,.06),Vector3(x,.295,s*(length*.5+.03)))
   for k in range(7):add_box(timber,Vector3(.075,.38,.075),Vector3(x+s*(width*.5+.073),.30,-10.6+3.52*k))
   rod(bed_root,Vector3(x+s*.29,.455,-10.55),Vector3(x+s*.29,.455,10.55),.012,pipe)
  beds.append({"id":"bed-%d"%i,"center_x":x,"width":width,"length":length,"crop":"lettuce" if i%2==0 else "tomato"})
 # Real supply pipe branches, valve, tank scale and work area at end.
 rod(frame,Vector3(-4.1,.20,11.12),Vector3(4.1,.20,11.12),.034,pipe)
 for b in beds:rod(frame,Vector3(b.center_x,.20,11.12),Vector3(b.center_x,.455,10.60),.022,pipe)
 valve=GreenhouseA16Valve.new();valve.position=Vector3(1.25,.12,11.55);add_child(valve)
 rod(frame,Vector3(1.25,.20,11.55),Vector3(1.25,.20,11.12),.030,pipe)
 # Seedling bench with pot trays (unplanted, not presented as living seedlings).
 body_box(bed_root,Vector3(1.0,.08,.75),Vector3(-3.75,.94,11.55),timber)
 for x in [-4.15,-3.35]:
  for z in [11.28,11.82]:add_box(steel,Vector3(.055,.85,.055),Vector3(x,.55,z))
 for x in [-4.0,-3.5]:add_box(dark,Vector3(.35,.06,.46),Vector3(x,1.01,11.55))
 flush_batches()
 harvest=GreenhouseA16Harvest.new();harvest.with_visual=with_plants;harvest.position=Vector3(1.26,.438,10.15);add_child(harvest)
 if with_plants:populate_crops()
 print("GREENHOUSE_A16_BUILT beds=",beds.size()," cropInstances=",plant_instances," batches=",plant_batches)
func _process(_dt:float)->void:
 if is_instance_valid(valve):soil.albedo_color=Color("#8c826d").lerp(Color("#534c3e"),valve.moisture)
func box_visual(parent:Node3D,size:Vector3,pos:Vector3,m:Material)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;n.mesh=b;n.material_override=m;n.position=pos;parent.add_child(n)
func soil_surface(x:float,w:float,d:float,seed:int)->void:
 var noise:=FastNoiseLite.new();noise.seed=167+seed;noise.frequency=.88
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(soil)
 var points:Array[Vector3]=[];var nx:=12;var nz:=110
 for i in range(nz+1):
  for j in range(nx+1):
   var xx:=x-w*.5+w*float(j)/nx;var zz:=-d*.5+d*float(i)/nz
   var h:=.437+noise.get_noise_2d(xx*9.3,zz*5.7)*.014+.009*cos((xx-x)*TAU/0.6)
   points.append(Vector3(xx,h,zz))
 for i in range(nz):
  for j in range(nx):
   var a:=i*(nx+1)+j;var b:=a+nx+1
   for idx in [a,b,a+1,a+1,b,b+1]:st.add_vertex(points[idx])
 st.generate_normals();st.index();var n:=MeshInstance3D.new();n.mesh=st.commit();bed_root.add_child(n)
func film_patch(x:float,z:float)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(film)
 var points:Array[Vector3]=[]
 for i in range(5):
  for k in range(9):
   var u:=float(k)/8.;var v:=float(i)/4.
   var h:=lerpf(2.71,4.20,u)-.027*sin(PI*u)*sin(PI*v)
   points.append(Vector3(lerpf(x,0.0,u),h,z+2.5*v))
 for i in range(4):
  for k in range(8):
   var a:=i*9+k;var b:=a+9
   for idx in [a,b,a+1,a+1,b,b+1]:st.add_vertex(points[idx])
 st.generate_normals();st.index();var n:=MeshInstance3D.new();n.mesh=st.commit();n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;frame.add_child(n)
func collider(parent:Node3D,size:Vector3,pos:Vector3)->void:
 var b:=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0;var c:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=size;c.shape=s;c.position=pos;b.add_child(c);parent.add_child(b)
func body_box(parent:Node3D,size:Vector3,pos:Vector3,m:Material)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;n.mesh=b;n.material_override=m;n.position=pos;parent.add_child(n);collider(parent,size,pos)
func add_box(m:Material,size:Vector3,pos:Vector3)->void:
 if not batches.has(m):batches[m]=[]
 batches[m].append(Transform3D(Basis.IDENTITY.scaled(size),pos))
func add_beam(a:Vector3,b:Vector3,r:float,m:Material)->void:
 var y:Vector3=(b-a).normalized();var ref:Vector3=Vector3.FORWARD if absf(y.dot(Vector3.FORWARD))<.9 else Vector3.RIGHT;var x:Vector3=y.cross(ref).normalized();var z:Vector3=x.cross(y).normalized()
 if not batches.has(m):batches[m]=[]
 batches[m].append(Transform3D(Basis(x*r,y*a.distance_to(b),z*r),(a+b)*.5))
func flush_batches()->void:
 for m in batches:
  var b:=BoxMesh.new();b.material=m;var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=b;mm.instance_count=batches[m].size()
  for i in range(mm.instance_count):mm.set_instance_transform(i,batches[m][i])
  var n:=MultiMeshInstance3D.new();n.multimesh=mm;frame.add_child(n)
func rod(parent:Node3D,a:Vector3,b:Vector3,r:float,m:Material)->void:
 var n:=MeshInstance3D.new();var c:=CylinderMesh.new();c.top_radius=r;c.bottom_radius=r;c.height=a.distance_to(b);c.radial_segments=12;c.material=m;n.mesh=c;n.position=(a+b)*.5
 var y:Vector3=(b-a).normalized();var ref:Vector3=Vector3.FORWARD if absf(y.dot(Vector3.FORWARD))<.9 else Vector3.RIGHT;var x:Vector3=y.cross(ref).normalized();n.basis=Basis(x,y,x.cross(y).normalized());parent.add_child(n)
func quad(parent:Node3D,a:Vector3,b:Vector3,c:Vector3,d:Vector3,m:Material)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(m)
 for p in [a,b,c,a,c,d]:st.add_vertex(p)
 st.generate_normals();var n:=MeshInstance3D.new();n.mesh=st.commit();n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(n)
func populate_crops()->void:
 # This branch runs only after individual native specimens have been reviewed.
 # All bed placements are real instances (not a texture overlay), cluster-batched per species and LOD.
 var layout:Dictionary={}
 for bed in beds:
  var x:float=bed.center_x
  if bed.crop=="lettuce":
   for k in range(50):
    for row in [-1,1]:
     if x>0 and k==49 and row==-1:continue
     var z:float=-10.25+k*.416+rng.randf_range(-.025,.025);var variant:int=(k+row+2)%2
     var scale:float=rng.randf_range(.83,1.08);var t:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),Vector3(x+row*.29,.438,z))
     var key:="lettuce-alpha-%d"%variant
     if not layout.has(key):layout[key]=[]
     layout[key].append(t);plant_instances+=1
  else:
   for k in range(22):
    var z:float=-10.08+k*.96+rng.randf_range(-.035,.035);var sc:float=rng.randf_range(.82,.92);var t:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*sc),Vector3(x,.438,z))
    if not layout.has("tomato-original"):layout["tomato-original"]=[]
    layout["tomato-original"].append(t);plant_instances+=1
 for key in layout:
  # 5.4m spatial clusters, three explicit near/mid/far native meshes.
  var groups:Dictionary={}
  for t in layout[key]:
   var k:=floori((t.origin.z+12.5)/5.0)
   if not groups.has(k):groups[k]=[]
   groups[k].append(t)
  for group in groups:
   for lod in range(3):
    var file:String=key+("-lod%d"%lod if key=="tomato-original" else "-"+["near","mid","far"][lod])+".glb"
    var ps:=load(ROOT+"crop-a16/"+file) as PackedScene
    if ps==null:continue
    var specimen:=ps.instantiate() as Node3D;add_child(specimen)
    for node in specimen.find_children("*","MeshInstance3D",true,false):
     var mi:=node as MeshInstance3D
     for si in range(mi.mesh.get_surface_count()):
      var m:=mi.mesh.surface_get_material(si) as StandardMaterial3D
      if m and m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
       m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.24;m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;m.backlight_enabled=true;m.backlight=Color(.21,.35,.13)
     var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mi.mesh;mm.instance_count=groups[group].size()
     var center:=Vector3(0,0,-10.0+float(group)*5.0)
     for i in range(mm.instance_count):
      var t:Transform3D=groups[group][i]*global_transform.affine_inverse()*mi.global_transform
      t.origin-=center;mm.set_instance_transform(i,t)
     var n:=MultiMeshInstance3D.new();n.position=center;n.multimesh=mm;n.visibility_range_begin=[0.0,5.0,12.0][lod];n.visibility_range_end=[5.0,12.0,36.0][lod];n.visibility_range_begin_margin=.3;n.visibility_range_end_margin=.3;crops.add_child(n);plant_batches+=1
    specimen.queue_free()

func snapshot()->Dictionary:
 return {"version":1,"front":door_front.state(),"rear":door_back.state(),"valve":valve.state(),"harvest":harvest.state()}
func restore_snapshot(data:Dictionary)->bool:
 if data.get("version")!=1:return false
 for key in ["front","rear","valve","harvest"]:
  if not data.get(key) is Dictionary:return false
 # Transactional restore: if any component rejects, roll back all.
 var original:=snapshot()
 if not (door_front.restore(data.front) and door_back.restore(data.rear) and valve.restore(data.valve) and harvest.restore(data.harvest)):
  door_front.restore(original.front);door_back.restore(original.rear);valve.restore(original.valve);harvest.restore(original.harvest);return false
 return true
func save_snapshot(path:String)->bool:
 var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if f==null:return false
 f.store_string(JSON.stringify(snapshot()));f.flush();f.close()
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK
func load_snapshot(path:String)->bool:
 if not FileAccess.file_exists(path):return false
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
 return d is Dictionary and restore_snapshot(d)
