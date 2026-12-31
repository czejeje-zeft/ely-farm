#!/usr/bin/env python3
"""Exact R26R2 additive commit gate, no production changes."""
import hashlib,json,pathlib,subprocess
here=pathlib.Path(__file__).resolve().parent;root=here.parents[2];manifest=here/'git-blob-manifest.json'
m=json.loads(manifest.read_text())
def git(*a):return subprocess.check_output(['git','-C',str(root),*a],text=True).strip()
assert git('rev-parse','HEAD^')==m['direct_parent']
assert git('rev-parse','HEAD^{tree}')!=m['parent_tree']
assert git('rev-parse','HEAD^^{tree}')==m['parent_tree']
changed=set(git('diff','--name-only','HEAD^','HEAD').splitlines());manifest_path=str(manifest.relative_to(root))
assert changed==set(m['files'])|{manifest_path},sorted(changed^(set(m['files'])|{manifest_path}))
assert all(x[0]=='A' for x in git('diff','--name-status','HEAD^','HEAD').splitlines())
for n,row in m['files'].items():
 p=root/n;b=p.read_bytes()
 assert not p.is_symlink() and len(b)==row['bytes'] and hashlib.sha256(b).hexdigest()==row['sha256'],n
 assert git('rev-parse','HEAD:'+n)==row['git_blob_sha1'],n
print("R32 exact additive source manifest",len(m['files']),"files plus manifest")
