extends SceneTree
const Attest=preload("res://farm_import_attestation_s14.gd")
## Diagnostic only, never a replacement for the unchanged exact source_ok.
func diagnose(path:String,expected_sha:String,receipt:Dictionary)->Dictionary:
 var report:Dictionary={"source":path,"expected_raw_sha":expected_sha,"raw_exists":FileAccess.file_exists(path),"actual_raw_sha":FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "absent","expected":receipt.get(path,{}),"actual":{},"different_keys":[]}
 if path==Attest.COMBINE_SOURCE and not FileAccess.file_exists(path):
  path=Attest.COMBINE_BAKED
  report["canonical_scene"]=path
  report["canonical_sha"]=FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "absent"
  report["expected"]={"fingerprint":Attest.COMBINE_RAW_FINGERPRINT,"nodes":36,"meshes":19,"triangles":45836,"material_slots":31}
 if not ResourceLoader.exists(path,"PackedScene"):report["reason"]="PackedScene missing";return report
 var pack:=ResourceLoader.load(path,"PackedScene") as PackedScene
 if not pack:report["reason"]="PackedScene load rejected";return report
 var root:=pack.instantiate()
 if not root is Node3D:
  if root:root.free()
  report["reason"]="Root is not Node3D";return report
 var actual:=Attest.receipt_for(root)
 report.actual=actual
 for key in actual:
  if actual[key]!=report.expected.get(key):report.different_keys.append(key)
 var records:Array=[];var stats:Dictionary={"meshes":0,"triangles":0,"material_slots":0}
 Attest.walk(root,records,stats)
 for row in records:
  # Same authoritative walk hashes, not a new acceptance rule. Log each node
  # separately so the CI tail preserves useful per-surface geometry/material hashes.
  if row.size()>4:print("A136_FARM_ACTUAL_NODE ",JSON.stringify({"source":path,"record":row}))
 root.free()
 return report
func _initialize()->void:
 var receipt:=Attest.read_receipt()
 if receipt.size()!=5 or Attest.SOURCES.size()!=5:
  print("A136_FARM_IMPORT_DIAG ",JSON.stringify({"receipt_path":Attest.RECEIPT,"receipt_expected_sha":Attest.RECEIPT_SHA,"receipt_actual_sha":FileAccess.get_sha256(Attest.RECEIPT) if FileAccess.file_exists(Attest.RECEIPT) else "absent","actual_receipt_size":receipt.size(),"expected_sources":Attest.SOURCES.size()}))
  push_error("FarmLife attestation receipt invalid");quit(1);return
 for path in Attest.SOURCES:
  if not Attest.source_ok(path,Attest.SOURCES[path]):
   print("A136_FARM_IMPORT_DIAG ",JSON.stringify(diagnose(path,Attest.SOURCES[path],receipt)))
   push_error("Exact stage imported farm source rejected: "+path);quit(1);return
 print("A136_FARM_IMPORT_ATTESTATION_PASS 5")
 quit(0)
