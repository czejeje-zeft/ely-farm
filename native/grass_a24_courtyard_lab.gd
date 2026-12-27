extends "res://courtyard_a23_lab.gd"
# Integrate only the independently reviewed A24 grass in a copy of the measured A23 courtyard.
var grass_field:GrassA24Field
var field_reports:Dictionary={}
var last_report_key:String=""
func _ready()->void:
 super._ready()
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/grass-a24/courtyard-"+("detail" if high else "eco"));DirAccess.make_dir_recursive_absolute(out)
func lawn()->void:
 grass_field=GrassA24Field.new();grass_field.position=house.at(4.0,10.5,0.002);garden.add_child(grass_field)
 grass_field.build(34.,32.,high,func(p:Vector3)->bool:
  var wp:Vector3=grass_field.global_position+p;var site:=Vector2(wp.x+7.5,wp.z+9.0)
  return grass_allowed(site) and bed_mask(site)<.70)
 grass_count=grass_field.sites.size()
 # Actual small solid-lawn clumps in open slate joints, not geometry on top of slabs.
 for v in range(2):
  var mesh:=grass_field.tile_mesh(v,2);var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=mesh;mm.instance_count=18
  for i in range(18):
   var z:float=12.18+(float(i)+.5)*.69;var x:float=path_x(z)+(-.25 if v==0 else .25)
   mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,float(i)*1.7).scaled(Vector3(.24,.55,.24)),house.at(x,z,.002)));mm.set_instance_color(i,Color.WHITE)
  var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;garden.add_child(n)
func grass_allowed(p:Vector2)->bool:
 if p.x>=-.42 and p.x<=15.42 and p.y>=-.42 and p.y<=9.45:return false
 if p.x>=6.5 and p.x<=15.42 and p.y>=9 and p.y<=18.5:return false
 if p.x>=-.25 and p.x<=7.2 and p.y>=8.85 and p.y<=11.5:return false
 if p.x>=6.3 and p.x<=9.65 and p.y>=13.1 and p.y<=14.5:return false
 if p.y>=11.0 and p.y<=25.5 and absf(p.x-path_x(p.y))<.72:return false
 return true
func _process(_dt:float)->void:
 if not is_instance_valid(grass_field) or not is_instance_valid(camera) or not camera.current:return
 var p:=camera.position;var k:="%0.1f,%0.1f,%0.1f"%[p.x,p.y,p.z]
 if k==last_report_key:return
 last_report_key=k;grass_field.update_lod(true);field_reports[k]=grass_field.metrics()
 var f:=FileAccess.open(out.path_join("field-metrics.json"),FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(field_reports,"\t"));f.close()
