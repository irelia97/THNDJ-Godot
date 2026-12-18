from src import *
def export(put):
    common=db('CommonEvents')
    pages={'001/2/1':mapdata(1)['events']['2']['pages'][0]['list'],
           '002/12/1':mapdata(2)['events']['12']['pages'][0]['list'],
           '002/41/1':mapdata(2)['events']['41']['pages'][0]['list'],
           '009/1/1':mapdata(9)['events']['1']['pages'][0]['list'],
           '026/20/1':mapdata(26)['events']['20']['pages'][0]['list']}
    for i in (435,63,10,16,23,24,25,26,181,182):
        pages[f'CommonEvents/{i}']=common[i]['list']
    troops=db('Troops')
    # Preserve source instruction indices. Presentation runs in events.gd.
    for t in (17,20,27):
        for i,page in enumerate(troops[t]['pages']):
            ops=[]
            for cmd in page['list']:
                code=cmd['code']
                if code in (101,104,108,223,241,250,337,355,401,655):
                    cmd=dict(cmd,code=0,parameters=[])
                else:assert code in (0,106,111,121,122,126,333,340,411,412), (t,i,code)
                ops.append(cmd)
            pages[f'Troops/{t}/{i}']=ops
    for cmd in pages['002/12/1']:
        p=cmd['parameters'].copy()
        if cmd['code']==231:
            key=next(p[1]+ext for ext in ('.jpg','.png') if ('graphics/pictures/'+p[1]+ext).lower() in paths)
            put('p'+key,read('graphics/pictures/'+key))
            p[1]='p'+key
        if cmd['code']==223:
            p[0]=struct.unpack('<4d',bytes.fromhex(p[0]['raw']['hex']))
        cmd['parameters']=p
    put('chapter.mp3',read('audio/me/章节.mp3'))
    put('blind.png',read('graphics/transitions/004-Blind04.png'))
    for cmd in pages['001/2/1']:
        if cmd['code']==231:
            p=cmd['parameters'].copy()
            p[1]=next('p'+p[1]+ext for ext in ('.png','.jpg') if ('graphics/pictures/'+p[1]+ext).lower() in paths)
            if not (Path('assets')/p[1]).exists():raise FileNotFoundError(p[1])
            cmd['parameters']=p
    put('heartbeat.wav',read('Audio/SE/心脏跳.wav'))
    data={k:[[c['code'],c['indent'],c['parameters']] for c in v] for k,v in pages.items()}
    put('commands.json',json.dumps(data,ensure_ascii=False).encode())
if __name__=='__main__':
    out=Path('assets')
    export(lambda n,b:(out/n).write_bytes(b))
    meta=json.loads((out/'source.json').read_bytes())
    assert meta['manifest_sha256']==verify()['manifest_sha256']
    for n in ('heartbeat.wav','commands.json'):meta['outputs'][n]=mod.digest((out/n).read_bytes())
    (out/'source.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2),'utf8')
