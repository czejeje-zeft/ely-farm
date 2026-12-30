extends RefCounted
## Real scan-derived positive microgeometry, local exterior-only visual patch.
## No collision, no source terrain hole/edit, no arbitrary procedural noise.
const CENTER:=Vector2(-81.,-74.25)
const HALF:float=.55
const STEP:float=.025
const CELLS:int=44
const BASE_Y:float=.043
const SOURCE_Y:float=.04
const MAX_RISE:float=.020
const EARTH_SCALE:float=1./2.3
const GRASS_SCALE:float=.7142857
func sample_repeat(im:Image,uv:Vector2)->float:
 var pp:=uv*Vector2(im.get_size())-Vector2(.5,.5);var x:int=floori(pp.x);var y:int=floori(pp.y);var fx:float=pp.x-x;var fy:float=pp.y-y;var w:int=im.get_width();var h:int=im.get_height()
 return lerpf(lerpf(im.get_pixel(posmod(x,w),posmod(y,h)).r,im.get_pixel(posmod(x+1,w),posmod(y,h)).r,fx),lerpf(im.get_pixel(posmod(x,w),posmod(y+1,h)).r,im.get_pixel(posmod(x+1,w),posmod(y+1,h)).r,fx),fy)
func filtered(im:Image,scale:float)->Dictionary:
 var m:Image=im.duplicate();m.convert(Image.FORMAT_L8)
 # Two height-map samples per actual native mesh step, physically scaled source texture.
 var n:int=maxi(8,roundi(2./(STEP*scale)));m.resize(n,n,Image.INTERPOLATE_LANCZOS)
 var a:Array[float]=[]
 for y in range(n):
  for x in range(n):a.append(m.get_pixel(x,y).r)
 a.sort();var q05:float=a[floori((a.size()-1)*.05)];var q95:float=a[floori((a.size()-1)*.95)]
 return {"image":m,"q05":q05,"q95":q95,"sample_size":n}
func norm_height(r:Dictionary,uv:Vector2)->float:return clampf((sample_repeat(r.image,uv)-r.q05)/maxf(.001,r.q95-r.q05),0.,1.)
func coarse_blend(b:PackedByteArray,x:int,z:int)->float:
 var cv:int=b.decode_u32((clampi(z,0,255)*256+clampi(x,0,255))*4)
 return float((cv>>14)&255)/255. if ((cv>>27)&31)==1 else 0.
func coarse_factor(b:PackedByteArray,x:int,z:int)->float:return float(b[(clampi(z,0,255)*256+clampi(x,0,255))*4])/255.
func mix4(a:float,b:float,c:float,d:float,fx:float,fy:float)->float:return lerpf(lerpf(a,b,fx),lerpf(c,d,fx),fy)
func control_color(b:PackedByteArray,c:PackedByteArray,p:Vector2)->Vector2:
 var t:Vector2=(p+Vector2(128.,128.))/.5;var x:int=floori(t.x);var z:int=floori(t.y);var fx:float=t.x-x;var fz:float=t.y-z
 return Vector2(mix4(coarse_blend(b,x,z),coarse_blend(b,x+1,z),coarse_blend(b,x,z+1),coarse_blend(b,x+1,z+1),fx,fz),mix4(coarse_factor(c,x,z),coarse_factor(c,x+1,z),coarse_factor(c,x,z+1),coarse_factor(c,x+1,z+1),fx,fz))
func is_protected_contact(center:Vector2,half:float,receipt:Dictionary)->bool:
 # Entire patch square must be clear of every actual source root/stone/stream disk,
 # A57 and source road/outer edges. Circumscribed radius with explicit .1m safety margin.
 var radius:float=half*sqrt(2.)+.10
 var patch:=Rect2(center-Vector2(half,half),Vector2(half*2.,half*2.))
 var target:=Rect2(-92,-109,38,50);var protected:=Rect2(-88,-107,31,31.5)
 if not target.encloses(patch.grow(.25)) or protected.intersects(patch.grow(.25),true):return true
 for rr in [Rect2(-195,-5,390,6),Rect2(-65,-65,5,60),Rect2(140,-70,6,65)]:
  if rr.intersects(patch.grow(.25),true):return true
 for row in receipt.eligible_stream_cells:
  var q:=Vector2((float(row[0])+.5)*.5,(float(row[1])+.5)*.5)
  if center.distance_to(q)<=radius+.355:return true
 for row in receipt.contact_disks:
  var q:=Vector2(row.xz[0],row.xz[1])
  if center.distance_to(q)<=radius+float(row.radius_m):return true
 return false
func mesh_from(v:PackedVector3Array,uv:PackedVector2Array,col:PackedColorArray,ix:PackedInt32Array,normal_ix:PackedInt32Array)->ArrayMesh:
 var normal:=PackedVector3Array();normal.resize(v.size());normal.fill(Vector3.ZERO)
 for i in range(0,normal_ix.size(),3):
  var a:int=normal_ix[i];var b:int=normal_ix[i+1];var c:int=normal_ix[i+2]
  var n:Vector3=(v[c]-v[a]).cross(v[b]-v[a]);normal[a]+=n;normal[b]+=n;normal[c]+=n
 var tangents:=PackedFloat32Array();tangents.resize(v.size()*4)
 for i in v.size():
  var n:Vector3=normal[i].normalized() if normal[i].length_squared()>0. else Vector3.UP
  if n.y<0.:n=-n
  normal[i]=n
  var t:Vector3=(Vector3.RIGHT-n*n.dot(Vector3.RIGHT)).normalized()
  tangents[i*4]=t.x;tangents[i*4+1]=t.y;tangents[i*4+2]=t.z;tangents[i*4+3]=-1.
 var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=normal;arrays[Mesh.ARRAY_TANGENT]=tangents;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_COLOR]=col;arrays[Mesh.ARRAY_INDEX]=ix
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return mesh
func build(grass:Image,earth:Image,control:PackedByteArray,colormap:PackedByteArray,contacts:Dictionary)->Dictionary:
 if not grass or not earth or grass.is_empty() or earth.is_empty() or control.size()!=256*256*4 or colormap.size()!=control.size() or is_protected_contact(CENTER,HALF,contacts):return {"ok":false,"reason":"exact source height/control/whole patch contact guard"}
 var g:=filtered(grass,GRASS_SCALE);var e:=filtered(earth,EARTH_SCALE)
 if g.q95-g.q05<.01 or e.q95-e.q05<.01:return {"ok":false,"reason":"degenerate source scan"}
 var flat:=PackedVector3Array();var relief:=PackedVector3Array();var uv:=PackedVector2Array();var col:=PackedColorArray();var interior:=PackedInt32Array();var border:=PackedInt32Array()
 var lo:float=INF;var hi:float=-INF;var total_rise:float=0.;var displaced:int=0;var earth_weight:float=0.
 for z in range(CELLS+1):
  for x in range(CELLS+1):
   var p:Vector2=CENTER-Vector2(HALF,HALF)+Vector2(x,z)*STEP;var edge:float=HALF-maxf(absf(p.x-CENTER.x),absf(p.y-CENTER.y))
   var bf:=control_color(control,colormap,p);var weight:float=bf.x;earth_weight+=1.-weight
   var elevation:float=lerpf(norm_height(e,p*EARTH_SCALE),norm_height(g,p*GRASS_SCALE),weight)*MAX_RISE*smoothstep(.04,.20,edge)
   # Same positive base clearance for flat and relief. At outer edge relief tapers to zero,
   # but both meshes stay 3mm above source. Feather only coverage, never geometry/depth overlap.
   flat.append(Vector3(p.x,BASE_Y,p.y));relief.append(Vector3(p.x,BASE_Y+elevation,p.y));uv.append(p);col.append(Color(weight,bf.y,smoothstep(.02,.15,edge),1.))
   lo=minf(lo,elevation);hi=maxf(hi,elevation);total_rise+=elevation;displaced+=int(elevation>.003)
 for z in range(CELLS):
  for x in range(CELLS):
   var a:int=z*(CELLS+1)+x;var b:int=a+1;var c:int=a+CELLS+1;var d:int=c+1
   # Clockwise front face (top), actual generated geometric normals.
   var pair:=PackedInt32Array([a,b,c,b,d,c])
   if minf(minf(col[a].b,col[b].b),minf(col[c].b,col[d].b))>=.99999:interior.append_array(pair)
   else:border.append_array(pair)
 # Packed arrays are reference-counted; explicit counts guarantee split wasn't lost by copy-on-write.
 if interior.is_empty() or border.is_empty() or interior.size()+border.size()!=CELLS*CELLS*6 or displaced<200 or hi<.012:return {"ok":false,"reason":"native meaningful scan relief/surface split missing","interior":interior.size(),"border":border.size(),"max_rise_m":hi,"raised_vertices":displaced}
 var full:=interior.duplicate();full.append_array(border)
 var flat_i:=mesh_from(flat,uv,col,interior,full);var flat_b:=mesh_from(flat,uv,col,border,full);var relief_i:=mesh_from(relief,uv,col,interior,full);var relief_b:=mesh_from(relief,uv,col,border,full)
 return {"ok":true,"flat_interior":flat_i,"flat_feather":flat_b,"relief_interior":relief_i,"relief_feather":relief_b,"metrics":{"center_xz":[CENTER.x,CENTER.y],"patch_width_m":HALF*2.,"spacing_m":STEP,"vertex_count":flat.size(),"interior_triangles":interior.size()/3,"feather_triangles":border.size()/3,"total_triangles":CELLS*CELLS*2,"source_clearance_m":BASE_Y-SOURCE_Y,"max_positive_rise_m":hi,"min_positive_rise_m":lo,"mean_rise_m":total_rise/flat.size(),"vertices_over3mm":displaced,"mean_earth_weight":earth_weight/flat.size(),"geometry_not_source_collider":true,"source_scale_artist_amplitude":true,"grass_scan_lowpass":g.sample_size,"earth_scan_lowpass":e.sample_size}}
