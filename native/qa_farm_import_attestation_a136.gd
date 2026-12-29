extends SceneTree
const Attest=preload("res://farm_import_attestation_s14.gd")
func _initialize()->void:
 var receipt:=Attest.read_receipt()
 if receipt.size()!=5 or Attest.SOURCES.size()!=5:push_error("FarmLife attestation receipt invalid");quit(1);return
 for path in Attest.SOURCES:
  if not Attest.source_ok(path,Attest.SOURCES[path]):
   push_error("Exact stage imported farm source rejected: "+path);quit(1);return
 print("A136_FARM_IMPORT_ATTESTATION_PASS 5")
 quit(0)
