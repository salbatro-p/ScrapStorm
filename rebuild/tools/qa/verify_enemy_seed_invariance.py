import json,math,sys
from pathlib import Path
def load(p):return json.loads(next(l.split(' ',1)[1] for l in Path(p).read_text().splitlines() if l.startswith('SEED_TRACE ')))
a,b=map(load,sys.argv[1:3]);assert len(a)==len(b)==7
n=0
for u,v in zip(a,b):
 assert u['role']==v['role'] and u['orbit']==v['orbit'] and u['initial_cooldown']==v['initial_cooldown']
 assert len(u['rows'])==len(v['rows'])==70
 for x,y in zip(u['rows'],v['rows']):
  assert x==y,(u['role'],x,y)
  n+=1
print(f"SEED_INVARIANCE_GATE {n}/{n} trajectory,state,HP,damage and yaw records identical")
