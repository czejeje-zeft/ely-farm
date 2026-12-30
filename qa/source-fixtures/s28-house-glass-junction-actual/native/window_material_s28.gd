extends RefCounted
## Stage-only glass/junction independent visual candidates. Source selector
## is S27R2 native exact runtime receipt. No new probes, collisions, layout.
const SkySHA="3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f"
const SkyTex={"photo_clear":"res://assets/generated/sky-a121r2/qwantani_noon_diffuse_repaired.hdr","photo_sparse":"res://assets/generated/sky-a121r2/kloofendal_48d_partly_cloudy_puresky.hdr","clear_panorama":"res://assets/generated/sky-a54/kloppenheim_03_puresky.hdr","cloudy_panorama":"res://assets/generated/sky-a54/overcast_soil_puresky.hdr"}
const SkyRaw={"clear_panorama":"f906a7334e5d57007fa5516bd141df2ada8fdc3d2ba0c8bdf445d64f1bbb010a","cloudy_panorama":"5414e1ac0c35e451d28595b2a2cba05e2ca301fdeb755b0a469408443093dafc","photo_clear":"83823110b04bd1b5c201400bd84a20cd0b77cb9964ffc72c83be40215b3b6009","photo_sparse":"5244534e9cf5b606f2ff513aa00ddb161b0a4826ffd88a0d3bd03ac29247d198"}
const SkyMap={"s28_photo_clear":"photo_clear","s28_photo_sparse":"photo_sparse","s28_medium_photo":"clear_panorama","s28_cloudy":"cloudy_panorama","s28_cloud":"cloud_mix","s28_daylight":"daylight","s28_twilight":"twilight","s28_rain":"rain_amount","s28_irradiance":"sky_irradiance_ratio","s28_solar_anchor":"solar_anchor_u","s28_drift":"cloud_drift_u","s28_solar_direction":"solar_direction","s28_disk_visibility":"solar_disk_visibility"}
const GlassShader=preload("res://window_glass_s28.gdshader")
const JunctionShader=preload("res://window_junction_s28.gdshader")
var sky:ShaderMaterial
var rows:Array=[]
var glass:ShaderMaterial
var contact:ShaderMaterial
var overlays:Array[MeshInstance3D]=[]
var active_glass:bool=false
var active_junction:bool=false
var ready:bool=false
var original_tint:Color
var original_priority:int
var source_sky:Dictionary={}
func bind_sky(s:ShaderMaterial)->bool:
 if not is_instance_valid(s) or s.shader.code.sha256_text()!=SkySHA:return false
 sky=s;source_sky={}
 for k in SkyTex:
  var t:Texture2D=sky.get_shader_parameter(k) as Texture2D
  if not t or t.resource_path!=SkyTex[k] or FileAccess.get_sha256(t.resource_path)!=SkyRaw[k] or t.get_width()!=2048 or t.get_height()!=1024:return false
  source_sky[k]={"path":t.resource_path,"sha256":SkyRaw[k],"resolution":[t.get_width(),t.get_height()],"instance_id":t.get_instance_id()}
 return true
func sync_sky()->bool:
 if not is_instance_valid(glass) or not is_instance_valid(sky) or sky.shader.code.sha256_text()!=SkySHA:return false
 for key in SkyMap:
  var v:Variant=sky.get_shader_parameter(SkyMap[key])
  if v==null:return false
  glass.set_shader_parameter(key,v)
 return true
func quad(st:SurfaceTool,p0:Vector3,p1:Vector3,p2:Vector3,p3:Vector3)->void:
 # UV x 0 at trim contact; 1 at exterior plaster facade depth.
 for i in [0,1,2,0,2,3]:
  st.set_uv([Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(1,0)][i])
  st.add_vertex([p0,p1,p2,p3][i])
static func junction_extent(pane_size:Vector3)->Dictionary:
 # Exact original house_a15 window_frame: pane=(width-.07,height-.07,.028),
 # jamb trim thickness .10, source wall .20 per R4 court-facing line.
 var x:float=(pane_size.x+.07)*.5
 var y:float=(pane_size.y+.07)*.5
 return {"half_width":x,"half_height":y,"trim_face":.050,"wall_face":.100,"reveal_offset":.00035,"contact_fade":.035}
func add_contact(pane:MeshInstance3D)->MeshInstance3D:
 var e:=junction_extent((pane.mesh as BoxMesh).size)
 var x:float=e.half_width-.00035;var y:float=e.half_height-.00035
 # Window's source center is pane MeshInstance3D origin; extend 50mm
 # across the existing reveal only; offset .35mm toward the void to
 # avoid coplanar z-fighting. No new collision, cast shadow or trim face.
 var z0:float=e.trim_face;var z1:float=e.wall_face
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 quad(st,Vector3(-x,-y,z0),Vector3(-x,y,z0),Vector3(-x,y,z1),Vector3(-x,-y,z1))
 quad(st,Vector3(x,y,z0),Vector3(x,-y,z0),Vector3(x,-y,z1),Vector3(x,y,z1))
 quad(st,Vector3(-x,y,z0),Vector3(x,y,z0),Vector3(x,y,z1),Vector3(-x,y,z1))
 quad(st,Vector3(x,-y,z0),Vector3(-x,-y,z0),Vector3(-x,-y,z1),Vector3(x,-y,z1))
 st.generate_normals()
 var n:=MeshInstance3D.new();n.name="S28ExactRevealContactOnly";n.mesh=st.commit();n.material_override=contact
 n.layers=pane.layers;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.set_meta("s28_review_overlay",true);n.hide();pane.add_child(n)
 return n
func install(panes:Array,source_glass:StandardMaterial3D,s:ShaderMaterial)->bool:
 if ready or panes.size()!=2 or not bind_sky(s):return false
 if not GlassShader.code.contains("render_mode unshaded, cull_back, blend_mix, shadows_disabled;") or GlassShader.code.contains("cull_disabled"):return false
 if not source_glass.albedo_color.is_equal_approx(Color(.38,.48,.46,.14)) or not is_equal_approx(source_glass.roughness,.065) or source_glass.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA:return false
 original_tint=source_glass.albedo_color;original_priority=source_glass.render_priority
 glass=ShaderMaterial.new();glass.shader=GlassShader;glass.set_shader_parameter("source_tint",original_tint);glass.render_priority=original_priority
 contact=ShaderMaterial.new();contact.shader=JunctionShader;contact.render_priority=original_priority
 for row in panes:
  var n:MeshInstance3D=row.node
  if not n.mesh is BoxMesh or row.node.get_active_material(0)!=source_glass or not row.collider.shape is BoxShape3D:return false
  rows.append({"node":n,"source_override":n.material_override,"source_material":source_glass,"mesh":n.mesh,"transform":n.global_transform,"body":row.body,"body_transform":row.body.global_transform,"collider":row.collider,"shape":row.collider.shape,"shape_transform":row.collider.global_transform,"size":row.collider.shape.size,"disabled":row.collider.disabled,"layers":n.layers})
  var ov:=add_contact(n);overlays.append(ov);rows[-1]["overlay_mesh"]=ov.mesh;rows[-1]["overlay_aabb"]=ov.mesh.get_aabb()
 if not sync_sky():return false
 ready=true;return verify()
func verify()->bool:
 if not ready or not is_instance_valid(glass) or not is_instance_valid(contact) or glass.shader!=GlassShader or contact.shader!=JunctionShader or glass.render_priority!=original_priority or glass.get_shader_parameter("source_tint")!=original_tint:return false
 if rows.size()!=2 or overlays.size()!=2 or sky.shader.code.sha256_text()!=SkySHA:return false
 for key in SkyTex:
  var t:Texture2D=sky.get_shader_parameter(key) as Texture2D
  if not t or t.get_instance_id()!=source_sky[key].instance_id or t.resource_path!=source_sky[key].path:return false
 for k in SkyMap:
  if glass.get_shader_parameter(k)!=sky.get_shader_parameter(SkyMap[k]):return false
 for i in range(2):
  var r:Dictionary=rows[i];var n:MeshInstance3D=r.node;var o:MeshInstance3D=overlays[i]
  if not is_instance_valid(n) or not is_instance_valid(o) or n.mesh!=r.mesh or not n.global_transform.is_equal_approx(r.transform) or n.layers!=r.layers or n.material_override!=(glass if active_glass else r.source_override):return false
  if r.source_material.albedo_color!=original_tint or not r.body.global_transform.is_equal_approx(r.body_transform) or not r.collider.global_transform.is_equal_approx(r.shape_transform) or r.collider.shape!=r.shape or r.collider.shape.size!=r.size or r.collider.disabled!=r.disabled:return false
  if o.get_parent()!=n or o.visible!=active_junction or o.layers!=n.layers or o.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or o.find_children("*","CollisionShape3D",true,false).size()!=0 or o.mesh!=r.overlay_mesh or o.mesh.get_aabb()!=r.overlay_aabb or o.material_override!=contact or not o.transform.is_equal_approx(Transform3D.IDENTITY):return false
  var a:Array=o.mesh.surface_get_arrays(0)
  if a[Mesh.ARRAY_VERTEX].size()!=24:return false
 return true
func set_variant(use_glass:bool,use_junction:bool)->bool:
 if use_glass and use_junction:return false # force causal isolation
 if not verify() or not sync_sky():return false
 for i in range(2):
  rows[i].node.material_override=glass if use_glass else rows[i].source_override
  overlays[i].visible=use_junction
 active_glass=use_glass;active_junction=use_junction
 return verify()
func receipt()->Dictionary:
 return {"source_live_sky_shader_sha":SkySHA,"source_sky":source_sky,"source_tint":original_tint.to_html(),"only_two_panes":rows.size()==2,"no_new_probe":true,"no_screen_copy":true,"single_visible_box_face":true,"sky_only_not_scene_reflection":true,"junction_triangles":16,"geometry_added_only_visual_reveal":true,"new_colliders":0,"glass_active":active_glass,"junction_active":active_junction,"roles_verified":verify(),"visual_acceptance":false}
