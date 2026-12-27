import fs from 'node:fs/promises';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {prune,compactPrimitive} from '@gltf-transform/functions';
import {MeshoptSimplifier as S} from 'meshoptimizer';
import {createHash} from 'node:crypto';
await S.ready;
const root='assets/foliage-cache/workshop-a17',out='assets/source-workshop-a17/models',io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
await fs.mkdir(out,{recursive:true});
const sources=JSON.parse(await fs.readFile('assets/source-workshop-a17/source-manifest.json'));
const reports=[];
for(const asset of Object.keys(sources)){
 const d=await io.read(root+'/'+asset+'/'+asset+'_1k.gltf');
 let before=0,after=0,err=0;
 for(const m of d.getRoot().listMeshes())for(const p of m.listPrimitives()){
  const indices=p.getIndices();if(!indices)continue;
  const ix=Uint32Array.from(indices.getArray()),pts=Float32Array.from(p.getAttribute('POSITION').getArray());
  before+=ix.length/3;
  const goal=Math.max(120,Math.floor(ix.length/3*.52));
  if(ix.length/3>500){
   const [r,e]=S.simplify(ix,pts,3,goal*3,.004,[]);
   if(r.length>=180&&r.length<ix.length){
    p.setIndices(d.createAccessor().setType('SCALAR').setArray(Uint32Array.from(r)).setBuffer(indices.getBuffer()));compactPrimitive(p);
   }
   err=Math.max(err,e);
  }
  after+=p.getIndices().getCount()/3;
 }
 await d.transform(prune());
 const file=asset+'.glb';await io.write(out+'/'+file,d);
 const b=await fs.readFile(out+'/'+file);
 reports.push({asset,file,source_triangles:before,triangles:after,normalized_error:err,sha256:createHash('sha256').update(b).digest('hex'),bytes:b.length});
 console.log('WORKSHOP',asset,before,after,err,b.length);
}
await fs.writeFile(out+'/manifest.json',JSON.stringify({license:'CC0',files:reports},null,2));
