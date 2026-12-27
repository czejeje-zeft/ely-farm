import * as THREE from 'three';
// Canvas painter fallback for devices without WebGL2. Uses the same Three.js scene, camera,
// instance transforms and geometry extents. It simplifies curved surfaces only.
export class SoftRenderer{
 constructor(){this.domElement=document.createElement('canvas');this.ctx=this.domElement.getContext('2d',{alpha:false});this.capabilities={getMaxAnisotropy:()=>1};this.shadowMap={enabled:false};this.pixelRatio=1;this.info={render:{calls:0}};this.last='';this.lastTime=0;this.cache=null;}
 setPixelRatio(){ } setSize(w,h){this.w=w;this.h=h;this.domElement.width=w;this.domElement.height=h;this.last='';}
 prepare(scene){let all=[],planes=[];let matrix=new THREE.Matrix4(),v=new THREE.Vector3(),q=new THREE.Quaternion(),s=new THREE.Vector3();
  scene.traverse(o=>{
   if(o.isInstancedMesh){let color=o.material.color.getHex(),opacity=o.material.opacity??1,type=o.geometry.type;
    for(let i=0;i<o.count;i++){o.getMatrixAt(i,matrix);matrix.decompose(v,q,s);let a={typ:o.material.userData.foliage?'foliage':o.material.userData.cropLeaf?'crop':type,x:v.x,y:v.y,z:v.z,sx:s.x,sy:s.y,sz:s.z,color,opacity,material:o.material};if(type==='BoxGeometry'){a.verts=[];for(const [x,y,z] of [[-.5,-.5,-.5],[.5,-.5,-.5],[.5,.5,-.5],[-.5,.5,-.5],[-.5,-.5,.5],[.5,-.5,.5],[.5,.5,.5],[-.5,.5,.5]]){let p=new THREE.Vector3(x,y,z).applyMatrix4(matrix);a.verts.push([p.x,p.y,p.z])}}all.push(a)}
   }else if(o.isMesh&&o.geometry.type==='PlaneGeometry'){const p=o.geometry.parameters;planes.push({x:o.position.x,z:o.position.z,y:o.position.y,w:p.width,d:p.height,color:o.material.color.getHex(),tex:o.material.map?.image,mesh:o});}
   else if(o.isMesh && o.geometry.type==='BufferGeometry'){const attr=o.geometry.attributes.position;let a={typ:'tri',color:o.material.color.getHex(),verts:[],opacity:1};for(let i=0;i<(o.geometry.index?.count||attr.count);i++){let j=o.geometry.index?o.geometry.index.getX(i):i;a.verts.push([attr.getX(j),attr.getY(j),attr.getZ(j)])}a.x=a.verts.reduce((s,v)=>s+v[0],0)/a.verts.length;a.y=a.verts[0][1];a.z=a.verts[0][2];all.push(a);}
  });this.cache={all,planes};}
 render(scene,camera){
  camera.updateMatrixWorld();if(!this.cache)this.prepare(scene);const k=camera.position.toArray().concat(camera.quaternion.toArray(),this.w,this.h).map(v=>Math.round(v*1000)).join(',');
  const now=performance.now();const ready=this.cache.planes.map(p=>!!p.mesh.material.map?.image?.complete).join('')+this.cache.all.slice(0,1200).filter(o=>o.material?.map?.image?.complete).length;
  if(k+ready===this.last||now-this.lastTime<50)return;this.last=k+ready;this.lastTime=now;
  const ctx=this.ctx,w=this.w,h=this.h,view=camera.matrixWorldInverse.elements,proj=new THREE.Matrix4().multiplyMatrices(camera.projectionMatrix,camera.matrixWorldInverse).elements,focal=h/2/Math.tan(camera.fov*Math.PI/360);
  const project=(x,y,z)=>{let c=proj[3]*x+proj[7]*y+proj[11]*z+proj[15];if(c<.5)return null;let px=(proj[0]*x+proj[4]*y+proj[8]*z+proj[12])/c,py=(proj[1]*x+proj[5]*y+proj[9]*z+proj[13])/c;return [(px*.5+.5)*w,(-py*.5+.5)*h,c]};
  const depth=(x,y,z)=>-(view[2]*x+view[6]*y+view[10]*z+view[14]);
  const shade=(c,f)=>'#'+[c>>16&255,c>>8&255,c&255].map(v=>Math.round(Math.min(255,v*f)).toString(16).padStart(2,'0')).join('');
  const poly=(pts,c,alpha=1)=>{if(pts.some(p=>!p))return;ctx.globalAlpha=alpha;ctx.beginPath();ctx.moveTo(...pts[0].slice(0,2));for(let j=1;j<pts.length;j++)ctx.lineTo(...pts[j].slice(0,2));ctx.closePath();ctx.fillStyle=typeof c==='number'?shade(c,1):c;ctx.fill();ctx.globalAlpha=1};
  let sky=ctx.createLinearGradient(0,0,0,h);sky.addColorStop(0,'#8fb9d3');sky.addColorStop(.6,'#dce8df');sky.addColorStop(1,'#f2ead0');ctx.fillStyle=sky;ctx.fillRect(0,0,w,h);
  // Very large world planes sometimes cross near camera; split them into an adequate grid.
  function triangleTexture(img,uv,p){if(p.some(t=>!t))return;const [a,b,c]=uv,[u,v,t]=p;const det=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]);if(Math.abs(det)<.01)return;const A=((v[0]-u[0])*(c[1]-a[1])-(t[0]-u[0])*(b[1]-a[1]))/det,B=((v[1]-u[1])*(c[1]-a[1])-(t[1]-u[1])*(b[1]-a[1]))/det,C=((t[0]-u[0])*(b[0]-a[0])-(v[0]-u[0])*(c[0]-a[0]))/det,D=((t[1]-u[1])*(b[0]-a[0])-(v[1]-u[1])*(c[0]-a[0]))/det,E=u[0]-A*a[0]-C*a[1],F=u[1]-B*a[0]-D*a[1];ctx.save();const cx=(u[0]+v[0]+t[0])/3,cy=(u[1]+v[1]+t[1])/3;let expand=p=>{let l=Math.hypot(p[0]-cx,p[1]-cy)||1;return [p[0]+(p[0]-cx)/l*.8,p[1]+(p[1]-cy)/l*.8]};ctx.beginPath();ctx.moveTo(...expand(u));ctx.lineTo(...expand(v));ctx.lineTo(...expand(t));ctx.closePath();ctx.clip();ctx.setTransform(A,B,C,D,E,F);ctx.drawImage(img,0,0);ctx.restore();}
  for(const p of this.cache.planes){const im=p.mesh.material.userData.groundGrass?null:p.mesh.material.map?.image;const corners=[project(p.x-p.w/2,p.y,p.z-p.d/2),project(p.x+p.w/2,p.y,p.z-p.d/2),project(p.x+p.w/2,p.y,p.z+p.d/2),project(p.x-p.w/2,p.y,p.z+p.d/2)];if(corners.every(Boolean)){poly(corners,p.mesh.material.userData.groundGrass?0x829865:p.color);if(!im)continue;}let nx=Math.ceil(p.w/35),nz=Math.ceil(p.d/35);if(im&&im.complete){nx=18;nz=12}
    for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){let x=p.x-p.w/2+i*p.w/nx,z=p.z-p.d/2+j*p.d/nz,dx=p.w/nx,dz=p.d/nz;let a=project(x,p.y,z),b=project(x+dx,p.y,z),c=project(x+dx,p.y,z+dz),d=project(x,p.y,z+dz);
      if(im&&im.complete&&im.width){let u0=i*im.width/nx,u1=(i+1)*im.width/nx,v0=j*im.height/nz,v1=(j+1)*im.height/nz;triangleTexture(im,[[u0,v0],[u1,v0],[u1,v1]],[a,b,c]);triangleTexture(im,[[u0,v0],[u1,v1],[u0,v1]],[a,c,d]);}
      else poly([a,b,c,d],p.mesh.material.userData.groundGrass?0x829865:p.color);
    }
  }
  let draw=[];for(const o of this.cache.all){let d=depth(o.x,o.y,o.z);if(d<.8)continue;let v=project(o.x,o.y,o.z);if(!v)continue;const radius=focal*Math.max(o.sx||2,o.sy||2,o.sz||2)/d;if(v[0]<-radius*2||v[0]>w+radius*2||v[1]<-radius*2||v[1]>h+radius*2)continue;draw.push({o,d,v,radius})}draw.sort((a,b)=>b.d-a.d);
  // Low-cost baked directional contact shadows from actual 3D coordinates, useful in compatibility mode.
  for(const {o,d,radius} of draw){if(o.y<1.0||radius<2||o.typ==='CylinderGeometry')continue;let yy=Math.max(0.4,o.y),a=project(o.x+yy*.60,.12,o.z+yy*.48);if(!a)continue;let rr=focal/d*Math.max(o.sx||1,o.sz||1)*(o.typ==='foliage'?.65:.53);if(rr<.8)continue;
    let alpha=o.typ==='foliage'?.046: o.typ==='BoxGeometry'?.13:.06;ctx.globalAlpha=alpha;ctx.fillStyle='#203427';ctx.beginPath();ctx.ellipse(a[0],a[1],rr,rr*.50,0,0,Math.PI*2);ctx.fill();ctx.globalAlpha=1}

  const faces=[[0,1,2,3,.78],[4,7,6,5,.9],[0,4,5,1,.66],[3,2,6,7,1.13],[0,3,7,4,.84],[1,5,6,2,.96]];
  for(const {o,d,v,radius} of draw){if(o.typ==='BoxGeometry'){let pts=o.verts.map(p=>project(...p));if(pts.some(p=>!p))continue;let fs=faces.map(f=>({pts:f.slice(0,4).map(i=>pts[i]),shade:f[4],d:f.slice(0,4).reduce((s,i)=>s+pts[i][2],0)/4})).sort((a,b)=>b.d-a.d);for(const f of fs){const im=o.material?.userData?.photoMaterial?o.material.map?.image:null;if(im&&im.complete&&im.width&&radius>12){const p=f.pts; if(p.every(Boolean)){triangleTexture(im,[[0,im.height],[im.width,im.height],[im.width,0]],[p[0],p[1],p[2]]);triangleTexture(im,[[0,im.height],[im.width,0],[0,0]],[p[0],p[2],p[3]]);if(f.shade<1)poly(p,'#17271f',Math.min(.3,1-f.shade));else poly(p,'#fff1d6',.07)}}else poly(f.pts,shade(o.color,f.shade),o.opacity);}}
   else if(o.typ==='foliage'){const im=o.material?.map?.image;let isTree=o.material?.userData?.treeProxy;let rX=Math.max(1,(o.sx+o.sz)*.5*focal/d*(isTree?.47:.53)),rY=Math.max(1,o.sy*focal/d*(isTree?.5:.64));if(im&&im.complete&&im.width){ctx.drawImage(im,v[0]-rX,v[1]-rY,2*rX,2*rY)}else{ctx.fillStyle='#547e42';ctx.beginPath();ctx.ellipse(v[0],v[1],rX,rY,0,0,Math.PI*2);ctx.fill()}}
   else if(o.typ==='crop'){if(radius<2.4)continue;let sx=o.sx*focal/d*.45,sy=o.sy*focal/d*.42;let base=project(o.x,o.y,o.z);if(!base)continue;let col=o.color;for(let j=0;j<9;j++){let a=j*2.399,dx=Math.cos(a)*sx,dy=sy*(.55+.45*Math.sin(a*1.7)**2);ctx.beginPath();ctx.moveTo(base[0],base[1]+sy*.35);ctx.quadraticCurveTo(base[0]+dx*.18,base[1]-dy*.6,base[0]+dx,base[1]-dy);ctx.quadraticCurveTo(base[0]+dx*.55,base[1]-dy*.10,base[0],base[1]+sy*.35);ctx.fillStyle=shade(col,.60+.15*Math.sin(a)**2);ctx.fill();}}
   else if(o.typ==='tri'){for(let i=0;i<o.verts.length;i+=3)poly(o.verts.slice(i,i+3).map(p=>project(...p)),shade(o.color,.86));}
   else if(o.typ==='CylinderGeometry'){let sx=Math.max(.7,Math.max(o.sx,o.sz)*focal/d),sy=Math.max(.7,o.sy*focal/d);let a=project(o.x,o.y-o.sy/2,o.z),b=project(o.x,o.y+o.sy/2,o.z);if(a&&b){ctx.strokeStyle=shade(o.color,.77);ctx.lineWidth=Math.max(1,sx*1.5);ctx.beginPath();ctx.moveTo(a[0],a[1]);ctx.lineTo(b[0],b[1]);ctx.stroke()}}
   else {const rX=Math.max(.65,(o.sx+o.sz)*.5*focal/d), rY=Math.max(.65,o.sy*focal/d*.87+Math.min(o.sx,o.sz)*focal/d*.2);ctx.fillStyle=shade(o.color,.83);ctx.beginPath();ctx.ellipse(v[0],v[1],rX,rY,0,0,Math.PI*2);ctx.fill();if(radius>6){ctx.fillStyle=shade(o.color,1.12);ctx.beginPath();ctx.ellipse(v[0]-rX*.18,v[1]-rY*.20,rX*.75,rY*.70,0,0,Math.PI*2);ctx.fill()}}
  }
  this.info.render.calls=draw.length;
 }
}
