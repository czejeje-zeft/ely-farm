"""Exact staged/exported resource census; never modifies assets."""
from pathlib import Path
from collections import defaultdict
import argparse, hashlib, json, mmap, re, struct, tempfile, zipfile, shutil
RAW='assets/landscape-a125/lawn_a125_normal_rough_ao.bin'
RAW_SHA='4617709e1d09f6cb11ca6b33b13d2d1680004a588cd66d2cd4f5d1bf1c6a9f58'
def hash_file(p):
    with open(p,'rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def family(s):
    a=s.split('/')
    if len(a)>3 and a[:2]==['assets','generated']:return '/'.join(a[:3])
    if len(a)>2 and a[0]=='assets':return '/'.join(a[:2])
    return a[0]
def rank(rows):
    out=defaultdict(lambda:{'files':0,'bytes':0})
    for name,size in rows:
        e=out[family(name)];e['files']+=1;e['bytes']+=size
    return sorted([dict(family=k,**v) for k,v in out.items()],key=lambda x:-x['bytes'])
def stage_report(stage,manifest):
    m=json.loads(manifest.read_text())
    src=list(dict.fromkeys(sum([m[k] for k in ['assets','data','scripts','shaders','scenes']],[])))
    rows=[];payloads={};duplicates=defaultdict(list)
    for s in src:
        p=stage/s;assert p.is_file(),s;rows.append((s,p.stat().st_size))
        ip=p.with_name(p.name+'.import')
        if ip.is_file():
            v=ip.read_text(errors='replace')
            for remap in re.findall(r'(?m)^path(?:\.[^=]+)?="res://([^"]+)"',v):
                q=stage/remap
                if q.is_file() and remap not in payloads:
                    payloads[remap]={'source':s,'size':q.stat().st_size,'sha256':hash_file(q)}
                    duplicates[payloads[remap]['sha256']].append(remap)
    ds=[{'sha256':k,'copies':len(v),'byte_waste':(len(v)-1)*payloads[v[0]]['size'],'paths':v[:8]} for k,v in duplicates.items() if len(v)>1]
    assert hash_file(stage/RAW)==RAW_SHA
    return {'source_bytes':sum(v for _,v in rows),'source_families':rank(rows),'import_payload_count':len(payloads),'import_payload_bytes':sum(x['size'] for x in payloads.values()),'import_families':rank([(x['source'],x['size']) for x in payloads.values()]),'duplicate_import_bytes':sum(x['byte_waste'] for x in ds),'top_duplicate_payloads':sorted(ds,key=lambda x:-x['byte_waste'])[:30]}
def pck_report(path):
    with path.open('rb') as f,mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ) as data:
        # Godot 4.8 PCK v4: bounded directory offsets; embedded Windows at EOF before length+magic.
        starts=[0]
        if len(data)>12 and data[-4:]==b'GDPC':
            n=struct.unpack_from('<Q',data,len(data)-12)[0]
            if n<=len(data)-12:starts.append(len(data)-12-n)
        # The executable may have an alignment pad or appended signature; find only
        # plausible exact versioned PCK headers, then validate the entire index.
        scan=0
        for _ in range(128):
            hit=data.find(b"GDPC",scan)
            if hit<0:break
            if hit+40<len(data) and struct.unpack_from('<III',data,hit+4)==(4,4,8):starts.append(hit)
            scan=hit+4
        found=None
        for base in dict.fromkeys(starts):
            if data[base:base+4]!=b'GDPC':continue
            vers,major,minor=struct.unpack_from('<III',data,base+4)
            if (vers,major,minor)!=(4,4,8):continue
            flags=struct.unpack_from('<I',data,base+20)[0]
            fbase,directory=struct.unpack_from('<QQ',data,base+24)
            # Relocation is explicitly marked by flag 2. Standalone file base/directory relative to pack.
            for directory_base,file_offset_base in dict.fromkeys(((base,base),(0,0),(base,0),(0,base))):
                start=directory_base+directory;file_base=file_offset_base+fbase
                if not 0<=start<len(data)-4 or not 0<=file_base<start:continue
                count=struct.unpack_from('<I',data,start)[0]
                if not 0<count<100000:continue
                try:
                    pos=start+4;rows=[];raw=None
                    for _ in range(count):
                        ln=struct.unpack_from('<I',data,pos)[0];pos+=4
                        if not 0<ln<4096 or pos+ln+36>len(data):raise ValueError('path')
                        name=data[pos:pos+ln].rstrip(b'\0').decode('utf-8');pos+=ln
                        off,size=struct.unpack_from('<QQ',data,pos);pos+=16
                        md5=data[pos:pos+16].hex();pos+=16
                        entry_flags=struct.unpack_from('<I',data,pos)[0];pos+=4
                        lo=file_base+off
                        if lo<0 or lo+size>start:raise ValueError('entry range')
                        rows.append((name.removeprefix('res://'),size,md5))
                        if name.removeprefix('res://')==RAW:
                            assert entry_flags==0,entry_flags
                            raw=hashlib.sha256(data[lo:lo+size]).hexdigest()
                    found={'file_count':count,'packed_payload_bytes':sum(x[1] for x in rows),'packed_families':rank([(x[0],x[1]) for x in rows]),'raw_lawn_sha256':raw,'pack_flags':flags}
                    break
                except (ValueError,UnicodeDecodeError,struct.error):continue
            if found:break
        if found is None:raise ValueError('unrecognized Godot 4.8 PCK layout')
        return found
def apk_report(path):
    with zipfile.ZipFile(path) as z:
        entries=z.infolist()
        found=next((x for x in entries if x.filename.endswith('/'+RAW) or x.filename==RAW),None)
        r={'apk_entries':len(entries),'zip_uncompressed_bytes':sum(x.file_size for x in entries),'zip_compressed_bytes':sum(x.compress_size for x in entries),'apk_families':rank([(x.filename.removeprefix('assets/'),x.file_size) for x in entries]),'raw_lawn_sha256':None}
        if found:
            r['raw_lawn_sha256']=hashlib.sha256(z.read(found)).hexdigest()
        else:
            packs=[x for x in entries if x.filename.endswith('.pck')]
            for p in packs:
                with tempfile.TemporaryDirectory() as t:
                    out=Path(t)/'package.pck'
                    with z.open(p) as src,out.open('wb') as dst:shutil.copyfileobj(src,dst)
                    q=pck_report(out)
                    if q['raw_lawn_sha256'] is not None:r['embedded_pack']=q;r['raw_lawn_sha256']=q['raw_lawn_sha256'];break
        return r
def main():
    a=argparse.ArgumentParser();a.add_argument('--stage',type=Path);a.add_argument('--manifest',type=Path);a.add_argument('--windows',type=Path);a.add_argument('--android',type=Path);a.add_argument('--output',type=Path,required=True);a.add_argument('--require-raw',action='store_true');q=a.parse_args()
    result={}
    if q.stage:result['stage']=stage_report(q.stage,q.manifest)
    if q.windows:
        result['windows']=pck_report(q.windows);result['windows']['file_bytes']=q.windows.stat().st_size
    if q.android:
        result['android']=apk_report(q.android);result['android']['file_bytes']=q.android.stat().st_size
    if q.require_raw:
        for k in ('windows','android'):
            if k in result:assert result[k]['raw_lawn_sha256']==RAW_SHA,(k,result[k]['raw_lawn_sha256'])
    q.output.write_text(json.dumps(result,indent=2)+'\n');print('A125_PACKAGE_CENSUS_OK',sorted(result),q.output)
if __name__=='__main__':main()
