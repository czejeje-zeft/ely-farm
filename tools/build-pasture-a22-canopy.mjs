import fs from 'node:fs/promises';import os from 'node:os';import path from 'node:path';import {NodeIO} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';import {compactPrimitive,prune} from '@gltf-transform/functions';import {MeshoptSimplifier as S} from 'meshoptimizer';import {createHash} from 'node:crypto';await S.ready;
const cache=path.join(os.homedir(),'ely-farm-tools','pasture-a22'),out='assets/source-pasture-a22',io=new NodeIO().registerExtensions(ALL_EXTENSIONS);const m=JSON.parse(await fs.readFile(out+'/manifest.json'));const records=m.files.filter(r=>!r.file.startsWith('jacaranda-a22-')&&!r.file.startsWith('fern-a22-')&&!r.file.startsWith('shrub-a22-'));
function decimate(doc,p,target,error,protectUV=false){
 const pos=Float32Array.from(p.getAttribute('POSITION').getArray());const old=p.getIndices();const idx=Uint32Array.from(old.getArray());if(idx.length/3<=target)return {old:idx.length/3,now:idx.length/3,error:0};
 let r,e;
 if(protectUV){
  const uv=p.getAttribute('TEXCOORD_0').getArray(),normal=p.getAttribute('NORMAL').getArray(),attrs=new Float32Array(pos.length/3*5);
  for(let i=0;i<pos.length/3;i++){attrs[i*5]=uv[i*2];attrs[i*5+1]=uv[i*2+1];attrs.set(normal.slice(i*3,i*3+3),i*5+2)}
  [r,e]=S.simplifyWithAttributes(idx,pos,3,attrs,5,[.07,.07,.012,.012,.012],null,target*3,error,["Permissive"]);
 }else [r,e]=S.simplify(idx,pos,3,target*3,error,[]);
 if(!protectUV&&r.length/3>target*1.6){let [q,qe]=S.simplifySloppy(idx,pos,3,null,target*3,error*1.8);if(q.length>=300&&q.length<r.length){r=q;e=qe;}}
 if(r.length>90&&r.length<idx.length){p.setIndices(doc.createAccessor().setType('SCALAR').setArray(Uint32Array.from(r)).setBuffer(old.getBuffer()));compactPrimitive(p);}
 return {old:idx.length/3,now:p.getIndices().getCount()/3,error:e}
}
function leafSubset(doc,p,ratio){
 const old=p.getIndices(),idx=Uint32Array.from(old.getArray()),N=p.getAttribute('POSITION').getCount();const parent=Int32Array.from({length:N},(_,i)=>i);const find=a=>{while(parent[a]!==a){parent[a]=parent[parent[a]];a=parent[a]}return a};const join=(a,b)=>{a=find(a);b=find(b);if(a!==b)parent[b]=a};for(let i=0;i<idx.length;i+=3){join(idx[i],idx[i+1]);join(idx[i],idx[i+2]);}
 const groups=new Map();for(let i=0;i<idx.length;i+=3){const k=find(idx[i]);if(!groups.has(k))groups.set(k,[]);groups.get(k).push(idx[i],idx[i+1],idx[i+2]);}
 const flat=[];let k=0,kept=0;for(const ids of groups.values()){let hash=Math.imul(k+927,2654435761)>>>0;if(hash/4294967296<ratio){flat.push(...ids);kept++;}k++;}
 p.setIndices(doc.createAccessor().setType('SCALAR').setArray(Uint32Array.from(flat)).setBuffer(old.getBuffer()));compactPrimitive(p);return {old:idx.length/3,now:flat.length/3,components:groups.size,kept};
}
for(const lod of [0,1]){
 const doc=await io.read(path.join(cache,'jacaranda_tree','leafcards.gltf')),root=doc.getRoot(),stats=[];
 for(const p of root.listMeshes()[0].listPrimitives()){
  const mat=p.getMaterial().getName();if(mat.includes('leaves'))stats.push({part:mat,...(lod===0?{old:p.getIndices().getCount()/3,now:p.getIndices().getCount()/3}:leafSubset(doc,p,.65))});
  else stats.push({part:mat,...decimate(doc,p,mat.includes('trunk')?(lod===0?30000:14000):(lod===0?65000:26000),lod===0?.006:.014,true)});
  console.log('TREE',lod,stats.at(-1));
 }
 await doc.transform(prune());const file='jacaranda-a22-lod'+lod+'.glb';await io.write(out+'/'+file,doc);const b=await fs.readFile(out+'/'+file);records.push({file,asset:'jacaranda_tree',lod,triangles:stats.reduce((a,v)=>a+v.now,0),stats,sha256:createHash('sha256').update(b).digest('hex'),source:'https://polyhaven.com/a/jacaranda_tree',license:'CC0',derivative:'Original source trunk/branches decimated; all actual source leaf components represented by UV-affine cards in high; 65% whole cards in mid; original alpha restored.'});console.log('CANOPY_NATIVE',file,b.length);
}
for(const [key,names,prefix] of [['fern_02',['fern_02_a','fern_02_b'],'fern-a22'],['shrub_04',['shrub_04'],'shrub-a22']]){
 for(let v=0;v<names.length;v++)for(let lod=0;lod<2;lod++){
  const d=await io.read(path.join(cache,key,'masked.gltf')),root=d.getRoot(),node=root.listNodes().find(n=>n.getName()===names[v]);if(!node)throw Error(names[v]);for(const n of root.listNodes())if(n!==node)n.dispose();node.setTranslation([0,0,0]);await d.transform(prune());let count=0;for(const p of node.getMesh().listPrimitives()){if(lod===1){const target=Math.max(250,Math.round(p.getIndices().getCount()/3*.42));decimate(d,p,target,.009)}count+=p.getIndices().getCount()/3;}
  await d.transform(prune());const file=prefix+'-v'+v+'-lod'+lod+'.glb';await io.write(out+'/'+file,d);const b=await fs.readFile(out+'/'+file);records.push({file,asset:key,variant:v,lod,triangles:count,sha256:createHash('sha256').update(b).digest('hex'),source:'https://polyhaven.com/a/'+key,license:'CC0',derivative:'Original geometry and official alpha restored, separate variants, medium decimation.'});console.log('UNDERSTOREY',file,count);
 }
}
m.files=records;m.leaf_precompact=JSON.parse(await fs.readFile(path.join(cache,'jacaranda_tree','precompact-report.json')));m.full_leaf_cards=JSON.parse(await fs.readFile(path.join(cache,'jacaranda_tree','leafcards-report.json')));await fs.writeFile(out+'/manifest.json',JSON.stringify(m,null,2)+'\n');
