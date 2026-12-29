"""Isolated fixture-aware Godot regression runner. Execute with Godot on PATH.
Supply SCRAPSTORM_EARNED_DIR from normal twentytwo_chapter_playthrough.gd.
Audio captures use real mixer time. Missing inputs are never counted as passes.
"""
import pathlib,subprocess,os,sys,concurrent.futures,time,json,re
project=pathlib.Path(sys.argv[1]).resolve()
out=pathlib.Path(sys.argv[2]).resolve();out.mkdir(parents=True,exist_ok=True)
names=[p.stem for p in sorted((project/'tests').glob('*gate.gd')) if p.stem not in {'reforge_save_compatibility_gate'}]
names+=['enemy_behavior_test','enemy_world_integration','enemy_seed_invariance']
if len(sys.argv)>3:names=sys.argv[3:]
required_fixtures={'SCRAPSTORM_EARNED_SAVE':'meridian.json','SCRAPSTORM_CINDER_SAVE':'cinder.json','SCRAPSTORM_FOUNDRY_SAVE':'foundry.json','SCRAPSTORM_ORISON_SAVE':'completed.json','SCRAPSTORM_COMPLETED_SAVE':'completed.json'}
fixtures=pathlib.Path(os.environ.get('SCRAPSTORM_EARNED_DIR','')).resolve()
def test(name):
 log=out/(name+'.log');env=os.environ.copy();env['XDG_DATA_HOME']=str(out/'profile'/name);env['XDG_CACHE_HOME']=str(out/'cache');env['XDG_CONFIG_HOME']=str(out/'config')
 source=(project/'tests'/(name+'.gd')).read_text()
 for variable,filename in required_fixtures.items():
  if variable in source:
   fixture=fixtures/filename
   if not fixture.is_file():return {'name':name,'exit':125,'seconds':0,'errors':['Missing earned fixture '+filename],'summary':''}
   env[variable]=str(fixture)
 for directory in ['XDG_CACHE_HOME','XDG_CONFIG_HOME','XDG_DATA_HOME']:pathlib.Path(env[directory]).mkdir(parents=True,exist_ok=True)
 realtime='AudioEffectCapture' in source or any(x in name for x in ['audio_mix','pcm','reforge_module_audio','orison_reply_audio','enemy_attack_audio'])
 cmd=['godot','--headless','--audio-driver','Dummy','--path',str(project)]
 if not realtime:cmd+=['--fixed-fps','60']
 cmd+=['--script',f'res://tests/{name}.gd']
 flags=[]
 if name!='hybrid_pointer_gate' and ('InputEventScreenTouch' in source or name=='touch_layout_runtime_gate'):flags.append('--touch-ui')
 if name=='telemetry_epoch_gate':flags.append('--qa-telemetry')
 if flags:cmd+=['--']+flags
 begin=time.monotonic()
 try:
  with log.open('w') as f:r=subprocess.run(cmd,stdout=f,stderr=subprocess.STDOUT,env=env,timeout=180)
  rc=r.returncode
 except subprocess.TimeoutExpired:rc=124
 s=log.read_text(errors='replace')
 summaries=[l for l in s.splitlines() if re.search(r'(?:GATE|SUMMARY|RESULT).*?(?:[0-9]+/[0-9]+|passed.?[=:]|"passed")',l) and not l.startswith('CHECK')]
 errors=[l for l in s.splitlines() if ('SCRIPT ERROR:' in l or l.startswith('ERROR:')) and 'resources still in use at exit' not in l and 'Condition "status < 0"' not in l]
 item={'name':name,'exit':rc,'seconds':round(time.monotonic()-begin,1),'errors':errors[:8],'summary':summaries[-1][:400] if summaries else ''}
 print(json.dumps(item),flush=True)
 return item
with concurrent.futures.ThreadPoolExecutor(max_workers=int(os.environ.get("SCRAPSTORM_QA_WORKERS","2"))) as e:results=list(e.map(test,names))
(out/'results.json').write_text(json.dumps(results,indent=2))
print('TOTAL',sum(r['exit']==0 and not r['errors'] for r in results),'/',len(results),flush=True)
