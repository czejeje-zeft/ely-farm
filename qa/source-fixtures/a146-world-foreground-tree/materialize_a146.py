"""Deterministic A146 source recipe. Exact R5 asset copy + official CC0 maps.
Does not modify production. Run in isolated QA stage only."""
import argparse,hashlib,json,pathlib,shutil,subprocess,sys,urllib.request
import numpy,scipy,PIL
R=pathlib.Path(__file__).parent
sha=lambda b:hashlib.sha256(b).hexdigest()
def main(a):
 assert numpy.__version__=='2.3.5' and scipy.__version__=='1.17.0' and PIL.__version__=='13.0.0','pin numeric recipe versions before comparing bytes'
 r=a.out.resolve();assert not r.exists();r.mkdir(parents=True)
 source=a.source.resolve();pins=json.loads((R/'exact_R5_source_asset_receipt.json').read_text());maps=json.loads((R/'source-texture-receipts.json').read_text())
 for name,h in {'island_tree_02-eco.glb':pins['source_glb_sha256'],**{n:v['sha256'] for n,v in pins['exact_source_images'].items()}}.items():
  p=source/name;assert p.is_file() and sha(p.read_bytes())==h,name;shutil.copy2(p,r/name)
 for name,rec in maps.items():
  if not name.endswith('-4k.jpg'):continue
  with urllib.request.urlopen(rec['url'],timeout=120) as response:b=response.read()
  assert len(b)==rec['bytes'] and hashlib.md5(b).hexdigest()==rec['md5'] and sha(b)==rec['sha256'],name
  (r/name).write_bytes(b)
 shutil.copy2(R/'build_a146.py',r/'build_a146.py')
 subprocess.run([sys.executable,str(r/'build_a146.py')],check=True)
 p=r/'island_tree_02-a146-bark.glb';assert sha(p.read_bytes())=='b7087c9c837e8d8f684c1989450b9ecf664ea59eb32e8cca9e8838c07b63d228','exact geometry derivation changed; investigate, do not relax'
 print('A146_EXACT_CC0_SOURCE_RECIPE_REPRODUCED')
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--source',type=pathlib.Path,required=True,help='exact R5 assets/source-tree-a26 or exact staged generated/tree-a26');p.add_argument('--out',type=pathlib.Path,required=True);main(p.parse_args())
