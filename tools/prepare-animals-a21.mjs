import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dequantize,prune,compactPrimitive} from '@gltf-transform/functions';
import {MeshoptDecoder,MeshoptSimplifier as S} from 'meshoptimizer';
import {createHash} from 'node:crypto';
await Promise.all([MeshoptDecoder.ready,S.ready]);
const cache=path.join(os.homedir(),'ely-farm-tools','animals-a21'),out='assets/source-animals-a21';await fs.mkdir(out,{recursive:true});
const m=JSON.parse(await fs.readFile(path.join(cache,'manifest.json'),'utf8'));const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const reports=[];
for(const r of m){
 if(r.asset==='tevy-cow')continue;
 const src=path.join(cache,r.asset+'.glb');const raw=await fs.readFile(src);if(createHash('sha256').update(raw).digest('hex')!==r.sha256)throw Error('source hash mismatch '+r.asset);
 const variants=r.asset.startsWith('tevy-')||r.asset==='innerscene-cow'?[{key:r.asset,ratio:1}]:
 r.asset==='grab3d-cow'?[{key:r.asset+'-full',ratio:1},{key:r.asset+'-lod0',ratio:.14},{key:r.asset+'-lod1',ratio:.035}]:
 [{key:r.asset+'-lod0',ratio:1},{key:r.asset+'-lod1',ratio:.28},{key:r.asset+'-lod2',ratio:.06}];
 for(const v of variants){
  const d=await io.read(src);const root=d.getRoot();const ext=root.listExtensionsUsed().find(e=>e.extensionName==='EXT_meshopt_compression');if(ext)ext.dispose();await d.transform(dequantize(),prune());let before=0,after=0,error=0;
  for(const mesh of root.listMeshes())for(const p of mesh.listPrimitives()){
   const ix=p.getIndices();const pts=p.getAttribute('POSITION');let n=(ix?.getCount()??pts.getCount())/3;before+=n;
   if(ix&&v.ratio<1&&n>300){
    const target=Math.max(150,Math.round(n*v.ratio))*3;const [result,e]=S.simplify(Uint32Array.from(ix.getArray()),Float32Array.from(pts.getArray()),3,target,v.ratio<.10?.025:.009,[]);
    if(result.length>=150&&result.length<ix.getCount()){p.setIndices(d.createAccessor().setType('SCALAR').setArray(Uint32Array.from(result)).setBuffer(ix.getBuffer()));compactPrimitive(p);}
    error=Math.max(e,error);
   }
   after+=(p.getIndices()?.getCount()??p.getAttribute('POSITION').getCount())/3;
  }
  await d.transform(prune());const file=v.key+'.glb';await io.write(out+'/'+file,d);const b=await fs.readFile(out+'/'+file);
  reports.push({asset:r.asset,file,source_url:r.url,page:r.page,license:r.license,source_sha256:r.sha256,source_bytes:r.bytes,triangles:after,source_triangles:before,normalized_error:error,animations:root.listAnimations().map(a=>a.getName()),joints:root.listSkins().map(s=>s.listJoints().length),sha256:createHash('sha256').update(b).digest('hex'),bytes:b.length,derivative:'Meshopt decompressed; native candidate; ratios as reported; no new animation on static source.'});
  console.log('ANIMAL',file,before,after,error,root.listAnimations().map(a=>a.getName()).join(','));
 }
}
await fs.writeFile(out+'/manifest.json',JSON.stringify({files:reports},null,2)+'\n');
