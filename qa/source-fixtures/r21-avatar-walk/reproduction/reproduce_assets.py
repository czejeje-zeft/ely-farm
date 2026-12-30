#!/usr/bin/env python3
"""Materialize exact MIT R21 diagnostic assets from pinned original sources. No optimizer, no secrets, no CI dispatch."""
import argparse,base64,concurrent.futures,hashlib,json,os,pathlib,platform,shutil,subprocess,tempfile,time,urllib.request,zlib
BASE=pathlib.Path(__file__).resolve().parent
PIN='0943055db6ec570bcef9f2c8b41c9e5467c808f9'
ROOT='https://raw.githubusercontent.com/microsoft/Microsoft-Rocketbox/'+PIN+'/'
BLENDER_SHA='0dfe9af0f3e67643ecf15327fa5e14e7315f61d1a81afdcafe76a71b1918e2b4'
GLB_SHA='81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b'
WALK_SHA='2547da0fcc5cc7191503cc2ebb7c01b248ae8a160768c0ca2d0160dc3cbb3a7d'
LICENSE_SHA='17474e386e0b9e1a700cc3d06b2b0882a2c376d9c6b49c7f8274409b8f8d2352'
SOURCE_GEOM='26b08bf902cde0ef07b758ec9c9d11d6b2c90a897bdce029027558f939cd78b5'
def sha(b):return hashlib.sha256(b).hexdigest()
def fetch(url,limit):
 for attempt in range(3):
  try:
   with urllib.request.urlopen(url,timeout=60) as r:b=r.read(limit+1)
   if len(b)>limit:raise ValueError('source too large: '+url)
   return b
  except (OSError,TimeoutError) as e:
   if attempt==2:raise
   time.sleep(2**attempt)

def main():
 p=argparse.ArgumentParser();p.add_argument('--out-dir',required=True);p.add_argument('--blender',default='blender');p.add_argument('--verified-local-source-cache',help='Optional local cache only; same size, Git blob and SHA checks. CI should omit.');a=p.parse_args();out=pathlib.Path(a.out_dir).resolve();out.mkdir(parents=True,exist_ok=True)
 names=['Rocketbox.glb','R21-Walk.tres','R21-reproduction.json','LICENSE.md']
 for n in names:
  if (out/n).exists():raise SystemExit('refuse overwrite '+str(out/n))
 exe=pathlib.Path(shutil.which(a.blender) or a.blender).resolve()
 if platform.machine()!='x86_64' or sha(exe.read_bytes())!=BLENDER_SHA:raise SystemExit('Blender executable differs from exact verified Debian 4.3.2+dfsg-2 amd64; no substitution')
 # Explicit Debian --no-install-recommends omits NumPy, required by source and both Blender import/export add-ons. Log any first failure.
 preflight=subprocess.run([str(exe),'-b','-t','1','--python-exit-code','1','--python-expr','import numpy,bpy; assert numpy.__version__=="2.2.4"; print("R21_BLENDER_PYTHON_NUMPY_READY",numpy.__version__,bpy.ops.import_scene.fbx.get_rna_type().identifier,bpy.ops.export_scene.gltf.get_rna_type().identifier)'],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=60)
 print(preflight.stdout,flush=True);preflight.check_returncode()
 if 'R21_BLENDER_PYTHON_NUMPY_READY 2.2.4' not in preflight.stdout:raise SystemExit('required Blender embedded Python dependencies unavailable')
 source=json.loads((BASE/'source-receipt.json').read_text());cache=pathlib.Path(a.verified_local_source_cache).resolve() if a.verified_local_source_cache else None
 license_data=(BASE/'LICENSE.md').read_bytes();assert sha(license_data)==LICENSE_SHA
 if cache is None:
  if fetch(ROOT+'LICENSE.md',len(license_data))!=license_data:raise SystemExit('pinned official MIT license differs')
 parts=sorted(BASE.glob('walk.tres.zlib.b64.part*'));assert len(parts)==4
 compressed=base64.b64decode(''.join(x.read_text().strip() for x in parts),validate=True);walk=zlib.decompress(compressed)
 if len(walk)!=186830 or sha(walk)!=WALK_SHA:raise SystemExit('frozen walk payload mismatch')
 with tempfile.TemporaryDirectory(prefix='ely-r21-repro-') as td:
  work=pathlib.Path(td);(work/'source').mkdir();(work/'r17/fixture').mkdir(parents=True)
  for n in ['render_rocketbox.py','export_rocketbox.py']:shutil.copy2(BASE/n,work/n)
  def materialize(item):
   path,r=item;n=pathlib.Path(path).name;b=(cache/n).read_bytes() if cache else fetch(ROOT+path,int(r['size']))
   git=hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()
   if len(b)!=r['size'] or git!=r['git_blob_sha1'] or sha(b)!=r['sha256']:raise ValueError('pinned original source differs '+path)
   (work/'source'/n).write_bytes(b);return {'path':path,'size':len(b),'git_blob_sha1':git,'sha256':sha(b)}
  with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool: original=list(pool.map(materialize,source.items()))
  result=subprocess.run([str(exe),'-b','-t','2','--python-exit-code','1','-P',str(work/'export_rocketbox.py')],cwd=work,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=180)
  print(result.stdout,flush=True);result.check_returncode()
  visual=json.loads((work/'rocketbox-visual-receipt.json').read_text());g=(work/'r17/fixture/Rocketbox.glb').read_bytes()
  if visual['source_geometry_digest_immutable_after_material_setup']!=SOURCE_GEOM or sha(g)!=GLB_SHA:raise SystemExit('reproduced GLB not exact; no stage or silently equivalent substitute')
  # Final files are created only after every checksum passes.
  (out/'Rocketbox.glb').write_bytes(g);(out/'R21-Walk.tres').write_bytes(walk);(out/'LICENSE.md').write_bytes(license_data)
  receipt={'status':'exact_bytes','pinned_official_source_commit':PIN,'source_files':original,'blender_executable_sha256':BLENDER_SHA,'debian_package_version':'4.3.2+dfsg-2','glb_sha256':sha(g),'glb_bytes':len(g),'walk_sha256':sha(walk),'walk_bytes':len(walk),'source_geometry_digest':SOURCE_GEOM,'source_receipt':visual,'ci_dispatched':False,'no_runtime_production_change':True,'source_cache_used':bool(cache)}
  (out/'R21-reproduction.json').write_text(json.dumps(receipt,indent=2));print('R21_EXACT_SOURCE_REPRODUCTION',json.dumps({k:receipt[k] for k in ['glb_sha256','glb_bytes','walk_sha256','walk_bytes','source_geometry_digest','source_cache_used']}))
if __name__=='__main__':main()
