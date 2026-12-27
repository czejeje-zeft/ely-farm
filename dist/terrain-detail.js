import * as THREE from 'three';

// Use exact raster zoning as the macro blend, and actual scanned microtextures
// from the existing CC0 material library. No crop rows or roads are relocated.
export function makeTerrain(base, lawn, earth, normal) {
  const mat=new THREE.MeshStandardMaterial({map:base,normalMap:normal,normalScale:new THREE.Vector2(.30,.30),roughness:.96});
  mat.onBeforeCompile=shader=>{
    shader.uniforms.estateLawn={value:lawn};
    shader.uniforms.estateEarth={value:earth};
    shader.fragmentShader='uniform sampler2D estateLawn;\nuniform sampler2D estateEarth;\n'+shader.fragmentShader;
    shader.fragmentShader=shader.fragmentShader.replace('#include <map_fragment>',`#include <map_fragment>
      vec3 macro = diffuseColor.rgb;
      // Ground-real remains the original zone/row mask. Linear values, not sRGB.
      float vegetation = smoothstep(-.025,.045,macro.g-macro.r);
      vec2 m = vMapUv*vec2(400.0,250.0);
      vec3 blade = texture2D(estateLawn,m*.73).rgb;
      vec3 blade2 = texture2D(estateLawn,m*vec2(.19,.23)+vec2(.31,.72)).rgb;
      vec3 soil = texture2D(estateEarth,m*.44).rgb;
      vec3 soil2 = texture2D(estateEarth,m*.082+vec2(.21,.63)).rgb;
      vec3 liveGrass=mix(blade,blade2,.19)*vec3(.78,.87,.78);
      vec3 bareSoil=mix(soil,soil2,.23)*vec3(.82,.74,.63);
      float baseLum=dot(macro,vec3(.2126,.7152,.0722));
      float shade = clamp(baseLum/mix(.16,.30,vegetation),.65,1.22);
      vec3 restored=mix(bareSoil,liveGrass,vegetation)*shade;
      diffuseColor.rgb=mix(macro,restored,.84);
    `);
  };
  mat.customProgramCacheKey=()=> 'estate-terrain-photo-v2';
  return mat;
}

// 3D tapered, curved Bermuda-like blades. Color varies by leaf and along the
// blade. Tiles are instanced only on established residential grass rectangles.
export function createLawnDetail(scene,rects,mobile) {
 const pos=[],col=[];let seed=82121;
 const rnd=()=>{seed=(1664525*seed+1013904223)>>>0;return seed/4294967296};
 const tile=.8,grid=13;
 const colors=[0x416429,0x557630,0x6a823c,0x799044,0x8d9853].map(c=>new THREE.Color(c));
 function emit(p,c){pos.push(...p);col.push(c.r,c.g,c.b);}
 for(let a=0;a<grid;a++)for(let b=0;b<grid;b++){
  let x=((a+rnd())/grid-.5)*tile,z=((b+rnd())/grid-.5)*tile;
  let theta=rnd()*Math.PI*2,h=.035+rnd()*.07,w=.003+rnd()*.004,l=.015+rnd()*.035;
  const dir=[Math.cos(theta),Math.sin(theta)],side=[-dir[1],dir[0]],c=colors[Math.floor(rnd()*colors.length)];
  const p=(t,k)=>[x+dir[0]*l*t*t+side[0]*w*(1-t)*k,h*t,z+dir[1]*l*t*t+side[1]*w*(1-t)*k];
  const dark=c.clone().multiplyScalar(.66),mid=c.clone().multiplyScalar(.91),tip=c.clone().lerp(new THREE.Color(0xb6b16b),.12);
  emit(p(0,-1),dark);emit(p(.56,-1),mid);emit(p(0,1),dark);
  emit(p(0,1),dark);emit(p(.56,-1),mid);emit(p(.56,1),mid);
  emit(p(.56,-1),mid);emit(p(1,0),tip);emit(p(.56,1),mid);
 }
 const geo=new THREE.BufferGeometry();
 geo.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));geo.setAttribute('color',new THREE.Float32BufferAttribute(col,3));geo.computeVertexNormals();geo.computeBoundingSphere();
 const mat=new THREE.MeshStandardMaterial({vertexColors:true,side:THREE.DoubleSide,roughness:.88});
 const cap=mobile?200:400, mesh=new THREE.InstancedMesh(geo,mat,cap);mesh.count=0;mesh.name='Phototerrain lawn: individual curved blades';mesh.castShadow=false;mesh.receiveShadow=true;mesh.frustumCulled=false;scene.add(mesh);
 const candidates=[];for(const [x,z,w,d] of rects)for(let a=x+.4;a<=x+w-.4;a+=tile)for(let b=z+.4;b<=z+d-.4;b+=tile)candidates.push(new THREE.Vector3(a-200,.08,b-125));
 let last='',t0=0,transform=new THREE.Object3D();
 return {update(now,camera){if(now-t0<350)return;t0=now;
  const near=candidates.map((p,i)=>({p,i,d:p.distanceToSquared(camera)})).filter(o=>o.d<(mobile?28:42)**2).sort((a,b)=>a.d-b.d).slice(0,cap);
  const key=near.map(o=>o.i).join(',');if(key===last)return;last=key;
  mesh.count=near.length;near.forEach(({p,i},j)=>{transform.position.copy(p);transform.rotation.set(0,(i%4)*Math.PI/2,0);transform.scale.setScalar(1);transform.updateMatrix();mesh.setMatrixAt(j,transform.matrix)});mesh.instanceMatrix.needsUpdate=true;
 },mesh};
}

// Real top-view image from each existing textured 3D tree. Only distant LOD uses
// it. The side-view impostors and near meshes are retained; a top disk gives
// canopy coverage when an aerial camera looks down the vertical cards.
export function bakeTopCanopy(renderer,parts,sites){
 if(!parts.length||!sites.length)return null;
 const scene=new THREE.Scene(), bounds=new THREE.Box3();
 for(const part of parts){const g=part.geometry;g.computeBoundingBox();bounds.union(g.boundingBox);scene.add(new THREE.Mesh(g,part.material));}
 const c=bounds.getCenter(new THREE.Vector3()),size=bounds.getSize(new THREE.Vector3());
 const span=Math.max(size.x,size.z)*1.10;
 const camera=new THREE.OrthographicCamera(-span/2,span/2,span/2,-span/2,.01,10);
 camera.position.set(c.x,bounds.max.y+1,c.z);camera.up.set(0,0,-1);camera.lookAt(c);
 scene.add(new THREE.HemisphereLight(0xeaf4ff,0x64704a,2.0));
 const sun=new THREE.DirectionalLight(0xfff1d7,2.3);sun.position.set(-2,4,1);scene.add(sun);
 const target=new THREE.WebGLRenderTarget(512,512,{depthBuffer:true,stencilBuffer:false,generateMipmaps:true,minFilter:THREE.LinearMipmapLinearFilter,magFilter:THREE.LinearFilter});
 const old=renderer.getRenderTarget(),clear=renderer.getClearColor(new THREE.Color()),alpha=renderer.getClearAlpha(),shadows=renderer.shadowMap.enabled;
 try{renderer.shadowMap.enabled=false;renderer.setRenderTarget(target);renderer.setClearColor(0x000000,0);renderer.clear();renderer.render(scene,camera);}
 finally{renderer.setRenderTarget(old);renderer.setClearColor(clear,alpha);renderer.shadowMap.enabled=shadows;}
 const g=new THREE.PlaneGeometry(1,1);g.rotateX(-Math.PI/2);
 const m=new THREE.MeshBasicMaterial({map:target.texture,alphaTest:.25,side:THREE.DoubleSide,toneMapped:true,color:0xd6e4c9});
 const mesh=new THREE.InstancedMesh(g,m,sites.length);mesh.name='Aerial canopy LOD baked from actual tree mesh';mesh.castShadow=false;mesh.receiveShadow=false;mesh.frustumCulled=false;
 const t=new THREE.Object3D(),matrices=[];
 sites.forEach((p,i)=>{t.position.set(p.x-200,p.h*.81,p.z-125);t.rotation.set(0,p.rot,0);t.scale.setScalar(p.crown*2.2);t.updateMatrix();matrices.push(t.matrix.clone());mesh.setMatrixAt(i,t.matrix);});
 mesh.instanceMatrix.needsUpdate=true;
 return {mesh,matrices,target};
}
