from pathlib import Path
s=Path('estate3d/dist/main.js').read_text()
part=s[s.index('const mats=new Map()'):s.index('flush();')]
a=part.index('const loader=new THREE.TextureLoader()');b=part.index('const textureGroups',a)
part=part[:a]+"""const texcache=new Map();function texture(name,repeat=1,kind='diff'){const k=name+repeat+kind;if(texcache.has(k))return texcache.get(k);const t=new THREE.Texture();t.name=name.startsWith('tree-photo')?'models/'+name+'.png':name==='foliage'||name==='water-normal'?'textures/'+name+'.png':'textures/'+name+'_'+kind+'.jpg';t.repeat.set(repeat,repeat);texcache.set(k,t);return t;}\n"""+part[b:]
a=part.index("const tex=new THREE.TextureLoader()");b=part.index("const groundMat",a)
part=part[:a]+"""const tex=new THREE.Texture();tex.name='ground-real.jpg';\n"""+part[b:]
pre="""import * as THREE from './dist/vendor/three.module.js';import plan from './dist/data.js';import plantRows from './dist/crops-v4.js';import fs from 'node:fs';const scene=new THREE.Scene();const X=x=>x-200,Z=z=>z-125;const software=false;const useV5=true;const renderer={capabilities:{getMaxAnisotropy:()=>1}};\n"""
post="""
function geo(g){return {pos:Array.from(g.attributes.position.array),uv:g.attributes.uv?Array.from(g.attributes.uv.array):null,idx:g.index?Array.from(g.index.array):null,type:g.type}}
function matdata(m){return {color:m.color.toArray(),texture:m.map?.name||null,normal:m.normalMap?.name||null,rough:m.roughnessMap?.name||null,metal:m.metalness,roughness:m.roughness,repeat:m.map?m.map.repeat.toArray():[1,1],alpha:m.opacity,alphaTest:m.alphaTest,foliage:m.userData.foliage,treeProxy:m.userData.treeProxy,glazing:m.userData.glazing,greenhouseFilm:m.userData.greenhouseFilm,assetUV:m.userData.cropLeaf,groundGrass:m.userData.groundGrass,surround:m.userData.surround,residentialTurf:m.userData.residentialTurf,water:m.userData.water}}
const groups=[...buckets.values()].map(b=>({geo:geo(b.geo),material:matdata(b.material),matrix:b.items.map(m=>m.toArray())}));const other=[];scene.traverse(o=>{if(o.isMesh){o.updateMatrixWorld();other.push({geo:geo(o.geometry),material:matdata(o.material),matrix:[o.matrixWorld.toArray()]})}});fs.writeFileSync('estate3d/scene-photo.json',JSON.stringify([...groups,...other]));fs.writeFileSync('estate3d/tree-sites.json',JSON.stringify(treeSites));fs.writeFileSync('estate3d/furniture-sites.json',JSON.stringify(furnitureSites));fs.writeFileSync('estate3d/flower-sites.json',JSON.stringify(flowerSites));fs.writeFileSync('estate3d/animal-sites.json',JSON.stringify(animalSites));fs.writeFileSync('estate3d/special-sites.json',JSON.stringify(specialSites));console.log('groups',groups.length,'other',other.length)
"""
Path('estate3d/export_scene.mjs').write_text(pre+part+post)
