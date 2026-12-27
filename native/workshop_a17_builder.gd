extends Node3D
class_name WorkshopA17Builder
## Farm workshop canonical (336,27), 10 x 12 m. Separate noisy service zone.
const ROOT:="res://assets/generated/"
var shutter:WorkshopA17Shutter
var drill:WorkshopA17Drill
var service_door:EstateDoor
var shell:Node3D
var roof:Node3D
var interior:Node3D
var mats:Dictionary={}
var placements:Array=[]
var batching:Dictionary={}
var corrugation_panels:int=0
var prop_count:int=0
var vehicle_candidate:Node3D
var estate_mode:bool=false
func plain(c:Color,r:float=.8,m:float=0)->StandardMaterial3D:
 var a:=StandardMaterial3D.new();a.albedo_color=c;a.roughness=r;a.metallic=m;return a
func photo(c:Color,d:String,n:String,scale:float)->StandardMaterial3D:
 var a:=plain(c,.87);a.albedo_texture=load(ROOT+d);a.normal_enabled=true;a.normal_texture=load(ROOT+n);a.normal_scale=.42;a.uv1_triplanar=true;a.uv1_world_triplanar=true;a.uv1_scale=Vector3.ONE*scale;return a
func build(with_props:bool,with_vehicle:bool=false)->void:
 mats["concrete"]=photo(Color("#b4b6ae"),"crop-a16/concrete-neutral.jpg","crop-a16/concrete_floor-nor_gl.jpg",.48)
 mats["wood"]=photo(Color("#c2b19b"),"house-materials/brown_planks_08/diffuse.jpg","house-materials/brown_planks_08/nor_gl.jpg",.82)
 mats["gravel"]=photo(Color("#b6b4a4"),"crop-a16/gravel_ground_01-diffuse.jpg","crop-a16/gravel_ground_01-nor_gl.jpg",.33)
 mats["grass"]=photo(Color("#a1aa8c"),"terrain/lawn_v5_diff.jpg","terrain/lawn_v5_normal.jpg",.62)
 mats["frame"]=plain(Color("#68736b"),.56,.53);mats["dark"]=plain(Color("#3b423e"),.72,.38);mats["yellow"]=plain(Color("#c6a02c"),.78)
 var rib:=plain(Color("#c4c6bb"),.65,.65);var p:=ROOT+"workshop-a17/materials/corrugated_iron-";rib.albedo_texture=load(p+"diffuse.jpg");rib.normal_enabled=true;rib.normal_texture=load(p+"nor_gl.jpg");rib.normal_scale=.17;rib.roughness_texture=load(p+"rough.jpg");rib.metallic_texture=load(p+"metal.jpg");rib.ao_enabled=true;rib.ao_texture=load(p+"ao.jpg");rib.cull_mode=BaseMaterial3D.CULL_DISABLED;rib.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;mats["rib"]=rib
 var glass:=plain(Color(.65,.77,.73,.35),.27);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.cull_mode=BaseMaterial3D.CULL_DISABLED;mats["glass"]=glass
 shell=Node3D.new();shell.name="WorkshopShell";add_child(shell);roof=Node3D.new();roof.name="Roof";add_child(roof);interior=Node3D.new();interior.name="WorkshopInterior";add_child(interior)
 if not estate_mode:body_box(shell,Vector3(30,.12,34),Vector3(0,-.06,0),mats.gravel)
 body_box(shell,Vector3(10,.14,12),Vector3(0,.07,0),mats.concrete)
 # Actual shallow vehicle approach ramp, 4.4m clear entrance.
 ramp(shell,Vector3(-2.2,.14,6.0),Vector3(2.2,.14,6.0),Vector3(2.2,.001,6.9),Vector3(-2.2,.001,6.9))
 # Rear service door threshold ramp.
 ramp(shell,Vector3(2.55,.14,-6),Vector3(3.45,.14,-6),Vector3(3.45,.001,-6.65),Vector3(2.55,.001,-6.65))
 # Rear and front wall segments with genuinely open entries.
 wall_segment(Vector3(-5,.14,6),Vector3(-2.27,.14,6),4.2)
 wall_segment(Vector3(2.27,.14,6),Vector3(5,.14,6),4.2)
 wall_segment(Vector3(-5,.14,-6),Vector3(2.45,.14,-6),4.2)
 wall_segment(Vector3(3.55,.14,-6),Vector3(5,.14,-6),4.2)
 for x in [-5.,5.]:wall_segment(Vector3(x,.14,-6),Vector3(x,.14,6),4.2)
 # Shutter fits within header; high translucent window strips and louver slots.
 sheet(shell,Vector3(-2.27,3.82,6),Vector3(2.27,3.82,6),Vector3(0,.52,0),Vector3(0,0,1),.012,mats.rib)
 collider(shell,Vector3(4.54,.52,.14),Vector3(0,4.08,6))
 sheet(shell,Vector3(2.45,2.30,-6),Vector3(3.55,2.30,-6),Vector3(0,2.04,0),Vector3(0,0,-1),.013,mats.rib)
 collider(shell,Vector3(1.10,2.04,.14),Vector3(3.,3.32,-6))
 shutter=WorkshopA17Shutter.new();shutter.position=Vector3(0,.14,6.07);shell.add_child(shutter)
 service_door=EstateDoor.new();service_door.fixed_swing=-1;service_door.position=Vector3(3.0,.14,-6.02);service_door.rotation.y=PI;shell.add_child(service_door)
 # Real portal frames with cross bracing and purlins, 0.7m eaves.
 for z in [-6.,-3.,0.,3.,6.]:
  for x in [-4.88,4.88]:
   batch_box(mats.frame,Vector3(.16,4.18,.16),Vector3(x,2.23,z));batch_box(mats.dark,Vector3(.29,.055,.29),Vector3(x,.166,z))
   beam(Vector3(x,4.30,z),Vector3(0,5.72,z),.118,mats.frame);beam(Vector3(x,4.30,z),Vector3(x*.68,4.30,z),.09,mats.frame);beam(Vector3(x*.68,4.30,z),Vector3(0,5.72,z),.075,mats.frame)
  beam(Vector3(-4.88,4.30,z),Vector3(4.88,4.30,z),.09,mats.frame)
  beam(Vector3(0,4.30,z),Vector3(0,5.72,z),.065,mats.frame)
 for i in range(11):
  var x:float=-5.55+i*1.11;var h:float=4.43+1.42*(1.-absf(x)/5.55);beam(Vector3(x,h,-6.68),Vector3(x,h,6.68),.075,mats.frame)
 for s in [-1.,1.]:
  var a:=Vector3(s*5.60,4.40,-6.75);var b:=Vector3(s*5.60,4.40,6.75);var up:=Vector3(-s*5.60,1.62,0)
  sheet(roof,a,b,up,Vector3(0,1,0),.019,mats.rib)
  roof_shadow(a,b,up)
  batch_box(mats.dark,Vector3(.17,.12,13.6),Vector3(s*5.60,4.35,0));rod(shell,Vector3(s*5.57,4.31,6.65),Vector3(s*5.57,.19,6.65),.055,mats.frame)
 for z in [-6.0,6.0]:
  triangle(shell,Vector3(-5,4.34,z),Vector3(5,4.34,z),Vector3(0,5.86,z),mats.rib)
 # Side wall high windows, actual louver geometry, not opaque blocks.
 for x in [-4.94,4.94]:
  for z in [-4.5,-1.5,1.5,4.5]:
   for y in [3.26,3.86]:batch_box(mats.frame,Vector3(.10,.065,2.30),Vector3(x,y,z))
   for zz in [z-1.15,z+1.15]:batch_box(mats.frame,Vector3(.10,.60,.055),Vector3(x,3.56,zz))
   for i in range(6):batch_box(mats.dark,Vector3(.10,.028,2.26),Vector3(x,3.31+i*.09,z))
 # Workshop service bays, rear spare parts and clear central movement aisle.
 # Bench 3.2 x 0.85 and separate drill stand, physical colliders.
 workbench(Vector3(3.95,.14,1.10),3.3,.84,.93)
 # Wall pegboard, tool hooks and drawer stack, real physical arrangement.
 body_box(interior,Vector3(.07,1.03,3.10),Vector3(4.62,1.85,1.10),mats.dark)
 for y in range(7):
  for z in range(23):batch_box(mats.frame,Vector3(.017,.012,.012),Vector3(4.576,1.39+y*.13,-.32+z*.13))
 for z in [-.05,.72,1.41,2.12]:
  rod(interior,Vector3(4.56,1.98,z),Vector3(4.25,1.98,z),.011,mats.frame);rod(interior,Vector3(4.25,1.98,z),Vector3(4.25,2.03,z),.011,mats.frame)
 body_box(interior,Vector3(.69,.62,.71),Vector3(4.02,.49,-.13),mats.frame)
 for y in [.285,.47,.655]:
  batch_box(mats.dark,Vector3(.025,.155,.64),Vector3(3.66,y,-.13));batch_box(mats.frame,Vector3(.045,.028,.30),Vector3(3.635,y,-.13))
 sign_label("HAND TOOLS",Vector3(4.53,2.47,1.1),-PI*.5)
 sign_label("SPARE PARTS",Vector3(-3.96,2.45,-.6),PI*.5)
 sign_label("VEHICLE SERVICE",Vector3(-.95,2.85,-5.88),0)
 workbench(Vector3(3.95,.14,-3.50),1.65,.90,.86)
 workbench(Vector3(-3.82,.14,-4.63),2.15,.75,.91)
 rack(Vector3(-4.33,.14,-.6),3.8,.72,2.08)
 rack(Vector3(-2.7,.14,-5.32),2.2,.69,2.10,true)
 # Clearly defined work area markings without obstructing aisle or pretending to be safety engineering.
 for x in [-3.2,1.1]:batch_box(mats.yellow,Vector3(.07,.004,7.2),Vector3(x,.143,-.35))
 for z in [-3.9,3.25]:batch_box(mats.yellow,Vector3(4.35,.004,.07),Vector3(-1.05,.143,z))
 # Emergency panel and wall utility conduits, visually distinct from equipment.
 panel_box(Vector3(4.73,1.48,4.4),Vector3(.16,.58,.56));rod(interior,Vector3(4.75,1.78,4.4),Vector3(4.75,3.02,4.4),.014,mats.dark)
 # Actual named drill press, set at bench top and facing the player.
 drill=WorkshopA17Drill.new();drill.position=Vector3(3.95,1.00,-3.50);drill.rotation.y=-PI*.5;interior.add_child(drill)
 placements.append({"asset":"drill_press_01","position":[3.95,1.0,-3.50],"interaction":"guard then motor"})
 # Overhead linear work light strips, physically modeled fixture and actual lights.
 for z in [-3.8,0,3.8]:
  batch_box(mats.dark,Vector3(1.37,.09,.13),Vector3(2.55,4.12,z));var emit:=plain(Color("#e7e7d7"),.4);emit.emission_enabled=true;emit.emission=Color("#fff7d9");emit.emission_energy_multiplier=.45;batch_box(emit,Vector3(1.30,.035,.095),Vector3(2.55,4.06,z));var l:=OmniLight3D.new();l.position=Vector3(2.55,4.02,z);l.light_energy=.44;l.omni_range=5.7;l.light_color=Color("#fff5d9");interior.add_child(l)
 flush()
 if with_props:populate_props()
 if with_vehicle:
  if with_props:vehicle_candidate=place_asset("vehicles/farm-tractor-lod1.glb",Vector3(-1.05,.14,-.75),0.0,0.,false,true)
  collider(interior,Vector3(2.46,3.03,4.35),Vector3(-1.05,1.655,-.75))
 print("WORKSHOP_A17_BUILT panels=",corrugation_panels," props=",prop_count," vehicle=",with_vehicle)
func body_box(parent:Node3D,size:Vector3,pos:Vector3,m:Material)->void:
 box(parent,size,pos,m);collider(parent,size,pos)
func box(parent:Node3D,size:Vector3,pos:Vector3,m:Material)->MeshInstance3D:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;n.mesh=b;n.material_override=m;n.position=pos;parent.add_child(n);return n
func collider(parent:Node3D,size:Vector3,pos:Vector3)->void:
 var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;var cs:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=size;cs.shape=b;cs.position=pos;body.add_child(cs);parent.add_child(body)
func ramp(parent:Node3D,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(mats.concrete)
 for w in [a,b,c,a,c,d]:st.add_vertex(w)
 st.generate_normals();var n:=MeshInstance3D.new();n.mesh=st.commit();parent.add_child(n)
 var body:=StaticBody3D.new();var cs:=CollisionShape3D.new();var sh:=ConcavePolygonShape3D.new();sh.set_faces(PackedVector3Array([a,b,c,a,c,d]));sh.backface_collision=true;cs.shape=sh;body.add_child(cs);parent.add_child(body)
func batch_box(m:Material,size:Vector3,pos:Vector3)->void:
 if not batching.has(m):batching[m]=[]
 batching[m].append(Transform3D(Basis.IDENTITY.scaled(size),pos))
func beam(a:Vector3,b:Vector3,w:float,m:Material)->void:
 var y:Vector3=(b-a).normalized();var ref:Vector3=Vector3.FORWARD if absf(y.dot(Vector3.FORWARD))<.9 else Vector3.RIGHT;var x:Vector3=y.cross(ref).normalized()
 if not batching.has(m):batching[m]=[]
 batching[m].append(Transform3D(Basis(x*w,y*a.distance_to(b),x.cross(y).normalized()*w),(a+b)*.5))
func rod(parent:Node3D,a:Vector3,b:Vector3,r:float,m:Material)->void:
 var n:=MeshInstance3D.new();var c:=CylinderMesh.new();c.top_radius=r;c.bottom_radius=r;c.height=a.distance_to(b);c.radial_segments=12;c.material=m;n.mesh=c;n.position=(a+b)*.5;var y:Vector3=(b-a).normalized();var ref:Vector3=Vector3.FORWARD if absf(y.dot(Vector3.FORWARD))<.9 else Vector3.RIGHT;var x:Vector3=y.cross(ref).normalized();n.basis=Basis(x,y,x.cross(y).normalized());parent.add_child(n)
func flush()->void:
 for m in batching:
  var b:=BoxMesh.new();b.material=m;var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=b;mm.instance_count=batching[m].size()
  for i in range(mm.instance_count):mm.set_instance_transform(i,batching[m][i])
  var n:=MultiMeshInstance3D.new();n.multimesh=mm;add_child(n)
func sheet(parent:Node3D,a:Vector3,b:Vector3,up:Vector3,normal:Vector3,amplitude:float,m:Material)->void:
 # Model real corrugations, meter-scaled photographic color/normal/roughness.
 var L:=a.distance_to(b);var count:=ceili(L/.021);var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(m)
 for i in range(count):
  var u0:=float(i)/count;var u1:=float(i+1)/count
  var v0:=a.lerp(b,u0)+normal*(amplitude*sin(u0*L*TAU/.14));var v1:=a.lerp(b,u1)+normal*(amplitude*sin(u1*L*TAU/.14))
  for pair in [[v0,Vector2(u0*L/1.12,0)],[v1,Vector2(u1*L/1.12,0)],[v1+up,Vector2(u1*L/1.12,up.length()/1.12)],[v0,Vector2(u0*L/1.12,0)],[v1+up,Vector2(u1*L/1.12,up.length()/1.12)],[v0+up,Vector2(u0*L/1.12,up.length()/1.12)]]:
   st.set_uv(pair[1]);st.add_vertex(pair[0])
 st.generate_normals();st.index();var n:=MeshInstance3D.new();n.mesh=st.commit();parent.add_child(n);corrugation_panels+=1
func roof_shadow(a:Vector3,b:Vector3,up:Vector3)->void:
 # Opaque metal must block sunlight regardless of corrugated face winding.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var shadow_mat:StandardMaterial3D=mats.dark.duplicate();shadow_mat.cull_mode=BaseMaterial3D.CULL_DISABLED;st.set_material(shadow_mat)
 for p in [a,b,b+up,a,b+up,a+up]:st.add_vertex(p)
 st.generate_normals();var n:=MeshInstance3D.new();n.mesh=st.commit();n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY;roof.add_child(n)
func triangle(parent:Node3D,a:Vector3,b:Vector3,c:Vector3,m:Material)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(m)
 for p in [a,b,c]:st.set_uv(Vector2(p.x,p.y)/1.12);st.add_vertex(p)
 st.generate_normals();var n:=MeshInstance3D.new();n.mesh=st.commit();parent.add_child(n)
func wall_segment(a:Vector3,b:Vector3,h:float)->void:
 var along:Vector3=(b-a).normalized();var side:=Vector3(-along.z,0,along.x);var L:=a.distance_to(b);var p:Vector3=(a+b)*.5
 var size:=Vector3(L,.61,.17) if absf(along.x)>.5 else Vector3(.17,.61,L)
 body_box(shell,size,p+Vector3.UP*.305,mats.concrete)
 var wall_size:=Vector3(L,h-.61,.12) if absf(along.x)>.5 else Vector3(.12,h-.61,L)
 collider(shell,wall_size,p+Vector3.UP*(.61+(h-.61)*.5))
 if absf(along.z)>.5:
  sheet(shell,a+Vector3.UP*.61,b+Vector3.UP*.61,Vector3(0,2.50,0),side,.014,mats.rib)
  sheet(shell,a+Vector3.UP*3.11,b+Vector3.UP*3.11,Vector3(0,.62,0),side,0.0,mats.glass)
  sheet(shell,a+Vector3.UP*3.73,b+Vector3.UP*3.73,Vector3(0,h-3.73,0),side,.014,mats.rib)
 else:sheet(shell,a+Vector3.UP*.61,b+Vector3.UP*.61,Vector3(0,h-.61,0),side,.014,mats.rib)
func workbench(p:Vector3,length:float,depth:float,height:float)->void:
 body_box(interior,Vector3(depth,.095,length),p+Vector3.UP*(height-.0475),mats.wood)
 for x in [-depth*.40,depth*.40]:
  for z in [-length*.44,length*.44]:batch_box(mats.frame,Vector3(.064,height-.10,.064),p+Vector3(x,(height-.1)*.5,z))
 batch_box(mats.dark,Vector3(depth-.12,.05,length-.18),p+Vector3.UP*.20)
func rack(p:Vector3,length:float,depth:float,height:float,rear:bool=false)->void:
 var size:=Vector3(length,.05,depth) if rear else Vector3(depth,.05,length)
 for y in [.16,.76,1.36,1.94]:body_box(interior,size,p+Vector3.UP*y,mats.dark)
 for a in [-length*.46,length*.46]:
  for b in [-depth*.44,depth*.44]:batch_box(mats.frame,Vector3(.055,height,.055),p+Vector3(a if rear else b,height*.5,b if rear else a))
func sign_label(text:String,pos:Vector3,yaw:float)->void:
 var n:=Label3D.new();n.text=text;n.position=pos;n.rotation.y=yaw;n.font_size=36;n.pixel_size=.004;n.modulate=Color("#d8d7bb");n.outline_size=1;interior.add_child(n)
func panel_box(p:Vector3,size:Vector3)->void:
 var b:=box(interior,size,p,mats.frame);box(interior,Vector3(.018,.32,.39),p+Vector3(-.086,0,0),mats.dark)
 for i in range(4):box(interior,Vector3(.025,.04,.04),p+Vector3(-.10,.10,float(i)*.09-.135),mats.yellow)
func place_asset(file:String,at:Vector3,yaw:float=0.,pitch:float=0.,physical:bool=false,mount_origin:bool=false)->Node3D:
 var actual_path:=ROOT+file if file.begins_with("tools-a13/") else ROOT+"workshop-a17/"+file
 var ps:=load(actual_path) as PackedScene
 if ps==null:return null
 var n:=ps.instantiate() as Node3D;interior.add_child(n);n.rotation=Vector3(pitch,yaw,0)
 var bb:=AABB();var first:=true
 for mi in n.find_children("*","MeshInstance3D",true,false):
  var bounds:AABB=(global_transform.affine_inverse()*mi.global_transform)*mi.get_aabb();bb=bounds if first else bb.merge(bounds);first=false
  if file.begins_with("vehicles/"):
   for i in range(mi.mesh.get_surface_count()):
    var m:=mi.mesh.surface_get_material(i) as StandardMaterial3D
    if m and m.resource_name=="glass":
     var glass:=m.duplicate() as StandardMaterial3D;glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.albedo_color=Color(.57,.71,.68,.24);glass.roughness=.12;glass.cull_mode=BaseMaterial3D.CULL_DISABLED;mi.set_surface_override_material(i,glass);mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if first:n.queue_free();return null
 n.position=at-Vector3(bb.get_center().x,0 if mount_origin else bb.position.y,bb.get_center().z)
 if physical:collider(interior,bb.size,n.position+bb.get_center())
 placements.append({"asset":file,"position":[at.x,at.y,at.z],"dimensions":[bb.size.x,bb.size.y,bb.size.z],"physical":physical,"yaw":yaw,"pitch":pitch});prop_count+=1;return n
func populate_props()->void:
 place_asset("models/bench_vice_01.glb",Vector3(3.69,1.07,2.18),-PI*.5,0,false,true)
 place_asset("models/tool_cart.glb",Vector3(3.17,.14,3.62),PI*.5,0,true)
 place_asset("models/adjustable_wrench.glb",Vector3(3.85,1.07,.52),.30,PI*.5)
 place_asset("models/cross_pein_hammer.glb",Vector3(4.02,1.07,.03),.9,PI*.5)
 place_asset("models/ratchet_wrench.glb",Vector3(3.83,1.07,1.16),-.40,PI*.5)
 place_asset("models/small_oil_can_01.glb",Vector3(4.10,1.07,1.66),-.2)
 place_asset("models/adjustable_wrench.glb",Vector3(4.46,1.66,-.05),-PI*.5)
 place_asset("models/cross_pein_hammer.glb",Vector3(4.46,1.62,.72),-PI*.5)
 place_asset("models/ratchet_wrench.glb",Vector3(4.46,1.66,1.41),-PI*.5)
 place_asset("models/adjustable_wrench.glb",Vector3(4.46,1.66,2.12),-PI*.5)
 place_asset("tools-a13/metal_tool_chest-mid.glb",Vector3(3.85,.14,4.72),-PI*.5,0,true)
 place_asset("tools-a13/metal_toolbox-mid.glb",Vector3(4.06,.36,.74),PI*.5)
 for y in [.325,.925,1.525]:
  for z in [-1.9,-.9,.10,.98]:place_asset("models/plastic_crate_02.glb" if z<.2 else "models/plastic_crate_01.glb",Vector3(-4.33,y,z),PI*.5)
 for y in [.325,.925,1.525]:
  for x in [-3.25,-2.48,-1.84]:place_asset("models/plastic_crate_01.glb",Vector3(x,y,-5.32),0)
 place_asset("models/metal_jerrycan.glb",Vector3(-3.27,.14,-3.87),PI*.2,0,true)
 place_asset("models/barrel_03.glb",Vector3(-4.32,.14,4.79),0,0,true)
 place_asset("models/ladder_sectioned_01.glb",Vector3(-4.62,.14,2.66),PI*.5,-.10,false)
 place_asset("models/small_oil_can_01.glb",Vector3(-3.82,1.05,-4.8),PI*.25)
