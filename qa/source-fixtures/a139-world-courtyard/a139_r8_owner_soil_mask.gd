extends RefCounted
## Local true-soil mask. Exact source stream/lawn/root/stone/path constraints.
const ORIGIN:=Vector2(-88.,-76.)
const EXTENT:=Vector2(12.,4.)
const STEP:float=.0625
const WIDTH:int=192
const HEIGHT:int=64
const PAD:float=.80 # >= base .5m cell diagonal + mask texel diagonal, continuous contact protection.
const TILE:=Rect2(-92,-109,38,50)
const A57:=Rect2(-88,-107,31,31.5)
const ROADS:Array[Rect2]=[Rect2(-195.,-5.,390.,6.),Rect2(-65.,-65.,5.,60.),Rect2(140.,-70.,6.,65.)]
func rect_distance(r:Rect2,p:Vector2)->float:return Vector2(maxf(maxf(r.position.x-p.x,p.x-r.end.x),0.),maxf(maxf(r.position.y-p.y,p.y-r.end.y),0.)).length()
func edge(r:Rect2,p:Vector2)->float:return minf(minf(p.x-r.position.x,r.end.x-p.x),minf(p.y-r.position.y,r.end.y-p.y))
func old_control(b:PackedByteArray,x:int,z:int)->int:return b.decode_u32((clampi(z,0,255)*256+clampi(x,0,255))*4)
func blend(b:PackedByteArray,x:int,z:int)->float:
 var v:int=old_control(b,x,z)
 return float((v>>14)&255)/255. if ((v>>27)&31)==1 and (v&4)==0 else 1.
func green(b:PackedByteArray,p:Vector2)->float:
 var q:Vector2=(p+Vector2(128.,128.))/.5;var x:int=floori(q.x);var z:int=floori(q.y);var fx:float=q.x-x;var fz:float=q.y-z
 return lerpf(lerpf(blend(b,x,z),blend(b,x+1,z),fx),lerpf(blend(b,x,z+1),blend(b,x+1,z+1),fx),fz)
func clearance(p:Vector2,stream:Dictionary,disks:Array)->float:
 var d:float=minf(edge(TILE,p),rect_distance(A57,p))
 for r in ROADS:d=minf(d,rect_distance(r,p))
 var c:=Vector2i(floori(p.x/.5),floori(p.y/.5))
 for dz in range(-4,5):
  for dx in range(-4,5):
   var q:=c+Vector2i(dx,dz)
   if stream.has(q):d=minf(d,p.distance_to((Vector2(q)+Vector2(.5,.5))*.5)-.355)
 for row in disks:d=minf(d,p.distance_to(Vector2(row.xz[0],row.xz[1]))-float(row.radius_m))
 return d
func build(control:PackedByteArray,contacts:Dictionary)->Dictionary:
 if control.size()!=256*256*4 or contacts.get("eligible_stream_count",0)!=2046 or contacts.get("lawn_sites_exact",0)!=1677 or contacts.get("dynamic_tree_root_count",0)!=8 or contacts.get("stone_contact_count",0)!=19 or contacts.contact_disks.size()!=142:return {"ok":false,"reason":"exact R6 real source contact receipt counts required"}
 # R5 packed controls have scale bits zero (native DECODE_SCALE=0.5), angle zero,
 # base earth ID1 with optional grass ID0; preserve packed bytes entirely.
 for i in range(0,control.size(),4):
  var cv:int=control.decode_u32(i)
  if ((cv>>7)&7)!=0 or ((cv>>10)&15)!=0:return {"ok":false,"reason":"unexpected original control UV scale/rotation bits"}
 var stream:Dictionary={};for r in contacts.eligible_stream_cells:stream[Vector2i(int(r[0]),int(r[1]))]=true
 var data:=PackedByteArray();data.resize(WIDTH*HEIGHT)
 var n:int=0;var gt10:int=0;var gt50:int=0;var forbidden:int=0;var peak:int=0;var sum:float=0.
 for z in range(HEIGHT):
  for x in range(WIDTH):
   var p:=ORIGIN+(Vector2(x,z)+Vector2(.5,.5))*STEP
   var dist:float=clearance(p,stream,contacts.contact_disks)
   var g:float=green(control,p)
   var edge_gate:float=smoothstep(.05,.5,edge(Rect2(ORIGIN,EXTENT),p))
   var value:int=roundi(255.*smoothstep(PAD,PAD+.3,dist)*(1.-smoothstep(.02,.15,g))*edge_gate)
   data[z*WIDTH+x]=value;n+=int(value>0);gt10+=int(value>25);gt50+=int(value>127);peak=maxi(peak,value);sum+=value/255.
   if (dist<=PAD or g>=.15) and value!=0:forbidden+=1
 if n<300 or gt50<50 or peak<128 or forbidden!=0:return {"ok":false,"reason":"meaningful earth-only mask / protected zero gate","nonzero":n,"peak":peak,"forbidden":forbidden}
 return {"ok":true,"mask":Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_L8,data),"bytes":data,"metrics":{"nonzero_texels":n,"over10pct_texels":gt10,"over50pct_texels":gt50,"peak":float(peak)/255.,"over10pct_area_m2":gt10*STEP*STEP,"over50pct_area_m2":gt50*STEP*STEP,"mean_gate":sum/(WIDTH*HEIGHT),"forbidden_nonzero":forbidden,"contact_padding_m":PAD,"soil_control_grass_cutoff":.15,"origin":[ORIGIN.x,ORIGIN.y],"extent":[EXTENT.x,EXTENT.y],"texel_spacing_m":STEP}}
