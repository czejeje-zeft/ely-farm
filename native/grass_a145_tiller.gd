extends RefCounted
## A145 near-only physical Bermuda tiller geometry; deterministic independent
## of camera. Source anchor centers are exact existing A57 blade roots.
const TILE:=.5
const TILLERS:=154
const BLADES_PER:=5
func root_centres(source:ArrayMesh)->Array[Vector3]:
 var a:=source.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
 var roots:Array[Vector3]=[];var left:=Vector3.ZERO;var have:=false
 for i in v.size():
  if absf(uv[i].y-1.)>.000001:continue
  if absf(uv[i].x)<.000001:
   if have:return []
   left=v[i];have=true
  elif absf(uv[i].x-1.)<.000001:
   if not have:return []
   roots.append((left+v[i])*.5);have=false
 if have or roots.size()!=770:return []
 return roots
func build(source:ArrayMesh,variant:int)->Dictionary:
 var roots:=root_centres(source)
 if roots.size()!=770:return {"ok":false,"reason":"A57 exact 770 source roots could not be extracted"}
 var old_idx:PackedInt32Array=source.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
 if old_idx.size()/3!=9240:return {"ok":false,"reason":"A57 old near triangle budget differs"}
 var rng:=RandomNumberGenerator.new();rng.seed=145741+variant*27191
 var selected:Dictionary={};var centres:Array[Vector3]=[];var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var sizes:Array[float]=[];var widths:Array[float]=[];var root_y:Array[float]=[];var tris:int=0;var blades:int=0
 # Select real source root in each jittered 14x11 cell; selected exact anchor
 # positions and all site/instance transforms remain. Individual new blade
 # roots grow within a few mm of the same original root, not outside tile.
 for z in range(11):
  for x in range(14):
   var target:=Vector2(-.25+(float(x)+.5)*.5/14.,-.25+(float(z)+.5)*.5/11.)+Vector2(rng.randf_range(-.011,.011),rng.randf_range(-.012,.012))
   var best:=INF;var which:=-1
   for i in roots.size():
    if selected.has(i):continue
    var r:Vector3=roots[i];var dist:=Vector2(r.x,r.z).distance_squared_to(target)
    if dist<best:best=dist;which=i
   if which<0:return {"ok":false,"reason":"anchor selection"}
   selected[which]=true;var center:Vector3=roots[which];centres.append(center)
   var angle0:=rng.randf_range(0.,TAU);var tussock:=rng.randf_range(.85,1.18)
   for leaf in range(BLADES_PER):
    var a:=angle0+float(leaf)*TAU/BLADES_PER+rng.randf_range(-.45,.45)
    var bend_dir:=Vector3(cos(a),0.,sin(a));var side:=Vector3(-sin(a),0.,cos(a))
    var origin:=center+bend_dir*rng.randf_range(.001,.006) if leaf>0 else center
    origin.x=clampf(origin.x,-.249,.249);origin.z=clampf(origin.z,-.249,.249);origin.y=0.
    var height:float=rng.randf_range(.024,.052)*tussock
    if leaf==0:height*=1.08
    height=clampf(height,.019,.065)
    var width:float=rng.randf_range(.0045,.0078)
    var bend:float=height*rng.randf_range(.50,1.04) if leaf==0 else height*rng.randf_range(.95,1.58)
    var curl:float=height*rng.randf_range(-.10,.10)
    var seg:int=3
    # Slight natural tint: retain actual photographed colour; alpha is a stable
    # root-density sample only, never transparency on visible blades.
    var hue:float=rng.randf_range(.84,1.)
    var col:=Color(hue*rng.randf_range(.96,1.),hue,hue*rng.randf_range(.92,1.),rng.randf())
    var rows:Array=[]
    for j in range(seg+1):
     var t:float=float(j)/float(seg)
     var y:float=height*(.25*t+.80*sin(t*PI*.73))
     var c:Vector3=origin+Vector3.UP*y+bend_dir*bend*t*t+side*curl*t*t*t
     var profile:float=maxf(.015,(.67+.65*sin(t*PI*.78))*(1.-pow(t,3.65)))
     var hside:Vector3=side*width*profile*.5
     var slope:Vector3=Vector3.UP*height*(.25+.80*PI*.73*cos(t*PI*.73))+bend_dir*2.*bend*t+side*3.*curl*t*t
     var n:Vector3=side.cross(slope).normalized()
     rows.append([c-hside,c+n*width*.14*profile,c+hside,n,t])
    for j in range(seg):
     var lower:Array=rows[j];var upper:Array=rows[j+1]
     for part in range(2):
      for k in [0,1,2,1,3,2]:
       var rr:Array=lower if k<2 else upper;var ci:int=part+k%2
       var norm:Vector3=(rr[3]+side*(.24 if ci==0 else -.24 if ci==2 else 0.)).normalized()
       st.set_normal(norm);st.set_color(col);st.set_uv(Vector2(float(ci)*.5,1.-float(rr[4])));st.set_uv2(Vector2(origin.x,origin.z));st.add_vertex(rr[ci])
    tris+=seg*4;blades+=1;sizes.append(height);widths.append(width);root_y.append(origin.y)
 st.index();st.generate_tangents();var mesh:=st.commit()
 var ar:=mesh.surface_get_arrays(0);var ix:PackedInt32Array=ar[Mesh.ARRAY_INDEX];var uv2:PackedVector2Array=ar[Mesh.ARRAY_TEX_UV2]
 if ix.size()/3!=tris or tris>9240 or blades!=770 or centres.size()!=154 or uv2.is_empty():return {"ok":false,"reason":"candidate geometry/budget gate"}
 sizes.sort();widths.sort()
 return {"ok":true,"mesh":mesh,"anchors":centres,"stats":{"blades":blades,"triangles":tris,"source_anchor_count":roots.size(),"tillers":centres.size(),"blades_per_square_metre":float(blades)/.25,"height_m":[sizes.front(),sizes[385],sizes.back()],"width_m":[widths.front(),widths[385],widths.back()],"bounds_m":str(mesh.get_aabb()),"original_triangles":9240,"near_only":true}}
