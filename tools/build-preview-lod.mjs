
import fs from 'node:fs/promises';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dequantize,simplify,compactPrimitive,prune} from '@gltf-transform/functions';
import {MeshoptSimplifier as S,MeshoptDecoder,MeshoptEncoder} from 'meshoptimizer';
await Promise.all([S.ready,MeshoptDecoder.ready,MeshoptEncoder.ready]);
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder,'meshopt.encoder':MeshoptEncoder});
const count=d=>d.getRoot().listMeshes().flatMap(m=>m.listPrimitives()).reduce((n,p)=>n+(p.getIndices()?.getCount()??p.getAttribute('POSITION').getCount())/3,0);
const bounds=d=>{let a=[Infinity,Infinity,Infinity],b=[-Infinity,-Infinity,-Infinity];for(const n of d.getRoot().listNodes()){const mesh=n.getMesh();if(!mesh)continue;const m=n.getWorldMatrix();for(const p of mesh.listPrimitives()){const v=p.getAttribute('POSITION');if(!v)continue;const pos=v.getArray();for(let i=0;i<pos.length;i+=3){const [x,y,z]=[pos[i],pos[i+1],pos[i+2]];const t=[m[0]*x+m[4]*y+m[8]*z+m[12],m[1]*x+m[5]*y+m[9]*z+m[13],m[2]*x+m[6]*y+m[10]*z+m[14]];for(let k=0;k<3;k++){a[k]=Math.min(a[k],t[k]);b[k]=Math.max(b[k],t[k])}}}}return [a,b]};
const names=['home','greenhouse','farm','cow','sheep','duck','hen','goose','turkey','tractor','banana','bamboo','palm','corn'];
await fs.mkdir('dist/models/preview-candidate',{recursive:true});
const report=[];
for(const name of names){
 const src='dist/models/v5/'+name+'.glb',out='dist/models/preview-candidate/'+name+'.glb';
 const d=await io.read(src);await d.transform(dequantize());const before=count(d),bb=bounds(d);
 const animal=['cow','sheep','duck','hen','goose','turkey'].includes(name),complex=['home','farm','greenhouse'].includes(name);
 const ratio=animal?.09:complex?.15:name==='bamboo'?.10:.25;
 await d.transform(simplify({simplifier:S,ratio,error:animal?.035:.012,lockBorder:false}));
 for(const m of d.getRoot().listMeshes())for(const p of m.listPrimitives()){
  const ix=p.getIndices(),v=p.getAttribute('POSITION');if(!ix||!v||p.getMode()!==4||ix.getCount()<90)continue;
  const old=Uint32Array.from(ix.getArray()),pos=Float32Array.from(v.getArray());
  const [next]=S.simplifySloppy(old,pos,3,null,Math.max(12,Math.floor(old.length*(complex?.25:animal?.20:.45)/3)*3),complex?.012:animal?.025:.018);
  if(next.length>=12&&next.length<old.length){
   const buffer=ix.getBuffer();p.setIndices(d.createAccessor().setType('SCALAR').setArray(next).setBuffer(buffer));compactPrimitive(p);
  }
 }
 await d.transform(prune());for(const e of d.getRoot().listExtensionsUsed())if(e.extensionName==='EXT_meshopt_compression')e.dispose();
 await io.write(out,d);const test=await io.read(out),after=count(test),ab=bounds(test);
 const diag=Math.hypot(...bb[1].map((v,i)=>v-bb[0][i]));const err=Math.max(...bb.flatMap((p,i)=>p.map((v,k)=>Math.abs(v-ab[i][k]))))/Math.max(diag,.0001);
 if(!after||after>before||err>.20||!Number.isFinite(err))throw Error('Invalid LOD '+name+' bounds error '+err);
 const row={name,before,after,bytes:(await fs.stat(out)).size,boundsError:err};report.push(row);console.log(JSON.stringify(row));
}
await fs.writeFile('dist/models/preview-candidate/manifest.json',JSON.stringify({purpose:'Preview-only low-poly derivatives; original geometry and files retained',assets:report},null,2));

