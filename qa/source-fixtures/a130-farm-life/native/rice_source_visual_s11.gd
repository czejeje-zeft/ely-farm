extends Node3D
class_name RiceSourceVisualS11
## Six actual approved source point representations, not full-field density.
## Standalone candidate GLBs. No collision on rice target; cutter tile authority
## independent of mesh visibility; actual phase derived from canonical registry.
const Path="res://assets/rice-source/"
const SourceAttest=preload("res://farm_import_attestation_s14.gd")
const ASSET_SHA={"rice-heading-near.glb":"2dbe40c63090330a4797997b1267cebaff277a2c900006cd0ef6b6fedc861977","rice-maturity-near.glb":"653d56eda9a1a9bd06b15d3eb88bdf2759f8b9bbc65f4c05accc3ab345b00c5f","rice-seedling-near.glb":"73e644740f0050b008268b27f8b2978b9cd00af8dee9709ac017d0940b0eb0ac","rice-tillering-near.glb":"8e7890a9b798d29f5a35aeaf37e2a38a4b109f0c2e0b8a4277ef2d03b5a176ef"}
var source:Dictionary={}
var stage:String=""
var ids:Array=[]
func setup(reg:Dictionary)->bool:
 if not reg.get("ok",false) or reg.get("rice_sites",[]).size()!=6:return false
 for file in ASSET_SHA:
  if not SourceAttest.source_ok(Path+file,ASSET_SHA[file]):return false
 source=reg.duplicate(true)
 return true
func sync_crop(q:Dictionary,phase:String)->bool:
 var next:=phase
 if q.is_empty() or q.get("ended",false):next="empty"
 elif q.get("crop")!="rice_inpari32":next="sown_other_crop"
 if next==stage:return true
 if next in ["empty","sown_other_crop","germination","sown"]:
  for child in get_children():child.free()
  ids=[];stage=next;return true
 var model:String="rice-seedling-near.glb"
 if next=="tillering":model="rice-tillering-near.glb"
 elif next in ["panicle_and_flowering","grain_fill"]:model="rice-heading-near.glb"
 elif next=="harvestable":model="rice-maturity-near.glb"
 var pack=load(Path+model) as PackedScene
 if pack==null:return false
 for child in get_children():child.free()
 ids=[]
 for p in source.rice_sites:
  var n:=pack.instantiate() as Node3D;add_child(n);n.global_position=Vector3(float(p[0])-200.,.05,float(p[1])-125.)
  ids.append([p[0],p[1]])
 stage=next
 return true
