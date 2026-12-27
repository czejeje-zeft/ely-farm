import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { compactPrimitive, prune } from '@gltf-transform/functions';
import { MeshoptSimplifier as S } from 'meshoptimizer';
import { createHash } from 'node:crypto';
await S.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS), cache=path.join(os.homedir(),'ely-farm-tools','courtyard-a23'), out='assets/source-courtyard-a23';
const sources=JSON.parse(await fs.readFile(out+'/source-manifest.json')), records=[];
for (const source of sources){
 const src=path.join(cache,source.asset,source.asset==='flower_gazania'?'masked.gltf':source.asset+'_1k.gltf');
 const original=await io.read(src);const names=original.getRoot().listNodes().filter(n=>n.getMesh()).map(n=>n.getName());
 for (let variant=0;variant<names.length;variant++)for(let lod=0;lod<2;lod++){
  const d=await io.read(src);const root=d.getRoot(),node=root.listNodes().find(n=>n.getName()===names[variant]);
  for(const n of root.listNodes())if(n!==node)n.dispose();node.setTranslation([0,0,0]);
  await d.transform(prune());
  const boundsMin=[Infinity,Infinity,Infinity],boundsMax=[-Infinity,-Infinity,-Infinity];let originalTris=0,tri=0;
  for (const p of node.getMesh().listPrimitives()){
   const a=p.getAttribute('POSITION');const arr=a.getArray();for(let i=0;i<arr.length;i++) {boundsMin[i%3]=Math.min(boundsMin[i%3],arr[i]);boundsMax[i%3]=Math.max(boundsMax[i%3],arr[i])}
   const index=p.getIndices();if(!index)continue;const ix=Uint32Array.from(index.getArray());originalTris+=ix.length/3;
   if(lod===1){
    const limit=source.asset.startsWith('flower')?4500:2200;const desired=Math.max(100,Math.min(limit,Math.round(ix.length/3*.45)))*3;
    const [red]=S.simplify(ix,Float32Array.from(arr),3,desired,.012,[]);
    if(red.length>30){p.setIndices(d.createAccessor().setType('SCALAR').setArray(red).setBuffer(index.getBuffer()));compactPrimitive(p)}
   }
   tri+=p.getIndices().getCount()/3;
  }
  await d.transform(prune());
  const file=source.asset+'-v'+variant+'-lod'+lod+'.glb';await io.write(out+'/'+file,d);const b=await fs.readFile(out+'/'+file);
  records.push({file,asset:source.asset,source_node:names[variant],lod,source_triangles:originalTris,triangles:tri,bounds_m:boundsMax.map((v,i)=>v-boundsMin[i]),sha256:createHash('sha256').update(b).digest('hex'),license:'CC0',source:source.page});
  console.log(file,tri,records.at(-1).bounds_m.join(','));
 }
}
await fs.writeFile(out+'/manifest.json',JSON.stringify({files:records,sources,derivative:'Original source model separated per node and each native LOD independently rendered before use.'},null,2)+'\n');
