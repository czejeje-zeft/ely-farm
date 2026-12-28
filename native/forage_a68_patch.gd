extends RefCounted
class_name ForageA68Patch
# Original, physically creased tropical forage leaves. Same deterministic plants
# simplified at lower LODs; no transparent leaf rectangles in the core geometry.
static func make(variant:int,lod:int)->ArrayMesh:
 var rng:=RandomNumberGenerator.new();rng.seed=680104+variant*1913
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var clumps:int=20;var stems:int=[5,3,2][lod];var leaves:int=[4,3,3][lod];var segments:int=[9,5,3][lod]
 for c in range(20):
  var x:=(-.78+float(c%5)*.39)+rng.randf_range(-.105,.105);var z:=(-.75+float(c/5)*.5)+rng.randf_range(-.10,.10);var angle:=rng.randf_range(0.,TAU);var scale:=rng.randf_range(.74,1.12)
  for stem in range(5):
   var sx:=x+rng.randf_range(-.09,.09);var sz:=z+rng.randf_range(-.09,.09);var h:=rng.randf_range(.46,.82)*scale;var lean:=rng.randf_range(.03,.12);var az:=angle+float(stem)*2.39996;var direction:=Vector3(cos(az),0.,sin(az))
   for leaf in range(4):
    var t:=.19+.20*leaf+rng.randf_range(-.04,.04);var origin:=Vector3(sx,h*t,sz)+direction*lean*t;var a:=az+float(leaf)*2.39996+rng.randf_range(-.5,.5);var forward:=Vector3(cos(a),0.,sin(a));var side:=Vector3(-sin(a),0.,cos(a));var length:=rng.randf_range(.42,.65)*scale*(1.-.05*leaf);var width:=rng.randf_range(.030,.058)*scale*(1.+float(lod)*.16);var arch:=rng.randf_range(.18,.35)*scale;var tone:=rng.randf_range(.80,1.18);var col:=Color(tone*.97,tone,tone*.90)
    if c>=clumps or stem>=stems or (lod>0 and leaf==1):continue
    var rows:Array=[]
    for j in range(segments+1):
     var u:=float(j)/segments;var curve:=forward*length*(.22*u+.78*u*u)+Vector3.UP*(arch*sin(u*PI*.82)+.07*u);var center:=origin+curve;var tangent:=forward*length*(.22+1.56*u)+Vector3.UP*(arch*PI*.82*cos(u*PI*.82)+.07);var normal:=tangent.cross(side).normalized();if normal.y<0.:normal=-normal
     var profile:=maxf(.025,(.53+.68*sin(u*PI))*(1.-pow(u,4.2)));var half:=side*width*profile*.5;rows.append([center-half,center+normal*width*profile*.14,center+half,normal,u])
    for j in range(segments):
     for part in range(2 if lod<2 else 1):
      for k in [0,1,2,1,3,2]:
       var r:Array=rows[j] if k<2 else rows[j+1];var idx:int=part+k%2 if lod<2 else (0 if k%2==0 else 2);var n:Vector3=r[3];st.set_normal(n);st.set_color(col);st.set_uv(Vector2(float(idx)*.5,1.-float(r[4])));st.add_vertex(r[idx])
   # Actual basal stem segment, 4-sided tapered prism; no loose floating leaves.
   if c>=clumps or stem>=stems:continue
   var radius:=.006*scale
   for k in range(4):
    var phi:=float(k)*TAU/4.;var phi2:=float(k+1)*TAU/4.;var n0:=Vector3(cos(phi),0.,sin(phi));var n1:=Vector3(cos(phi2),0.,sin(phi2));var bottom:=Vector3(sx,.0,sz);var top:=Vector3(sx,h*.9,sz)+direction*lean*.9
    for ix in [0,1,2,1,3,2]:
     var normal0:=n0 if ix%2==0 else n1;var pos:=bottom+normal0*radius if ix<2 else top+normal0*radius*.42
     st.set_normal(normal0);st.set_uv(Vector2(float(ix%2),1. if ix<2 else 0.));st.set_color(Color(.83,.92,.65));st.add_vertex(pos)
 st.index();st.generate_tangents();return st.commit()
static func material(lod:int,refined:bool=false)->ShaderMaterial:
 var m:=ShaderMaterial.new();m.shader=preload("res://forage_a70_leaf.gdshader") if refined else preload("res://forage_a68_leaf.gdshader");m.set_shader_parameter("leaf_color",load("res://assets/generated/grass-a24/bermuda-leaf-9-color.png"));m.set_shader_parameter("leaf_normal",load("res://assets/generated/grass-a24/bermuda-leaf-9-normal.png"));m.set_shader_parameter("lod",float(lod));return m
