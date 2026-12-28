extends Node3D
## Source-only garden layers. Real source meshes, no generated blade/rock shape.
## Spatial batches, deterministic irregular cluster sites; no runtime traversal.
const PL="res://assets/generated/plant-a12/"
const ST="res://assets/generated/courtyard-a23/"
const FE="res://assets/generated/pasture-a22/"
const SOURCES={"grass-b":PL+"grass_medium_02_b-mid.glb","grass-d":PL+"grass_medium_02_d-mid.glb","grass-e":PL+"grass_medium_02_e-mid.glb","fern-0":FE+"fern-a22-v0-lod1.glb","fern-1":FE+"fern-a22-v1-lod1.glb","calathea-a":PL+"calathea_orbifolia_01_a-mid.glb","calathea-c":PL+"calathea_orbifolia_01_c-mid.glb","stone-0":ST+"rock_moss_set_01-v0-lod1.glb","stone-2":ST+"rock_moss_set_01-v2-lod1.glb","stone-4":ST+"rock_moss_set_01-v4-lod1.glb","small-rock":"res://assets/landscape-a112/small-rock-source-lod2.glb","pebble":"res://assets/landscape-a112/pebble-source-lod2.glb"}
var records:Array[Dictionary]=[]
var source_cache:Dictionary={}
var batches:Dictionary={}
var rng:=RandomNumberGenerator.new()
var ground:GroundA57
var home:EstateHomesteadA30
var base_sites:Array[Dictionary]=[]
var accepted:Array[Dictionary]=[]
var bounds:Rect2
var root_height:Callable=Callable()
var isolate_imported_source_materials:bool=false
func gather(n:Node,t:Transform3D,out:Array)->void:
 var tf:Transform3D=t*(n as Node3D).transform if n is Node3D else t
 if n is MeshInstance3D and n.mesh:
  out.append({"mesh":n.mesh,"transform":tf,"material_override":n.material_override})
 for c in n.get_children():gather(c,tf,out)
func source(id:String)->Dictionary:
 if source_cache.has(id):return source_cache[id]
 var root:Node
 var path:String=SOURCES[id]
 if path.begins_with("res://assets/landscape-a112/"):
  var doc:=GLTFDocument.new();var state:=GLTFState.new();assert(doc.append_from_buffer(FileAccess.get_file_as_bytes(path),path.get_base_dir(),state)==OK);root=doc.generate_scene(state)
 else:
  var sc:=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE if isolate_imported_source_materials else ResourceLoader.CACHE_MODE_REUSE) as PackedScene;assert(sc!=null);root=sc.instantiate()
 assert(root!=null);var parts:Array=[];gather(root,Transform3D.IDENTITY,parts);assert(not parts.is_empty())
 var bb:AABB;var first:=true;var tris:int=0
 for r:Dictionary in parts:
  var m:Mesh=r.mesh;var a:AABB=r.transform*m.get_aabb();bb=a if first else bb.merge(a);first=false
  for i in range(m.get_surface_count()):
   var ar:Array=m.surface_get_arrays(i);var ix:Variant=ar[Mesh.ARRAY_INDEX];tris+=(ar[Mesh.ARRAY_VERTEX].size() if ix==null or ix.is_empty() else ix.size())/3
 root.free();assert(bb.size.y>.001 and tris>0)
 var data:Dictionary={"parts":parts,"bounds":bb,"triangles":tris};source_cache[id]=data;return data
func allowed(p:Vector2,radius:float)->bool:
 if not bounds.grow(-radius).has_point(p):return false
 var q:=p+Vector2(7.5,9.)
 if home.occupied(q) or home.bed_mask(q)<.38:return false
 if home.GARAGE.grow(.45+radius).has_point(Vector2(129.5+p.x,35.+p.y)):return false
 # Use actual path and pond exclusions, including the physical radius.
 if q.y>10.6 and q.y<25.3 and absf(q.x-home.path_x(q.y))<1.03+radius:return false
 for pool:Vector4 in home.POOLS:
  if ((q-Vector2(pool.x,pool.y))/Vector2(pool.z+.23+radius,pool.w+.23+radius)).length()<1.:return false
 for row:Dictionary in base_sites+accepted:
  if p.distance_to(row.p)<radius+float(row.clearance):return false
 return true
func propose(id:String,p:Vector2,height:float,layer:String,clearance:float,base:bool=false)->bool:
 if not allowed(p,clearance):return false
 var m:=source(id);var box:AABB=m.bounds;var sc:=height/box.size.y;var yaw:=rng.randf_range(0.,TAU)
 var row:Dictionary={"id":id,"p":p,"height_m":height,"yaw":yaw,"scale":sc,"clearance":clearance,"layer":layer,"source_bbox_xz_m":Vector2(box.size.x,box.size.z)*sc,"source_triangles":m.triangles,"base":base}
 if base:base_sites.append(row)
 else:accepted.append(row)
 return true
func plan(g:GroundA57,h:EstateHomesteadA30,rect:Rect2)->void:
 ground=g;home=h;bounds=rect;rng.seed=1120327
 # Source-level stand-in for existing sparse structural planting, identical
 # in both render variants. Coordinates are in actual courtyard bed space.
 for b:Vector4 in home.BEDS+home.NEW_BEDS:
  var center:=Vector2(b.x-7.5,b.y-9.)
  if not bounds.has_point(center):continue
  propose("calathea-a",center,.56,"existing-structural",.40,true)
 # Irregular, offset clusters (not rings and not grid). Every point must be
 # inside existing garden bed and outside path/pond/building/garage clearance.
 for b:Vector4 in home.BEDS+home.NEW_BEDS:
  var center:=Vector2(b.x-7.5,b.y-9.)
  if not bounds.grow(1.).has_point(center):continue
  for k in range(4):
   var angle:=rng.randf_range(0.,TAU);var offset:=rng.randf_range(.22,.70)
   var anchor:=center+Vector2(cos(angle)*b.z,sin(angle)*b.w)*offset
   for attempt in range(11):
    var a:=rng.randf_range(0.,TAU);var r:=sqrt(rng.randf())*.70;var p:=anchor+Vector2(cos(a),sin(a))*r
    var id:String;var ht:float;var cr:float;var layer:String
    var q:=rng.randf()
    if q<.26:id="fern-0" if rng.randf()<.50 else "fern-1";ht=rng.randf_range(.16,.30);cr=.14;layer="low-broadleaf"
    elif q<.67:id=["grass-b","grass-d","grass-e"][rng.randi_range(0,2)];ht=rng.randf_range(.13,.29);cr=.075;layer="actual-grass-source"
    elif q<.80:id="calathea-c";ht=rng.randf_range(.22,.36);cr=.19;layer="broadleaf-understory"
    elif q<.91:id=["stone-0","stone-2","stone-4"][rng.randi_range(0,2)];ht=rng.randf_range(.16,.33);cr=.25;layer="embedded-mossy-source-rock"
    else:id="small-rock";ht=rng.randf_range(.035,.085);cr=.055;layer="small-source-rock"
    if propose(id,p,ht,layer,cr):break
  # Source gravel/litter sits in shared groups only in exposed root soil;
  # not a complete decorative carpet. No procedural sphere meshes.
  for k in range(16):
   var aa:=rng.randf_range(0.,TAU);var rr:=sqrt(rng.randf())*.87;var p:=center+Vector2(cos(aa)*b.z,sin(aa)*b.w)*rr
   propose("pebble",p,rng.randf_range(.016,.045),"embedded-source-litter-stone",.022)
 assert(not accepted.is_empty())
func realize(rows:Array[Dictionary],holder:Node3D)->Dictionary:
 var packs:Dictionary={};var tri:int=0;var by_layer:Dictionary={};var footprint:float=0.
 for row:Dictionary in rows:
  var src:=source(row.id);var box:AABB=src.bounds;var p:Vector2=row.p;var ss:float=row.scale
  var y:float=float(root_height.call(p.x,p.y)) if root_height.is_valid() else ground.height_at(p.x,p.y);var embed:float=minf(.045,float(row.height_m)*.17) if str(row.layer).contains("rock") or str(row.layer).contains("stone") else .006
  var basis:=Basis(Vector3.UP,row.yaw).scaled(Vector3.ONE*ss)
  var anchor:=Vector3(p.x,y-embed,p.y)-basis*Vector3(box.get_center().x,box.position.y,box.get_center().z)
  var place:=Transform3D(basis,anchor)
  for j in range(src.parts.size()):
   var part:Dictionary=src.parts[j];var key:="%s:%d:%d:%d"%[row.id,j,floori(p.x/4.),floori(p.y/4.)]
   if not packs.has(key):packs[key]={"mesh":part.mesh,"override":part.material_override,"transforms":[]}
   packs[key].transforms.append(place*part.transform)
  tri+=int(row.source_triangles);by_layer[row.layer]=by_layer.get(row.layer,0)+1
  var bb:Vector2=row.source_bbox_xz_m;footprint+=PI*bb.x*bb.y*.25
  records.append({"source":SOURCES[row.id],"source_id":row.id,"local_xz_m":[p.x,p.y],"yaw_rad":float(row.yaw),"uniform_source_scale":ss,"source_bbox_xz_m":[bb.x,bb.y],"actual_source_height_m":row.height_m,"root_ground_m":y,"embed_m":embed,"layer":row.layer,"source_triangles":row.source_triangles,"root_site_clearance_m":row.clearance,"base":row.base})
 for key in packs:
  var v:Dictionary=packs[key];var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=v.mesh;mm.instance_count=v.transforms.size()
  for i in range(mm.instance_count):mm.set_instance_transform(i,v.transforms[i])
  var mi:=MultiMeshInstance3D.new();mi.name=key.replace(":","-");mi.multimesh=mm;mi.material_override=v.override;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON;holder.add_child(mi)
 return {"physical_source_instances":rows.size(),"source_triangles":tri,"spatial_material_batches":packs.size(),"layers":by_layer,"sum_ellipse_bbox_m2_not_visible_coverage":footprint}