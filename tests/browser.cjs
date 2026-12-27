const { chromium }=require('playwright');
const { spawn }=require('child_process');
const fs=require('fs');
(async()=>{
 const server=spawn('python',['-m','http.server','8772','--bind','127.0.0.1','--directory','dist'],{stdio:'ignore'});
 let browser;console.log('BOOT');const errors=[],failed=[],warnings=[],report={};
 const dump=()=>fs.writeFileSync('qa/browser-report.json',JSON.stringify({report,errors,failed,warnings,engine:'Chromium headless SwiftShader software WebGL2; no physical Android proof'},null,2));
 try{
  await new Promise(r=>setTimeout(r,800));
  browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/tmp/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  console.log('CHROMIUM READY');const page=await browser.newPage({viewport:{width:480,height:360},deviceScaleFactor:1});
  page.on('pageerror',e=>{errors.push(String(e));dump()});
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text());if(m.type()==='warning'&&m.text().includes('Asset upgrade fallback'))warnings.push(m.text());});
  page.on('response',r=>{if(r.status()>=400)failed.push([r.status(),r.url().split('/').slice(-2).join('/')])});
  await page.goto('http://127.0.0.1:8772/?upgrade=solar&manual=1',{waitUntil:'domcontentloaded',timeout:90000});
  console.log('NAVIGATED');await page.waitForFunction(()=>window.estate?.renderer!=null,null,{timeout:180000});
  report.start=await page.evaluate(()=>({software:estate.software,revision:estate.revision,planPoints:estate.plan.points.length,groups:Object.keys(estate.upgradeState?.groups??{})}));
  dump();console.log('START',JSON.stringify(report.start));
  if(report.start.software)throw Error('WebGL renderer did not initialize');
  await page.evaluate(()=>{estate.setView('energy');estate.upgradeState.update(performance.now()+1000,estate.camera.position,estate.controls.target)});
  await page.waitForFunction(()=>['loaded','failed'].includes(estate.upgradeState.groups.solar.status),null,{timeout:180000});
  report.solar=await page.evaluate(()=>{let e=estate.upgradeState.groups.solar;return {status:e.status,count:e.count,replacedTriangles:e.replacedTriangles,error:e.error??null,glError:estate.renderer.getContext().getError()}});
  console.log('SOLAR',JSON.stringify(report.solar));dump();
  if(report.solar.status!=='loaded')throw Error('Solar failed');
  await page.evaluate(()=>{estate.setView('energy');estate.renderer.shadowMap.enabled=false;estate.renderFrame();});
  await page.waitForTimeout(2600);
  await page.screenshot({path:'qa/solar-webgl.jpg',type:'jpeg',quality:90,timeout:180000});console.log('SCREEN SOLAR');
  await page.evaluate(()=>{estate.setView('feed');});
  await page.waitForTimeout(1400);
  report.interaction=await page.evaluate(()=>({title:document.getElementById('infoTitle').textContent,glError:estate.renderer.getContext().getError()}));
  console.log('INTERACTION',JSON.stringify(report.interaction));dump();
  if(errors.length||failed.length||report.solar.glError)throw Error('Browser errors');
 }catch(e){report.error=String(e);dump();throw e}finally{if(browser)await browser.close();server.kill()}
})().catch(e=>{console.error(e);process.exitCode=1});
