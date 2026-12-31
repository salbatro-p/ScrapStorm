// Original ScrapStorm Saqr surface swatch author (V86 research, no game integration).
// Stable seamless materials in metric-sized tiles. Albedo is sRGB, masks linear;
// no directional lighting baked in. Derivative normals are tangent-space.
const palette={
  ceramic:{base:[.70,.65,.53],metal:0,rough:.47,amplitude:.00011,tileMeters:.12,wear:[.38,.39,.34]},
  titanium:{base:[.40,.52,.55],metal:1,rough:.51,amplitude:.000055,tileMeters:.10,wear:[.74,.75,.70]},
  weave:{base:[.19,.22,.23],metal:0,rough:.87,amplitude:.00020,tileMeters:.06,wear:[.24,.24,.23]},
  bronze:{base:[.61,.43,.25],metal:1,rough:.49,amplitude:.000065,tileMeters:.08,wear:[.65,.56,.39]}
};
const clamp=(v,lo=0,hi=1)=>Math.max(lo,Math.min(hi,v));
const smooth=(t)=>t*t*(3-2*t);
const mix=(a,b,t)=>a+(b-a)*t;
function hash(x,y,s){
  let n=Math.imul(x,374761393)+Math.imul(y,668265263)+Math.imul(s,1274126177);
  n=Math.imul(n^(n>>>13),1274126177);return ((n^(n>>>16))>>>0)/4294967295;
}
function noise(u,v,f,s){
  const x=u*f,y=v*f,ix=Math.floor(x),iy=Math.floor(y),tx=smooth(x-ix),ty=smooth(y-iy);
  const wrap=i=>((i%f)+f)%f;const h=(a,b)=>hash(wrap(a),wrap(b),s);
  return mix(mix(h(ix,iy),h(ix+1,iy),tx),mix(h(ix,iy+1),h(ix+1,iy+1),tx),ty);
}
function fields(type,u,v){
  const p=palette[type];if(!p)throw Error('unknown surface');
  const s={ceramic:29,titanium:83,weave:71,bronze:97}[type];
  let macro=noise(u,v,5,s),mid=noise(u,v,21,s+1),fine=noise(u,v,83,s+2);
  let wear=clamp((noise(u,v,9,s+8)-.76)*3.3)*(.44+.56*mid);
  // periodic machining or fiber orientation; no isolated random speck pattern.
  let weave=0,groove=0;
  if(type==='weave')weave=Math.sin(2*Math.PI*36*u)*Math.sin(2*Math.PI*36*v);
  else if(type==='titanium'||type==='bronze')groove=Math.sin(2*Math.PI*(67*v+2*u))*.45*(.35+.65*mid);
  const height=p.amplitude*(.32*(macro-.5)+.27*(mid-.5)+.18*(fine-.5)+.42*weave+.19*groove-.13*wear);
  let albedo=p.base.map((c,i)=>clamp(mix(c*(.93+.14*macro+.055*(mid-.5)+.022*(fine-.5)),p.wear[i],wear*.36)));
  let rough=clamp(p.rough+(type==="weave"?.16:.055)*(macro-.5)+.065*(mid-.5)+.05*weave-.09*wear+.052*groove,.12,.96);
  // Blue rescue-alloy armor is a dielectric powder coat with locally
  // exposed metal islands; never globally force dark painted aluminum to be
  // fully metallic, which loses diffuse under the actual game's IBL.
  const metal=type==='titanium'?smooth(clamp((wear-.18)/.14)):p.metal;
  if(type==='titanium'&&metal>0){albedo=albedo.map((x,i)=>mix(x,p.wear[i],.28*metal));rough=clamp(rough-.04*metal,.12,.96);}
  return {height,albedo,rough,metal};
}
function sample(type,u,v,delta=1/1024){
  const p=palette[type],f=fields(type,u,v);
  const dx=(fields(type,u+delta,v).height-fields(type,u-delta,v).height)/(2*delta*p.tileMeters);
  const dy=(fields(type,u,v+delta).height-fields(type,u,v-delta).height)/(2*delta*p.tileMeters);
  const d=Math.hypot(dx,dy,1);
  return {...f,normal:[-dx/d,-dy/d,1/d]};
}
function validate(N=128){
 const out={};
 for(const type of Object.keys(palette)){
   let seam=0,unit=0,amin=1,amax=0,rmin=1,rmax=0,nz=1,sum=0,repeat=0,metalSum=0;
   for(let i=0;i<N;i++)for(let j=0;j<N;j++){
    const u=(i+.5)/N,v=(j+.5)/N,a=sample(type,u,v),b=sample(type,u+1,v),c=sample(type,u,v-1);
    const va=[...a.albedo,a.rough,a.metal,a.height,...a.normal],vb=[...b.albedo,b.rough,b.metal,b.height,...b.normal],vc=[...c.albedo,c.rough,c.metal,c.height,...c.normal];
    seam=Math.max(seam,...va.map((x,k)=>Math.max(Math.abs(x-vb[k]),Math.abs(x-vc[k]))));
    unit=Math.max(unit,Math.abs(Math.hypot(...a.normal)-1));amin=Math.min(amin,...a.albedo);amax=Math.max(amax,...a.albedo);rmin=Math.min(rmin,a.rough);rmax=Math.max(rmax,a.rough);nz=Math.min(nz,a.normal[2]);sum+=a.rough;metalSum+=a.metal;
    if((type!=="titanium"&&a.metal!==palette[type].metal)||(a.metal<0||a.metal>1)||a.albedo.some(x=>x<0||x>1)||!va.every(Number.isFinite))throw Error('bad sample '+type);
    if(JSON.stringify(a)!==JSON.stringify(sample(type,u,v)))repeat++;
   }
   out[type]={samples:N*N,maxPeriodError:seam,maxUnitNormalError:unit,albedoRange:[amin,amax],roughnessRange:[rmin,rmax],meanRoughness:sum/N/N,metalCoverage:metalSum/N/N,minNormalZ:nz,repeatMismatches:repeat};
   if(seam>1e-8||unit>1e-12||repeat!==0)throw Error('material validation failed');
 }
 return out;
}

export {palette,fields,sample,validate};
if(process.argv[1] && import.meta.url===new URL('file://'+process.argv[1]).href){
 const fs=await import('node:fs'),path=await import('node:path');
 const out=process.argv[2]||'/tmp/saqr-v86-maps',N=Number(process.argv[3]||512);
 fs.mkdirSync(out,{recursive:true});let totals={};
 const q=x=>Math.round(clamp(x)*255);
 for(const type of Object.keys(palette)){
  const base=Buffer.alloc(N*N*3),rough=Buffer.alloc(N*N),metal=Buffer.alloc(N*N),normal=Buffer.alloc(N*N*3);
  let low=1,high=0;
  for(let y=0;y<N;y++)for(let x=0;x<N;x++){
   const u=(x+.5)/N,v=1-(y+.5)/N,a=sample(type,u,v),i=y*N+x;
   for(let k=0;k<3;k++){base[3*i+k]=q(a.albedo[k]);normal[3*i+k]=q(a.normal[k]*.5+.5);}
   rough[i]=q(a.rough);metal[i]=q(a.metal);
   low=Math.min(low,a.rough);high=Math.max(high,a.rough);
  }
  const save=(name,buf,rgb)=>fs.writeFileSync(path.join(out,type+'-'+name+(rgb?'.ppm':'.pgm')),Buffer.concat([Buffer.from((rgb?'P6':'P5')+'\n'+N+' '+N+'\n255\n'),buf]));
  save('albedo',base,true);save('normal',normal,true);save('roughness',rough,false);save('metallic',metal,false);
  totals[type]={resolution:N,texels:N*N,roughRange:[low,high]};
 }
 fs.writeFileSync(path.join(out,'tile-generation.json'),JSON.stringify(totals,null,2));
 console.log(JSON.stringify(totals));
}

