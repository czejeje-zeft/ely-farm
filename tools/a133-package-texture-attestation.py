"""Attest exact canonical compressed texture payloads in actual Godot packages."""
import argparse,hashlib,json,mmap,re,struct,zipfile,tempfile,shutil
from pathlib import Path
def sha(b):return hashlib.sha256(b).hexdigest()
def hash_stream(f):return hashlib.file_digest(f,'sha256').hexdigest()
def pck_index(data):
    starts=[0]
    if len(data)>12 and data[-4:]==b'GDPC':
        n=struct.unpack_from('<Q',data,len(data)-12)[0]
        if n<=len(data)-12:starts.append(len(data)-12-n)
    scan=0
    for _ in range(128):
        hit=data.find(b'GDPC',scan)
        if hit<0:break
        if hit+40<len(data) and struct.unpack_from('<III',data,hit+4)==(4,4,8):starts.append(hit)
        scan=hit+4
    for base in dict.fromkeys(starts):
        if data[base:base+4]!=b'GDPC':continue
        if struct.unpack_from('<III',data,base+4)!=(4,4,8):continue
        fbase,directory=struct.unpack_from('<QQ',data,base+24)
        for db,fb in dict.fromkeys(((base,base),(0,0),(base,0),(0,base))):
            start=db+directory;file_base=fb+fbase
            if not 0<=start<len(data)-4 or not 0<=file_base<start:continue
            count=struct.unpack_from('<I',data,start)[0]
            if not 0<count<100000:continue
            try:
                pos=start+4;index={}
                for _ in range(count):
                    ln=struct.unpack_from('<I',data,pos)[0];pos+=4
                    if not 0<ln<4096 or pos+ln+36>len(data):raise ValueError
                    name=data[pos:pos+ln].rstrip(b'\0').decode('utf-8').removeprefix('res://');pos+=ln
                    off,size=struct.unpack_from('<QQ',data,pos);pos+=16
                    pos+=16;flags=struct.unpack_from('<I',data,pos)[0];pos+=4
                    lo=file_base+off
                    if lo<0 or lo+size>start or name in index:raise ValueError
                    index[name]=(lo,size,flags)
                return index
            except (ValueError,UnicodeDecodeError,struct.error):continue
    raise ValueError('unrecognized PCK v4 layout')
def check_stage(stage,expected,fmt):
    remaps={}
    for rel,x in expected.items():
        p=stage/(rel+'.import')
        text=p.read_text()
        match=re.search(r'(?m)^path\.'+fmt+r'="res://([^"]+)"',text)
        assert match,rel
        path=match[1]
        data=(stage/path).read_bytes()
        assert len(data)==x[0] and sha(data)==x[1],(rel,fmt)
        remaps[rel]=(path,x[0],x[1])
    return remaps
def check_index(index,reader,remaps,old,fmt):
    for rel,(path,n,h) in remaps.items():
        assert path in index,(path,'canonical compressed payload absent')
        assert rel+'.import' in index,(rel,'canonical remap absent')
        size,actual=reader(path)
        assert size==n and actual==h,(path,'exported payload drift')
    old_basenames={Path(x).name for x in old}
    for name in index:
        if name in old or name.removesuffix('.import') in old:raise AssertionError(('old raw/remap path shipped',name))
        if name.endswith('.ctex'):
            # Godot imported texture names keep the original basename before the hashed suffix.
            b=Path(name).name
            prefix=re.sub(r'-[a-f0-9]{32}(?:\.[^.]+)?\.ctex$','',b)
            if prefix in old_basenames:raise AssertionError(('old duplicate imported texture shipped',name))
    other='etc2' if fmt=='s3tc' else 's3tc'
    canonical_names={Path(r).name for r in remaps}
    for name in index:
        if name.endswith('.'+other+'.ctex'):
            b=Path(name).name
            prefix=re.sub(r'-[a-f0-9]{32}\.'+other+r'\.ctex$','',b)
            assert prefix not in canonical_names,('wrong platform canonical stream',name)
    return {'platform':fmt,'canonical_payloads':len(remaps),'verified_exported_bytes':sum(x[1] for x in remaps.values()),'old_raw_and_remap_paths_absent':True,'old_duplicate_ctex_absent':True,'canonical_payload_sha_exact':True}
def verify_pack(path,remaps,old,fmt):
    with path.open('rb') as f,mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ) as data:
        idx=pck_index(data)
        def read(p):
            lo,n,flags=idx[p];assert flags==0,(p,flags)
            return n,sha(data[lo:lo+n])
        return check_index(idx,read,remaps,old,fmt)
def verify_apk(path,remaps,old,fmt):
    with zipfile.ZipFile(path) as z:
        idx={x.filename.removeprefix('assets/'):x for x in z.infolist()}
        if all(v[0] in idx for v in remaps.values()):
            def read(p):
                q=idx[p]
                with z.open(q) as f:return q.file_size,hash_stream(f)
            return check_index(idx,read,remaps,old,fmt)
        packs=[x for x in z.infolist() if x.filename.endswith('.pck')]
        for x in packs:
            with tempfile.TemporaryDirectory() as t:
                o=Path(t)/'embedded.pck'
                with z.open(x) as src,o.open('wb') as dst:shutil.copyfileobj(src,dst)
                try:return verify_pack(o,remaps,old,fmt)
                except AssertionError:continue
        raise AssertionError('No actual Android pack containing every canonical remap and payload')
def main():
    p=argparse.ArgumentParser()
    for k in ['stage','vehicle','crop','avatar','windows','android','output']:p.add_argument('--'+k,type=Path,required=k in ('stage','output'))
    a=p.parse_args();assert a.vehicle or a.crop or a.avatar;assert a.windows or a.android
    sources={};old=set()
    if a.vehicle:
        m=json.loads(a.vehicle.read_text())
        for x in m['canonical_receipts']:
            sources[x['path']]={k:(v['size'],v['sha256']) for k,v in x['platform_streams'].items()}
        # Use source proof's exact origin→canonical groups: each contains original paths.
        original=json.loads((a.vehicle.parent/'expected-vehicle-derivative.json').read_text())
        old|={im['baseline_extracted_path'] for r in original['files'] for im in r['images']}
    if a.crop:
        m=json.loads(a.crop.read_text())
        for x in m['actual_both_platform_ctex_receipts']:
            sources[x['candidate']]={k:(v['bytes'],v['sha256']) for k,v in x['actual_both_platform_streams'].items()}
            old.add(x['baseline'])
    if a.avatar:
        m=json.loads(a.avatar.read_text())
        for x in m['actual_both_platform_ctex_receipts']:
            sources[x['canonical']]={k:(v['bytes'],v['sha256']) for k,v in x['actual_both_platform_streams'].items()}
            old.add(x['baseline'])
    # Families have disjoint canonical paths and old extracted image names.
    assert len(sources)==(48 if a.vehicle else 0)+(5 if a.crop else 0)+(10 if a.avatar else 0)
    assert len(old)==(330 if a.vehicle else 0)+(18 if a.crop else 0)+(25 if a.avatar else 0)
    if a.vehicle and a.crop and a.avatar:assert len(sources)==63 and len(old)==373
    results={}
    for platform,fmt,path in [('windows','s3tc',a.windows),('android','etc2',a.android)]:
        if not path:continue
        remaps=check_stage(a.stage,{rel:x[fmt] for rel,x in sources.items()},fmt)
        results[platform]=verify_apk(path,remaps,old,fmt) if path.suffix=='.apk' else verify_pack(path,remaps,old,fmt)
    a.output.write_text(json.dumps(results,indent=2)+'\n')
    print('A131_EXPORTED_CANONICAL_TEXTURE_ATTESTATION_PASS',len(sources),','.join(results))
if __name__=='__main__':main()
