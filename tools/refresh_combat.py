"""Refresh the combat-only portion of an existing MOD build."""
from src import Path,json,paths,mod,verify,read
from combat_data import export_combat
out=Path("assets")
def load(file):
    return json.loads((out/file).read_bytes())
meta=load("source.json")
assert all(meta[k]==v for k,v in verify().items())
old=load("combat.json")
pending={}
def put(name,data):
    if name!='combat.json' and (out/name).exists():
        assert (out/name).read_bytes()==data,name
    else:pending[name]=data
    return name
def pic(folder,name):
    if not name:return ''
    for ext in ['.png','.jpg']:
        key='graphics/'+folder+'/'+name+ext
        if key.lower() in paths:return put(folder[0]+name+ext,read(key))
    raise ValueError(name)
export_combat([[None]*4+[[['fight',None,None,int(k)]]] for k in old['groups']],put,pic)
new=json.loads(pending['combat.json'])
for k in old:
    if k in ('fx','flashes','hues','enemy_skills','remedies'):
        for i,row in old[k].items():
            if k in ('enemy_skills','remedies'):assert all(new[k][i][a]==b for a,b in row.items()),(k,i)
            else:assert new[k][i]==row,(k,i)
    else:assert old[k]==new[k],k
print('Effects',len(old['fx']),len(new['fx']),'files',len(pending))
for name,data in pending.items():
    (out/name).write_bytes(data)
    meta['outputs'][name]=mod.digest(data)
(out/'source.json').write_bytes(json.dumps(meta,ensure_ascii=False,indent=2).encode())
import check_resources
check_resources.verify(add=True)
