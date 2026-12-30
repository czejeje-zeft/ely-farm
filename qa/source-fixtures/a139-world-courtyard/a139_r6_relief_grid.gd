extends RefCounted
## R6 diagnostic: exact accepted R5 control/color mapping, finer supported 0.25m grid,
## scan-derived signed visual heights ONLY in unprotected exterior. No collider.
const WIDTH:int=256
const DEPTH:int=384
const SPACING:float=.25
const ORIGIN:=Vector2(-96.,-128.)
const OLD_ORIGIN:=Vector2(-128.,-128.)
const OLD_SIZE:int=256
const OLD_SPACING:float=.5
const BASE:float=.04
const TAPER:float=.75
const CELL_DIAGONAL:float=.353553390593274
const LIMIT:float=.010
const ROADS:Array[Rect2]=[Rect2(-195.,-5.,390.,6.),Rect2(-65.,-65.,5.,60.),Rect2(140.,-70.,6.,65.)]
func closed(r:Rect2,p:Vector2)->bool:return p.x>=r.position.x and p.x<=r.end.x and p.y>=r.position.y and p.y<=r.end.y
func core(r:Rect2,p:Vector2)->bool:return p.x>r.position.x+.5 and p.x<r.end.x-.5 and p.y>r.position.y+.5 and p.y<r.end.y-.5
func edge_inside(r:Rect2,p:Vector2)->float:return minf(minf(p.x-r.position.x,r.end.x-p.x),minf(p.y-r.position.y,r.end.y-p.y))
func dist_rect(r:Rect2,p:Vector2)->float:return Vector2(maxf(maxf(r.position.x-p.x,p.x-r.end.x),0.),maxf(maxf(r.position.y-p.y,p.y-r.end.y),0.)).length()
func sample_repeat(im:Image,uv:Vector2)->float:
 var pp:=uv*Vector2(im.get_size())-Vector2(.5,.5);var ix:int=floori(pp.x);var iy:int=floori(pp.y);var fx:float=pp.x-ix;var fy:float=pp.y-iy
 var w:int=im.get_width();var h:int=im.get_height()
 return lerpf(lerpf(im.get_pixel(posmod(ix,w),posmod(iy,h)).r,im.get_pixel(posmod(ix+1,w),posmod(iy,h)).r,fx),lerpf(im.get_pixel(posmod(ix,w),posmod(iy+1,h)).r,im.get_pixel(posmod(ix+1,w),posmod(iy+1,h)).r,fx),fy)
func lowpass(im:Image,repeatscale:float)->Dictionary:
 if not im or im.is_empty():return {}
 var im2:Image=im.duplicate();im2.convert(Image.FORMAT_L8)
 # Two samples per 0.25m mesh step; source scan detail beyond mesh bandwidth remains in exact PBR maps.
 var n:int=maxi(4,roundi(2./(SPACING*repeatscale)));im2.resize(n,n,Image.INTERPOLATE_LANCZOS)
 var values:Array[float]=[]
 for y in range(n):
  for x in range(n):values.append(im2.get_pixel(x,y).r)
 values.sort()
 var q05:float=values[floori((values.size()-1)*.05)];var med:float=values[floori((values.size()-1)*.5)];var q95:float=values[floori((values.size()-1)*.95)]
 if q95-q05<.01:return {}
 return {"image":im2,"size":n,"q05":q05,"q50":med,"q95":q95}
func norm_sample(row:Dictionary,uv:Vector2)->float:
 var x:float=sample_repeat(row.image,uv)-float(row.q50)
 var scale:float=maxf(.01,float(row.q95)-float(row.q50)) if x>0. else maxf(.01,float(row.q50)-float(row.q05))
 return clampf(x/scale,-1.,1.)
func old_u32(b:PackedByteArray,x:int,z:int)->int:return b.decode_u32((clampi(z,0,255)*256+clampi(x,0,255))*4)
func old_green(b:PackedByteArray,x:int,z:int)->float:
 var v:int=old_u32(b,x,z)
 return float((v>>14)&255) if ((v>>27)&31)==1 else 0.
func green_at(b:PackedByteArray,p:Vector2)->float:
 var g:Vector2=(p-OLD_ORIGIN)/OLD_SPACING;var x:int=floori(g.x);var z:int=floori(g.y)
 return lerpf(lerpf(old_green(b,x,z),old_green(b,x+1,z),g.x-x),lerpf(old_green(b,x,z+1),old_green(b,x+1,z+1),g.x-x),g.y-z)
func old_color(b:PackedByteArray,x:int,z:int)->Color:
 var i:int=(clampi(z,0,255)*256+clampi(x,0,255))*4
 return Color(float(b[i])/255.,float(b[i+1])/255.,float(b[i+2])/255.,float(b[i+3])/255.)
func color_at(b:PackedByteArray,p:Vector2)->Color:
 var g:Vector2=(p-OLD_ORIGIN)/OLD_SPACING;var x:int=floori(g.x);var z:int=floori(g.y)
 return old_color(b,x,z).lerp(old_color(b,x+1,z),g.x-x).lerp(old_color(b,x,z+1).lerp(old_color(b,x+1,z+1),g.x-x),g.y-z)
func contact_mask(p:Vector2,contacts:Dictionary)->float:
 var gate:float=1.
 # Exact source stream lattice .5m half-cell centers. No O(grid*all-sites) search.
 var i:=Vector2i(floori(p.x/.5),floori(p.y/.5))
 for dy in range(-2,3):
  for dx in range(-2,3):
   var k:=i+Vector2i(dx,dy)
   if not contacts.stream_cells.has(k):continue
   var center:Vector2=(Vector2(k)+Vector2(.5,.5))*.5
   gate=minf(gate,smoothstep(.355+CELL_DIAGONAL,.60+CELL_DIAGONAL,p.distance_to(center)))
   if gate==0.:return 0.
 for item in contacts.disks:
  var center:Vector2=item.center;var radius:float=item.radius
  gate=minf(gate,smoothstep(radius+CELL_DIAGONAL,radius+CELL_DIAGONAL+.35,p.distance_to(center)))
  if gate==0.:return 0.
 return gate
func generate(old_control:PackedByteArray,old_rgba:PackedByteArray,grass_scan:Image,earth_scan:Image,tile:Rect2,protected:Rect2,contacts:Dictionary)->Dictionary:
 if old_control.size()!=256*256*4 or old_rgba.size()!=old_control.size() or tile!=Rect2(-92,-109,38,50) or protected!=Rect2(-88,-107,31,31.5) or not contacts.has("stream_cells") or not contacts.has("disks"):return {"ok":false,"reason":"grid source contract"}
 var grass:=lowpass(grass_scan,.7142857);var soil:=lowpass(earth_scan,1./2.3)
 if grass.is_empty() or soil.is_empty():return {"ok":false,"reason":"degenerate exact source scan"}
 var hb:=PackedByteArray();var cb:=PackedByteArray();var color:=PackedByteArray()
 hb.resize(WIDTH*DEPTH*4);cb.resize(WIDTH*DEPTH*4);color.resize(WIDTH*DEPTH*4)
 var stats:Dictionary={"visible":0,"exterior":0,"underlap":0,"core":0,"outside":0,"road":0,"positive":0,"negative":0,"nonzero":0,"contact_zero":0,"boundary_zero":0,"old_control_mismatch":0,"old_color_mismatch":0,"exterior_min":INF,"exterior_max":-INF,"max_abs_displacement":0.}
 var best:Array=[]
 for z in range(DEPTH):
  for x in range(WIDTH):
   var p:Vector2=ORIGIN+Vector2(x,z)*SPACING;var i:int=(z*WIDTH+x)*4
   var inside:bool=closed(tile,p);var protect:bool=closed(protected,p);var hole:bool=not inside or core(protected,p)
   var road:bool=false;var road_dist:float=INF
   for r in ROADS:
    road=road or closed(r,p);road_dist=minf(road_dist,dist_rect(r,p))
   var green:float=green_at(old_control,p);var control:int=(2<<27)|(2<<22) if road else (1<<27)|(roundi(green)<<14)
   if hole:control|=4
   var oldp:Vector2=(p-OLD_ORIGIN)/OLD_SPACING;var aligned:bool=oldp.is_equal_approx(oldp.round())
   if aligned:
    var oldv:int=old_u32(old_control,roundi(oldp.x),roundi(oldp.y))
    # Coarse R5 points must exactly retain control classification, holes and blend weights.
    if control!=oldv: stats.old_control_mismatch+=1
   cb.encode_u32(i,control)
   var rgba:Color=color_at(old_rgba,p);color[i]=roundi(rgba.r*255);color[i+1]=roundi(rgba.g*255);color[i+2]=roundi(rgba.b*255);color[i+3]=roundi(rgba.a*255)
   if aligned:
    var oi:int=(roundi(oldp.y)*256+roundi(oldp.x))*4
    if color.slice(i,i+4)!=old_rgba.slice(oi,oi+4):stats.old_color_mismatch+=1
   var y:float=BASE
   if not inside:stats.outside+=1
   elif hole:stats.core+=1
   elif protect:
    stats.underlap+=1;stats.visible+=1
    # R5 underlap surface interpolated linearly: same 0 at boundary, -2mm at inner edge.
    y-=.002*clampf(edge_inside(protected,p)/.5,0.,1.)
   else:
    stats.exterior+=1;stats.visible+=1
    if road:stats.road+=1
    var edge:float=minf(minf(smoothstep(SPACING,TAPER,edge_inside(tile,p)),smoothstep(SPACING,TAPER,dist_rect(protected,p))),smoothstep(SPACING,TAPER,road_dist))
    var contact:float=contact_mask(p,contacts)
    if contact==0.:stats.contact_zero+=1
    if edge==0.:stats.boundary_zero+=1
    var gg:float=green/255.
    var signed:float=lerpf(norm_sample(soil,p/2.3),norm_sample(grass,p*.7142857),gg)
    var disp:float=LIMIT*signed*edge*contact
    y+=disp
    if absf(disp)>1e-5:
     stats.nonzero+=1;stats.positive+=int(disp>0.);stats.negative+=int(disp<0.)
     if edge>.999 and contact>.999 and absf(disp)>.003:best.append({"xz":[p.x,p.y],"height_m":y,"displacement_m":disp,"green":gg})
    stats.max_abs_displacement=maxf(stats.max_abs_displacement,absf(disp));stats.exterior_min=minf(stats.exterior_min,y);stats.exterior_max=maxf(stats.exterior_max,y)
   hb.encode_float(i,y)
 if stats.old_control_mismatch!=0 or stats.old_color_mismatch!=0 or stats.nonzero<100 or stats.positive==0 or stats.negative==0 or best.is_empty():return {"ok":false,"reason":"strict coarse R5 alignment or meaningful bounded relief failed","metrics":stats}
 best.sort_custom(func(a,b):return absf(a.displacement_m)>absf(b.displacement_m))
 return {"ok":true,"height":hb,"control":cb,"color":color,"metrics":stats,"candidate_ground_targets":best.slice(0,mini(400,best.size())),"grass_lowpass":{"size":grass.size,"q05":grass.q05,"q50":grass.q50,"q95":grass.q95},"earth_lowpass":{"size":soil.size,"q05":soil.q05,"q50":soil.q50,"q95":soil.q95}}
