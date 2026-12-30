"""Stage only candidate QA GLB, exact source receipt."""
import argparse,pathlib,hashlib,json,shutil
p=argparse.ArgumentParser();p.add_argument('--stage',type=pathlib.Path,required=True);p.add_argument('--source',type=pathlib.Path,required=True);p.add_argument('--proof',type=pathlib.Path,required=True);a=p.parse_args()
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
assert sha(pathlib.Path('assets/source-crop-a44-native/corn-row-lod0.glb'))=='d31a8f40afe0c338a5b0c8176ce90c96a11a985f96fd5d34ab330183cdd0fc31'
q=a.source/'candidate'/'A153-Maize-near.glb';assert sha(q)=='946318fc7c88cb933254cf57a12a803dadc98aa690828c618108db5814e91b8a'
d=a.stage/'assets/generated/crop-a153-qa';assert not d.exists();d.mkdir()
t=d/q.name;shutil.copy2(q,t);assert sha(t)==sha(q)
a.proof.write_text(json.dumps({'qa_only':True,'source_original_sha':'d31a8f40afe0c338a5b0c8176ce90c96a11a985f96fd5d34ab330183cdd0fc31','candidate_sha':sha(t),'near_triangles':13936,'candidate_path':str(t.relative_to(a.stage))},indent=2)+'\n')
print('A153_EXACT_SOURCE_NATIVE_QA_ASSET_STAGED_13936')
