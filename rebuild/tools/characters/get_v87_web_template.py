import subprocess,pathlib,struct,zlib,zipfile,tempfile,re
p=pathlib.Path('/tmp/saqr-v87');url='https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz';total=1351038273
def get(start,end):
 f=p/f'range-{start}-{end}';h=f.with_suffix('.headers')
 subprocess.run(['curl','-fsSL','--max-time','60','--range',f'{start}-{end}','-D',str(h),url,'-o',str(f)],check=True)
 a=f.read_bytes();assert len(a)==end-start+1,(len(a),start,end,h.read_text()[-700:]);return a
tail=get(total-131072,total-1);i=tail.rfind(b'PK\x05\x06');assert i>=0
_,disk,cdisk,n1,n2,size,offset,comment=struct.unpack_from('<4s4H2LH',tail,i);print(n2,size,offset)
cd=get(offset,offset+size-1);k=0
while k<len(cd):
 h=struct.unpack_from('<4s6H3L5H2L',cd,k);assert h[0]==b'PK\x01\x02';flag,method,crc,cs,us,fn,ex,co,lo=h[3],h[4],h[7],h[8],h[9],h[10],h[11],h[12],h[-1]
 n=cd[k+46:k+46+fn].decode()
 if n.endswith('/web_nothreads_debug.zip'):
  loc=get(lo,lo+30+fn+65535);a=struct.unpack_from('<4s5H3L2H',loc,0);assert a[0]==b'PK\x03\x04'
  begin=lo+30+a[-2]+a[-1];data=get(begin,begin+cs-1);raw=zlib.decompress(data,-15) if method==8 else data
  assert len(raw)==us and zlib.crc32(raw)&0xffffffff==crc
  dest=p/'data/godot/export_templates/4.8.stable/web_nothreads_debug.zip';dest.write_bytes(raw)
  with zipfile.ZipFile(dest) as z:assert z.testzip() is None
  print(n,len(raw));break
 k+=46+fn+ex+co
else:raise RuntimeError('not found')
