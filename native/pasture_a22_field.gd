extends Node3D
class_name PastureA22Field
## Real 14x14m displaced meadow and stable world-space source foliage sites.
const ROOT:="res://assets/generated/pasture-a22/"
var sites:Array=[]
var accent_sites:Array=[]
var fill_sites:Array=[]
var batches:Dictionary={}
var mesh_specs:Dictionary={}
var height_dark:Image
var height_mix:Image
var height_path:Image
var rendered:bool
var detail:bool
var near_count:int=0
var mid_count:int=0
var far_count:int=0
var accent_count:int=0
var fill_count:int=0
var actual_triangles:int=0
var previous:=Vector2(INF,INF)
var lod_ms:float=0.
var min_height:float=INF
var max_height:float=-INF
var ground_vertices:int=0
var rng:=RandomNumberGenerator.new()
func sample(img:Image,x:float,z:float,scale:float=1.4)->float:
 var u:=fposmod(x/scale,1.);var v:=fposmod(z/scale,1.);var ix:int=mini(img.get_width()-1,int(u*img.get_width()));var iz:int=mini(img.get_height()-1,int(v*img.get_height()))
 return img.get_pixel(ix,iz).r
func open_height(file:String)->Image:
 var t:=load(ROOT+file) as Texture2D;var im:=t.get_image()
 if im.is_compressed():im.decompress()
 return im
func path_weight(x:float,z:float)->float:
 var center:=.52*sin(z*.38);var edge:=.64+.055*sin(z*5.2)+.065*sin(z*2.7+1.)
 return 1.-smoothstep(edge-.16,edge+.25,absf(x-center))
func bed_weight(x:float,z:float)->float:
 var a:=Vector2((x+4.1)/2.1,(z+3.4)/1.9);var b:=Vector2((x-5.5)/1.3,(z+5.5)/1.1)
 return 1.-smoothstep(.68,1.17,minf(a.length(),b.length())+.045*sin(x*9.+z*6.))
func height_at(x:float,z:float)->float:
 var pw:=path_weight(x,z);var a:=sample(height_dark,x,z);var b:=sample(height_mix,x,z,1.24);var c:=sample(height_path,x,z,1.70);var g:=.5+.25*sin(x*.32+z*.45)+.16*sin(x*1.16-z*.52)
 return (.042*lerpf(lerpf(a,b,g),c,pw))+.040*sin(x*.59)*cos(z*.48)+.02*sin(z*.93+x*.14)
func build(r:bool,high:bool)->void:
 rendered=r;detail=high;height_dark=open_height("Grass001-displacement.jpg");height_mix=open_height("Grass004-displacement.jpg");height_path=open_height("grass_path_2-displacement.jpg")
 var sm:=ShaderMaterial.new();sm.shader=load("res://pasture_a22_ground.gdshader")
 for pair in [["grass_dark","Grass001-color.jpg"],["grass_mix","Grass004-color.jpg"],["path_color","grass_path_2-diffuse.jpg"],["dark_normal","Grass001-normalgl.jpg"],["mix_normal","Grass004-normalgl.jpg"],["path_normal","grass_path_2-nor_gl.jpg"],["dark_ao","Grass001-ambientocclusion.jpg"],["mix_ao","Grass004-ambientocclusion.jpg"],["path_ao","grass_path_2-ao.jpg"]]:sm.set_shader_parameter(pair[0],load(ROOT+pair[1]))
 sm.set_shader_parameter("bed_color",load("res://assets/generated/courtyard-ground/Ground037/diffuse.jpg"));sm.set_shader_parameter("bed_normal",load("res://assets/generated/courtyard-ground/Ground037/nor_gl.jpg"))
 var ground:=MeshInstance3D.new();var n:int=160 if high else 112;var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(sm);var pp:=PackedVector3Array();pp.resize((n+1)*(n+1))
 for iz in range(n+1):
  for ix in range(n+1):
   var x:float=-7.+float(ix)/n*14.;var z:float=-7.+float(iz)/n*14.;var h:=height_at(x,z);min_height=minf(min_height,h);max_height=maxf(max_height,h);pp[iz*(n+1)+ix]=Vector3(x,h,z)
 for z in range(n):
  for x in range(n):
   var k:=z*(n+1)+x
   for id in [k,k+1,k+n+2,k,k+n+2,k+n+1]:
    var pt:Vector3=pp[id];st.set_uv(Vector2(pt.x,pt.z)/1.4);st.add_vertex(pt)
 st.index();st.generate_normals();st.generate_tangents();ground.mesh=st.commit();add_child(ground);ground.create_trimesh_collision();ground_vertices=pp.size()
 # Continuous transition skirt: identical inner boundary samples prevent visible drop-off/line.
 var outer:=SurfaceTool.new();outer.begin(Mesh.PRIMITIVE_TRIANGLES);outer.set_material(sm);var radii:=[7.,9.,13.,22.,42.,90.]
 for side in range(4):
  for ring in range(radii.size()-1):
   for i in range(n):
    var t0:=float(i)/n*2.-1.;var t1:=float(i+1)/n*2.-1.
    var v0:=skirt_vertex(side,radii[ring],t0);var v1:=skirt_vertex(side,radii[ring],t1);var v2:=skirt_vertex(side,radii[ring+1],t1);var v3:=skirt_vertex(side,radii[ring+1],t0)
    for pt in [v0,v2,v1,v0,v3,v2]:outer.set_uv(Vector2(pt.x,pt.z)/1.4);outer.add_vertex(pt)
 outer.index();outer.generate_normals();outer.generate_tangents();var backdrop:=MeshInstance3D.new();backdrop.mesh=outer.commit();add_child(backdrop)
 # Fixed sites: no grass patch re-randomization as the camera walks.
 rng.seed=192722
 var step:float=.285 if high else .305
 for z in range(ceili(14./step)):
  for x in range(ceili(14./step)):
   var pos:=Vector2(-6.85+x*step+rng.randf_range(-.072,.072),-6.85+z*step+rng.randf_range(-.072,.072))
   if absf(pos.x)>6.92 or absf(pos.y)>6.92 or path_weight(pos.x,pos.y)>.78 or bed_weight(pos.x,pos.y)>.66:continue
   var lush:float=.91-.15*path_weight(pos.x,pos.y)
   if rng.randf()>lush:continue
   var y:=height_at(pos.x,pos.y);var scale:=Vector3(rng.randf_range(.82,1.13),rng.randf_range(.78,1.08),rng.randf_range(.83,1.16));var tint:=rng.randf_range(.78,1.04)
   sites.append({"pos":Vector3(pos.x,y,pos.y),"variant":rng.randi_range(0,1),"rotation":rng.randf_range(0,TAU),"scale":scale,"color":Color(tint,tint*.99,tint*.93)})
   # Actual new fine, dry seed stems appear only as patch/edge accents, not the main turf.
   if rng.randf()<.47 and path_weight(pos.x,pos.y)<.28:
    var fpos:=pos+Vector2(.13,.12);var fscale:=rng.randf_range(.78,1.28)
    fill_sites.append({"pos":Vector3(fpos.x,height_at(fpos.x,fpos.y),fpos.y),"variant":rng.randi_range(0,3),"rotation":rng.randf_range(0,TAU),"scale":Vector3(fscale,fscale*.89,fscale),"color":Color(.91,.94,.90)})
   if rng.randf()<.085 and path_weight(pos.x,pos.y)<.3:
    accent_sites.append({"pos":Vector3(pos.x+.05,y,pos.y+.06),"variant":rng.randi_range(0,4),"rotation":rng.randf_range(0,TAU),"scale":Vector3.ONE*rng.randf_range(.75,1.1),"color":Color(.90,.93,.87)})
 if not rendered:return
 var shared:ShaderMaterial
 for v in [0,1]:
  for lod in [0,1,2]:
   var tier:String=["near","mid","low"][lod];var p:="res://assets/generated/plant-a12/bermuda-sward-"+str(v)+"-"+tier+".glb";var pack:=load(p) as PackedScene;var node:=pack.instantiate();var src:MeshInstance3D=node.find_children("*","MeshInstance3D",true,false)[0];var mesh:=src.mesh as ArrayMesh
   if shared==null:
    shared=blade_mat(load(ROOT+"bermuda-dilated-alpha.png"),load(ROOT+"bermuda-dilated-normal.jpg"),.16,false)
   for i in range(mesh.get_surface_count()):mesh.surface_set_material(i,shared)
   batch("base-%d-%d"%[v,lod],mesh,sites.size(),lod==0 and high);node.free()
 var fillmat:=blade_mat(load(ROOT+"grass01-dilated-alpha.png"),load(ROOT+"grass01-dilated-normal.jpg"),.15,false)
 for v in range(4):
  for lod in [0,1,2]:
   var pack:=load(ROOT+"grass01-v%d-lod%d.glb"%[v,lod]) as PackedScene;var node:=pack.instantiate();var src:MeshInstance3D=node.find_children("*","MeshInstance3D",true,false)[0];var mesh:=src.mesh as ArrayMesh
   for i in range(mesh.get_surface_count()):mesh.surface_set_material(i,fillmat)
   batch("fill-%d-%d"%[v,lod],mesh,fill_sites.size(),false);node.free()
 for v in range(5):
  for lod in [0,1]:
   var pack:=load(ROOT+"grass02-v%d-lod%d.glb"%[v,lod]) as PackedScene;var node:=pack.instantiate();var src:MeshInstance3D=node.find_children("*","MeshInstance3D",true,false)[0];var mesh:=src.mesh as ArrayMesh
   var smat:=mesh.surface_get_material(0) as StandardMaterial3D;var material:=blade_mat(smat.albedo_texture,smat.normal_texture,mesh.get_aabb().size.y,false)
   for i in range(mesh.get_surface_count()):mesh.surface_set_material(i,material)
   batch("accent-%d-%d"%[v,lod],mesh,accent_sites.size(),false);node.free()
  batch("accent-%d-2"%v,card_mesh(v),accent_sites.size(),false)
 update_lod(true)
func skirt_vertex(side:int,r:float,t:float)->Vector3:
 var p:=Vector2(t*r,-r) if side==0 else Vector2(r,t*r) if side==1 else Vector2(-t*r,r) if side==2 else Vector2(-r,-t*r)
 var factor:=1.-smoothstep(7.,13.,r);return Vector3(p.x,height_at(p.x,p.y)*factor,p.y)
func blade_mat(albedo:Texture2D,normal:Texture2D,h:float,card:bool)->ShaderMaterial:
 var m:=ShaderMaterial.new();m.shader=load("res://pasture_a22_blade.gdshader");m.set_shader_parameter("atlas",albedo)
 if normal==null:
  var image:=Image.create(2,2,false,Image.FORMAT_RGB8);image.fill(Color(.5,.5,1));normal=ImageTexture.create_from_image(image)
 m.set_shader_parameter("atlas_normal",normal);m.set_shader_parameter("tuft_height",h);m.set_shader_parameter("distant_card",card);m.set_shader_parameter("wind_strength",.72);return m
func card_mesh(v:int)->ArrayMesh:
 var metrics:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"card-metrics.json"));var name:="grass02-v%d-card0.png"%v;var size:float=metrics[name].ortho_size_m;var h:float=metrics[name].source_bounds_m[1];var mesh:=ArrayMesh.new()
 for side in [0,1]:
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var tex:=load(ROOT+"grass02-v%d-card%d.png"%[v,side]) as Texture2D;st.set_material(blade_mat(tex,null,h,true));var dx:=Vector3.RIGHT if side==0 else Vector3.BACK
  var pts:Array[Vector3]=[-dx*size*.5+Vector3(0,h*.5-size*.5,0),dx*size*.5+Vector3(0,h*.5-size*.5,0),dx*size*.5+Vector3(0,h*.5+size*.5,0),-dx*size*.5+Vector3(0,h*.5+size*.5,0)];var uv:=[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
  for i in [0,1,2,0,2,3]:st.set_uv(uv[i]);st.add_vertex(pts[i])
  st.generate_normals();st.generate_tangents();mesh=st.commit(mesh)
 return mesh
func batch(key:String,mesh:ArrayMesh,cap:int,shadow:bool)->void:
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=mesh;mm.instance_count=maxi(1,cap);mm.visible_instance_count=0;var n:=MultiMeshInstance3D.new();n.name=key;n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n);batches[key]=mm
 var tri:=0
 for i in range(mesh.get_surface_count()):tri+=mesh.surface_get_array_index_len(i)/3 if mesh.surface_get_array_index_len(i)>0 else mesh.surface_get_array_len(i)/3
 mesh_specs[key]=tri
func update_lod(force:bool=false)->void:
 if not rendered or batches.is_empty():return
 var cam:=get_viewport().get_camera_3d();var pos:=Vector2(0.,-4.) if cam==null else Vector2(cam.global_position.x,cam.global_position.z)
 if not force and previous.distance_to(pos)<.8:return
 previous=pos;var start:=Time.get_ticks_usec();var sorted:Array=[]
 for i in range(sites.size()):
  var p:Vector3=sites[i].pos;sorted.append([pos.distance_squared_to(Vector2(p.x,p.z)),i])
 sorted.sort_custom(func(a,b):return a[0]<b[0]);var slots:Dictionary={}
 for key in batches:slots[key]=0
 near_count=0;mid_count=0;far_count=0;accent_count=0;fill_count=0;actual_triangles=0
 for item in sorted:
  var s:Dictionary=sites[item[1]];var dist:float=sqrt(item[0]);var lod:int=2
  if dist<(2.6 if detail else 1.65) and near_count<(180 if detail else 68):lod=0;near_count+=1
  elif dist<(6.0 if detail else 4.6) and mid_count<(570 if detail else 280):lod=1;mid_count+=1
  else:
   # Keep base at medium distance; lower density only when the pixel footprint is tiny.
   if dist>7.8 and not detail and int(item[1])%2!=0:continue
   far_count+=1
  var key:="base-%d-%d"%[s.variant,lod];put(key,s,slots)
 for s in fill_sites:
  var p:Vector3=s.pos;var d:float=pos.distance_to(Vector2(p.x,p.z));var lod:int=0 if d<(2.3 if detail else 1.5) else 1 if d<(5.5 if detail else 4.0) else 2
  if not detail and d>8.0 and int(absf(p.x*193+p.z*137))%2!=0:continue
  put("fill-%d-%d"%[s.variant,lod],s,slots);fill_count+=1
 for s in accent_sites:
  var p:Vector3=s.pos;var dist:float=pos.distance_to(Vector2(p.x,p.z));var lod:int=0 if dist<2.2 else 1 if dist<5.0 else 2
  put("accent-%d-%d"%[s.variant,lod],s,slots);accent_count+=1
 for key in batches:
  var mm:MultiMesh=batches[key];var used:int=slots[key];mm.visible_instance_count=used;actual_triangles+=int(mesh_specs[key])*used
 lod_ms=float(Time.get_ticks_usec()-start)/1000.
func put(key:String,s:Dictionary,slots:Dictionary)->void:
 var mm:MultiMesh=batches[key];var t:=Transform3D(Basis(Vector3.UP,s.rotation).scaled(s.scale),s.pos);mm.set_instance_transform(slots[key],t);mm.set_instance_color(slots[key],s.color);slots[key]=int(slots[key])+1
func _process(_dt:float)->void:update_lod()
func metrics()->Dictionary:return {"stable_sward_sites":sites.size(),"accent_sites":accent_sites.size(),"fill_sites":fill_sites.size(),"visible_fill":fill_count,"near":near_count,"mid":mid_count,"far":far_count,"visible_accent":accent_count,"grass_triangles":actual_triangles,"last_lod_update_ms":lod_ms,"displaced_ground_vertices":ground_vertices,"min_height":min_height,"max_height":max_height}
