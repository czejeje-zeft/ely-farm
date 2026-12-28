extends "res://house_a100_interior_builder.gd"
## R3 measured interior geometry only. R2 layout, physical collisions, exterior
## A55, and station source anchors stay intact. No duplicate legacy shelf assets.
var book_contacts:Array[Dictionary]=[]
var wet_detail_count:int=0

func populate_shelves_r3()->void:
 var shelf:=interior.get_node("library-bookcase") as Node3D
 var row:=source_row_a100("library-bookcase")
 var boards:Array[MeshInstance3D]=[]
 for n in shelf.get_children():
  if not n is MeshInstance3D:continue
  var mi:=n as MeshInstance3D
  var b:AABB=mi.transform*mi.get_aabb()
  if b.size.y<.041 and b.size.z>float(row.d)*.95:boards.append(mi)
 boards.sort_custom(func(a,b):return a.position.y<b.position.y)
 assert(boards.size()==6,"actual six physical shelf boards")
 var colors:Array[Color]=[Color("#304d48"),Color("#574b3b"),Color("#9a754c"),Color("#8b9183"),Color("#a8a193"),Color("#26343d"),Color("#8c5946")]
 for i in range(colors.size()):mats["book_r3_"+str(i)]=plain(colors[i],.78)
 mats["paper_r3"]=plain(Color("#c5beaa"),.91)
 mats["spine_band_r3"]=plain(Color("#ac9772"),.71,.12)
 var rng:=RandomNumberGenerator.new();rng.seed=25073
 for level in range(5):
  var board:AABB=boards[level].transform*boards[level].get_aabb()
  var above:AABB=boards[level+1].transform*boards[level+1].get_aabb()
  var top:float=board.end.y;var clearance:float=above.position.y-top
  var cursor:float=board.position.z+.065
  while cursor<board.end.z-.11:
   var ww:float=rng.randf_range(.025,.058);var hh:float=minf(clearance-.032,rng.randf_range(.21,.32));var dd:float=rng.randf_range(.19,.29)
   if hh<.14:break
   if cursor+ww>board.end.z-.065:break
   var xx:float=board.position.x+.037+dd*.5;var zz:float=cursor+ww*.5
   var cover:String="book_r3_"+str(rng.randi_range(0,colors.size()-1))
   var book:=Node3D.new();book.name="Book_%d_%d"%[level,book_contacts.size()];book.position=Vector3(xx,top,zz);book.set_meta("room_id","library");shelf.add_child(book)
   var mesh:=cub(book,dd,hh,ww,0,hh*.5,0,cover,.0015)
   cub(book,dd-.018,hh-.009,ww-.005,.006,hh*.5,0,"paper_r3",.001)
   cub(book,.018,hh,ww,-dd*.5+.008,hh*.5,0,cover,.002)
   if rng.randf()<.42:
    cub(book,.002,.004,ww*.88,-dd*.5-.001,hh*.77,0,"spine_band_r3",0.)
    cub(book,.002,.008,ww*.88,-dd*.5-.001,hh*.15,0,"spine_band_r3",0.)
   var actual:AABB=book.transform*mesh.transform*mesh.get_aabb()
   assert(absf(actual.position.y-top)<.003 and actual.end.y<above.position.y and actual.position.z>=board.position.z and actual.end.z<=board.end.z)
   book_contacts.append({"level":level,"bottom":actual.position.y,"shelf_top":top,"height":hh,"width":ww})
   cursor+=ww+rng.randf_range(.004,.012)
   if rng.randf()<.10:cursor+=rng.randf_range(.045,.098)
 assert(book_contacts.size()>45)
 # Merge the visible book geometry by material after proving each individual
 # local source contact. One room-local static mesh per material, no 500-node
 # draw-call penalty and no cross-room visibility merging.
 var groups:Dictionary={}
 var old_books:Array[Node]=[]
 for child in shelf.get_children():
  if not str(child.name).begins_with("Book_"):continue
  old_books.append(child)
  for mi in child.get_children():
   var m:=mi as MeshInstance3D;var mat:Material=m.mesh.surface_get_material(0);var key:int=mat.get_instance_id()
   if not groups.has(key):
    var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(mat);groups[key]=st
   groups[key].append_from(m.mesh,0,child.transform*m.transform)
 for key in groups:
  var n:=MeshInstance3D.new();n.name="BoundBooksMaterial_"+str(key);n.mesh=groups[key].commit();n.set_meta("room_id","library");shelf.add_child(n)
 for old in old_books:old.free()

func disc_r3(root:Node3D,radius:float,height:float,pos:Vector3,mat:Material,zscale:float=1.)->MeshInstance3D:
 var m:=CylinderMesh.new();m.top_radius=radius;m.bottom_radius=radius;m.height=height;m.radial_segments=40;m.material=mat
 var n:=MeshInstance3D.new();n.mesh=m;n.position=pos;n.scale.z=zscale;root.add_child(n);return n

func custom_furniture(root:Node3D,kind:String,w:float,d:float,h:float,r:Dictionary)->void:
 super.custom_furniture(root,kind,w,d,h,r)
 if kind=="sink":
  # The inherited basin rings end at radius .15 and y .025 with no cap.
  # Solid brushed-steel bowl bottom (inside the counter aperture, above body).
  var steel:StandardMaterial3D=mats.steel.duplicate();steel.cull_mode=BaseMaterial3D.CULL_DISABLED
  for n in root.get_children():
   if n is MeshInstance3D and n.material_override==mats.steel:n.material_override=steel
  var bottom:=disc_r3(root,.154,.009,Vector3(0,.024,0),steel,1.45);bottom.name="Sealed basin bottom"
  disc_r3(root,.041,.005,Vector3(0,.032,0),mats.dark)
  disc_r3(root,.035,.004,Vector3(0,.035,0),steel)
  for i in range(8):
   var a:float=TAU*float(i)/8.
   disc_r3(root,.003,.002,Vector3(cos(a)*.022,.038,sin(a)*.022),mats.dark)
  wet_detail_count+=1
 elif kind=="vanity" or kind=="utility sink":
  var radius:float=minf(w,d)*.22;disc_r3(root,radius,.007,Vector3(0,.796,0),mats.ceramic)
  disc_r3(root,.021,.004,Vector3(0,.803,0),mats.steel)
 elif kind=="shower":
  # Preserve exact existing glass collision/opening and valve approach.
  var x:float=w*.38;var z:float=-d*.40
  cub(root,.17,.09,.04,x,1.15,z+.018,"steel",.012)
  for side in [-1.,1.]:
   var dial:=disc_r3(root,.033,.026,Vector3(x+side*.044,1.15,z+.05),mats.steel);dial.rotation.x=PI*.5
   cub(root,.012,.025,.016,x+side*.044,1.175,z+.069,"dark",.003)
  cub(root,.215,.024,.213,x,2.056,0,"dark",.009)
  for ix in range(6):
   for iz in range(6):disc_r3(root,.003,.002,Vector3(x-.079+float(ix)*.0316,2.041,-.079+float(iz)*.0316),mats.steel)
  cub(root,.18,.009,.13,0,.059,-d*.17,"steel",.004)
  for i in range(6):cub(root,.13,.003,.007,0,.065,-d*.17-.046+float(i)*.018,"dark",.001)
  # Raised channel only along the installed glass, not across access opening.
  cub(root,w*.54,.030,.042,-w*.23,.067,d*.46,"metal",.003)
  cub(root,.042,.03,d*.45,-w*.48,.067,0,"metal",.003)
  wet_detail_count+=1
 elif kind=="oven":
  # Actual source dimensions preserved; inset enamel control plates and vent
  # slots indicate a real separate two-deck bakery appliance.
  for y in [.42,.97]:
   cub(root,w*.88,.064,.012,0,y+.24,d*.56,"dark",.004)
   cub(root,w*.22,.033,.008,-w*.27,y+.24,d*.57,"screen",.002)
   for j in range(9):cub(root,w*.062,.009,.009,-w*.30+float(j)*w*.075,y-.26,d*.515,"dark",.001)
  for x in [-w*.38,w*.38]:
   for z in [-d*.37,d*.37]:cub(root,.066,.045,.066,x,.022,z,"dark",.006)
 elif kind in ["pastry bench","electronics bench","printer bench"]:
  # Bracing below the actual work surface, kept within existing footprint.
  for z in [-d*.39,d*.39]:cub(root,w*.86,.045,.035,0,.17,z,"metal",.005)
  for x in [-w*.44,w*.44]:cub(root,.035,.045,d*.78,x,.17,0,"metal",.005)

func decorate()->void:
 # Material composition: stone plinths/columns, timber accent planes around
 # courtyard entry, not an unbroken grimy plaster bunker.
 for x in [.14,6.86]:
  visual_box(shell,Vector3(.30,2.84,.25),at(x,9.1,1.54),mats["stoneface"],.012)
 for x in [2.77,3.95]:
  visual_box(shell,Vector3(.19,2.82,.15),at(x,9.1,1.53),mats["timber"],.008)
 for z in [9.15,13.05,14.58,17.90]:
  visual_box(shell,Vector3(.22,2.82,.22),at(6.90,z,1.53),mats["stoneface"],.009)
 # Warm timber slat sections sit outside the clear glazing.
 for i in range(9):
  var z:float=3.87+float(i)*.12
  visual_box(shell,Vector3(.075,2.8,.055),at(-.16,z,1.52),mats["timber"],.004)
 for i in range(10):
  var z:float=12.0+float(i)*.115
  visual_box(shell,Vector3(.075,2.8,.045),at(6.85,z,1.52),mats["timber"],.004)
 # Preserve A23 actual exterior masonry models, not a new facade.
 var masonry:=MasonryA23.new();var high:bool="--courtyard-detail" in OS.get_cmdline_user_args()
 var front:=masonry.column(.30,.25,2.84,high);var small:=masonry.column(.22,.22,2.82,high)
 for x in [.14,6.86]:
  var n:=MeshInstance3D.new();n.mesh=front;n.position=at(x,9.1,1.54);shell.add_child(n)
 for z in [9.15,13.05,14.58,17.90]:
  var n:=MeshInstance3D.new();n.mesh=small;n.position=at(6.90,z,1.53);shell.add_child(n)
 # Soft furnishings/functional accessories positioned using source furniture rows.
 visual_box(interior,Vector3(2.65,.016,2.60),at(1.70,6.82,floor_y+.024),mats.linen,.006)
 for w in plan.walls:
  for o in w.openings:
   if str(o.id) in ["master-north","bed2-north","bed3-north"]:
    curtain(float(o.start)+.12,.16,2.20,.32);curtain(float(o.end)-.12,.16,2.20,.32)
 populate_shelves_r3()
 prop("desk_lamp_arm_01",at(13.85,.65,.88),Vector3(.45,.62,.45),0,false)
 for id in ["master-bed","bed2-bed","bed3-bed"]:
  var b:Dictionary=source_row_a100(id);var c:=at(float(b.x)-float(b.w)*.27,float(b.z)-float(b.d)*.38,floor_y+1.02)
  visual_box(interior,Vector3(.19,.05,.12),c,mats.timber,.008);pipe(interior,c,c+Vector3.UP*.16,.015,mats.metal)
  var shade:=CylinderMesh.new();shade.top_radius=.07;shade.bottom_radius=.10;shade.height=.12;shade.material=mats.fabric;var lamp:=MeshInstance3D.new();lamp.mesh=shade;lamp.position=c+Vector3.UP*.19;interior.add_child(lamp)
 # Pendants align with actual new table and worktop, original source models.
 prop("modern_ceiling_lamp_01",at(5.90,6.95,2.05),Vector3(.45,.80,.45),0,false)
 prop("modern_ceiling_lamp_01",at(8.20,11.15,2.05),Vector3(.45,.80,.45),0,false)
 # Warm material composition, actual small plant specimens out of walkways.
 for p in [[.32,8.47],[10.45,8.48],[14.42,3.45]]:
  var n:=Node3D.new();n.position=at(p[0],p[1],floor_y+.02);interior.add_child(n);bowl(n,[[.12,0],[.15,.04],[.18,.34],[.18,.36],[.16,.36],[.15,.32]],1.0,mats.planter)
  var scene:=load(BASE+"plant-a12/calathea_orbifolia_01_c-mid.glb") as PackedScene;var plant:=scene.instantiate() as Node3D;n.add_child(plant);plant.position.y=.35;plant.scale=Vector3.ONE*.70
 # Real stove hood aligned over canonical stove, visual only above reach.
 var stove:=source_row_a100("kitchen-stove");var hx:float=stove.x;var hz:float=stove.z
 visual_box(interior,Vector3(.78,.12,.46),at(hx,hz+.10,2.08),mats.steel,.012);visual_box(interior,Vector3(.31,.63,.23),at(hx,hz+.24,2.46),mats.steel,.008)
 for i in range(9):visual_box(interior,Vector3(.053,.012,.22),at(hx-.24+.06*float(i),hz+.02,2.012),mats.dark,.002)


func lighting()->void:
 for r in plan["rooms"]:
  if r["category"]=="circulation":continue
  var best:Array=r["rects"][0]
  for rect in r["rects"]:
   if rect[2]*rect[3]>best[2]*best[3]:best=rect
  var light:=OmniLight3D.new();light.position=at(best[0]+best[2]*.5,best[1]+best[3]*.5,2.48)
  light.light_color=Color("#fff1d9");light.light_energy=.42 if r["category"] in ["food","work"] else .34
  light.omni_range=5.5;light.shadow_enabled=false;interior.add_child(light)
  visual_box(interior,Vector3(.25,.07,.25),light.position+Vector3.UP*.22,mats["light"],.025)
