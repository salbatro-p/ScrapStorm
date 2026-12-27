const {chromium}=require(process.env.SCRAPSTORM_PLAYWRIGHT_MODULE||'playwright');
const fs=require('fs'),path=require('path'),http=require('http');
const dir=path.resolve(process.argv[2]||'web-fixture'),out=path.resolve(process.argv[3]||'vfx-captures');fs.mkdirSync(out,{recursive:true});
const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.pck':'application/octet-stream','.png':'image/png'};
const server=http.createServer((req,res)=>{const u=new URL(req.url,'http://localhost');let f=path.join(dir,u.pathname==='/'?'index.html':u.pathname.slice(1));
 if(!f.startsWith(dir+path.sep)||!fs.existsSync(f)){res.writeHead(404);res.end();return;}
 res.writeHead(200,{'Content-Type':mime[path.extname(f)]||'application/octet-stream','Cross-Origin-Resource-Policy':'same-origin','Cross-Origin-Opener-Policy':'same-origin','Cross-Origin-Embedder-Policy':'require-corp'});if(f.endsWith(".html"))res.end(fs.readFileSync(f,"utf8").replace('"args":[]','"args":["--","--touch-ui"]'));else fs.createReadStream(f).pipe(res);
});
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const b=await chromium.launch({...(process.env.CHROMIUM_BIN?{executablePath:process.env.CHROMIUM_BIN}:{}),headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const p=await b.newPage({viewport:{width:1280,height:720},deviceScaleFactor:1});
 const errors=[],logs=[],stages=[];p.on('console',m=>{const s=m.text();logs.push(m.type()+': '+s);if(/SCRIPT ERROR|SHADER ERROR|Shader compilation failed|ERROR:/.test(s))errors.push(s);if(s.includes('VFX_FIXTURE_STATE '))stages.push(s.split('VFX_FIXTURE_STATE ')[1])});p.on('pageerror',e=>errors.push(e.message));
 const wait=async name=>{const until=Date.now()+120000;while(Date.now()<until){if(stages.at(-1)===name){await sleep(1000);return}if(errors.length)throw new Error(errors.at(-1));await sleep(100)}throw new Error('missing stage '+name)};
 try{await p.goto('http://127.0.0.1:'+server.address().port+'/',{waitUntil:'domcontentloaded',timeout:60000});
 const names=['baseline','arc','pulse','magnet','shield','slow','meteor','shield_shell','magnetic_tether'];for(let i=0;i<names.length;i++){if(i){await p.locator("canvas").focus();await p.keyboard.press(String(i));}await wait(names[i]);await p.screenshot({path:path.join(out,names[i]+'.png'),timeout:120000});console.log('SHOT',names[i]);}
 }catch(e){errors.push(e.message)}finally{fs.writeFileSync(path.join(out,'logs.txt'),logs.join('\n'));fs.writeFileSync(path.join(out,'summary.json'),JSON.stringify({stages,errors},null,2));console.log(JSON.stringify({stages,errors}));await b.close();server.close();if(errors.length)process.exitCode=1;}
})().catch(e=>{console.error(e);server.close();process.exitCode=1});
