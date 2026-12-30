"""Exact accepted actual R4 native captures, no R5 terrain copied into gameplay."""
import argparse,hashlib,json,pathlib,zipfile
P=pathlib.Path
ID=18216380729;RUN=52689185247;HEAD="5de2ef9e73c3848759e6e237b0fbb41ac55c0f2c"
SHA="27650d15bc44f9ddbee9096499edc30f07aea8f9a2d4119f23a0da27b2f508cc"
FILES={"a145-2m-candidate-contact.png":"84ddb65b055e12d8d71afe86ddc28fbdb6451c778a6971e0643c88be327eb622","a145-6m-candidate-contact.png":"d6a446a9f5c86220bf466190a3331781bba275526d4a4957196129b126407f14"}
def sha(b):return hashlib.sha256(b).hexdigest()
def main(a):
 r=json.loads(a.run.read_text());m=json.loads(a.artifact.read_text())
 assert r["id"]==RUN and r["head_sha"]==HEAD and r["status"]=="completed" and r["conclusion"]=="success"
 assert m["id"]==ID and m["workflow_run"]["id"]==RUN and m["workflow_run"]["head_sha"]==HEAD and not m["expired"] and m["size_in_bytes"]==17951276 and m["digest"]=="sha256:"+SHA
 assert a.zip.stat().st_size==17951276 and sha(a.zip.read_bytes())==SHA
 a.out.mkdir(exist_ok=False)
 with zipfile.ZipFile(a.zip) as z:
  for name,h in FILES.items():
   b=z.read("a145-world-grass/"+name);assert sha(b)==h; (a.out/name).write_bytes(b)
  for name in ["a145-grass-pair-proof.json","a145-final-restoration-receipt.json","a145-independent-native-score.json"]:
   b=z.read("a145-world-grass/"+name);(a.out/name).write_bytes(b)
 pair=json.loads((a.out/"a145-grass-pair-proof.json").read_text());restore=json.loads((a.out/"a145-final-restoration-receipt.json").read_text())
 assert pair["actual_world"] and pair["original_grass_restored"] and restore["ok"] and all(restore["flags"].values())
 assert pair["physical_guard"]["source_site_count"]==1677 and pair["physical_guard"]["near_owners"]==4 and len(pair["views"])==2
 receipt={"run":RUN,"artifact":ID,"source_head":HEAD,"zip_sha256":SHA,"reference_rasters":FILES,"actual_native":True,"terrain_not_copied":True}
 (a.out/"reference.json").write_text(json.dumps(receipt,indent=2));print("A150_ACCEPTED_ACTUAL_R4_REFERENCE_EXACT")
if __name__=="__main__":
 p=argparse.ArgumentParser()
 for k in ("zip","run","artifact","out"):p.add_argument("--"+k,type=P,required=True)
 main(p.parse_args())
