import fs from 'node:fs/promises';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { prune,compactPrimitive } from '@gltf-transform/functions';
import { MeshoptSimplifier as S } from 'meshoptimizer';
import {createHash} from 'node:crypto';
await S.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS),root='assets/foliage-cache/tools-a13',out='assets/source-tools-a13';
const result=[];
for(const asset of ['watering_can_metal_01','rusted_spade_01','wooden_bucket_01','metal_toolbox','metal_tool_chest']){
 const d=await io.read(root+'/'+asset+'/'+asset+'_1k.gltf');
 for(const quality of ['original','mid']){
  let errors=[];
  if(quality==='mid'){
   for(const m of d.getRoot().listMeshes())for(const p of m.listPrimitives()){
    const ix=Uint32Array.from(p.getIndices().getArray()),pos=Float32Array.from(p.getAttribute('POSITION').getArray());
    if(ix.length<300)continue;
    const [reduced,error]=S.simplify(ix,pos,3,Math.max(90,Math.floor(ix.length/6)*3),.006,[]);
    if(reduced.length>=90&&reduced.length<ix.length){
     p.setIndices(d.createAccessor().setType('SCALAR').setArray(Uint32Array.from(reduced)).setBuffer(p.getIndices().getBuffer()));compactPrimitive(p);
    }
    errors.push(error);
   }
   await d.transform(prune());
  }
  const file=asset+'-'+quality+'.glb';await io.write(out+'/'+file,d);
  const b=await fs.readFile(out+'/'+file);
  const triangles=d.getRoot().listMeshes().reduce((a,m)=>a+m.listPrimitives().reduce((x,p)=>x+p.getIndices().getCount()/3,0),0);
  result.push({asset,file,lod:quality,triangles,normalized_max_error:errors.length?Math.max(...errors):0,sha256:createHash('sha256').update(b).digest('hex'),bytes:b.length});
  console.log(asset,quality,triangles,b.length);
 }
}
await fs.writeFile(out+'/manifest.json',JSON.stringify({license:'CC0',source:'source-manifest.json',files:result},null,2));
