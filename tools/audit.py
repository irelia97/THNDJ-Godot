from src import *
def audit():
 route=json.loads(Path('assets/game.json').read_bytes())['route']
 world=json.loads(Path('assets/world_events.json').read_bytes())
 counts=collections.Counter(x['位置'] for x in tab('剧情演出总索引'))
 rows=[]; drops={}
 def inspect(key,name,seq,mob=None):
  i,e,n=map(int,key[3:].split('/'))
  obj=mapdata(i)['events'][str(e)]
  p=obj['pages'][n-1]; q=p['condition']
  args=lambda code:[c['parameters'] for c in p['list'] if c['code']==code]
  battles=args(301)
  assert [x[0] for x in battles]==[x[3] for x in seq if x[0]=='fight'],key
  if mob:
   assert [mob['trigger'],mob['motion'],mob['frequency']]==[p['trigger'],p['move_type'],p['move_frequency']]
   assert battles[0][1]==mob['can_escape'] and (obj['x'],obj['y'])==(mob['x'],mob['y'])
  dest=[a[1:4] for a in args(201) if a[0]==0]
  if dest and not mob and i not in [2,29]:drops[key[3:]]=[a[1:5] for a in args(201) if a[0]==0][-1]
  assert counts[key]==sum(x[0]=='say' for x in seq),key
  rows.append([key,name,p['trigger'],'V%d ≥ %d'%(q['variable_id'],q['variable_value']) if q['variable_valid'] else '',len(p['list']),counts[key],sum(x[0]=='say' for x in seq),str(battles),str(dest)])
 scripted={mob["script"]:mob for group in world["mobs"].values() for mob in group if "script" in mob}
 for r in route:inspect('Map'+r[5],r[1],r[4],scripted.get(r[5]))
 for group in world['mobs'].values():
  for mob in group:
   if 'script' in mob:
    assert mob['fight']==next(r for r in route if r[5]==mob['script'])[4][0]
   else:inspect(mob['key'],'遭遇战',[mob['fight']],mob)
 assert len({r[0] for r in rows})==len(rows)
 with open('verification/reports/第一章事件核对.csv','w',encoding='utf-8-sig',newline='') as f:
  w=csv.writer(f);w.writerow(['事件页','用途','原触发类型','原变量要求','原指令数','原演出索引条数','工程对白数','原敌群/允许逃跑/允许败北','原直接转场']);w.writerows(rows)
 Path('assets/transfers.json').write_text(json.dumps(drops))
 print(len(rows),len(drops),sum(r[5] for r in rows),sum(r[6] for r in rows))
if __name__=='__main__':audit()
