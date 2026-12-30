"""Stage only source-bound QA scripts and pinned separate candidate GLB."""
import hashlib,json,pathlib,shutil,subprocess,sys
source,stage,fixture,out=map(lambda x:pathlib.Path(x).resolve(),sys.argv[1:])
assert source!=stage and source not in stage.parents and stage not in source.parents and source not in out.parents and stage not in out.parents
assert not out.exists()
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
pre=json.loads((fixture/"r5-preimages.json").read_text())
for n,r in pre.items():
 p=source/pathlib.Path(n).name;q=stage/p.name
 assert p.is_file() and q.is_file() and p.stat().st_size==q.stat().st_size==r["bytes"] and sha(p)==sha(q)==r["sha256"],n
 assert subprocess.check_output(["git","hash-object",str(p)],text=True).strip()==r["git_blob"],n
rt=stage/"a136-runtime-manifest.json";project=stage/"project.godot";rs=sha(rt);ps=sha(project);m=json.loads(rt.read_text())
assert len(m["assets"])==815 and m["startup"]=="menu_integrated_a124_farm_life_review.tscn"
assert "assets/machinery/combine-harvester-exact-a136.scn" in m["assets"] and not (stage/"assets/machinery/combine-harvester-lod0.glb").exists()
binary=fixture/"assets/slate-r2-authored-three-variants.glb";expected="657e267426cc57ba4caf34a18b78c5f3dd552689b044062ae4c368c55207ce98"
assert binary.stat().st_size==9222680 and sha(binary)==expected
target=stage/"assets/w147-stone/slate-r2-authored-three-variants.glb";assert not target.exists() and str(target.relative_to(stage)) not in m["assets"]
rows=json.loads((fixture/"source-manifest.json").read_text())
for n,r in rows.items():
 p=fixture/"native"/n;q=stage/n
 assert p.is_file() and p.stat().st_size==r["bytes"] and sha(p)==r["sha256"] and not q.exists(),n
for n in rows:shutil.copy2(fixture/"native"/n,stage/n)
target.parent.mkdir();shutil.copy2(binary,target);assert sha(target)==expected
assert sha(rt)==rs and sha(project)==ps
out.write_text(json.dumps({"stage_only":True,"canonical_asset_count":815,"source_preimages":pre,"qa_source":rows,"candidate_binary":{"sha256":expected,"bytes":9222680,"path":str(target.relative_to(stage))},"original_manifest_and_project_preserved":True},indent=2)+"\n")
print("W147_STAGE_EXACT_R5_815_AND_PINNED_SEPARATE_BINARY_READY")
