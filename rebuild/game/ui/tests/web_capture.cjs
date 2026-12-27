// Isolated Godot WebGL UI fixture state captures; not integrated 3D gameplay.
// Usage: PLAYWRIGHT_MODULE=/path/to/playwright CHROMIUM_PATH=/path/to/chromium
//        node web_capture.cjs /path/to/export /path/to/evidence
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright');
const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');
const web = path.resolve(process.argv[2] || 'web');
const out = path.resolve(process.argv[3] || 'ui-captures');
fs.mkdirSync(out, {recursive:true});
const type = {'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.pck':'application/octet-stream','.png':'image/png','.jpg':'image/jpeg','.jpeg':'image/jpeg'};
const server = http.createServer((request, response) => {
  let pathname;
  try { pathname = new URL(request.url, 'http://localhost').pathname; }
  catch { response.writeHead(400); response.end(); return; }
  const file = path.resolve(web, pathname === '/' ? 'index.html' : '.' + pathname);
  if (!file.startsWith(web + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
    response.writeHead(404); response.end(); return;
  }
  response.writeHead(200, {
    'Content-Type': type[path.extname(file)] || 'application/octet-stream',
    'Cross-Origin-Resource-Policy':'same-origin',
  });
  fs.createReadStream(file).pipe(response);
});
const states = [
  ['F1','menu'],['F2','chapter'],['F3','game'],['F4','settings-general'],
  ['F12','settings-display'],['F5','shop-page1'],['KeyB','shop-page2'],['F6','challenge'],
  ['F7','ending'],['F8','pause'],['F11','new_confirm'],['KeyC','cinematic'],
];
(async () => {
  await new Promise((resolve,reject) => { server.on('error',reject); server.listen(0,'127.0.0.1',resolve); });
  const url = 'http://127.0.0.1:' + server.address().port + '/';
  const browser = await chromium.launch({
    ...(process.env.CHROMIUM_PATH ? { executablePath:process.env.CHROMIUM_PATH } : {}),
    headless:true,
    args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader','--enable-webgl','--autoplay-policy=no-user-gesture-required'],
  });
  const logs = [],results=[],touchResults=[];
  try {
    for (const size of [{width:1280,height:720},{width:720,height:405},{width:1600,height:720}]) {
      const page = await browser.newPage({viewport:size,deviceScaleFactor:1,hasTouch:true});
      page.on('console',m=>logs.push(m.type()+': '+m.text()));
      page.on('pageerror',e=>logs.push('PAGEERROR '+e.message));
      const offset=logs.length;
      await page.goto(url,{waitUntil:'domcontentloaded',timeout:60000});
      for(let i=0;i<75&&!logs.slice(offset).some(x=>x.includes('SCRAP_UI_QA_BOOT'));i++) await page.waitForTimeout(200);
      if(!logs.slice(offset).some(x=>x.includes('SCRAP_UI_QA_BOOT'))) throw new Error('UI boot timeout '+size.width);
      await page.waitForTimeout(450);
      await page.locator('canvas').focus();
      for(const lang of ['en','ar']){
        if(lang==='ar'){await page.keyboard.press('F10');await page.waitForTimeout(300);}
        for(const [key,state] of states){
          const before=logs.length;
          await page.keyboard.press(key);
          for(let i=0;i<20&&!logs.slice(before).some(x=>x.includes('SCRAP_UI_QA_STATE'));i++) await page.waitForTimeout(100);
          await page.waitForTimeout(200);
          const latest=logs.slice(before).filter(x=>x.includes('SCRAP_UI_QA_STATE')).at(-1)||'missing state';
          const filename=size.width+'-'+lang+'-'+state+'.png';
          await page.screenshot({path:path.join(out,filename)});
          results.push({size,lang,state,filename,actual:latest,pass:latest.includes(' '+state+' '+lang+' ')});
        }
        // Actual browser-emulated touchscreen interaction with the WebGL canvas.
        // Stage prep uses fixture keys; taps exercise native Godot touch routing.
        async function tapAction(stateKey, logicalX, logicalY, name, value, expect = true) {
          await page.keyboard.press(stateKey); await page.waitForTimeout(180);
          const start=logs.length;
          const scale=Math.min(size.width/1280,size.height/720);
          await page.touchscreen.tap((size.width-1280*scale)/2+logicalX*scale,(size.height-720*scale)/2+logicalY*scale);
          await page.waitForTimeout(300);
          const emitted=logs.slice(start).filter(x=>x.includes('SCRAP_UI_QA_ACTION ')).map(x=>{
            try{return JSON.parse(x.split('SCRAP_UI_QA_ACTION ')[1]);}catch{return null;}
          });
          const paired=name==='attack_hold'&&emitted.length===2&&emitted[0]?.name===name&&emitted[0]?.value===true&&emitted[1]?.name===name&&emitted[1]?.value===false;
          const matched=emitted.filter(x=>x&&x.name===name&&x.value===value);
          touchResults.push({size,lang,action:name,value,expected:name==='attack_hold'?'press/release':(expect?'one':'none'),emitted,pass:name==='attack_hold'?paired:(expect? matched.length===1&&emitted.length===1:emitted.length===0)});
        }
        const scale=Math.min(size.width/1280,size.height/720);
        const vw=1280; // fixture uses canvas_items/keep; wide display is letterboxed
        const half=(vw-136)/2;
        const slot=(half-44)/3;
        const row0=lang==='ar'?58+half+20:58;
        await tapAction('F1',lang==='ar'?vw-300:300,381,'new_game',null);
        await page.keyboard.press('F4');
        await tapAction('F12',row0+14+(lang==='ar'?0:2)*(slot+8)+slot/2,376,'graphics','quality');
        await tapAction('F12',row0+14+slot+8+slot/2,553,'volume',50);
        await tapAction('F3',vw-80,633,'attack_hold',true);
        await tapAction('F3',vw-68,164,'camera',null);
        await tapAction('F3',270,533,'lamp',null);
        await tapAction('F3',vw-88.5,514,'pulse',null,false);
        await tapAction('F5',half-25.5,322,'buy','armor');
        await tapAction('F5',2*half-5.5,322,'buy','conductor',false);
        await page.keyboard.press('F5');
        await page.waitForTimeout(180);
        const beforePager=logs.length;
        await page.touchscreen.tap((size.width-1280*scale)/2+(vw/2+68)*scale,(size.height-720*scale)/2+661*scale); // NEXT, a local page switch
        await page.waitForTimeout(240);
        await page.touchscreen.tap((size.width-1280*scale)/2+(half-25.5)*scale,(size.height-720*scale)/2+322*scale); // battery on page 2
        await page.waitForTimeout(300);
        const events=logs.slice(beforePager).filter(x=>x.includes('SCRAP_UI_QA_ACTION ')).map(x=>JSON.parse(x.split('SCRAP_UI_QA_ACTION ')[1]));
        touchResults.push({size,lang,action:'buy-page2',value:'battery',expected:'one',emitted:events,pass:events.length===1&&events[0].name==='buy'&&events[0].value==='battery'});
        await tapAction('KeyC',lang==='ar'?115:vw-115,663,'cinematic_skip',null);
      }
      await page.close();
    }
  } finally {
    fs.writeFileSync(path.join(out,'logs.txt'),logs.join('\n'));
    fs.writeFileSync(path.join(out,'results.json'),JSON.stringify(results,null,2));
    fs.writeFileSync(path.join(out,'touch-actions.json'),JSON.stringify(touchResults,null,2));
    await browser.close();
    server.close();
  }
  const errors=logs.filter(x=>x.startsWith('PAGEERROR')||x.startsWith('error:')).length;
  const pass=results.filter(x=>x.pass).length;
  const touchPass=touchResults.filter(x=>x.pass).length;
  console.log('WEB_UI_STATES',pass,'/',results.length,'WEB_TOUCH_ACTIONS',touchPass,'/',touchResults.length,'errors',errors);
  if(pass!==results.length||touchPass!==touchResults.length||errors>0)process.exitCode=1;
})().catch(e=>{ console.error(e);server.close();process.exitCode=1; });
