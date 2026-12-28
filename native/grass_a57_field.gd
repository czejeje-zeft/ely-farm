extends Node3D
class_name GrassA57Field
# Dense, naturally clustered physical V-creased grass ribbons. Stable metre
# tile IDs, deterministic individual blade positions, 3 audited geometry tiers.
const TILE:float=.50
var meshes:Dictionary={}
var batches:Dictionary={}
var mat_list:Array[ShaderMaterial]=[]
var mesh_stats:Dictionary={}
var sites:Array=[]
var counts:Array=[0,0,0]
var triangles:int=0
var last:=Vector3.INF
var last_dir:=Vector3.ZERO
var timer:float=0.
var high:bool=false
var lawn:bool=true
var selection_ms:float=0.
func mesh_for(variant:int,lod:int)->ArrayMesh:
 var rng:=RandomNumberGenerator.new();rng.seed=571832+variant*27191
 var count:int=[770,300,145][lod];var seg:int=[3,2,1][lod];var crease:bool=lod<2
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var clusters:Array[Vector2]=[];for i in range(43):clusters.append(Vector2(rng.randf_range(-.23,.23),rng.randf_range(-.23,.23)))
 for i in range(count):
  var c:Vector2=clusters[i%clusters.size()];var xx:float=clampf(c.x+rng.randfn(0.,.031),-.25,.25);var zz:float=clampf(c.y+rng.randfn(0.,.031),-.25,.25)
  if i%3!=0:xx=rng.randf_range(-.25,.25);zz=rng.randf_range(-.25,.25)
  var a:=rng.randf_range(0.,TAU);var side:=Vector3(cos(a),0.,sin(a));var bend_dir:=Vector3(-sin(a),0.,cos(a))
  var height:float=rng.randf_range(.026,.083) if lawn else rng.randf_range(.060,.17);height*= (.72+(.28*float(i%7)/6.))*(1.0+float(lod)*.14)
  var width:float=rng.randf_range(.0032,.0060)*(1.25 if lod==1 else 2.0 if lod==2 else 1.)
  var bend:float=height*rng.randf_range(.35,1.25);var curl:=rng.randf_range(-.16,.16)*height
  var hue:float=rng.randf_range(.87,1.17);var col:=Color(hue*rng.randf_range(.91,1.07),hue,hue*rng.randf_range(.83,1.02));var rows:Array=[]
  for j in range(seg+1):
   var t:float=float(j)/seg;var yy:float=height*(sin(t*PI*.5)*.89+t*.11);var center:=Vector3(xx,yy,zz)+bend_dir*bend*t*t+side*curl*t*t*t
   var profile:float=maxf(.014,(.62+.68*sin(t*PI))*(1.-pow(t,3.8)));var half_width:=side*width*profile*.5;var slope:=Vector3.UP*height*(cos(t*PI*.5)*PI*.5*.89+.11)+bend_dir*2.*bend*t+side*3.*curl*t*t
   var n:=side.cross(slope).normalized();rows.append([center-half_width,center+n*width*.17*profile,center+half_width,n,t])
  for j in range(seg):
   var lower:Array=rows[j];var upper:Array=rows[j+1]
   for part in range(2 if crease else 1):
    for k in [0,1,2,1,3,2]:
     var r:Array=lower if k<2 else upper;var cidx:int=part+k%2 if crease else (0 if k%2==0 else 2);var norm:Vector3=r[3]
     if crease:norm=(norm+side*(.29 if cidx==0 else -.29 if cidx==2 else 0.)).normalized()
     st.set_normal(norm);st.set_color(col);st.set_uv(Vector2(float(cidx)*.5,1.-float(r[4])));st.add_vertex(r[cidx])
 st.index();st.generate_tangents();var m:=st.commit();var key:=str(variant)+":"+str(lod)
 mesh_stats[key]={"blades":count,"triangles":count*seg*(4 if crease else 2),"bounds_m":str(m.get_aabb())};return m
func setup(width:float,depth:float,detail:bool,allowed:Callable=Callable(),height_sample:Callable=Callable())->void:
 high=detail;var rng:=RandomNumberGenerator.new();rng.seed=541777
 for x in range(ceili(width/TILE)):
  for z in range(ceili(depth/TILE)):
   var p:=Vector3(-width*.5+(float(x)+.5)*TILE,0.,-depth*.5+(float(z)+.5)*TILE)
   if allowed.is_valid() and not allowed.call(p):continue
   if height_sample.is_valid():p.y=height_sample.call(p.x,p.z)
   sites.append({"position":p,"variant":posmod(x*3+z,4),"yaw":rng.randf_range(0.,TAU),"scale":rng.randf_range(.79,1.26),"random":rng.randf()})
 for v in range(4):
  for lod in range(3):
   var key:=str(v)+":"+str(lod);var mesh:=mesh_for(v,lod);var mat:=ShaderMaterial.new();mat.shader=preload("res://grass_a57_leaf.gdshader");mat.set_shader_parameter("leaf_color",load("res://assets/generated/grass-a24/bermuda-leaf-%d-color.png"%(9+v%2)));mat.set_shader_parameter("leaf_normal",load("res://assets/generated/grass-a24/bermuda-leaf-%d-normal.png"%(9+v%2)));mat.set_shader_parameter("lod",float(lod));mesh.surface_set_material(0,mat);mat_list.append(mat);meshes[key]=mesh
   var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=sites.size();mm.visible_instance_count=0;var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if high and lod==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n);batches[key]=mm
 refresh(true)
func refresh(force:bool=false)->void:
 var c:=get_viewport().get_camera_3d();if not c:return
 var pos:=to_local(c.global_position);var dir:Vector3=-c.global_basis.z
 if not force and pos.distance_to(last)<.28 and dir.dot(last_dir)>.993:return
 last=pos;last_dir=dir;var start:=Time.get_ticks_usec();counts=[0,0,0];triangles=0;var used:Dictionary={};for k in batches:used[k]=0
 for e in sites:
  var p:Vector3=e.position;var dist:=Vector2(p.x-pos.x,p.z-pos.z).length();if dist>15.:continue
  if dist>1.4 and not c.is_position_in_frustum(to_global(p+Vector3.UP*.13)):
   var in_view:=false;for d in [Vector3(-.35,.10,-.35),Vector3(.35,.10,.35),Vector3(-.35,.1,.35),Vector3(.35,.1,-.35)]:
    if c.is_position_in_frustum(to_global(p+d)):in_view=true;break
   if not in_view:continue
  var lod:int=0 if dist<(2.5 if high else 1.8)+float(e.random)*.5 else 1 if dist<(6.3 if high else 4.5)+float(e.random)*.75 else 2
  if lod==2 and dist>10. and e.random<smoothstep(10.,15.,dist):continue
  var key:=str(e.variant)+":"+str(lod);var mm:MultiMesh=batches[key];var idx:int=used[key];var t:=Transform3D(Basis(Vector3.UP,e.yaw).scaled(Vector3(1.,e.scale,1.)),p);mm.set_instance_transform(idx,t);used[key]+=1;counts[lod]+=1;triangles+=int(mesh_stats[key].triangles)
 for k in batches:batches[k].visible_instance_count=used[k]
 selection_ms=float(Time.get_ticks_usec()-start)/1000.
func _process(dt:float)->void:
 timer+=dt;if timer<.12:return
 timer=0.;refresh()
func report()->Dictionary:return {"site_count":sites.size(),"tier_tiles":counts,"triangles":triangles,"selection_ms":selection_ms,"mesh_stats":mesh_stats,"physical_blades_per_square_metre_near":770./.25}
