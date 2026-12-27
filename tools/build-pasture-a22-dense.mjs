import fs from 'node:fs/promises';import os from 'node:os';import path from 'node:path';import {NodeIO} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';import {compactPrimitive,prune} from '@gltf-transform/functions';import {MeshoptSimplifier as S} from 'meshoptimizer';import {createHash} from 'node:crypto';await S.ready;
const src='assets/foliage-cache/grass_medium_01/masked.gltf',dir='assets/source-pasture-a22',io=new NodeIO().registerExtensions(ALL_EXTENSIONS);const manifest=JSON.parse(await fs.readFile(dir+'/manifest.json'));const files=manifest.files.filter(r=>!r.file.startsWith('grass01-'));
for(let variant=0;variant<4;variant++)for(let lod=0;lod<3;lod++){
 const doc=await io.read(src),root=doc.getRoot(),nodes=root.listNodes(),node=nodes.find(n=>n.getName()==['grass_medium_01_small_a_LOD0','grass_medium_01_small_b_LOD0','grass_medium_01_mid_b_LOD0','grass_medium_01_mid_c_LOD0'][variant]);
 if(!node)throw Error('Missing tuft variant');for(const other of nodes)if(other!==node)other.dispose();node.setTranslation([0,0,0]);await doc.transform(prune());
 let tri=0;let components=0;let keptComponents=0;
 for(const prim of node.getMesh().listPrimitives()){
  const acc=prim.getIndices(),ix=Uint32Array.from(acc.getArray()),p=Float32Array.from(prim.getAttribute('POSITION').getArray()),count=p.length/3;
  const par=Int32Array.from({length:count},(_,i)=>i);const find=(a)=>{while(par[a]!==a){par[a]=par[par[a]];a=par[a]}return a};const join=(a,b)=>{a=find(a);b=find(b);if(a!==b)par[b]=a};
  for(let i=0;i<ix.length;i+=3){join(ix[i],ix[i+1]);join(ix[i],ix[i+2])}
  const groups=new Map();for(let i=0;i<ix.length;i+=3){const k=find(ix[i]);if(!groups.has(k))groups.set(k,[]);groups.get(k).push(ix[i],ix[i+1],ix[i+2]);}
  const comp=[...groups.values()];components+=comp.length;
  // Select whole blade / card components to avoid damaged leaf silhouettes.
  const rank=comp.map((ids,i)=>{let x=0,z=0,ymin=Infinity,ymax=-Infinity;for(const id of ids){x+=p[3*id];z+=p[3*id+2];ymin=Math.min(ymin,p[3*id+1]);ymax=Math.max(ymax,p[3*id+1]);}return {ids,i,x:x/ids.length,z:z/ids.length,h:ymax-ymin};});
  rank.sort((a,b)=>Math.atan2(a.z,a.x)-Math.atan2(b.z,b.x)||a.h-b.h);
  const target=Math.max(1,Math.round(rank.length*(lod===0?1:lod===1?.45:.16)));let selected=[];
  if(lod===0)selected=rank;else for(let j=0;j<target;j++)selected.push(rank[Math.floor((j+.5)*rank.length/target)]);
  let idx=Uint32Array.from(selected.flatMap(a=>a.ids));keptComponents+=selected.length;
  if(lod>0 && idx.length>ix.length*(lod===1?.60:.32)){const [red]=S.simplify(idx,p,3,Math.max(90,Math.floor(ix.length*(lod===1?.46:.22)/3)*3),.012,[]);if(red.length>30)idx=red;}
  if(lod>0){prim.setIndices(doc.createAccessor().setType('SCALAR').setArray(idx).setBuffer(acc.getBuffer()));compactPrimitive(prim)}tri+=(prim.getIndices()?.getCount()??0)/3;
 }
 await doc.transform(prune());const file='grass01-v'+variant+'-lod'+lod+'.glb';await io.write(dir+'/'+file,doc);const bytes=await fs.readFile(dir+'/'+file);files.push({file,asset:'grass_medium_01',variant,lod,triangles:tri,components,kept_components:keptComponents,sha256:createHash('sha256').update(bytes).digest('hex'),license:'CC0',source:'https://polyhaven.com/a/grass_medium_01',derivative:'Variant separated, whole connected blade components stratified for medium/far; source PBR alpha retained.'});console.log(file,tri,components,keptComponents,bytes.length);
}
manifest.files=files;await fs.writeFile(dir+'/manifest.json',JSON.stringify(manifest,null,2)+'\n');
