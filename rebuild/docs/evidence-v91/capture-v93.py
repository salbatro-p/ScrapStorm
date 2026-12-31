import sys,os,re,base64,threading,time
from pathlib import Path
from http.server import ThreadingHTTPServer,SimpleHTTPRequestHandler
from playwright.sync_api import sync_playwright
v=sys.argv[1];d=Path('/tmp/saqr-v91')/('web-v'+v);out=Path('/tmp/saqr-v91')/('captures-v'+v);out.mkdir(exist_ok=True);chunks={};done=set()
class H(SimpleHTTPRequestHandler):
 def __init__(self,*a,**kw):super().__init__(*a,directory=str(d),**kw)
 def end_headers(self):
  self.send_header('Cross-Origin-Opener-Policy','same-origin');self.send_header('Cross-Origin-Embedder-Policy','require-corp');super().end_headers()
 def log_message(self,*a):pass
server=ThreadingHTTPServer(('127.0.0.1',0),H);threading.Thread(target=server.serve_forever,daemon=True).start()
logs=(out/'logs.txt').open('w')
def handle(msg):
 t=msg.text
 if t.startswith('LAMP_PNG '):
  _,name,i,b=t.split(' ',3);chunks.setdefault(name,{})[int(i)]=b
 elif t.startswith('LAMP_CAPTURE '):
  _,name,sz=t.split();data=base64.b64decode(''.join(chunks[name][i]for i in sorted(chunks[name])));(out/(name+'.png')).write_bytes(data);done.add(name);print(v,t,flush=True);logs.write(t+'\n');logs.flush()
 else:logs.write(t+'\n');logs.flush()
with sync_playwright() as p:
 browser=p.chromium.launch(executable_path='/tmp/saqr-v91/chrome/chrome-headless-shell-linux64/chrome-headless-shell',headless=True,args=['--no-sandbox','--disable-dev-shm-usage','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-gpu-sandbox','--window-size=1280,720'])
 page=browser.new_page(viewport={'width':1280,'height':720},device_scale_factor=1);page.on('console',handle);page.on('pageerror',lambda e:print(v,'PAGEERROR',e,flush=True))
 page.goto(f'http://127.0.0.1:{server.server_port}/index.html',wait_until='domcontentloaded',timeout=60000)
 end=time.time()+300
 while time.time()<end and len(done)<5:page.wait_for_timeout(500)
 print(v,'DONE',sorted(done),flush=True);browser.close()
server.shutdown()
