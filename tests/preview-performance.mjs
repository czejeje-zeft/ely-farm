
import {chromium} from 'playwright';
import fs from 'node:fs/promises';
const out='qa/local-preview';await fs.mkdir(out,{recursive:true});
const base=process.env.PREVIEW_URL??'http://127.0.0.1:8765/';
const t=Date.now(), b=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||(process.platform==='win32'?'C:/Program Files/Google/Chrome/Application/chrome.exe':undefined),headless:true});
try {
 const p=await b.newPage({viewport:{width:1100,height:700},deviceScaleFactor:1});const errors=[],failed=[];
 p.on('pageerror',e=>errors.push(String(e)));p.on('response',r=>{if(r.status()>=400)failed.push(r.status()+' '+r.url())});
 await p.goto(base+'?quality=preview&test=9',{waitUntil:'domcontentloaded',timeout:60000});
 await p.waitForFunction(()=>window.estate?.quality==='preview'&&!estate.software&&estate.renderer.info.render.frame>0,null,{timeout:90000});
 const readyMs=Date.now()-t;
 const stats=()=>p.evaluate(()=>{let gl=estate.renderer.getContext(),ext=gl.getExtension('WEBGL_debug_renderer_info');return{quality:estate.quality,points:estate.plan.points.length,frame:{...estate.renderer.info.render},glError:gl.getError(),gpu:ext?gl.getParameter(ext.UNMASKED_RENDERER_WEBGL):'unavailable'}});
 let initial=await stats();await p.screenshot({path:out+'/estate.png',timeout:25000});
 const t2=Date.now();await p.locator('[data-view="house"]').click({timeout:30000});await p.waitForFunction(()=>document.getElementById('infoTitle').textContent==='Rumah privat',null,{timeout:30000});
 await p.waitForFunction(()=>estate.camera.position.distanceTo(estate.controls.target)<30,null,{timeout:30000});const navMs=Date.now()-t2;await p.screenshot({path:out+'/house.png',timeout:25000});
 let house=await stats();
 const result={readyMs,navMs,initial,house,errors,failed,scope:'Local Intel UHD/Chrome preview, 1100x700. Does not certify hyperrealism or full-quality performance.'};
 await fs.writeFile(out+'/report.json',JSON.stringify(result,null,2));console.log(JSON.stringify(result));
 if(errors.length||failed.length||initial.glError||house.glError||initial.points!==171)throw Error('Preview failed');
}finally{await b.close()}

