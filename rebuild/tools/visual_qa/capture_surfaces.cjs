const {chromium}=require(process.env.SCRAPSTORM_PLAYWRIGHT_MODULE||'playwright');
const fs=require('fs'),path=require('path'),http=require('http');
const dir=path.resolve(process.argv[2]),out=path.resolve(process.argv[3]);fs.mkdirSync(out,{recursive:true});
const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.pck':'application/octet-stream','.png':'image/png'};
const server=http.createServer((req,res)=>{let f=path.join(dir,req.url==='/'?'index.html':req.url.slice(1));if(!f.startsWith(dir+path.sep)||!fs.existsSync(f)){res.writeHead(404);res.end();return;}res.writeHead(200,{'Content-Type':mime[path.extname(f)]||'application/octet-stream','Cross-Origin-Resource-Policy':'same-origin','Cross-Origin-Opener-Policy':'same-origin','Cross-Origin-Embedder-Policy':'require-corp'});fs.createReadStream(f).pipe(res);});
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const b=await chromium.launch({...(process.env.CHROMIUM_BIN?{executablePath:process.env.CHROMIUM_BIN}:{}),headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const p=await b.newPage({viewport:{width:1280,height:720}}),stages=[],errors=[],logs=[];
 p.on('console',m=>{let s=m.text();logs.push(m.type()+': '+s);if(/SCRIPT ERROR|SHADER ERROR|Shader compilation failed|ERROR:/.test(s))errors.push(s);let k=s.indexOf('SURFACE_STAGE ');if(k>=0){let v=s.slice(k+14),split=v.indexOf(' ');stages.push({stage:+v.slice(0,split),...JSON.parse(v.slice(split+1))});}});
 p.on('pageerror',e=>errors.push(e.message));
 try{await p.goto('http://127.0.0.1:'+server.address().port+'/',{waitUntil:'domcontentloaded'});for(let i=0;i<10;i++){if(i){await p.locator('canvas').focus();await p.keyboard.press(String(i));}let until=Date.now()+90000;while(stages.at(-1)?.stage!==i&&Date.now()<until){if(errors.length)throw Error(errors.at(-1));await sleep(100);}if(stages.at(-1)?.stage!==i)throw Error('stage timeout '+i);await p.screenshot({path:path.join(out,String(i).padStart(2,'0')+'.png'),timeout:120000});console.log('SHOT',i,JSON.stringify(stages.at(-1)));}}
 catch(e){errors.push(e.message)}finally{fs.writeFileSync(path.join(out,'logs.txt'),logs.join('\n'));fs.writeFileSync(path.join(out,'summary.json'),JSON.stringify({stages,errors},null,2));await b.close();server.close();if(errors.length){console.error(errors);process.exitCode=1;}}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
