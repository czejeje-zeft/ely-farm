extends RefCounted
class_name MasonryA23
# Source scan's height map physically alters the visible column surface.
const BASE:String="res://assets/generated/courtyard-a23/"
var material:StandardMaterial3D
var displacement:Image
var last_stats:Dictionary={}
func _init()->void:
 material=StandardMaterial3D.new();material.albedo_texture=load(BASE+"masonry-diff.jpg");material.normal_enabled=true;material.normal_texture=load(BASE+"masonry-nor_gl.jpg");material.normal_scale=.38;material.roughness_texture=load(BASE+"masonry-rough.jpg");material.roughness=1.;material.ao_enabled=true;material.ao_texture=load(BASE+"masonry-ao.jpg");material.ao_light_affect=.24;material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 var tex:=load(BASE+"masonry-disp.jpg") as Texture2D;displacement=tex.get_image();if displacement.is_compressed():displacement.decompress()
func value(u:float,v:float)->float:
 var x:=clampi(int(fposmod(u,1.)*displacement.get_width()),0,displacement.get_width()-1);var y:=clampi(int(fposmod(v,1.)*displacement.get_height()),0,displacement.get_height()-1)
 return displacement.get_pixel(x,y).r
func column(width:float,depth:float,height:float,high:bool)->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(material)
 var corners:=[Vector3(-width*.5,-height*.5,-depth*.5),Vector3(width*.5,-height*.5,-depth*.5),Vector3(width*.5,-height*.5,depth*.5),Vector3(-width*.5,-height*.5,depth*.5)]
 var offset:float=0.;var tri:int=0;var relief_min:float=INF;var relief_max:float=-INF
 for side in range(4):
  var p0:Vector3=corners[side];var p1:Vector3=corners[(side+1)%4];var tangent:Vector3=(p1-p0).normalized();var normal:Vector3=-tangent.cross(Vector3.UP);var w:float=p0.distance_to(p1)
  var count_x:int=ceili(w/(.012 if high else .023));var count_y:int=ceili(height/(.012 if high else .023))
  var vertices:=PackedVector3Array();var uvs:=PackedVector2Array()
  for y in range(count_y+1):
   for x in range(count_x+1):
    var sx:float=float(x)/count_x*w;var sy:float=float(y)/count_y*height;var uv:=Vector2((sx+offset)/1.5,1.-sy/1.5)
    var edge:float=smoothstep(0.,.025,minf(sx,w-sx))*smoothstep(0.,.025,minf(sy,height-sy))
    var disp:float=.002+edge*.033*value(uv.x,uv.y);relief_min=minf(relief_min,disp);relief_max=maxf(relief_max,disp)
    var corner:float=.002*((1.-smoothstep(0.,.025,w-sx))-(1.-smoothstep(0.,.025,sx)));vertices.append(p0+tangent*(sx+corner)+Vector3.UP*sy+normal*disp);uvs.append(uv)
  for y in range(count_y):
   for x in range(count_x):
    var k:int=y*(count_x+1)+x
    for j in [k,k+1,k+count_x+2,k,k+count_x+2,k+count_x+1]:st.set_uv(uvs[j]);st.add_vertex(vertices[j])
    tri+=2
  offset+=w
 st.index();st.generate_normals();st.generate_tangents();last_stats={"triangles":tri,"relief_min_m":relief_min,"relief_max_m":relief_max,"dimensions_m":[width,depth,height],"physical_height_map":true}
 return st.commit()
