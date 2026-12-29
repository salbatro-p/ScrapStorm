const {chromium}=require('playwright');
const fs=require('fs'),path=require('path'),http=require('http');
const dir=path.resolve(process.env.SCRAP_WEB_DIR || path.join(__dirname,'../../qa/web-v21')),out=path.resolve(process.env.SCRAP_WEB_OUTPUT || path.join(__dirname,'../../qa/integrated-v21-visual'));fs.mkdirSync(out,{recursive:true});
const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.pck':'application/octet-stream','.png':'image/png'};
const server=http.createServer((req,res)=>{const u=new URL(req.url,'http://localhost');let f=path.join(dir,u.pathname==='/'?'index.html':u.pathname.slice(1));
 if(!f.startsWith(dir+path.sep)||!fs.existsSync(f)){res.writeHead(404);res.end();return;}
 let bytes=fs.readFileSync(f);if(f.endsWith('.html'))bytes=Buffer.from(bytes.toString().replace('"args":[]','"args":["--","--touch-ui","--qa-telemetry"]'));
 res.writeHead(200,{'Content-Type':mime[path.extname(f)]||'application/octet-stream','Cross-Origin-Resource-Policy':'same-origin','Cross-Origin-Opener-Policy':'same-origin','Cross-Origin-Embedder-Policy':'require-corp','Content-Length':bytes.length});res.end(bytes);
});
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));const url='http://127.0.0.1:'+server.address().port+'/';
 const b=await chromium.launch({...(process.env.SCRAP_CHROMIUM ? {executablePath:process.env.SCRAP_CHROMIUM}:{}),headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader','--enable-webgl','--autoplay-policy=no-user-gesture-required']});
 const c=await b.newContext({viewport:{width:960,height:540},deviceScaleFactor:1,hasTouch:true,isMobile:true,userAgent:'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Mobile Safari/537.36'});
 const p=await c.newPage(),cdp=await c.newCDPSession(p),frames=[],events=[],logs=[],errors=[],checks=[];
 p.on('console',m=>{const s=m.text();logs.push(m.type()+': '+s);const k=s.indexOf('SCRAPSTORM_QA ');if(k>=0)try{let o=JSON.parse(s.slice(k+14));events.push(o);if(o.event==='frame')frames.push(o)}catch(e){errors.push('telemetry parse '+s.slice(0,150))};if(m.type()==='error'&&/SCRIPT ERROR|ERROR:|Failed/.test(s))errors.push(s);if(s.includes('BOOT'))console.log(s)});
 p.on('pageerror',e=>errors.push(e.message));
 const latest=()=>frames.at(-1);
 const wait=async(pred,label,timeout=40000)=>{const until=Date.now()+timeout;while(Date.now()<until){let f=latest();if(f&&pred(f)){checks.push({label,pass:true,state:f.state,ms:f.ms});console.log('PASS',label,f.state,f.camera,f.progress);return f}await sleep(180);}throw new Error('wait failed '+label+' frame '+JSON.stringify(latest()))};
 const snap=async(name)=>{await p.screenshot({path:path.join(out,name+'.png'),timeout:120000});console.log('SHOT',name)};
 const coord=async (frame,x,y)=>{const rect=await p.locator('canvas').boundingBox();return {x:rect.x+x*rect.width/frame.viewport[0],y:rect.y+y*rect.height/frame.viewport[1]}};
 const find=(f,a,v)=>(f.buttons||[]).find(b=>b.a===a&&!b.d&&(v===undefined||String(b.v)===String(v)));
 const tap=async(a,v)=>{const f=await wait(f=>!!find(f,a,v),'visible '+a);const btn=find(f,a,v),xy=await coord(f,btn.x,btn.y);await p.touchscreen.tap(xy.x,xy.y);return f.ms};
 const drag=async(f,x,y,dx,dy,hold=700)=>{const a=await coord(f,x,y),z=await coord(f,x+dx,y+dy);await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:a.x,y:a.y,id:1}]});for(let i=1;i<=8;i++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:a.x+(z.x-a.x)*i/8,y:a.y+(z.y-a.y)*i/8,id:1}]});await sleep(35)}await sleep(hold);await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});};
 const hold=async(a,ms)=>{const f=await wait(f=>!!find(f,a),'hold '+a),btn=find(f,a);const xy=await coord(f,btn.x,btn.y);await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:xy.x,y:xy.y,id:2}]});await sleep(ms);await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});return f.ms};
 const distance=(a,b)=>Math.hypot(a[0]-b[0],a[2]-b[2]);
 try{
  await p.goto(url,{waitUntil:'domcontentloaded',timeout:60000});
  await wait(f=>f.state==='menu'&&!f.world_loaded,'actual entry cold menu',70000);await snap('01-menu');
  // Select the shipped low-device profile using real settings taps, not a
  // test-only config injection. Software WebGL is not hardware FPS evidence.
  await tap('settings');await wait(f=>f.state==='settings','initial settings');
  await tap('settings_display');await tap('graphics','performance');
  await wait(f=>f.graphics==='performance','performance selected through UI');
  await tap('settings_back');await wait(f=>f.state==='menu','return to title');
  await tap('new_game');await wait(f=>f.state==='loading'||f.state==='cinematic','loading');if(latest().state==='loading')await snap('01b-loading');await wait(f=>f.state==='cinematic'||f.state==='chapter','opening');if(latest().state==='cinematic'){await snap('02-opening');await tap('cinematic_skip')}
  await wait(f=>f.state==='chapter','briefing');await snap('03-briefing');
  await tap('chapter_begin');let f=await wait(f=>f.state==='play'&&f.camera==='fpp','FPP default');await snap('04-fpp');
  let origin=f.pos;await drag(f,105,555,0,-74,2700);
  await wait(f=>distance(f.pos,origin)>2.5,'real touchscreen movement');
  await tap('camera');await wait(f=>f.camera==='tpp'&&f.blend>.98,'TPP transition');await snap('05-tpp');await tap('camera');await wait(f=>f.camera==='fpp'&&f.blend<.02,'back to FPP');
  // Check UI before deliberate combat; the old script left enemies free
  // to attack for minutes while a slow software renderer saved screenshots.
  await tap('pause');await wait(f=>f.state==='pause','pause');await snap('07-pause');
  await tap('settings');await wait(f=>f.state==='settings','settings');
  await tap('language','ar');await wait(f=>f.lang==='ar'&&f.screen==='settings','Arabic settings');await snap('08-settings-ar');
  await tap('settings_back');await wait(f=>f.state==='pause','back pause');await tap('resume');await wait(f=>f.state==='play'&&f.lang==='ar','Arabic gameplay');await snap('09-game-ar');
  // Real touch combat, using the latest position and look telemetry. If the
  // player is downed, verify real checkpoint recovery instead of a transform
  // or HP write. A failed combat witness remains a failed check.
  const recovered=async()=>{
   await wait(f=>f.state==='downed','actual defeat');
   await tap('chapter_begin');await wait(f=>f.state==='chapter','checkpoint briefing after defeat',90000);
   await tap('chapter_begin');return await wait(f=>f.state==='play'&&f.hp>=99&&f.progress===0,'checkpoint recovery with restored integrity');
  };
  const aim=async(at)=>{
   const a=latest();let dx=at[0]-a.camera_pos[0],dz=at[2]-a.camera_pos[2],y=Math.atan2(-dx,-dz)-a.yaw;while(y>Math.PI)y-=Math.PI*2;while(y<-Math.PI)y+=Math.PI*2;
   let pp=Math.atan2(at[1]-a.camera_pos[1],Math.hypot(dx,dz))-a.pitch;
   await drag(a,a.viewport[0]*.65,a.viewport[1]*.52,-y/.0042,-pp/.0042,40);
  };
  if(latest().state==='downed')await recovered();
  for(let attempt=0;attempt<4&&!frames.some(f=>f.progress>0);attempt++){
   f=latest();if(f.state==='downed'){await recovered();f=latest()}
   if(!f.goal?.length||f.state!=='play')break;
   if(f.hp<65&&f.energy>=24)await tap('shield');
   f=latest();if(f.state!=='play')continue;
   await aim([f.goal[0],f.goal[1]+.85,f.goal[2]]);
   await sleep(350);
   if(latest().state==='play')await hold('attack',1300);
   await sleep(350);
  }
  const witness=frames.find(f=>f.progress>0);
  checks.push({label:'roof lock damage visual',pass:!!witness,progress:witness?.progress??0});
  await snap('06-aimed-strike');
  if(latest().state==='downed')await recovered();

 }catch(e){errors.push(e.message);console.error(e.message)}finally{
   fs.writeFileSync(path.join(out,'qa-events.json'),JSON.stringify(events,null,2));fs.writeFileSync(path.join(out,'logs.txt'),logs.join('\n'));fs.writeFileSync(path.join(out,'summary.json'),JSON.stringify({checks,errors,frames:frames.length,latest:latest()},null,2));console.log('FINAL',JSON.stringify({checks:checks.length,errors,frames:frames.length}));await c.close();await b.close();server.close();
 }
})().catch(e=>{console.error(e);server.close();process.exit(1)});
