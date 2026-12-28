extends Node3D
# Actual closed geometry at road contact height, deterministic grid based on world coordinates.
# No floating sprites, no overlay plane. Sparse coarse stone visible in a 6.4m patch.
const RoadGeom=preload("res://farm_road_a58.gd")
const ROADS=[Rect2(5.,120.,390.,6.),Rect2(135.,60.,5.,60.),Rect2(340.,55.,6.,65.)]
var sampler:Node3D
var micro:Node3D
var anchor_error_max_m:float=0.
var batches:Array[MultiMesh]=[]
var visible_stones:int=0
var last:=Vector2.INF
var timer:float=0.
var rendered:bool=false
func make_mesh(k:int,mat:Material)->ArrayMesh:
 var src:=SphereMesh.new();src.radial_segments=8;src.rings=3;src.radius=.5;src.height=1.;var a:Array=src.get_mesh_arrays();var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 for i in range(verts.size()):
  var p:Vector3=verts[i];var f:=1.+.18*sin(p.x*12.+p.y*13.+k*2.1)+.10*cos(p.z*15.-p.y*10.+k)
  verts[i]=Vector3(p.x*f,p.y*f*.65,p.z*f)
 a[Mesh.ARRAY_VERTEX]=verts;var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);var st:=SurfaceTool.new();st.create_from(mesh,0);st.generate_normals();st.generate_tangents();st.set_material(mat);return st.commit()
func setup(r:Node3D,micro_surface:Node3D)->void:
 sampler=r;micro=micro_surface;rendered=DisplayServer.get_name()!="headless";if not rendered:return
 var m:=StandardMaterial3D.new();m.albedo_color=Color("#d1c9bb");m.albedo_texture=load("res://assets/generated/house-materials/rock_01/diffuse.jpg");m.normal_enabled=true;m.normal_texture=load("res://assets/generated/house-materials/rock_01/nor_gl.jpg");m.normal_scale=.28;m.roughness=.96;m.vertex_color_use_as_albedo=true
 for k in range(3):
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=make_mesh(k,m);mm.instance_count=450;mm.visible_instance_count=0;var n:=MultiMeshInstance3D.new();n.name="ClosedScanGravel"+str(k);n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.layers=PlanarReflectionA29.GROUND_LAYER;add_child(n);batches.append(mm)
 refresh(true)
func jitter(x:int,z:int,k:int)->float:return fposmod(sin(float(x)*17.251+float(z)*97.115+float(k)*31.81)*43758.5453,1.)
func scan_bilinear(p:Vector2)->float:
 var img:Image=sampler.height_map;var w:int=img.get_width();var h:int=img.get_height();var q:=Vector2(fposmod(p.x*.5,1.)*w-.5,fposmod(p.y*.5,1.)*h-.5);var i:=Vector2i(floori(q.x),floori(q.y));var f:=q-Vector2(i);var a:float=img.get_pixel(posmod(i.x,w),posmod(i.y,h)).r;var b:float=img.get_pixel(posmod(i.x+1,w),posmod(i.y,h)).r;var c:float=img.get_pixel(posmod(i.x,w),posmod(i.y+1,h)).r;var d:float=img.get_pixel(posmod(i.x+1,w),posmod(i.y+1,h)).r
 return lerpf(lerpf(a,b,f.x),lerpf(c,d,f.x),f.y)
func coarse_height(p:Vector2,r:Rect2)->float:
 var hor:=r.size.x>r.size.y;var length:=r.size.x if hor else r.size.y;var along:=p.x-r.position.x if hor else p.y-r.position.y;var chunk_count:=ceili(length/18.);var step:=length/chunk_count;var chunk:=clampi(floori(along/step),0,chunk_count-1);var start:=r.position+(Vector2(chunk*step,0.) if hor else Vector2(0.,chunk*step));var size:=Vector2(step,r.size.y) if hor else Vector2(r.size.x,step);var n:=Vector2(ceilf(size.x/.23),ceilf(size.y/.23));var ds:=size/n;var q:=((p-start)/ds).clamp(Vector2.ZERO,n);var c:=q.floor().clamp(Vector2.ZERO,n-Vector2.ONE);var f:=q-c;var a:=start+c*ds;var h0:float=sampler.actual_height(a.x,a.y,r);var h1:float=sampler.actual_height(a.x+ds.x,a.y,r);var h2:float=sampler.actual_height(a.x,a.y+ds.y,r);var h3:float=sampler.actual_height(a.x+ds.x,a.y+ds.y,r)
 return h0+(h1-h0)*f.x+(h2-h0)*f.y if f.x+f.y<=1. else h3+(h2-h3)*(1.-f.x)+(h1-h3)*(1.-f.y)
func patch_vertex_height(p:Vector2,center:Vector2,r:Rect2)->float:
 var plan:=p+Vector2(200.,125.);var half:float=micro.near_size*.5;var outer:float=micro.medium_size*.5;var d:=maxf(absf(p.x-center.x),absf(p.y-center.y));var blend:=smoothstep(0.,.30,outer-d)*smoothstep(0.,.22,absf(half-d));return lerpf(coarse_height(plan,r),float(sampler.actual_height(plan.x,plan.y,r))+.024*(scan_bilinear(p)-.5),blend)
func mesh_height(p:Vector2,r:Rect2)->float:
 var center:Vector2=micro.center;var d:=maxf(absf(p.x-center.x),absf(p.y-center.y));var half:float=micro.near_size*.5;var outer:float=micro.medium_size*.5
 if not micro.active or d>=outer:return .04+coarse_height(p+Vector2(200.,125.),r)
 var size:float=micro.near_size if d<half else micro.medium_size;var step:float=size/float((micro.near_node.mesh as PlaneMesh).subdivide_width+1) if d<half else size/float((micro.mid_node.mesh as PlaneMesh).subdivide_width+1);var origin:=center-Vector2.ONE*size*.5;var q:=(p-origin)/step;var c:=q.floor();var f:=q-c;var v:=origin+c*step;var h0:=patch_vertex_height(v,center,r);var h1:=patch_vertex_height(v+Vector2(step,0.),center,r);var h2:=patch_vertex_height(v+Vector2(0.,step),center,r);var h3:=patch_vertex_height(v+Vector2(step,step),center,r)
 return .04+(h0+(h1-h0)*f.x+(h2-h0)*f.y if f.x+f.y<=1. else h3+(h2-h3)*(1.-f.x)+(h1-h3)*(1.-f.y))
func refresh(force:bool=false)->void:
 if not rendered:return
 var cam:=get_viewport().get_camera_3d();if not cam:return
 micro.refresh(force);var loc:=Vector2(cam.global_position.x,cam.global_position.z);var center:Vector2=micro.center
 var cell:=center;if not force and last==cell:return
 last=cell;var counts:Array[int]=[0,0,0];visible_stones=0
 # Exact planar distance to all three road footprints: no scan of 2601
 # candidate positions when the player is in their house, paddock or crops.
 var plan_eye:=loc+Vector2(200.,125.);var road_near:=false
 for road:Rect2 in ROADS:
  if plan_eye.distance_squared_to(plan_eye.clamp(road.position,road.end))<=3.8*3.8:road_near=true;break
 if not road_near:
  for mm:MultiMesh in batches:mm.visible_instance_count=0
  return
 var ix:=floori(center.x/.13);var iz:=floori(center.y/.13)
 for x in range(ix-25,ix+26):
  for z in range(iz-25,iz+26):
   var p:=Vector2((x+jitter(x,z,0))*.13,(z+jitter(x,z,1))*.13);var dist:=p.distance_to(loc)
   if dist>3.8 or jitter(x,z,2)>.48*(1.-smoothstep(2.1,3.8,dist)):continue
   var plan:=p+Vector2(200.,125.);var rect:=Rect2()
   for road:Rect2 in ROADS:
    if road.grow(-.09).has_point(plan):rect=road;break
   if rect.size==Vector2.ZERO:continue
   var across:float=(plan.y-rect.position.y)/rect.size.y if rect.size.x>rect.size.y else (plan.x-rect.position.x)/rect.size.x
   # Fewer loose stones in compressed tire tracks, mixed angular scales.
   if absf(across-.28)<.065 or absf(across-.72)<.065:
    if jitter(x,z,3)>.30:continue
   var k:int=posmod(x+z*2,3);var i:int=counts[k];var mm:MultiMesh=batches[k];if i>=mm.instance_count:continue
   var diameter:float=lerpf(.011,.048,pow(jitter(x,z,4),2.1));var sy:float=diameter*lerpf(.42,.78,jitter(x,z,5))
   var y:float=mesh_height(p,rect)
   # Always partially embedded in underlying ground surface; micro patch may differ by <= 1.2cm.
   var b:=Basis(Vector3.UP,jitter(x,z,6)*TAU).scaled(Vector3(diameter*lerpf(.8,1.3,jitter(x,z,7)),sy,diameter))
   mm.set_instance_transform(i,Transform3D(b,Vector3(p.x,y-sy*.015,p.y)));mm.set_instance_color(i,Color.from_hsv(.09+jitter(x,z,8)*.045,.10+jitter(x,z,9)*.14,.70+jitter(x,z,10)*.27));counts[k]+=1;visible_stones+=1
 for k in range(3):batches[k].visible_instance_count=counts[k]
func _process(dt:float)->void:
 timer+=dt;if timer>=.18:timer=0.;refresh()
func proof()->Dictionary:
 var n:int=0
 for mm in batches:n+=int(mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3)*mm.visible_instance_count
 return {"actual_closed_gravel":visible_stones,"triangles":n,"photo_scan":"rock_01","diameter_m":[.011,.048],"surface":"matched coarse or micro triangle barycentric height; embedded closed mesh"}
