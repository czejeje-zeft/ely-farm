import fs from 'node:fs/promises';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { compactPrimitive, prune } from '@gltf-transform/functions';
import { MeshoptSimplifier as S } from 'meshoptimizer';
await S.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
const root='assets/foliage-cache',out='assets/source-foliage';
await fs.mkdir(out,{recursive:true});
const report=[];
function replaceIndices(d,p,arr){
 const old=p.getIndices();p.setIndices(d.createAccessor().setType('SCALAR').setArray(Uint32Array.from(arr)).setBuffer(old.getBuffer()));compactPrimitive(p);
}
function selectCompleteLeaves(indices,pos,targetTriangles){
 const nv=pos.length/3,parent=new Int32Array(nv),size=new Int32Array(nv);
 for(let i=0;i<nv;i++){parent[i]=i;size[i]=1;}
 function find(a){while(parent[a]!==a){parent[a]=parent[parent[a]];a=parent[a];}return a;}
 function join(a,b){a=find(a);b=find(b);if(a===b)return;if(size[a]<size[b]){const c=a;a=b;b=c;}parent[b]=a;size[a]+=size[b];}
 for(let i=0;i<indices.length;i+=3){join(indices[i],indices[i+1]);join(indices[i],indices[i+2]);}
 const counts=new Int32Array(nv);
 for(let i=0;i<indices.length;i+=3)counts[find(indices[i])]++;
 let components=[];for(let i=0;i<nv;i++)if(counts[i])components.push(i);
 // Stable, spatially spread whole connected leaves; never sample individual triangles.
 const hash=x=>{x=Math.imul(x^0x9e3779b9,0x85ebca6b);x=Math.imul(x^(x>>>13),0xc2b2ae35);return (x^(x>>>16))>>>0;};
 components.sort((a,b)=>hash(a)-hash(b));
 const selected=new Uint8Array(nv);let count=0,kept=0;
 for(const c of components){if(count+counts[c]>targetTriangles&&count>targetTriangles*.75)continue;selected[c]=1;count+=counts[c];kept++;if(count>=targetTriangles)break;}
 const arr=new Uint32Array(count*3);let off=0;
 for(let i=0;i<indices.length;i+=3)if(selected[find(indices[i])]){arr[off++]=indices[i];arr[off++]=indices[i+1];arr[off++]=indices[i+2];}
 console.log('LEAF_COMPONENTS',components.length,'kept',kept,'triangles',count);
 return arr;
}
const tree=await io.read(root+'/island_tree_02/masked.gltf');
for(const p of tree.getRoot().listMeshes()[0].listPrimitives()){
 const indices=Uint32Array.from(p.getIndices().getArray()),pos=Float32Array.from(p.getAttribute('POSITION').getArray());
 const name=p.getMaterial().getName(),before=indices.length/3;
 if(name.includes('leaves')){
  const [simplified,error]=S.simplify(indices,pos,3,90000*3,.01,[]);
  console.log('LEAF_SIMPLIFY',before,simplified.length/3,'normalized error',error);
  const next=simplified.length/3<=105000?simplified:selectCompleteLeaves(indices,pos,90000);
  if(next.length&&next.length<indices.length)replaceIndices(tree,p,next);
 }else if(name.includes('branches')){
  const [next]=S.simplify(indices,pos,3,Math.floor(22000)*3,.08,[]);
  console.log('BRANCH_SIMPLIFY',before,next.length/3);
  if(next.length>=12&&next.length<indices.length)replaceIndices(tree,p,next);
  // The remaining fine branches use a surface-preserving simplifier, not triangle deletion.
  if(p.getIndices().getCount()/3>45000){
   const idx=Uint32Array.from(p.getIndices().getArray()),pts=Float32Array.from(p.getAttribute('POSITION').getArray());
   const [reduced]=S.simplifySloppy(idx,pts,3,null,35000*3,.025);
   if(reduced.length>=12&&reduced.length<idx.length)replaceIndices(tree,p,reduced);
  }
 }
 const after=p.getIndices().getCount()/3;
 report.push({asset:'island_tree_02',primitive:name,before,after});
}
await tree.transform(prune());
await io.write(out+'/tree-near.glb',tree);
for(const [id,tag] of [[0,'grass-near'],[6,'grass-mid']]){
 const d=await io.read(root+'/grass_medium_01/masked.gltf');
 const nodes=d.getRoot().listNodes();
 const keep=nodes.find(n=>n.getMesh()===d.getRoot().listMeshes()[id]);
 if(!keep)throw new Error('Missing grass '+tag);
 keep.setTranslation([0,0,0]);
 for(const n of nodes)if(n!==keep)n.dispose();
 await d.transform(prune());
 const p=keep.getMesh().listPrimitives()[0];
 const ix=Uint32Array.from(p.getIndices().getArray()),pos=Float32Array.from(p.getAttribute('POSITION').getArray());
 const [reduced,error]=S.simplify(ix,pos,3,(tag==='grass-near'?390:130)*3,.015,[]);
 if(reduced.length>=12&&reduced.length<ix.length)replaceIndices(d,p,reduced);
 report.push({asset:tag,triangles:p.getIndices().getCount()/3,error});
 await io.write(out+'/'+tag+'.glb',d);
}
await fs.writeFile(out+'/lod-report.json',JSON.stringify(report,null,2));
console.log(JSON.stringify(report));
