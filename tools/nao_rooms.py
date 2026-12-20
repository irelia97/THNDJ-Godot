"""Export the ten Naoetsu interiors and their MOD door coordinates."""
from interlude_maps import assets, build_map, db, dialogue, hd, json, line, mapdata
import re

rooms = (38,39,40,41,42,46,47,48,49,50)
maps, floor, images, links, book, vendors, stores, greeting = {}, {}, {}, {}, {}, {}, {}, {}
for mid in (37,45,*rooms):
    m=mapdata(mid)
    for k,e in m['events'].items():
        page=1 if mid==45 and k=='18' else 0
        for op in e['pages'][page]['list']:
            if op['code']!=201:continue
            mode,d,x,y,f,_=op['parameters']
            if mode or d not in (*rooms,37,45) or (d not in rooms and mid not in rooms):continue
            links.setdefault(mid,[]).append([e['x'],e['y'],d,x,y,f])
for mid in rooms:
    start=next(r[3:5] for rows in links.values() for r in rows if r[2]==mid)
    m,scene,pg,im=build_map(mid,db('MapInfos')[str(mid)]['name'],start,min_area=10)
    maps[mid],floor[mid]=scene,pg
    images.update(im)
    for k,e in m['events'].items():
        for j,p in enumerate(e['pages'],1):
            key=f'{mid:03}/{k}/{j}'
            if not p['graphic']['character_name'] or mid==49 or (mid==48 and j>1):continue
            # Branching tasks require their own interpreter. Never flatten both choices into one conversation.
            if mid in (46,47) and any(op['code'] in (111,102,122,125,126,128) for op in p['list']):continue
            rows=[]
            head=''
            for op in p['list']:
                code,v=op['code'],op['parameters']
                if code==355 and v[0].startswith('chat('):head=dialogue(v[0])
                if code==101:rows.append(line(v[0],head))
                if code==401:rows[-1][1]+=v[0]
                if code==302 or code==355 and 'Scene_Shop_Va' in v[0]:
                    greeting.setdefault(mid,[]).append(len(rows))
                    vendors[mid]=[e['x'],e['y'],im[p['graphic']['character_name']]]
            if rows:book[key]=rows
# Before V25=38 the front door is a conversation, not a transfer.
rows=[]
head=''
for op in mapdata(45)['events']['18']['pages'][0]['list']:
    v=op['parameters']
    if op['code']==355 and v[0].startswith('chat('):head=dialogue(v[0])
    if op['code']==101:rows.append(line(v[0],head))
    if op['code']==401:rows[-1][1]+=v[0]
book['045/18/1']=rows
def stock(mid,kind,item,n):
    obj=db(('Items','Weapons','Armors')[kind])[item]
    stores.setdefault(mid,[]).append(dict(id=item,kind=kind,stock=n,name=obj['name']))
for shop,item,n in re.findall(r'shop_change\(([67]),0,(\d+),-(\d+)\)',str(mapdata(37)['events']['1']['pages'][0])):
    stock(41 if shop=='7' else 42,0,int(item),int(n))
if not any(r['id']==37 for r in stores[41]):stock(41,0,37,0)
for op in mapdata(50)['events']['1']['pages'][0]['list']:
    if op['code'] in (302,605):stock(50,*op['parameters'],-1)
goods=json.loads((assets/'menu_rules.json').read_bytes())['goods']
for mid,rows in stores.items():
    print(mid,len(rows),greeting[mid])
    for r in rows:assert goods[r['name']]['id']==r['id'],r
assert len(stores)==3
print(links)
data=dict(maps=maps,floor=floor,images=images,links=links,book=book,vendors=vendors,stores=stores,greeting=greeting,hd=hd)
(assets/'nao_rooms.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),'utf8')

from runtime_images import finish_import
finish_import()
