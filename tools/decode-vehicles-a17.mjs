import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dequantize,prune} from '@gltf-transform/functions';
import {MeshoptDecoder} from 'meshoptimizer';
import fs from 'node:fs/promises';
import {createHash} from 'node:crypto';
await MeshoptDecoder.ready;
const dir='assets/source-workshop-a17/vehicles',cache='assets/foliage-cache/workshop-a17/vehicles';const m=JSON.parse(await fs.readFile(dir+'/source-manifest.json'));const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
for(const r of m.files){const src=cache+'/'+r.file;const d=await io.read(src);const root=d.getRoot();const ext=root.listExtensionsUsed().find(e=>e.extensionName==='EXT_meshopt_compression');if(ext)ext.dispose();await d.transform(dequantize(),prune());let tris=0;for(const mesh of root.listMeshes())for(const p of mesh.listPrimitives())tris+=(p.getIndices()?.getCount()??p.getAttribute('POSITION').getCount())/3;const dest=dir+'/'+r.file;await io.write(dest,d);r.triangles=tris;r.nodes=root.listNodes().map(n=>({name:n.getName(),translation:n.getTranslation(),rotation:n.getRotation(),children:n.listChildren().map(c=>c.getName())}));r.sha256=createHash('sha256').update(await fs.readFile(dest)).digest('hex');r.derivative='Native meshopt decompression and dequantization, source part transforms retained';console.log('VEHICLE_NATIVE',r.file,tris,r.nodes.filter(n=>/wheel|mast|fork|steer|tip|bed|door/i.test(n.name)).map(n=>n.name));}
await fs.writeFile(dir+'/manifest.json',JSON.stringify(m,null,2)+'\n');
