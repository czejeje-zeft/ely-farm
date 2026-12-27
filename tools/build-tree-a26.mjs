import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { compactPrimitive, prune } from '@gltf-transform/functions';
import { MeshoptSimplifier as S } from 'meshoptimizer';
import { createHash } from 'node:crypto';
await S.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS),out='assets/source-tree-a26',cache=path.join(os.homedir(),'ely-farm-tools','tree-a26');
const sources=JSON.parse(await fs.readFile(out+'/source-manifest.json'));const files=[];
function decimate(doc,p,target,error){
 const pos=Float32Array.from(p.getAttribute('POSITION').getArray()),old=p.getIndices(),idx=Uint32Array.from(old.getArray());
 if(idx.length/3<=target)return {source_triangles:idx.length/3,triangles:idx.length/3,error:0};
 const uv=p.getAttribute('TEXCOORD_0').getArray(),normal=p.getAttribute('NORMAL').getArray(),a=new Float32Array(pos.length/3*5);
 for(let i=0;i<pos.length/3;i++){a[i*5]=uv[i*2];a[i*5+1]=uv[i*2+1];a.set(normal.slice(i*3,i*3+3),i*5+2)}
 const [r,e]=S.simplifyWithAttributes(idx,pos,3,a,5,[.10,.10,.015,.015,.015],null,target*3,error,['Permissive']);
 if(r.length>90&&r.length<idx.length){p.setIndices(doc.createAccessor().setType('SCALAR').setArray(r).setBuffer(old.getBuffer()));compactPrimitive(p);}
 return {source_triangles:idx.length/3,triangles:p.getIndices().getCount()/3,error:e};
}
function leaves(doc,p,ratio,expand){
 const old=p.getIndices(),idx=Uint32Array.from(old.getArray()),pos=Float32Array.from(p.getAttribute('POSITION').getArray()),n=pos.length/3;
 const parents=Int32Array.from({length:n},(_,i)=>i);
 function root(a){while(parents[a]!==a){parents[a]=parents[parents[a]];a=parents[a]}return a;}
 function join(a,b){a=root(a);b=root(b);if(a!==b)parents[b]=a;}
 for(let i=0;i<idx.length;i+=3){join(idx[i],idx[i+1]);join(idx[i],idx[i+2]);}
 const groups=new Map();for(let i=0;i<idx.length;i+=3){const k=root(idx[i]);if(!groups.has(k))groups.set(k,[]);groups.get(k).push(idx[i],idx[i+1],idx[i+2]);}
 if(ratio===1&&expand===1)return {source_triangles:idx.length/3,triangles:idx.length/3,leaf_components:groups.size,kept:groups.size,leaf_scale:1};
 let kept=0,i=0;const all=[];
 for(const ids of groups.values()){
  const hash=Math.imul((i++)+725,2654435761)>>>0;if(hash/4294967296>=ratio)continue;
  all.push(...ids);kept++;if(expand===1)continue;
  const verts=[...new Set(ids)],center=[0,0,0];
  for(const id of verts)for(let q=0;q<3;q++)center[q]+=pos[id*3+q]/verts.length;
  for(const id of verts)for(let q=0;q<3;q++)pos[id*3+q]=center[q]+(pos[id*3+q]-center[q])*expand;
 }
 if(all.length<100)throw Error('Leaf component selection failed');
 p.getAttribute('POSITION').setArray(pos);p.setIndices(doc.createAccessor().setType('SCALAR').setArray(Uint32Array.from(all)).setBuffer(old.getBuffer()));compactPrimitive(p);
 return {source_triangles:idx.length/3,triangles:all.length/3,leaf_components:groups.size,kept,leaf_scale:expand};
}
const modes={
 detail:{leaf:1,expand:1,bark:48000,branch:65000,error:.0055},
 eco:{leaf:.86,expand:1.025,bark:22000,branch:36000,error:.0095},
 mid:{leaf:.65,expand:1.12,bark:6200,branch:9000,error:.015},
 shadow:{leaf:.38,expand:1.55,bark:3000,branch:5000,error:.020}
};
for(const source of sources)for(const [mode,budget] of Object.entries(modes)){
 const p=path.join(cache,source.asset,'leafcards.gltf');const doc=await io.read(p);const stats=[];
 for(const mesh of doc.getRoot().listMeshes())for(const prim of mesh.listPrimitives()){
  const mat=prim.getMaterial().getName();
  stats.push({material:mat,...(mat.toLowerCase().includes('leav')?leaves(doc,prim,budget.leaf,budget.expand):decimate(doc,prim,mat.toLowerCase().includes('branch')?budget.branch:budget.bark,budget.error))});
 }
 await doc.transform(prune());
 const file=source.asset+'-'+mode+'.glb';await io.write(out+'/'+file,doc);const bytes=await fs.readFile(out+'/'+file);const cardReport=JSON.parse(await fs.readFile(path.join(cache,source.asset,'leafcards-report.json')));
 files.push({file,asset:source.asset,mode,stats,triangles:stats.reduce((a,v)=>a+v.triangles,0),sha256:createHash('sha256').update(bytes).digest('hex'),license:'CC0',source:source.page,source_leaf_report:cardReport,derivative:'Source UV affine whole-leaf cards, original bark, alpha padded textures and UV/normal protected branch simplification. Generic coastal canopy model, not species-labelled farm tree.'});
 console.log(file,files.at(-1).triangles,stats);
}
await fs.writeFile(out+'/manifest.json',JSON.stringify({files,sources},null,2)+'\n');
