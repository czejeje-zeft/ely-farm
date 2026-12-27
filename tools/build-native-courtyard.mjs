import fs from 'node:fs/promises';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dequantize,compactPrimitive,prune} from '@gltf-transform/functions';
import {MeshoptSimplifier as S,MeshoptDecoder,MeshoptEncoder} from 'meshoptimizer';
await Promise.all([S.ready,MeshoptDecoder.ready,MeshoptEncoder.ready]);
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder,'meshopt.encoder':MeshoptEncoder});
const source='dist/models/v5/home.glb',reference='dist/models/preview-candidate/home.glb';
const d=await io.read(source),ref=await io.read(reference);
await d.transform(dequantize());
const meshes=d.getRoot().listMeshes(),candidate=ref.getRoot().listMeshes();
const records=[];
if(meshes.length!==18||candidate.length!==18)throw Error('Home mesh structure changed; re-audit before applying LOD');
for(let i=0;i<meshes.length;i++){
 const before=meshes[i].listPrimitives().reduce((sum,p)=>sum+p.getIndices().getCount()/3,0);
 // Mesh 6 contains the actual continuous shell (deck/planks/roof/walls/glass).
 // Keep its full source topology; simplify only attached objects/instances.
 if(i!==6){
  for(let j=0;j<meshes[i].listPrimitives().length;j++){
   const p=meshes[i].listPrimitives()[j],ix=p.getIndices(),v=p.getAttribute('POSITION');
   const goal=candidate[i].listPrimitives()[j]?.getIndices()?.getCount()??ix.getCount();
   if(!ix||!v||ix.getCount()<=goal)continue;
   const idx=Uint32Array.from(ix.getArray()),pos=Float32Array.from(v.getArray());
   const [first]=S.simplify(idx,pos,3,Math.max(12,Math.floor(goal/3)*3),.018,[]);
   let next=first;
   if(next.length>goal*1.4){
    const [reduced]=S.simplifySloppy(next,pos,3,null,Math.max(12,Math.floor(goal/3)*3),.018);
    if(reduced.length>=12)next=reduced;
   }
   if(next.length>=12&&next.length<idx.length){
    p.setIndices(d.createAccessor().setType('SCALAR').setArray(next).setBuffer(ix.getBuffer()));compactPrimitive(p);
   }
  }
 }
 const after=meshes[i].listPrimitives().reduce((sum,p)=>sum+p.getIndices().getCount()/3,0);
 records.push({mesh:i,before,after,continuous_shell:i===6});
}
await d.transform(prune());
for(const ext of d.getRoot().listExtensionsUsed())if(ext.extensionName==='EXT_meshopt_compression')ext.dispose();
const out='assets/source-architecture';
await fs.mkdir(out,{recursive:true});
await io.write(out+'/home-courtyard.glb',d);
await fs.writeFile(out+'/home-courtyard-report.json',JSON.stringify({source,reference,purpose:'Restore exactly original continuous shell topology, preserve instance transforms; compare native M1 views',records},null,2));
console.log('M1_RESTORED_SHELL',records[6], 'bytes',(await fs.stat(out+'/home-courtyard.glb')).size);
