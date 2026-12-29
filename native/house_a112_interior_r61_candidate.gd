extends "res://house_a112_interior_r6_candidate.gd"
## R6.1 exact correction based on actual R6 measured tiny standing tools.
func source_contact_r6(path:String,support:String,offset:Vector2,cap:Vector3,angle:float=0.,support_height:float=INF)->Dictionary:
 if not ("adjustable_wrench" in path or "cross_pein_hammer" in path):return super.source_contact_r6(path,support,offset,cap,angle,support_height)
 var b:AABB=anchor_a100(support).aabb;var c:=b.get_center();var row:=source_row_a100(support);var n:=Node3D.new();n.name="R61 horizontal source tool "+path.get_file().get_basename();n.set_meta("room_id",row.room);interior.add_child(n);var src:=load(BASE+path) as PackedScene;assert(src);n.add_child(src.instantiate())
 # Actual R6 source measured long dimension Y (.254/.300m); lay it onto
 # bench X and retain true object size instead of crushing height scale.
 n.basis=Basis(Vector3.BACK,PI*.5)*Basis(Vector3.UP,angle)
 var raw:=visible_bounds_r5(n);assert(raw.size.x>.20 and raw.size.x>raw.size.y*3.)
 var f:=minf(cap.x/raw.size.x,minf(cap.y/raw.size.y,cap.z/raw.size.z));assert(f>.55 and f<1.3,"real hand tool scale")
 n.basis=n.basis.scaled(Vector3.ONE*f);var a:=visible_bounds_r5(n);var y:float=b.end.y
 n.position+=Vector3(c.x+offset.x-a.get_center().x,y+.002-a.position.y,c.z+offset.y-a.get_center().z);a=visible_bounds_r5(n)
 assert(a.position.x>b.position.x+.005 and a.end.x<b.end.x-.005 and a.position.z>b.position.z+.005 and a.end.z<b.end.z-.005 and absf(a.position.y-y-.002)<.001 and a.size.x>.19 and a.size.y<.08)
 var proof={"source":path,"support":support,"bounds":a,"support_y":y,"contact_m":a.position.y-y,"scale":f,"actual_horizontal_tool":true,"no_new_collision":true};r6_source_contacts.append(proof);return proof
