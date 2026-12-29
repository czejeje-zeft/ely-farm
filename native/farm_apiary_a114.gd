extends FarmApiaryA111
class_name FarmApiaryA114
## A114 source-photo PBR with physical folded corrugated sheet, flashing,
## grain along actual timber members and individual fasteners. Empty hives only.
const ASSET="res://assets/generated/farm-living-a114/"
var roof_material:StandardMaterial3D
var fastener:StandardMaterial3D
var underside:StandardMaterial3D
var wood_variants:Array[StandardMaterial3D]=[]
func prepare()->void:
 super.prepare()
 plank=mat(Color(1.,.96,.9),.87)
 plank.albedo_texture=load(ASSET+"wood_planks_grey/Diffuse.jpg")
 plank.normal_enabled=true;plank.normal_texture=load(ASSET+"wood_planks_grey/nor_gl.jpg");plank.normal_scale=.65
 plank.roughness_texture=load(ASSET+"wood_planks_grey/Rough.jpg")
 painted=plank.duplicate();painted.albedo_color=Color(.86,.93,.90)
 for i in range(5):
  var v:=plank.duplicate() as StandardMaterial3D
  v.albedo_color=Color(1.,.96,.90)*(.89+.045*i)
  wood_variants.append(v)
 roof_material=mat(Color.WHITE,.74,.8)
 roof_material.albedo_texture=load(ASSET+"corrugated_iron_02/Diffuse.jpg")
 roof_material.normal_enabled=true;roof_material.normal_texture=load(ASSET+"corrugated_iron_02/nor_gl.jpg");roof_material.normal_scale=.38
 roof_material.roughness_texture=load(ASSET+"corrugated_iron_02/Rough.jpg")
 roof_material.metallic_texture=load(ASSET+"corrugated_iron_02/Metal.jpg")
 roof_material.cull_mode=BaseMaterial3D.CULL_DISABLED
 fastener=mat(Color(.35,.36,.34),.67,.55)
 underside=mat(Color(.22,.24,.24),.8,.45)
 metal=fastener
func block(parent:Node3D,size:Vector3,at:Vector3,m:Material,rotation:Vector3=Vector3.ZERO)->MeshInstance3D:
 # Face-local grain mapping with real metre scale: 1.5m vertical texture
 # per whole source image, select a single plank rather than miniature seams.
 if m!=plank and m!=painted:
  return super.block(parent,size,at,m,rotation)
 var b:=BoxMesh.new();b.size=size
 var a:=b.surface_get_arrays(0)
 var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
 var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var axis:int=0
 if size.y>size.x and size.y>size.z:axis=1
 elif size.z>size.x:axis=2
 var seed:=int(abs(at.x*18353.+at.y*5911.+at.z*7591.))
 var off:float=.025+.197*(seed%5)
 for i in range(points.size()):
  var p:Vector3=points[i]+size*.5
  var n:Vector3=normals[i]
  var u:float=0.
  var v:float=p[axis]/1.5
  if axis==0:u=p.z if abs(n.y)>.5 else p.y
  elif axis==1:u=p.z if abs(n.x)>.5 else p.x
  else:u=p.x if abs(n.y)>.5 else p.y
  uv[i]=Vector2(off+minf(u/1.5,.16),fposmod(v+.17*(seed%4),1.))
 a[Mesh.ARRAY_TEX_UV]=uv
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var node:=MeshInstance3D.new();node.mesh=mesh;node.material_override=painted if m==painted else wood_variants[seed%5];node.position=at;node.rotation=rotation;parent.add_child(node);return node
func roof(parent:Node3D,w:float,d:float,y:float)->void:
 var theta:float=.17
 var half:float=w*.5
 var ridges:int=maxi(5,roundi(d/.076))
 var steps:int=ridges*8
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for sign in [-1.,1.]:
  for j in range(steps):
   var z0:float=-d*.5+d*j/steps
   var z1:float=-d*.5+d*(j+1)/steps
   var rise0:float=.0055*cos(TAU*ridges*j/steps)
   var rise1:float=.0055*cos(TAU*ridges*(j+1)/steps)
   var p0:=Vector3(0,y+rise0,z0)
   var p1:=Vector3(sign*half,y-half*tan(theta)+rise0,z0)
   var p2:=Vector3(sign*half,y-half*tan(theta)+rise1,z1)
   var p3:=Vector3(0,y+rise1,z1)
   var t0:=Vector2(z0/2.7+.36,0.25)
   var t1:=Vector2(z0/2.7+.36,0.25+half/2.7)
   var t2:=Vector2(z1/2.7+.36,0.25+half/2.7)
   var t3:=Vector2(z1/2.7+.36,0.25)
   var ids:Array=[0,1,2,0,2,3] if sign>0. else [0,2,1,0,3,2]
   var ps:Array=[p0,p1,p2,p3];var uv:Array=[t0,t1,t2,t3]
   for idx in ids:
    st.set_uv(uv[idx]);st.add_vertex(ps[idx])
   # Hemmed edge adds physical dark thickness, not floating translucent sheet.
   var e0:=p1-Vector3.UP*.009;var e1:=p2-Vector3.UP*.009
   for p in [p1,e0,e1,p1,e1,p2]:
    st.set_uv(t1);st.add_vertex(p)
 st.generate_normals();st.generate_tangents()
 var n:=MeshInstance3D.new();n.mesh=st.commit();n.material_override=roof_material;parent.add_child(n)
 # Actual overlapping ridge cap and fascia supported by timber rafters.
 for sign in [-1.,1.]:
  super.block(parent,Vector3(.05,.012,d+.016),Vector3(sign*.024,y+.009,0),roof_material,Vector3(0,0,-sign*theta))
  super.block(parent,Vector3(.018,.027,d),Vector3(sign*(half-.014),y-half*tan(theta)-.012,0),underside)
  for j in range(ridges):
   var z:float=-d*.5+(j+.5)*d/ridges
   cylinder(parent,.0055,.005,Vector3(sign*half*.74,y-half*.74*tan(theta)+.004,z),fastener,Vector3.ZERO)
  for z in [-d*.37,d*.37]:
   block(parent,Vector3(half*.98,.026,.027),Vector3(sign*half*.49,y-half*.49*tan(theta)-.021,z),plank,Vector3(0,0,-sign*theta))
func stand(parent:Node3D,w:float,d:float,h:float)->void:
 super.stand(parent,w,d,h)
 for sign in [-1.,1.]:
  block(parent,Vector3(.027,.035,d*.77),Vector3(sign*w*.38,h*.46,0),plank)
  for z in [-d*.38,d*.38]:
   cylinder(parent,.004,.007,Vector3(sign*(w*.38+.025),h*.47,z),fastener,Vector3(0,0,PI*.5))
