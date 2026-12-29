"""Exact original-resolution ARM imported payload+remap in Godot desktop/APK.
Reuse A131 PCK v4 parser, never alter stage or package.
Requires source-stage exact decoded RGB8 gate independently of package byte attestation.
"""
import argparse,hashlib,importlib.util,json,mmap,re,shutil,tempfile,zipfile
from pathlib import Path
ASSET="assets/generated/ground-a59/arm-height.png"
RAW_SHA="ff150c0613bed6ec3671101e6c00fc13171f1636082c43c2aaeefdd37f142e2d"
BASE_RGB8_SHA="0d99f06e70b0f34f4fddd7b8b48950705cdd5d08af30b750e500dbe72488c37e"
def sha(x):return hashlib.sha256(x).hexdigest()
def file_sha(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def one_path(text):
    values=re.findall(r'^path="res://([^"]+)"$',text,re.M)
    assert len(values)==1 and not re.search(r'^path\.[^=]+=',text,re.M),"ARM must be a lossless common remap"
    assert re.fullmatch(r'\.godot/imported/arm-height\.png-[a-f0-9]{32}\.ctex',values[0]),values
    return values[0]
def stage_receipt(stage):
    p=stage/ASSET
    assert p.stat().st_size==10663262 and file_sha(p)==RAW_SHA
    text=(stage/(ASSET+'.import')).read_text()
    for line in ['importer="texture"','type="CompressedTexture2D"','compress/mode=0','process/size_limit=0']:
        assert re.search(r'^'+re.escape(line)+r'$',text,re.M),line
    payload=one_path(text);q=stage/payload
    assert q.is_file() and q.stat().st_size>0
    return {'source_sha256':RAW_SHA,'source_bytes':10663262,'expected_base_rgb8_sha256':BASE_RGB8_SHA,'expected_dimensions':[2048,2081],'compression_mode':0,'size_limit':0,'payload':payload,'payload_bytes':q.stat().st_size,'payload_sha256':file_sha(q)}
def check_index(index,read,receipt):
    remap=ASSET+'.import';p=receipt['payload']
    assert ASSET not in index,'Raw imported PNG unexpectedly shipped'
    assert remap in index and p in index,('ARM remap/payload missing',remap,p)
    encoded=read(remap)
    text=encoded.decode('utf-8')
    assert one_path(text)==p,'Exported ARM remap points at different payload'
    payload=read(p)
    assert len(payload)==receipt['payload_bytes'] and sha(payload)==receipt['payload_sha256'],'Exported ARM payload differs from verified stage'
    return {'remap':remap,'remap_sha256':sha(encoded),'payload':p,'payload_bytes':len(payload),'payload_sha256':sha(payload),'raw_source_absent':True,'exact_stage_payload_match':True,'exact_export_remap_target':True}
def parser():
    path=Path(__file__).with_name('a131-package-texture-attestation.py')
    spec=importlib.util.spec_from_file_location('a131_texture_attestation',path)
    m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);return m
def verify_pck(path,receipt):
    with path.open('rb') as f,mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ) as data:
        index=parser().pck_index(data)
        def read(name):
            lo,n,flags=index[name];assert flags==0,(name,flags)
            return data[lo:lo+n]
        return check_index(index,read,receipt)
def verify_apk(path,receipt):
    with zipfile.ZipFile(path) as z:
        index={}
        for x in z.infolist():
            if not x.filename.startswith('assets/'):continue
            name=x.filename.removeprefix('assets/')
            assert name not in index,('duplicate APK resource',name);index[name]=x
        if ASSET+'.import' in index or receipt['payload'] in index:
            return check_index(index,lambda n:z.read(index[n]),receipt)
        # If packed resources are not loose APK entries, attest the single
        # actual embedded pack containing both exact resources.
        matches=[]
        for x in z.infolist():
            if not x.filename.endswith('.pck'):continue
            with tempfile.TemporaryDirectory() as t:
                out=Path(t)/'embedded.pck'
                with z.open(x) as a,out.open('wb') as b:shutil.copyfileobj(a,b)
                try:q=verify_pck(out,receipt)
                except (AssertionError,ValueError):continue
                matches.append(dict(q,apk_pack=x.filename))
        assert len(matches)==1,'No unique actual APK pack containing exact ARM remap and payload'
        return matches[0]
def main():
    p=argparse.ArgumentParser()
    for k in ['stage','windows','android','output']:p.add_argument('--'+k,type=Path,required=k in ('stage','output'))
    a=p.parse_args();assert a.windows or a.android
    r=stage_receipt(a.stage);result={'stage':r}
    for k,path in [('windows',a.windows),('android',a.android)]:
        if path:
            result[k]=verify_apk(path,r) if path.suffix.lower()=='.apk' else verify_pck(path,r)
            result[k]['package_sha256']=file_sha(path)
    a.output.write_text(json.dumps(result,indent=2)+'\n')
    print('A131_ARM_EXPORTED_PAYLOAD_ATTESTATION_PASS',','.join(k for k in result if k!='stage'),r['payload_bytes'],r['payload_sha256'])
if __name__=='__main__':main()
