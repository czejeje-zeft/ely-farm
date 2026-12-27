"""Selective, verified CC0 MakeHuman source assets. No large ZIP is downloaded.
Read the official system pack with HTTP ranges and let zipfile verify member CRCs.
"""
import io,urllib.request,json,hashlib,zipfile,os
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];CACHE=ROOT/'assets/foliage-cache/human'
CACHE.mkdir(parents=True,exist_ok=True)
HEADER={'User-Agent':'ELYFarm native game; CC0 asset preparation','Accept':'application/vnd.github+json'}
PACK='https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip'
class RangeFile(io.RawIOBase):
    def __init__(self,url):
        self.url=url;self.at=0;self.block=512*1024;self.blocks={};self.downloaded=0
        with urllib.request.urlopen(urllib.request.Request(url,method='HEAD',headers=HEADER),timeout=30) as r:
            self.size=int(r.headers['Content-Length'])
    def tell(self):return self.at
    def seekable(self):return True
    def readable(self):return True
    def seek(self,off,whence=0):
        self.at=(0 if whence==0 else self.at if whence==1 else self.size)+off
        if self.at<0:raise ValueError('negative seek')
        return self.at
    def fetch(self,i):
        if i not in self.blocks:
            start=i*self.block;end=min(self.size,start+self.block)-1
            req=urllib.request.Request(self.url,headers={**HEADER,'Range':f'bytes={start}-{end}'})
            with urllib.request.urlopen(req,timeout=60) as r:
                assert r.status==206,(r.status,start,end);b=r.read()
            assert len(b)==end-start+1
            self.blocks[i]=b;self.downloaded+=len(b)
        return self.blocks[i]
    def read(self,n=-1):
        n=min(self.size-self.at,n if n>=0 else self.size-self.at);chunks=[]
        while n>0:
            i,off=divmod(self.at,self.block);b=self.fetch(i);k=min(len(b)-off,n)
            chunks.append(b[off:off+k]);self.at+=k;n-=k
        return b''.join(chunks)
def get(url):
    with urllib.request.urlopen(urllib.request.Request(url,headers=HEADER),timeout=45) as r:return r.read()
core=['3dobjs/base.obj','rigs/default.mhskel','rigs/default_weights.mhw','targets/macrodetails/asian-male-young.target','targets/macrodetails/universal-male-young-averagemuscle-averageweight.target','eyes/low-poly/low-poly.mhclo','eyes/low-poly/low-poly.obj','eyes/high-poly/high-poly.obj','eyes/high-poly/high-poly.mhclo']
manifest={'license':'CC0 core/system assets, official license confirmed https://static.makehumancommunity.org/about/license.html','core':{},'pack_source':PACK,'pack_page':'https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html','pack':{}}
for rel in core:
    meta=json.loads(get('https://api.github.com/repos/makehumancommunity/makehuman/contents/makehuman/data/'+rel+'?ref=v1.3.0'))
    target=CACHE/'core'/rel;target.parent.mkdir(parents=True,exist_ok=True)
    data=target.read_bytes() if target.exists() else get(meta['download_url'])
    assert hashlib.sha1(b'blob '+str(len(data)).encode()+b'\0'+data).hexdigest()==meta['sha']
    target.write_bytes(data)
    manifest['core'][rel]={'sha256':hashlib.sha256(data).hexdigest(),'git_blob_sha1':meta['sha'],'source':meta['download_url']}
    print('CORE_VERIFIED',rel,len(data),flush=True)
r=RangeFile(PACK)
with zipfile.ZipFile(r) as z:
 names=z.namelist()
 # list actual selected groups before extracting. No nude mesh rendered or delivered.
 selectors=['male_worksuit01','young_asian_male','short04','eyebrow001','eyelashes01','shoes02','brown.mhmat','brown.png','brown_diffuse','brown_eye']
 selected=[n for n in names if not n.endswith('/') and any(x in n.lower() for x in selectors)]
 print('PACK_SELECTED',len(selected),selected[:70],flush=True)
 for n in selected:
    # skip preview thumbs, documentation and extremely large duplicate alternatives.
    if n.lower().endswith(('.thumb','.blend')):continue
    rel=Path(n)
    assert not rel.is_absolute() and '..' not in rel.parts
    target=CACHE/'pack'/rel;target.parent.mkdir(parents=True,exist_ok=True)
    if target.exists():
        data=target.read_bytes()
        import zlib
        assert (zlib.crc32(data)&0xffffffff)==z.getinfo(n).CRC
    else:
        data=z.read(n);target.write_bytes(data)
    manifest['pack'][n]={'sha256':hashlib.sha256(data).hexdigest(),'crc32':format(z.getinfo(n).CRC,'08x'),'bytes':len(data)}
    print('PACK_VERIFIED',n,len(data),flush=True)
(CACHE/'source-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('MAKEHUMAN_SOURCE_READY bytes_downloaded_from_pack=',r.downloaded,'total_pack_bytes=',r.size,flush=True)
