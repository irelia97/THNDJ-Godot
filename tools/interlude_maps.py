from src import Path, mapdata, db, read, json, root
from passages import table, export
from tiles import render
from runtime_images import make

assets = root/'assets'
index = json.loads((root/'hd_ch1/index.json').read_bytes())
hd = {}

def include(name, folder):
    if name in index or name in hd:
        return
    path = assets/name
    content = read(('graphics/'+folder+'/'+name[1:]).lower())
    if path.exists() and path.read_bytes()!=content:
        raise ValueError(name)
    path.write_bytes(content)
    hd[name] = make(path)[1]

def build_map(mid,label,start,min_area=100):
    m = mapdata(mid)
    ts = db('Tilesets')
    t = ts[m['tileset_id']]
    w,h = m['width'],m['height']
    tiles = table(m['data'])
    pages = json.loads(export({mid:m},ts))[str(mid)]
    mask = pages['masks']
    edges = [[q for q,a,b in [(k+w,1,8),(k-w,8,1),(k+1,4,2),(k-1,2,4)]
              if 0<=q<w*h and abs(q%w-k%w)<=1 and not (v&a or mask[q]&b)] for k,v in enumerate(mask)]
    zone = [start[0]+start[1]*w]
    seen = set(zone)
    for k in zone:
        for q in edges[k]:
            if q not in seen:
                seen.add(q)
                zone.append(q)
    assert len(zone)>min_area, (mid, len(zone))
    ground = assets/f'{mid}.png'
    ground.write_bytes(render(t,w,h,tiles))
    hd[ground.name] = make(ground)[1]
    npcs = []
    images = {}
    for key,e in m['events'].items():
        p = e['pages'][0]
        c = p['condition']
        if mid==45 and key in ('7','28','29','30','13'):continue
        if mid==37 and (key in ('1','2','48') or not p['graphic']['opacity']):continue
        if any(v for k,v in c.items() if k.endswith('_valid')) and not (mid==37 and key=='3'):
            continue
        name = p['graphic']['character_name']
        if mid==36 and key in ('1','2','3','5'):
            continue
        if not name:
            continue
        file = 'c'+name+'.png'
        include(file,'characters')
        images[name] = file
        npcs.append([e['x'],e['y'],file,f'{mid:03}/{key}/1'])
    print(mid,len(zone),len(npcs))
    priority = table(t['priorities'])
    tops = [[k,priority[a]] for k in range(w*h) for a in tiles[k+w*h::w*h] if a>=384 and priority[a]]
    scene = dict(w=w,h=h,name=label,edges=edges,zone=zone,tops=tops,chests=[],npcs=npcs)
    if tops:
        # Use only upper tiles for occlusion. Repainting the full background
        # here creates rectangular holes in the wind and inlaid floors.
        upper=[a if i>=w*h and a>=384 and priority[a] else 0 for i,a in enumerate(tiles)]
        front=assets/f'front_{mid}.png'
        front.write_bytes(render(t,w,h,upper))
        hd[front.name]=make(front)[1]
        scene['foreground']=front.name
    return m,scene,pages,images

def dialogue(chat):
    face=chat.split('"')[1]
    if face=='nil':return ''
    key='h'+face+'.png'
    include(key,'heads')
    return key

def line(text,head):
    who,sep,msg=text.partition('：')
    return [who if sep else '',msg if sep else who,head]

