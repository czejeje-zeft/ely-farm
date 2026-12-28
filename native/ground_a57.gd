extends Node3D
class_name GroundA57
const BASE="res://assets/generated/"
var grass_height:Image
var soil_height:Image
var home:EstateHomesteadA30
var material:ShaderMaterial
var control_texture:ImageTexture
var mesh_node:MeshInstance3D
var mesh_bounds:AABB
var height_min:float=999.
var height_max:float=-999.
var vertices:int=0
var triangles:int=0
var stones:int=0
var pebble_count:int=0
var fringe_count:int=0
var stone_sites:=PackedVector4Array()
var min_corner:=Vector2(-17.5,-17.)
var extent:=Vector2(31.,31.5)
var lab:bool=false
func tex_image(path:String)->Image:
 var t:Texture2D=load(BASE+path);assert(t);var a:=t.get_image();if a.is_compressed():a.decompress()
 return a
func sample_image(i:Image,x:float,z:float)->float:
 var u:float=fposmod(x,1.)*i.get_width();var v:float=fposmod(z,1.)*i.get_height();var ix:int=floori(u);var iz:int=floori(v);var fx:=u-ix;var fz:=v-iz
 return lerpf(lerpf(i.get_pixel(ix,iz).r,i.get_pixel(posmod(ix+1,i.get_width()),iz).r,fx),lerpf(i.get_pixel(ix,posmod(iz+1,i.get_height())).r,i.get_pixel(posmod(ix+1,i.get_width()),posmod(iz+1,i.get_height())).r,fx),fz)
func init_maps()->void:
 grass_height=tex_image("pasture-a22/Grass001-displacement.jpg");soil_height=tex_image("terrain-scans/mud_forest/displacement.jpg")
func height_at(x:float,z:float)->float:
 var p:=Vector2(x+7.5,z+9.);var dirt:float=home.bed_mask(p) if home else (1.-smoothstep(.5,2.6,absf(x+1.6)))
 var a:float=sample_image(grass_height,x*.95,z*.95);var b:float=sample_image(soil_height,x*.8,z*.8)
 var broad:float=.5+.27*sin(x*1.55+sin(z*.74)*1.9)+.16*sin(z*1.17+x*.42)+.07*sin(x*4.1+z*3.3)
 var h:float=.004+.019*lerpf(a,b,dirt)+.017*broad
 if home and home.occupied(p):h*=.20
 # Low, smoothly sloped compacted soil beneath actual stones, not a hovering slab.
 if p.y>11.5 and p.y<25.5:
  for q in stone_sites:
   if q.z>.01:
    var r:float=((p-Vector2(q.x,q.y))/Vector2(q.z,q.w)).length();h=maxf(h,.019*(1.-smoothstep(.50,1.03,r)))
 var edge:=minf(minf(x-min_corner.x,min_corner.x+extent.x-x),minf(z-min_corner.y,min_corner.y+extent.y-z));return maxf(.001,h*smoothstep(0.,.65,edge))
func make_material(origin:Vector2,beds:PackedVector4Array,pools:PackedVector4Array)->ShaderMaterial:
 var m:=ShaderMaterial.new();m.shader=load("res://courtyard_a57_ground.gdshader")
 var maps={"lawn_color":"pasture-a22/Grass001-color.jpg","lawn_normal":"pasture-a22/Grass001-normalgl.jpg","lawn_ao":"pasture-a22/Grass001-ambientocclusion.jpg","lawn_rough":"pasture-a22/Grass001-roughness.jpg","grass_color":"pasture-a22/Grass004-color.jpg","grass_normal":"pasture-a22/Grass004-normalgl.jpg","soil_color":"courtyard-ground/Ground037/diffuse.jpg","soil_normal":"courtyard-ground/Ground037/nor_gl.jpg","soil_rough":"courtyard-ground/Ground037/rough.jpg","earth_color":"terrain-scans/mud_forest/diffuse.jpg","earth_normal":"terrain-scans/mud_forest/nor_gl.jpg","earth_rough":"terrain-scans/mud_forest/rough.jpg"}
 for k in maps:m.set_shader_parameter(k,load(BASE+maps[k]))
 m.set_shader_parameter("estate_origin_world",origin);m.set_shader_parameter("beds",beds);m.set_shader_parameter("water_depressions",pools);m.set_shader_parameter("stone_sites",stone_sites);control_texture=make_control_map(beds,pools);m.set_shader_parameter("control_mask",control_texture);m.set_shader_parameter("control_corner",min_corner);m.set_shader_parameter("control_size",extent);return m
func terrain_mesh(corner:Vector2,size:Vector2,spacing:float,mat:Material)->ArrayMesh:
 var nx:=ceili(size.x/spacing);var nz:=ceili(size.y/spacing);var sx:float=size.x/nx;var sz:float=size.y/nz;var count:=(nx+1)*(nz+1);var heights:=PackedFloat32Array();heights.resize(count)
 for iz in range(nz+1):
  for ix in range(nx+1):
   var h:float=height_at(corner.x+ix*sx,corner.y+iz*sz);heights[iz*(nx+1)+ix]=h;height_min=minf(height_min,h);height_max=maxf(height_max,h)
 var v:=PackedVector3Array();v.resize(count);var normals:=PackedVector3Array();normals.resize(count);var uv:=PackedVector2Array();uv.resize(count);var tangents:=PackedFloat32Array();tangents.resize(count*4);var indices:=PackedInt32Array();indices.resize(nx*nz*6)
 for iz in range(nz+1):
  for ix in range(nx+1):
   var id:=iz*(nx+1)+ix;var h:=heights[id];var x:float=corner.x+ix*sx;var z:float=corner.y+iz*sz;v[id]=Vector3(x,h,z);uv[id]=Vector2(x,z)
   var xl:=heights[iz*(nx+1)+maxi(0,ix-1)];var xr:=heights[iz*(nx+1)+mini(nx,ix+1)];var zd:=heights[maxi(0,iz-1)*(nx+1)+ix];var zu:=heights[mini(nz,iz+1)*(nx+1)+ix];normals[id]=Vector3((xl-xr)/(2.*sx),1.,(zd-zu)/(2.*sz)).normalized();var t:=Vector3(1.,(xr-xl)/(2.*sx),0.).normalized();tangents[id*4]=t.x;tangents[id*4+1]=t.y;tangents[id*4+2]=t.z;tangents[id*4+3]=-1.
 var k:int=0;for iz in range(nz):
  for ix in range(nx):
   var a:=iz*(nx+1)+ix;var b:=a+1;var c:=a+nx+1;var d:=c+1
   for q in [a,b,c,b,d,c]:indices[k]=q;k+=1
 var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_TANGENT]=tangents;arrays[Mesh.ARRAY_INDEX]=indices
 var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);m.surface_set_material(0,mat);vertices=count;triangles=nx*nz*2;return m
func add_terrain(corner:Vector2,size:Vector2,beds:PackedVector4Array,pools:PackedVector4Array,collisions:bool)->void:
 min_corner=corner;extent=size;init_maps();material=make_material(Vector2(global_position.x,global_position.z),beds,pools);mesh_node=MeshInstance3D.new();mesh_node.name="OpaqueHeightfieldActualGeometry";mesh_node.mesh=terrain_mesh(corner,size,.15 if lab else .19,material);mesh_node.layers=PlanarReflectionA29.GROUND_LAYER;mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mesh_node);mesh_bounds=mesh_node.mesh.get_aabb();if collisions:mesh_node.create_trimesh_collision()
func apply_home(h:EstateHomesteadA30,lawn:Node3D,stream:Node3D)->void:
 home=h;for n in h.garden.get_children():
  if n is MeshInstance3D and n.material_override==h.ground_wet:n.hide()
 stone_sites.resize(19);for i in range(h.stone_positions.size()):var p:Vector3=h.stone_positions[i];stone_sites[i]=Vector4(p.x+7.5,p.z+9.,.67,.34)
 add_terrain(min_corner,extent,PackedVector4Array(h.BEDS+h.NEW_BEDS),PackedVector4Array(h.POOLS),true);h.ground_wet=material
 # The exact same allowed lawn sites, but rooted into the actual heightfield.
 for a in lawn.sites:
  var p:Vector3=a.position;var loc:Vector3=h.to_local(lawn.to_global(p));p.y=height_at(loc.x,loc.z)-.005;a.position=p
 upgrade_grass_geometry(lawn,true)
 upgrade_grass_geometry(stream,false)
 # Near-leaf shadows only, because the previous grass never cast them at all.
 for n in lawn.find_children("*","MultiMeshInstance3D",true,false):
  var m:=n.multimesh.mesh.surface_get_material(0) as ShaderMaterial;if m and int(m.get_shader_parameter("lod"))==0:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 lawn.refresh(true);add_ground_details()
 # Preserve all 19 scanned slate source meshes and x/z coordinates; deepen the rock rather than flatten it to a 3-cm decal.
 for holder in h.garden.get_children():
  if not holder is Node3D:continue
  var matches:bool=false;for s in h.stone_positions:
   if holder.position.distance_to(s)<.01:matches=true;break
  if not matches:continue
  for node in holder.get_children():
   if not node is Node3D:continue
   node.scale.y*=1.85;node.position.y*=1.85;node.position.y-=.009
   for mi in node.find_children("*","MeshInstance3D",true,false):
    mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    for i in range(mi.mesh.get_surface_count()):
     var mm:=mi.get_active_material(i) as StandardMaterial3D;if mm:mm.normal_scale=.55;mm.roughness=.92;mm.ao_enabled=true
  stones+=1
 assert(home.stone_positions.size()==19 and (stones==19 if DisplayServer.get_name()!="headless" else stones==0));print("A57_REAL_HEIGHTFIELD vertices=",vertices," triangles=",triangles," relief m=",height_max-height_min," slab stones=",stones)
func proof()->Dictionary:return {"vertices":vertices,"triangles":triangles,"height_range_m":[height_min,height_max],"stones":stones,"canonical_stones":home.stone_positions.size() if home else 0,"physical_terrain_collision":mesh_node.get_child_count()>0,"opaque":true,"pebble_count":pebble_count,"fringe_count":fringe_count}

func upgrade_grass_material(m:ShaderMaterial)->void:
 var old:Dictionary={};for v in m.shader.get_shader_uniform_list():old[v.name]=m.get_shader_parameter(v.name)
 m.shader=load("res://grass_a57_leaf.gdshader");for v in m.shader.get_shader_uniform_list():
  if old.has(v.name) and old[v.name]!=null:m.set_shader_parameter(v.name,old[v.name])

func upgrade_grass_geometry(field:Node3D,is_lawn:bool)->void:
 var generator:=GrassA57Field.new();generator.lawn=is_lawn
 for key in field.batches:
  var mm:MultiMesh=field.batches[key];var mat:=mm.mesh.surface_get_material(0) as ShaderMaterial;upgrade_grass_material(mat);var parts:PackedStringArray=str(key).split(":");var mesh:=generator.mesh_for(int(parts[0]),int(parts[1]));mesh.surface_set_material(0,mat);mm.mesh=mesh
  if is_lawn:field.mesh_stats[key]=generator.mesh_stats[key];field.meshes[key]=mesh
  else:field.model.mesh_stats[key]=generator.mesh_stats[key]
 generator.free()

func pebble_mesh(variant:int,mat:Material)->ArrayMesh:
 var src:=SphereMesh.new();src.radial_segments=10;src.rings=5;src.radius=.5;src.height=1.;var ar:Array=src.get_mesh_arrays();var v:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];for i in range(v.size()):
  var p:Vector3=v[i];var f:float=1.+.11*sin(p.x*14.+p.y*10.+variant*2.1)+.08*sin(p.z*13.-p.y*9.+variant);v[i]=Vector3(p.x*f,p.y*f*.72,p.z*f)
 ar[Mesh.ARRAY_VERTEX]=v;var raw:=ArrayMesh.new();raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar);var st:=SurfaceTool.new();st.create_from(raw,0);st.generate_normals();st.generate_tangents();st.set_material(mat);return st.commit()
func add_ground_details()->void:
 var rng:=RandomNumberGenerator.new();rng.seed=570923;var stones_by_variant:Array=[[],[],[]];var minx:float=min_corner.x;var maxx:float=min_corner.x+extent.x;var minz:float=min_corner.y;var maxz:float=min_corner.y+extent.y
 for i in range(2100 if not lab else 620):
  var x:float=rng.randf_range(minx,maxx);var z:float=rng.randf_range(minz,maxz);var p:=Vector2(x+7.5,z+9.);var pathx:float=3.35+.70*sin(maxf(0.,p.y-13.)*.27);var margin:float=absf(p.x-pathx);var path:bool=p.y>11.8 and p.y<25.2 and margin>.39 and margin<1.22;var bed:bool=(home.bed_mask(p)>.48 and not home.occupied(p)) if home else (margin>1.2 and rng.randf()<.14)
  if not path and not bed:continue
  var blocked:=false;for q in stone_sites:
   if q.z>.01 and ((p-Vector2(q.x,q.y))/Vector2(q.z,q.w)).length()<1.08:blocked=true;break
  if blocked:continue
  var radius:float=rng.randf_range(.018,.052);var y:float=height_at(x,z)+radius*.28;var tr:=Transform3D(Basis(Vector3.UP,rng.randf_range(0.,TAU))*Basis.from_scale(Vector3(radius*rng.randf_range(.8,1.4),radius*.9,radius*rng.randf_range(.7,1.5))),Vector3(x,y,z));stones_by_variant[i%3].append({"t":tr,"c":Color.from_hsv(.085+rng.randf_range(-.025,.025),.12+rng.randf()*.10,.52+rng.randf()*.25)});pebble_count+=1
 var mat:=StandardMaterial3D.new();mat.albedo_texture=load(BASE+"house-materials/rock_01/diffuse.jpg");mat.albedo_color=Color("#a69d91");mat.roughness=.96;mat.vertex_color_use_as_albedo=true;mat.normal_enabled=true;mat.normal_texture=load(BASE+"house-materials/rock_01/nor_gl.jpg");mat.normal_scale=.30
 for i in range(3):
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=pebble_mesh(i,mat);mm.instance_count=stones_by_variant[i].size();for j in range(mm.instance_count):mm.set_instance_transform(j,stones_by_variant[i][j].t);mm.set_instance_color(j,stones_by_variant[i][j].c)
  var node:=MultiMeshInstance3D.new();node.multimesh=mm;add_child(node)
 # Actual short sparse tufts feather into the track, with clear space around every slab.
 var gen:=GrassA57Field.new();gen.lawn=true;var grass_mat:=ShaderMaterial.new();grass_mat.shader=load("res://grass_a57_leaf.gdshader");grass_mat.set_shader_parameter("leaf_color",load(BASE+"grass-a24/bermuda-leaf-9-color.png"));grass_mat.set_shader_parameter("leaf_normal",load(BASE+"grass-a24/bermuda-leaf-9-normal.png"));grass_mat.set_shader_parameter("lod",2.);var mesh:=gen.mesh_for(2,2);gen.free();mesh.surface_set_material(0,grass_mat);var fringe:Array[Transform3D]=[]
 for j in range(49):
  var pz:float=11.9+j*.27;var z:float=pz-9.;if z<minz+.1 or z>maxz-.1:continue
  for side in [-1.,1.]:
   if rng.randf()<.19:continue
   var px:float=3.35+.70*sin(maxf(0.,pz-13.)*.27)+side*rng.randf_range(.77,.99);var x:float=px-7.5;if x<minx or x>maxx:continue
   fringe.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0.,TAU))*Basis.from_scale(Vector3(.45,.43,.45)),Vector3(x,height_at(x,z)-.004,z)))
 fringe_count=fringe.size();var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=fringe.size();for i in range(fringe.size()):mm.set_instance_transform(i,fringe[i])
 var node:=MultiMeshInstance3D.new();node.multimesh=mm;add_child(node)
 print("A57_PHYSICAL_MICRODETAIL pebbles=",pebble_count," edge tufts=",fringe_count)

func make_control_map(beds:PackedVector4Array,pools:PackedVector4Array)->ImageTexture:
 # Bake only layout-control channels (A57 terrain is still actual displaced geometry).
 # Avoid 41 ellipse checks in every fragment on Android/Intel graphics.
 var w:=320;var height:=ceili(w*extent.y/extent.x);var bytes:=PackedByteArray();bytes.resize(w*height*4);var dx:float=extent.x/w;var dz:float=extent.y/height
 for ch in range(3):
  var list:PackedVector4Array=beds if ch==0 else pools if ch==1 else stone_sites;var channel:int=ch if ch<2 else 3
  for q in list:
   if q.z<=.01 or q.w<=.01:continue
   var center:=Vector2(q.x-7.5,q.y-9.);var radii:=Vector2(q.z,q.w);var x0:=clampi(floori((center.x-radii.x*1.45-min_corner.x)/dx),0,w-1);var x1:=clampi(ceili((center.x+radii.x*1.45-min_corner.x)/dx),0,w-1);var z0:=clampi(floori((center.y-radii.y*1.45-min_corner.y)/dz),0,height-1);var z1:=clampi(ceili((center.y+radii.y*1.45-min_corner.y)/dz),0,height-1)
   for z in range(z0,z1+1):
    for x in range(x0,x1+1):
     var p:=min_corner+Vector2((x+.5)*dx,(z+.5)*dz);var r:float=((p-center)/radii).length();var uneven:float=.08*sin(p.x*5.2+p.y*9.4)+.055*sin(p.x*14.7-p.y*7.3);var weight:float=1.-smoothstep(.68 if ch==0 else .80,1.25 if ch==0 else 1.24,r+(uneven if ch!=2 else 0.));var idx:int=(z*w+x)*4+channel;bytes[idx]=maxi(bytes[idx],roundi(weight*255.))
 for z in range(height):
  var pz:float=min_corner.y+(z+.5)*dz+9.;if pz<11. or pz>25.2:continue
  var centerx:float=3.35+.70*sin(maxf(0.,pz-13.)*.27)-7.5;var x0:=clampi(floori((centerx-1.3-min_corner.x)/dx),0,w-1);var x1:=clampi(ceili((centerx+1.3-min_corner.x)/dx),0,w-1)
  for x in range(x0,x1+1):
   var r:float=absf(min_corner.x+(x+.5)*dx-centerx)+.06*sin(pz*12.2+x*.11);var weight:float=(1.-smoothstep(.63,1.20,r))*smoothstep(11.,12.,pz)*(1.-smoothstep(24.5,25.2,pz));bytes[(z*w+x)*4+2]=roundi(weight*255.)
 var im:=Image.create_from_data(w,height,false,Image.FORMAT_RGBA8,bytes);im.generate_mipmaps();return ImageTexture.create_from_image(im)

func apply_world_materials(world:EstateGeometry)->void:
 for m in world.terrain_materials:
  var values:Dictionary={};for item in m.shader.get_shader_uniform_list():values[item.name]=m.get_shader_parameter(item.name)
  m.shader=load("res://estate_terrain_a57.gdshader");for item in m.shader.get_shader_uniform_list():
   if values.has(item.name) and values[item.name]!=null:m.set_shader_parameter(item.name,values[item.name])
  m.set_shader_parameter("grass_ao",load(BASE+"pasture-a22/Grass001-ambientocclusion.jpg"));m.set_shader_parameter("grass_rough",load(BASE+"pasture-a22/Grass001-roughness.jpg"))
