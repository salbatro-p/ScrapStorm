// Automated local WebGL visual fixture for the engine project, not native
// Android device testing. Requires a Godot Web export and local Playwright.
const fs=require('fs'),path=require('path'),http=require('http');
const {chromium}=require(process.env.PLAYWRIGHT_PACKAGE || 'playwright');
const dir=path.resolve(process.argv[2]),out=path.resolve(process.argv[3]);
fs.mkdirSync(out,{recursive:true});
const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.pck':'application/octet-stream','.png':'image/png'};
const server=http.createServer((req,res)=>{
 const u=new URL(req.url,'http://localhost');
 const f=path.resolve(dir,u.pathname==='/'?'index.html':u.pathname.slice(1));
 if(!f.startsWith(dir+path.sep)||!fs.existsSync(f)){res.writeHead(404);res.end();return}
 const b=fs.readFileSync(f);
 res.writeHead(200,{'Content-Type':mime[path.extname(f)]||'application/octet-stream',
 'Cross-Origin-Resource-Policy':'same-origin','Cross-Origin-Opener-Policy':'same-origin',
 'Cross-Origin-Embedder-Policy':'require-corp','Content-Length':b.length});
 res.end(b);
});
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_BIN||'/tmp/chromium',headless:true,
 args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader','--enable-webgl']});
 const context=await browser.newContext({viewport:{width:1280,height:720},deviceScaleFactor:1});
 const page=await context.newPage(),logs=[],screenshots=fs.readdirSync(out).filter(f=>/^sector_\d_(entry|detail|roof_open)\.png$/.test(f)).sort();
 page.on('console',m=>{logs.push(m.type()+': '+m.text());console.log(m.type(),m.text().slice(0,300));});
 page.on('pageerror',e=>{logs.push('PAGEERROR '+e.message);console.log('PAGEERROR',e.message)});
 try {
  await page.goto('http://127.0.0.1:'+server.address().port+'/',{waitUntil:'domcontentloaded',timeout:60000});
  const waitMarker=async(text,after)=>{
   for(let i=0;i<150;i++){
    if(logs.slice(after).some(x=>x.includes(text)))return;
    await sleep(200);
   }
   throw Error('Missing marker '+text)
  };
  const shot=async(index,mode)=>{
   await page.waitForTimeout(900);
   const file='sector_'+index+'_'+mode+'.png';
   await page.screenshot({path:path.join(out,file),timeout:120000});
   if(!screenshots.includes(file))screenshots.push(file);
  };
  await waitMarker('SS_WORLD_RENDER_READY 0 entry',0);
  await page.mouse.click(640,400);
  const skip=process.env.SKIP_EXISTING==='1';
  const has=(i,m)=>skip&&fs.existsSync(path.join(out,'sector_'+i+'_'+m+'.png'));
  let after=logs.length;
  for(let i=0;i<5;i++){
   if(has(i,'entry')&&has(i,'detail'))continue;
   if(i>0){after=logs.length;await page.keyboard.press(String(i+1));
       await waitMarker('SS_WORLD_RENDER_READY '+i+' entry',after);}
   if(!has(i,'entry'))await shot(i,'entry');
   if(!has(i,'detail')){
       after=logs.length;await page.keyboard.press('c');
       await waitMarker('SS_WORLD_RENDER_READY '+i+' detail',after);await shot(i,'detail');
   }
  }
  if(!has(0,'roof_open')){
    after=logs.length;await page.keyboard.press('1');
    await waitMarker('SS_WORLD_RENDER_READY 0 entry',after);
    after=logs.length;await page.keyboard.press('o');
    await waitMarker('SS_WORLD_RENDER_READY 0 roof_open',after);
    await shot(0,'roof_open');
  }
 } finally {
  fs.writeFileSync(path.join(out,'webgl-render-logs.txt'),logs.join('\n'));
  fs.writeFileSync(path.join(out,'webgl-summary.json'),JSON.stringify({screenshots,renderer:logs.find(x=>x.includes('OpenGL API')),errors:logs.filter(x=>/^(error|PAGEERROR)|SCRIPT ERROR|SHADER ERROR/.test(x)),scope:'native Godot WebGL environment-only render fixture; not Android hardware or gameplay'},null,2));
  await browser.close();server.close();
 }
})().catch(e=>{console.error(e);server.close();process.exit(1)});
