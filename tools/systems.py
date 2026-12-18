from src import *
def export(put,pic):
 def script(i):return read(next(x for x in paths if x.startswith('脚本文本/%03d-'%i))).decode('utf8').replace('\r','')
 for n in paths:
  if n.startswith('graphics/panel/'):put('ui_'+n.split('/')[-1],read(n))
 items=db('Items')
 recipes=[]
 for ids,qty,out,j in re.findall(r'材料 = (\[[0-9, ]+\]).*?材料数量 = (\[[0-9, ]+\]).*?成品 = (\d+).*?@recipe_list\[(\d+)\]',script(207),re.S)[:11]:
  assert int(j)==len(recipes)+1
  a=items[int(out)]
  recipes.append(dict(id=int(out),name=a['name'],icon=pic('icons',a['icon_name']),description=a['description'].split('@')[0],needs=[[items[i]['name'],q] for i,q in zip(json.loads(ids),json.loads(qty))],stat=a['parameter_type'],gain=a['parameter_points'],hp=a['recover_hp'],sp=a['recover_sp'],hpr=a['recover_hp_rate'],spr=a['recover_sp_rate']))
 assert len(recipes)==11
 talents=[]
 for i in range(244,250):
  for tree,name,tier,cap,desc in re.findall(r'TALENTS\["(.*?)"\]\["(.*?)"\]\s*=\s*\[(\d+),\s*(\d+),\s*"([^"]+)"',script(i)):
   talents.append([tree,name,int(tier),int(cap),desc.replace('\n','')])
 requirements={}
 for tree,levels in re.findall(r'TALENTS\["(.*?)"\]\.level_req = (\[[0-9, ]+\])',script(243)):
  requirements[tree]=json.loads(levels)
 trees={tree:int(job) for tree,job in re.findall(r'TALENTS\["(.*?)"\] = Game_Talent_Tree_Info.new\((\d+)\)',script(243))}
 assists=[]
 for idx in [0,1]:
  raw=script(267).split(f'ASSISTS[{idx}] = {{')[1].split('}')[0]
  state=int(re.search('援护状态ID" => ([0-9]+)',raw)[1])
  assists.append(dict(name=re.search('援护名" => "([^"]+)',raw)[1],state=state,party='"全队援护" => true' in raw,desc=re.search(r'\$状态介绍\['+str(state)+r'\]=\s*"([^"]+)"',script(267))[1]))
 pairs=[list(map(int,row)) for row in re.findall(r'push\(\[\[(1),(16|17)\],(48),nil,\[3,4\]',script(106))]
 assert len(pairs)==2 and all(requirements[t[0]][0]==0 for t in talents)
 put('lessons.json',json.dumps(dict(trees=trees,levels=requirements,assists=assists,pairs=pairs),ensure_ascii=False).encode())
 vendors={}
 for i,e in [(3,13),(3,14),(10,2)]:
  a=mapdata(i)['events'][str(e)]
  vendors[str(e)]=[i,a['x'],a['y'],pic('characters',a['pages'][0]['graphic']['character_name'])]
 params={k:int(n) for k,n in re.findall(r'^\s*@(\w+)\s*=\s*(\d+)',"\n".join(script(145).splitlines()[575:620]),re.M)}
 matrix=[[params[col if stat=='hp' and col in ('hp','sp') else stat+'_'+col] for col in ('hp','sp','str','dex','agi','int')] for stat in ('hp','str','dex','agi','int')]
 put('systems.json' ,json.dumps(dict(matrix=matrix,recipes=recipes,talents=talents,vendors=vendors),ensure_ascii=False).encode())
 print(len(recipes),len(talents))
