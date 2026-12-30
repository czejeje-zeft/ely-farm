from pathlib import Path
import sys,hashlib,json,shutil,subprocess
root,stage,out=map(lambda p:Path(p).resolve(),sys.argv[1:]);fixture=Path(__file__).resolve().parent
assert stage!=root and root not in stage.parents and not stage.exists()
stage.mkdir(parents=True);out.mkdir(parents=True,exist_ok=True)
pre=json.loads((fixture/'r5-preimages.json').read_text());base=pre['base'];rows=[]
def git(*a):return subprocess.check_output(['git','-C',str(root),*a],text=True).strip()
def verify(p,m):
 src=root/p;assert src.is_file(),p;b=src.read_bytes()
 sha=hashlib.sha256(b).hexdigest();blob=git('hash-object',str(src))
 assert blob==git('rev-parse',base+':'+p)==m['git_blob'] and len(b)==m['bytes'],p
 if 'sha256' in m:assert sha==m['sha256'],p
 return src,sha,blob,len(b)
def copy(p,m,d):
 src,sha,blob,size=verify(p,m);dst=stage/d;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,dst)
 assert hashlib.sha256(dst.read_bytes()).hexdigest()==sha
 rows.append({'source':p,'dest':d,'git_blob':blob,'sha256':sha,'bytes':size})
for p,m in pre['sources'].items():
 verify(p,m)
 if p.startswith('native/') and Path(p).name in ['feedbank_a19_builder.gd','feedbank_a19_ledger.gd','feedbank_a19_port.gd','workshop_a17_shutter.gd','estate_interactable.gd']:copy(p,m,Path(p).name)
for p,m in pre['assets'].items():copy(p,m,m['dest'])
for f in (fixture/'native').iterdir():assert f.is_file();shutil.copyfile(f,stage/f.name)
assert len(rows)==19
(out/'stage-receipt.json').write_text(json.dumps({'base_commit':base,'source_exact_count':len(rows),'source_only':True,'rows':rows},indent=2))
print('FB01_EXACT_R5_SOURCE_STAGE_READY',len(rows))
