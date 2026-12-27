extends Node3D
class_name GrassA24Field
# Solid leaf geometry, photographed leaf strips, deterministic density tiers.
const BASE:String="res://assets/generated/grass-a24/"
const TILE:float=.50
const AMOUNTS:Array=[1100,460,142]
const SEGMENTS:Array=[3,2,1]
var sites:Array=[]
var batches:Dictionary={}
var mesh_stats:Dictionary={}
var lod_counts:Array=[0,0,0]
var last_position:=Vector2.INF
var last_forward:=Vector3.ZERO
var frustum_culled:int=0
var current_triangles:int=0
var lod_ms:float=0.
var enabled:bool=true
var high:bool=false
func leaf_mat(variant:int,lod:int)->ShaderMaterial:
 var m:=ShaderMaterial.new();m.shader=load("res://grass_a24_blade.gdshader")
 m.set_shader_parameter("leaf_color",load(BASE+"bermuda-leaf-%d-color.png"%(variant+9)))
 m.set_shader_parameter("leaf_normal",load(BASE+"bermuda-leaf-%d-normal.png"%(variant+9)));m.set_shader_parameter("lod",float(lod))
 return m
func tile_mesh(variant:int,lod:int)->ArrayMesh:
 var rng:=RandomNumberGenerator.new();rng.seed=410241+variant*125711
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(leaf_mat(variant,lod))
 var count:int=AMOUNTS[lod];var segments:int=4 if high and lod==0 else SEGMENTS[lod];var crease:bool=high and lod==0
 # Progressive stable low-discrepancy blade origins shared between all tiers.
 for i in range(count):
  var xx:float=fposmod(float(i)*.754877666+.109*variant,1.)*TILE-TILE*.5+rng.randf_range(-.006,.006)
  var zz:float=fposmod(float(i)*.569840296+.347*variant,1.)*TILE-TILE*.5+rng.randf_range(-.006,.006)
  var a:float=rng.randf_range(0,TAU);var side:=Vector3(cos(a),0,sin(a));var axis:=Vector3(-sin(a),0,cos(a))
  var h:float=rng.randf_range(.026,.081)*(.88+.18*sin(xx*18.+zz*14.));var width:float=rng.randf_range(.0045,.0090)*(1.13 if lod==1 else 1. if lod==0 else 1.25);var bend:float=h*rng.randf_range(.38,1.26);h*=.80 if lod==2 else 1.
  var hue:float=rng.randf_range(.76,1.18);var color:=Color(hue*.97,hue,hue*.90)
  var rows:Array=[]
  for k in range(segments+1):
   var t:float=float(k)/segments;var yy:float=h*(sin(t*PI*.5)*.89+t*.11)
   var center:=Vector3(xx,yy,zz)+axis*bend*t*t
   var profile:float=maxf(.019,(.65+.50*sin(t*PI))*(1.-pow(t,4.5)));var spread:Vector3=side*width*profile*.5
   var slope:=Vector3.UP*h*(cos(t*PI*.5)*PI*.5*.89+.11)+axis*2.*bend*t;var normal:Vector3=side.cross(slope).normalized();rows.append([center-spread,center+spread,normal,t,center+normal*width*.115])
  for k in range(segments):
   var low:Array=rows[k];var top:Array=rows[k+1]
   if crease:
    for half in range(2):
     for ix in [0,1,2,1,3,2]:
      var q:Array=low if ix<2 else top;var col:int=half+ix%2
      var j:int=[0,4,1][col];var nrm:Vector3=(q[2]+side*(.22 if col==0 else -.22 if col==2 else 0.)).normalized()
      st.set_uv(Vector2(float(col)*.5,1.-float(q[3])));st.set_normal(nrm);st.set_color(color);st.add_vertex(q[j])
   else:
    for ix in [0,1,2,1,3,2]:
     var q:Array=low if ix<2 else top;var edge:int=ix%2;st.set_uv(Vector2(float(edge),1.-float(q[3])));st.set_normal(q[2]);st.set_color(color);st.add_vertex(q[edge])
 st.index();st.generate_tangents();var mesh:=st.commit()
 mesh_stats["%d-%d"%[variant,lod]]={"blades":count,"triangles":count*segments*(4 if crease else 2),"bounds_m":[mesh.get_aabb().size.x,mesh.get_aabb().size.y,mesh.get_aabb().size.z]}
 return mesh
func build(width:float,depth:float,quality:bool,allow:Callable=Callable())->void:
 high=quality
 var rng:=RandomNumberGenerator.new();rng.seed=700224
 for z in range(ceili(depth/TILE)):
  for x in range(ceili(width/TILE)):
   var p:=Vector3(-width*.5+(x+.5)*TILE,0.,-depth*.5+(z+.5)*TILE)
   if allow.is_valid() and not allow.call(p):continue
   sites.append({"pos":p,"variant":(x+z)%2,"yaw":float(rng.randi_range(0,3))*PI*.5,"tint":1.0+.055*sin(p.x*.73)*cos(p.z*.66),"transition":rng.randf()})
 for variant in range(2):
  for lod in range(3):
   var mesh:=tile_mesh(variant,lod);var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=mesh;mm.instance_count=sites.size();mm.visible_instance_count=0
   var node:=MultiMeshInstance3D.new();node.multimesh=mm;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if high and lod==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(node);batches["%d-%d"%[variant,lod]]=mm
 update_lod(true)
func update_lod(force:bool=false)->void:
 if batches.is_empty() or not enabled:return
 var cam:=get_viewport().get_camera_3d();var p:Vector2=Vector2(0,3) if cam==null else Vector2(cam.global_position.x-global_position.x,cam.global_position.z-global_position.z)
 var direction:=Vector3.FORWARD if cam==null else -cam.global_transform.basis.z
 if not force and p.distance_to(last_position)<.32 and direction.dot(last_forward)>.995:return
 last_position=p;last_forward=direction;frustum_culled=0;var start:=Time.get_ticks_usec();var used:Dictionary={};lod_counts=[0,0,0];current_triangles=0
 var near_radius:float=3.0 if high else 1.95;var mid_radius:float=6.4 if high else 4.8
 # The same patch seed and the same blade origins persist across each tier.
 for site in sites:
  var pos:Vector3=site.pos;var dis:float=p.distance_to(Vector2(pos.x,pos.z));var lod:int=0 if dis<near_radius+float(site.transition)*1.2 else 1 if dis<mid_radius+float(site.transition)*1.5 else 2
  if dis>9.8:continue
  if cam!=null and dis>1.25:
   var world:Vector3=global_position+pos+Vector3.UP*.045
   var visible_tile:=cam.is_position_in_frustum(world)
   if not visible_tile:
    for corner in [Vector3(-.37,0,-.37),Vector3(.37,0,-.37),Vector3(-.37,0,.37),Vector3(.37,0,.37)]:
     if cam.is_position_in_frustum(world+corner):visible_tile=true;break
   if not visible_tile:frustum_culled+=1;continue
  var key:="%d-%d"%[site.variant,lod];var mm:MultiMesh=batches[key];var i:int=used.get(key,0);var t:float=site.tint;mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,site.yaw),pos));mm.set_instance_color(i,Color(t,t,t));used[key]=i+1;lod_counts[lod]+=1;current_triangles+=int(mesh_stats[key].triangles)
 for k in batches:batches[k].visible_instance_count=used.get(k,0)
 lod_ms=float(Time.get_ticks_usec()-start)/1000.
func metrics()->Dictionary:
 return {"stable_tiles":sites.size(),"near_tiles":lod_counts[0],"mid_tiles":lod_counts[1],"far_tiles":lod_counts[2],"frustum_culled_tiles":frustum_culled,"physical_blades_per_m2_near":AMOUNTS[0]/(TILE*TILE),"triangles":current_triangles,"last_lod_ms":lod_ms,"mesh_stats":mesh_stats}
func _process(_dt:float)->void:
 update_lod()
