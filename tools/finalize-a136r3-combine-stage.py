"""Remove only generated staging duplicate after exact raw bake; source untouched."""
import argparse,pathlib,hashlib,json,re
RAW="assets/machinery/combine-harvester-lod0.glb"
BAKE="assets/machinery/combine-harvester-exact-a136.scn"
REC="assets/farm-import-attestation/combine-exact-a136.json"
TEX="assets/farm-import-attestation/combine-exact-a136-platforms.json"
RAW_SHA="7fb5e84f802dddf2f7b4917384b2857a4fb531c80cfbe0e8ed112c997d043515"
FINGERPRINT="9f6e187144cd219942fec9c82715b04651c932856e4ff801c1f1c837b33b26a7"
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main(source,stage):
 source=source.resolve();stage=stage.resolve()
 assert source != stage and not source.is_relative_to(stage) and not stage.is_relative_to(source) and stage.name.startswith("a136-native")
 assert sha(source/RAW)==sha(stage/RAW)==RAW_SHA
 r=json.loads((stage/REC).read_bytes())
 assert r["raw_sha"]==RAW_SHA and r["source_fingerprint"]=={"fingerprint":FINGERPRINT,"nodes":36,"meshes":19,"triangles":45836,"material_slots":31}
 assert r["baked_scene"]=="res://"+BAKE and sha(stage/BAKE)==r["baked_source_sha"]
 assert len(r["hierarchy_owners"])==36 and all(x["owner"]=="." for x in r["hierarchy_owners"][1:]) and len(r["material_textures"])==31
 maps=r["source_texture_sha"];assert len(maps)==5
 for p,h in maps.items():
  path=p.removeprefix("res://");assert path.startswith("assets/machinery/textures/") and sha(stage/path)==sha(source/path)==h
 q=json.loads((stage/TEX).read_bytes());assert set(q)=={"s3tc","etc2"}
 for fmt,rows in q.items():
  assert set(rows)==set(maps)
  for path,v in rows.items():
   payload=v["payload"].removeprefix("res://");assert (stage/payload).resolve().is_relative_to(stage) and sha(stage/payload)==v["payload_sha"]
   assert payload.endswith("."+fmt+".ctex")
 mp=stage/"a136-runtime-manifest.json";s=json.loads(mp.read_text());assert RAW in s["assets"] and BAKE not in s["assets"]
 s["assets"]=sorted(set(s["assets"])-{RAW}|{BAKE})
 s["data"]=sorted(set(s["data"])|{REC,TEX})
 s["a136r3_exact_combine_bake"]={"source_raw_sha":RAW_SHA,"source_fingerprint":FINGERPRINT,"baked_stage_sha":r["baked_source_sha"],"canonical_scene":BAKE,"original_source_preserved":True,"stage_raw_removed":True}
 # Old copied source + remap only; no production source modification.
 imp=stage/(RAW+".import");assert imp.is_file()
 path=re.findall(r'(?m)^path="res://([^"]+)"$',imp.read_text());assert len(path)==1 and path[0].startswith(".godot/imported/combine-harvester-lod0.glb-") and path[0].endswith(".scn")
 cache=(stage/path[0]).resolve();assert cache.is_relative_to(stage)
 (stage/RAW).unlink();imp.unlink();cache.unlink(missing_ok=True)
 cache.with_suffix(".md5").unlink(missing_ok=True)
 mp.write_text(json.dumps(s))
 assert sha(source/RAW)==RAW_SHA
 print("A136R3_STAGE_CANONICAL_COMBINE_FINALIZED",len(s["assets"]),r["baked_source_sha"])
if __name__=="__main__":
 p=argparse.ArgumentParser();p.add_argument("--source",required=True,type=pathlib.Path);p.add_argument("--stage",required=True,type=pathlib.Path);a=p.parse_args();main(a.source,a.stage)
