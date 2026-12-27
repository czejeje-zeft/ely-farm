import fs from 'node:fs/promises';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { prune } from '@gltf-transform/functions';
import { createHash } from 'node:crypto';
const base='assets/foliage-cache/plant-a12/grass_bermuda_01/masked.gltf',out='assets/source-plant-a12';
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
const manifest=JSON.parse(await fs.readFile(out+'/manifest.json'));
manifest.files=manifest.files.filter(r=>r.asset!=='bermuda-sward-derived');
function rand(seed){let a=seed;return ()=>{a=(Math.imul(1664525,a)+1013904223)>>>0;return a/4294967296;};}
for(const [lod,rows] of [['near',11],['mid',7],['low',4]]){
 for(let variant=0;variant<2;variant++){
  const d=await io.read(base),scene=d.getRoot().listScenes()[0],nodes=d.getRoot().listNodes();
  const random=rand(10461+variant*3321);
  const p0=nodes[3].getMesh().listPrimitives()[0];
  const mat=p0.getMaterial(),buffer=p0.getAttribute('POSITION').getBuffer();
  const pos=[],normal=[],uv=[],idx=[];
  const pool=[3,5,8,17,16,18,19,20,2,0,1];
  let count=0;
  for(let x=0;x<rows;x++)for(let z=0;z<rows;z++){
   let px=((x+0.15+random()*.7)/rows-.5)*.34;
   let pz=((z+0.15+random()*.7)/rows-.5)*.34;
   const key=random()<(lod==='near'?.09:.04)?(random()>.5?9:12):pool[Math.floor(random()*pool.length)];
   const src=nodes[key].getMesh().listPrimitives()[0],v=src.getAttribute('POSITION').getArray(),n=src.getAttribute('NORMAL').getArray(),t=src.getAttribute('TEXCOORD_0').getArray();
   const off=pos.length/3,angle=random()*Math.PI*2,c=Math.cos(angle),s=Math.sin(angle),scale=.80+random()*.34,ys=.72+random()*.40;
   for(let i=0;i<v.length;i+=3){
    pos.push((c*v[i]+s*v[i+2])*scale+px,v[i+1]*ys+(random()-.5)*.001,(-s*v[i]+c*v[i+2])*scale+pz);
    let nx=c*n[i]+s*n[i+2],ny=n[i+1]*scale/ys,nz=-s*n[i]+c*n[i+2],length=Math.hypot(nx,ny,nz);
    normal.push(nx/length,ny/length,nz/length);
   }
   uv.push(...t);
   for(const j of src.getIndices().getArray())idx.push(off+j);
   count++;
  }
  const name='bermuda-sward-'+variant+'-'+lod;
  const mesh=d.createMesh(name);
  const prim=d.createPrimitive().setMaterial(mat);
  for(const [key,array,type] of [['POSITION',pos,'VEC3'],['NORMAL',normal,'VEC3'],['TEXCOORD_0',uv,'VEC2']]){
   prim.setAttribute(key,d.createAccessor().setType(type).setArray(Float32Array.from(array)).setBuffer(buffer));
  }
  prim.setIndices(d.createAccessor().setType('SCALAR').setArray(Uint32Array.from(idx)).setBuffer(buffer));
  mesh.addPrimitive(prim);
  for(const n of nodes)n.dispose();
  scene.addChild(d.createNode(name).setMesh(mesh));
  await d.transform(prune());
  const file=name+'.glb';await io.write(out+'/'+file,d);
  const bytes=await fs.readFile(out+'/'+file);
  manifest.files.push({asset:'bermuda-sward-derived',node:name,file,lod,triangles:idx.length/3,source_shoots:count,bytes:bytes.length,sha256:createHash('sha256').update(bytes).digest('hex'),nominal_patch_m:.34});
  console.log('SWARD',name,count,idx.length/3,bytes.length);
 }
}
await fs.writeFile(out+'/manifest.json',JSON.stringify(manifest,null,2));
