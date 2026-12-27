import fs from 'node:fs/promises';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { compactPrimitive, prune } from '@gltf-transform/functions';
import { MeshoptSimplifier as S } from 'meshoptimizer';
import { createHash } from 'node:crypto';
await S.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS),out='assets/source-tree-a25';
await fs.mkdir(out,{recursive:true});
const sourceList=[
 {id:'jacaranda',source:'assets/source-pasture-a22/jacaranda-a22-lod1.glb',url:'https://polyhaven.com/a/jacaranda_tree'},
 {id:'broadleaf',source:'assets/source-tree-candidate/broadleaf-mid.glb',url:'https://polyhaven.com/a/tree_small_02'}
],files=[];
function decimate(doc,p,target,error){
 const pos=Float32Array.from(p.getAttribute('POSITION').getArray()),old=p.getIndices(),idx=Uint32Array.from(old.getArray());
 const uv=p.getAttribute('TEXCOORD_0').getArray(),normal=p.getAttribute('NORMAL').getArray(),attr=new Float32Array(pos.length/3*5);
 for(let i=0;i<pos.length/3;i++){attr[i*5]=uv[i*2];attr[i*5+1]=uv[i*2+1];attr.set(normal.slice(i*3,i*3+3),i*5+2)}
 if(idx.length/3<=target)return {old:idx.length/3,now:idx.length/3,error:0};
 const [r,e]=S.simplifyWithAttributes(idx,pos,3,attr,5,[.08,.08,.012,.012,.012],null,target*3,error,['Permissive']);
 if(r.length>90&&r.length<idx.length){p.setIndices(doc.createAccessor().setType('SCALAR').setArray(r).setBuffer(old.getBuffer()));compactPrimitive(p)}
 return {old:idx.length/3,now:p.getIndices().getCount()/3,error:e};
}
function leafSelection(doc,p,ratio,expand) {
 const old=p.getIndices(),idx=Uint32Array.from(old.getArray()),N=p.getAttribute('POSITION').getCount(),parents=Int32Array.from({length:N},(_,x)=>x);
 function root(a){while(parents[a]!==a){parents[a]=parents[parents[a]];a=parents[a]}return a}
 function join(a,b){a=root(a);b=root(b);if(a!==b)parents[b]=a;}
 for(let i=0;i<idx.length;i+=3){join(idx[i],idx[i+1]);join(idx[i],idx[i+2]);}
 const groups=new Map();for(let i=0;i<idx.length;i+=3){const k=root(idx[i]);if(!groups.has(k))groups.set(k,[]);groups.get(k).push(idx[i],idx[i+1],idx[i+2]);}
 // Select entire leaves, not arbitrary triangles; deterministic spatially distributed component order.
 let kept=0,i=0;const all=[],pos=Float32Array.from(p.getAttribute("POSITION").getArray());
 for(const ids of groups.values()){const hash=Math.imul((i++)+725,2654435761)>>>0;if(hash/4294967296<ratio){all.push(...ids);kept++;
   const verts=[...new Set(ids)];const center=[0,0,0];for(const id of verts)for(let d=0;d<3;d++)center[d]+=pos[id*3+d]/verts.length;
   for(const id of verts)for(let d=0;d<3;d++)pos[id*3+d]=center[d]+(pos[id*3+d]-center[d])*expand;
  }}
 if(all.length<100)throw Error('leaf selection too sparse');
 p.getAttribute("POSITION").setArray(pos);p.setIndices(doc.createAccessor().setType('SCALAR').setArray(Uint32Array.from(all)).setBuffer(old.getBuffer()));compactPrimitive(p);
 return {old:idx.length/3,now:all.length/3,components:groups.size,kept,leaf_scale:expand};
}
for(const s of sourceList)for(const mode of ['mid-distance','shadow']){
 const d=await io.read(s.source);const stats=[];
 for(const mesh of d.getRoot().listMeshes())for(const p of mesh.listPrimitives()){
  const mat=p.getMaterial().getName();
  stats.push({material:mat,...(mat.includes('leaves')?leafSelection(d,p,mode==='shadow'?.38:.65,mode==='shadow'?1.55:1.12):decimate(d,p,mat.includes('trunk')?(mode==='shadow'?3000:5200):(mode==='shadow'?3800:8000),mode==='shadow'?.020:.015))});
 }
 await d.transform(prune());
 const file=s.id+'-'+mode+'.glb';await io.write(out+'/'+file,d);const bytes=await fs.readFile(out+'/'+file);
 files.push({file,asset:s.id,mode,stats,triangles:stats.reduce((a,v)=>a+v.now,0),sha256:createHash('sha256').update(bytes).digest('hex'),source:s.url,source_sha256:createHash('sha256').update(await fs.readFile(s.source)).digest('hex'),license:'CC0',derivative:'Whole original leaf components selected; branch and bark UV protected simplification. Shadow proxy for shadows only, never close visible model.'});
 console.log(file,files.at(-1).triangles,stats);
}
await fs.writeFile(out+'/manifest.json',JSON.stringify({files},null,2)+'\n');
