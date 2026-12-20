"""Export room ground, prop anchors and original chat targets independently of image packaging."""
from src import root,mapdata,json
from passages import table
import re
def read(name):
    return json.loads((root/'assets'/(name+'.json')).read_bytes())
r=read('nao_rooms')
out=dict(rooms={},voices={},fixed=[])
for key,m in r['maps'].items():
    mid=int(key)
    w=m['w']
    n=w*m['h']
    tiles=table(mapdata(mid)['data'])
    kinds=[]
    props=[]
    for k in range(n):
        a,b,c=tiles[k::n]
        x,y=k%w,k//w
        # Doorways cut through the wall autotile in the two multi-wing houses.
        bridge=(mid==39 and y==8 and 7<=x<=11) or (mid==46 and y==10 and x in (6,11)) or (mid==48 and
             ((y in (9,13) and x in (4,18)) or (y==12 and x in (7,8,14,15))))
        kind=1 if bridge or a in (384,385,393,395) else 3 if 96<=a<144 else 2 if a>=400 else 0
        if mid==48 and x==11 and y in (4,5):kind=1
        # The weapon racks occupy a solid display ledge below the counter.
        if mid==50 and y==9 and 4<=x<=16 and x!=9:kind=4
        kinds.append(kind)
        for tile in (b,c):
            if tile:props.append([x,y,tile])
    out['rooms'][key]=dict(kinds=kinds,props=props)
for key,rows in {**read('interlude')['locals37'],**r['book']}.items():
    mid,ev,num=key.split('/')
    p=mapdata(int(mid))['events'][ev]['pages'][int(num)-1]
    if p['direction_fix']:out['fixed'].append(key)
    who=ev
    ids=[]
    for op in p['list']:
        if op['code']==355:
            match=re.search(r'chat\((-?\d+)',op['parameters'][0])
            if match:who=match[1]
        if op['code']==101:ids.append(who)
    out['voices'][key]=ids
    if len(rows)!=len(ids):print(key,len(rows),len(ids))
(root/'assets/nao_detail.json').write_text(json.dumps(out,separators=(',',':')),encoding='utf8')
