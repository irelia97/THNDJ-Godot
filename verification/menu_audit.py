"""Check menu rules against user-supplied MOD data independently of the client."""
from pathlib import Path
import sys, json, zlib, re
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from src import db, scripts, root, mapdata
def table(name):
    return json.loads((root/'assets'/(name+'.json')).read_bytes())
def source(i):
    return zlib.decompress(scripts[i][2]).decode()
rules=table('menu_rules')
hd=json.loads((root/'hd_ch1/index.json').read_bytes())
stores=table('town')['stores']
tables=[db(name) for name in ['Items','Weapons','Armors']]
checked=0
for shop,rows in stores.items():
    for r in rows:
        orig=tables[r['kind']][r['id']]
        item=rules['goods'][orig['name']]
        assert (item['kind'],item['id'],item['price'])==(r['kind'],r['id'],orig['price']), (shop,r['name'])
        assert r['icon'] in hd and item['icon']==r['icon'],r['name']
        if r['kind']==2:
            assert all(orig[k]==v for k,v in item['gear'].items())
        checked+=1
assert re.search(r'潜能启用开关编号\s*=\s*75\b',source(322))
assert 'game_switches[$潜能启用开关编号]' in source(174)
assert re.search(r'TR_LEVEL_INDEX\s*=\s*200\b',source(286))
for mid,gid,eid,limit,title,item,n in [(23,17,13,7,31,77,10),(28,27,22,11,33,99,1)]:
    page=mapdata(mid)['events']['4']['pages'][0]['list']
    ix=next(i for i,c in enumerate(page) if c['code']==301 and c['parameters'][0]==gid)
    switches=[(i,c['parameters'][-1]) for i,c in enumerate(page) if c['code']==121 and c['parameters'][:2]==[200,200]]
    assert any(i<ix and v==0 for i,v in switches) and any(i>ix and v==1 for i,v in switches)
    assert re.search(rf'when {eid}\s+if get_avg_level < {limit}\s+Interpreter.new.gtr\({title}\)',source(289))
    assert rules['prizes'][str(title)]==['ITEM_ID',item,n]
    assert any(e['id']==eid for e in table('combat')['groups'][str(gid)])
print('MOD menu checks OK',len(stores),'stores',checked,'listings',len(rules['goods']),'name keys',len(rules['prereq']),'talents')

# All task grants on the selected route, including the two wallet branches.
tasks=table("first_tasks")
assert set(tasks)==set("123456789")
for k,record in tasks.items():
    i=int(k)
    if i==8:
        assert "蜂王蜜" in record[0][1]
        continue
    end=source(146).split("@tasks_info["+k+"] = Game_Task.new")[-2]
    block=end.rsplit("Game_Task.new",1)[-1]
    var,threshold=re.findall(r"if \$game_variables\[(\d+)\] >= (\d+)",block)[-1]
    assert record[2]==[var,int(threshold)] and record[0][0] in block and record[1][0] in block
grants=[]
for stage in table("game")["route"]:
    mid,eid,pid=stage[5].split("/")
    page=mapdata(int(mid))["events"][eid]["pages"][int(pid)-1]["list"]
    expected=[(i,c["parameters"][0]) for i,c in enumerate(page) if c["code"]==355 and re.fullmatch(r"get_task\([1-9]\)",c["parameters"][0])]
    actual=sorted((cmd[0],cmd[2][0]) for ops in stage[7].values() for cmd in ops if cmd[1]==355 and cmd[2][0].startswith("get_task("))
    assert expected==actual,(stage[5],expected,actual)
    grants.extend(actual)
assert len(grants)==10
assert rules["book_total"]==379 and rules["book_order"][-1]==420
assert all(e["id"] in rules["book_order"] for group in table("combat")["groups"].values() for e in group)
print("MOD tasks and bestiary OK",len(grants),"grants")
