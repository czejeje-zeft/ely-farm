import fs from 'node:fs/promises';
import {createHash} from 'node:crypto';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { compactPrimitive,prune } from '@gltf-transform/functions';
import { MeshoptSimplifier as S } from 'meshoptimizer';
await S.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
const input='assets/foliage-cache/tree_small_02/masked.gltf',out='assets/source-tree-candidate';
await fs.mkdir(out,{recursive:true});
const report={source:JSON.parse(await fs.readFile('assets/foliage-cache/tree_small_02/source.json','utf8')),note:'Burkea africana broadleaf proxy candidate, not estate fruit-tree species or accepted asset.',lods:[]};
function replace(d,p,arr){const old=p.getIndices();p.setIndices(d.createAccessor().setType('SCALAR').setArray(Uint32Array.from(arr)).setBuffer(old.getBuffer()));compactPrimitive(p);}
for(const [name,leafTarget,branchTarget,trunkTarget] of [['broadleaf-detail',340000,36000,24000],['broadleaf-mid',120000,12500,8500]]){
 const d=await io.read(input);
 const record={file:name+'.glb',primitives:[]};
 for(const p of d.getRoot().listMeshes()[0].listPrimitives()){
  const material=p.getMaterial().getName(),index=Uint32Array.from(p.getIndices().getArray()),pos=Float32Array.from(p.getAttribute('POSITION').getArray());
  let next,leafError=null;
  if(material.includes('leaves')){
  const [arr,error]=S.simplify(index,pos,3,leafTarget*3,.03,[]);
  if(error>.01||arr.length/3>leafTarget*1.1)throw new Error('leaf silhouette error '+error);
  next=arr;leafError=error;console.log('LEAF_SURFACE_SIMPLIFY',index.length/3,next.length/3,error);
 }
  else {
   let target=material.includes('branch')?branchTarget:trunkTarget;
   const [reduced,error]=S.simplify(index,pos,3,target*3,.075,[]);next=reduced;
   if(next.length/3>target*2){const [sloppy]=S.simplifySloppy(next,pos,3,null,target*3,.02);if(sloppy.length>12)next=sloppy}
  }
  if(next.length>12&&next.length<index.length)replace(d,p,next);
  record.primitives.push({name:material,before:index.length/3,after:p.getIndices().getCount()/3,...(leafError===null?{}:{normalized_simplification_error:leafError})});
 }
 await d.transform(prune());
 await io.write(out+'/'+record.file,d);
 const data=await fs.readFile(out+'/'+record.file);record.sha256=createHash('sha256').update(data).digest('hex');record.bytes=data.length;
 report.lods.push(record);console.log('TREE_CANDIDATE',JSON.stringify(record));
}
await fs.writeFile(out+'/manifest.json',JSON.stringify(report,null,2));
