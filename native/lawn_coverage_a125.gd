extends RefCounted
## Shared 80 m local texture. Exact permitted source sites only, no mesh or collision.
const STEP:=.25
const DIM:=320
const EXTENT:=Vector2(80.,80.)
var corner:=Vector2.ZERO
var origin:=Vector2.ZERO
var texture:ImageTexture
var data:PackedByteArray
var counts:Dictionary={}
static func make_grid(mask_corner:Vector2,court:Callable,world:Callable)->Dictionary:
 assert(court.is_valid() and world.is_valid())
 var start:=Time.get_ticks_usec()
 var flags:=PackedByteArray();flags.resize(DIM*DIM)
 var local_count:=0;var global_count:=0;var both:=0
 for z in range(DIM):
  for x in range(DIM):
   var p:=mask_corner+Vector2(x+.5,z+.5)*STEP
   var c:bool=court.call(p);var w:bool=world.call(p)
   if c:local_count+=1
   if w:global_count+=1
   if c and w:both+=1
   flags[z*DIM+x]=255 if c or w else 0
 var bytes:=PackedByteArray();bytes.resize(DIM*DIM*2)
 # Exact R eligibility is never interpolated. G records fraction of nearby
 # approved source coverage. No material coverage outside R.
 for z in range(DIM):
  for x in range(DIM):
   var i:=z*DIM+x
   bytes[i*2]=flags[i]
   if flags[i]==0:continue
   var cnt:=0
   var samples:=0
   for yy in range(maxi(0,z-2),mini(DIM,z+3)):
    for xx in range(maxi(0,x-2),mini(DIM,x+3)):
     cnt+=int(flags[yy*DIM+xx]>0);samples+=1
   bytes[i*2+1]=roundi(255.*cnt/samples)
 return {"bytes":bytes,"court_pixels":local_count,"world_pixels":global_count,"overlap_pixels":both,"source_samples":DIM*DIM,"bake_ms":float(Time.get_ticks_usec()-start)/1000.}
func setup(estate:Node)->Dictionary:
 var lawn:Node3D=estate.lawn_a54
 var home:Node3D=estate.home
 var ground:Node3D=estate.ground57
 var stream:Node=estate.stream_a54
 if not is_instance_valid(lawn) or not is_instance_valid(home) or not is_instance_valid(ground) or not is_instance_valid(stream) or lawn.sites.size()!=1677 or not is_instance_valid(stream.previous):return {"ok":false,"reason":"canonical lawn owner unavailable"}
 origin=Vector2(ground.global_position.x,ground.global_position.z)
 corner=origin-EXTENT*.5
 # Canonical exact A54 half-metre grid is physically local to the lawn.
 var sites:Dictionary={}
 var first:Vector3=lawn.sites[0].position
 for e:Dictionary in lawn.sites:
  var p:Vector3=e.position
  var k:=Vector2i(roundi((p.x-first.x)/.5),roundi((p.z-first.z)/.5))
  if sites.has(k):return {"ok":false,"reason":"duplicate canonical site"}
  sites[k]=true
 var court:=func(p:Vector2)->bool:
  var world:=Vector3(p.x,0.,p.y)
  var pl:=lawn.to_local(world)
  var lx:=floori((pl.x-first.x)/.5+.5)
  var lz:=floori((pl.z-first.z)/.5+.5)
  if not sites.has(Vector2i(lx,lz)):return false
  var hp:=home.to_local(world)
  var gp:=ground.to_local(world)
  var site:=Vector2(hp.x+7.5,hp.z+9.)
  return Rect2(ground.min_corner,ground.extent).has_point(Vector2(gp.x,gp.z)) and home.grass_allowed(site) and home.bed_mask(site)<.70
 var world:=func(p:Vector2)->bool:
  # Preserve exact stream tile eligibility AND sub-tile mask; no paint in gaps.
  if Rect2(Vector2(ground.global_position.x,ground.global_position.z)+ground.min_corner,ground.extent).has_point(p):return false
  var tile:=Vector2(floorf(p.x/.5)*.5+.25,floorf(p.y/.5)*.5+.25)
  return stream.previous.patch_allowed(tile) and stream.previous.patch_allowed(p)
 var r:=make_grid(corner,court,world)
 if r.overlap_pixels!=0 or r.court_pixels<=0 or r.world_pixels<=0:return {"ok":false,"reason":"coverage ownership mismatch","court_pixels":r.court_pixels,"world_pixels":r.world_pixels,"overlap_pixels":r.overlap_pixels}
 data=r.bytes
 var im:=Image.create_from_data(DIM,DIM,false,Image.FORMAT_RG8,data)
 if im.get_data()!=data:return {"ok":false,"reason":"coverage texture encode mismatch"}
 texture=ImageTexture.create_from_image(im)
 counts=r.duplicate();counts.erase("bytes")
 counts["ok"]=true
 counts["exact_court_site_count"]=sites.size()
 counts["source_grid_spacing_m"]=STEP
 counts["region_m"]=[EXTENT.x,EXTENT.y]
 counts["added_geometry"]=0
 counts["mask_bytes"]=data.size()
 return counts.duplicate()
