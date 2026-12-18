"""Export original event decorations and sound commands without changing route indices."""
from src import *
from pathlib import Path
import wave, io, math
def render_midi(blob):
    import mido,numpy as np
    seq=mido.MidiFile(file=io.BytesIO(blob))
    rate=44100
    samples=np.zeros(int((seq.length+.55)*rate))
    t=0
    notes={}
    programs=[0]*16
    rng=np.random.default_rng(813)
    for msg in seq:
        t+=msg.time
        if msg.type=="program_change":programs[msg.channel]=msg.program
        if msg.type not in ("note_on","note_off"):continue
        key=msg.channel,msg.note
        if msg.type=="note_on" and msg.velocity:
            notes[key]=(t,msg.velocity,programs[msg.channel])
            continue
        if key not in notes:continue
        start,velocity,program=notes.pop(key)
        dur=t-start
        x=np.arange(int(rate*(dur+.32)))/rate
        phase=x*(2*math.pi*440*2**((msg.note-69)/12))
        tone=np.sin(phase)+.28*np.sin(phase*2)+.13*np.sin(phase*3)
        if program in range(56,64):tone+=.3*np.sin(phase*4)+.14*np.sin(phase*5)
        if program in (0,9,46):tone*=np.exp(-x*3)
        if msg.channel==9:tone=(rng.normal(0,.45,len(x))+np.sin(phase))*np.exp(-x*18)
        tone*=np.minimum(1,x/.012)*np.exp(-np.maximum(0,x-dur)*18)
        offset=int(start*rate)
        samples[offset:offset+len(x)]+=tone*(velocity/127)
    buf=io.BytesIO()
    with wave.open(buf,'wb') as f:
        f.setparams((1,2,rate,0,'NONE',''))
        f.writeframes((samples*27000/max(.01,abs(samples).max())).astype('<i2').tobytes())
    return buf.getvalue()

def export():
    import chapter_menu
    chapter_menu.export()
    folder=root/'assets'
    def get(file):return json.loads((folder/file).read_bytes())
    def save(file,obj):(folder/file).write_text(json.dumps(obj,ensure_ascii=False,separators=(',',':')),'utf8')
    (folder/'t048-Sewer01.png').write_bytes(read('graphics/tilesets/048-sewer01.png'))
    game=get('game.json')
    cfg=root/'config/audio.json'
    audio=json.loads(cfg.read_bytes())
    effects=audio['effects']
    def cue(group,c,key=None):
        n=c['name']
        if not n:return ''
        asset=next(f for f in paths if f.startswith('audio/'+group+'/'+n.lower()+'.'))
        key=key or group+'_'+n
        file=key+Path(asset).suffix
        blob=read(asset)
        if file.endswith('.mid'):
            file=file[:-4]+'.wav'
            if n=='014-Inn01':
                from inn_midi import render as inn
                blob=inn(blob)
            else:blob=render_midi(blob)
        (folder/file).write_bytes(blob)
        effects.setdefault(key,dict(file=file,pitch=c['pitch']/100,volume_db=round(20*math.log10(max(.001,c['volume']/100))-5,2),loop=False))
        return key
    from mirror_cues import render
    cue('se',dict(name='玻璃碎-l',pitch=100,volume=80),'mirror_break')
    glass=(folder/'mirror_break.wav').read_bytes()
    effects['mirror_break']['file']='mirror_burst.wav'
    effects['mirror_break']['volume_db']=-2.0
    render(folder,glass)
    for key,name in [('item_recover','精力'),('item_restore','疲劳')]:
        effects[key]=dict(file='fx_物品_'+name+'恢复术.wav',pitch=1.,volume_db=-2.,loop=False)
    effects['level_up']=dict(file='level_up.wav',pitch=1.,volume_db=-3.,loop=False)
    effects['mirror_cracks']=dict(file='mirror_cracks.wav',pitch=1.,volume_db=-4.,loop=False)
    for key,c in db('System').items():
        if key.endswith('_se'):cue('se',c,key)
    rows=collections.defaultdict(set)
    for r in tab('剧情演出总索引'):
        if r['分组']=='第一章':rows[r['位置'][3:]].add(int(r['下标']))
    import struct
    beds={}
    cuts={}
    scenes={}
    windows={'028/4/1':[(411,476)],'029/1/1':[(752,820),(1085,1089),(1106,1110),(1126,1132),(1182,1243)],'030/4/1':[(106,110),(152,152),(238,238),(254,254),(360,364)],'007/4/1':[(115,115),(160,160)]}
    def image(group,title):
        path=next(f for f in paths if f.startswith('graphics/'+group+'/'+title.lower()+'.'))
        dest='cine_'+group+'_'+title+Path(path).suffix
        (folder/dest).write_bytes(read(path))
        return dest
    count=0
    for r in game['route']:
        name=r[5]
        i,j,p=map(int,name.split('/'))
        seq=mapdata(i)['events'][str(j)]['pages'][p-1]['list']
        # Keep tone changes and waits in source order, including zero-dialogue transfers.
        markers=[]
        stack=[]
        ix=0
        for k,x in enumerate(seq):
            b=x['code'];v=x['parameters']
            if b==111:
                if v[0]==0:stack.append([-v[1],1-v[2]])
                elif v[0]==1:stack.append(['var',v[1],v[3],v[4],True])
                elif v==[8,114]:stack.append(['honey',1])
            elif b==411:
                if stack[-1][0]=='var':stack[-1][-1]=not stack[-1][-1]
                else:stack[-1][1]=1-stack[-1][1]
            elif b in (412,404) and stack:stack.pop()
            elif b==102:stack.append([k,-1])
            elif b==402 and stack:stack[-1][1]=v[0]
            if b in (106,201,221,222,223):
                value=list(v)
                if b==223:value=[*struct.unpack('<4d',bytes.fromhex(v[0]['raw']['hex'])),v[1]]
                markers.append([ix,k,b,value,[t[:] for t in stack]])
            if b in (133,249,250):
                ops=r[7].setdefault(str(ix),[])
                if b!=133:
                    key=cue('me' if b==249 else 'se',dict(name=v[0]['name'],pitch=100,volume=100))
                    v=[key,v[0]['volume'],v[0]['pitch']]
                    count+=1
                if not any(a[0]==k and a[1]==b for a in ops):
                    ops.append([k,b,v,[t[:] for t in stack],''])
                    ops.sort(key=lambda a:a[0])
            if name=='028/4/1' and b==355 and v[0].startswith('show_text'):
                lines=[]
                for more in seq[k+1:]:
                    if more['code']!=655:break
                    lines.append(more['parameters'][0].split('"')[0].replace(chr(92),'').removesuffix('f[40]').removesuffix('t'))
                scenes[name][str(ix)].append([k,655,lines,[]])
            if any(a<=k<=z for a,z in windows.get(name,())) and (b in (106,222,223,225,231,232,234,235,249,250) or (b==355 and k==763)):
                params=list(v)
                if b==231:params[1]=image('pictures',v[1])
                if b==222:params=[image('transitions',v[0]),40]
                if b==223:params=value
                if b==234:params=[v[0],*struct.unpack('<4d',bytes.fromhex(v[1]['raw']['hex']))]
                if b==355:params=[41,68,185,4,30,image('string','numS'),image('string','negative_sign')]
                scenes.setdefault(name,{}).setdefault(str(ix),[]).append([k,b,params,[t[:] for t in stack]])
            ix+=int(k in rows[name])+int(b in (102,301))
        assert ix==len(r[4]),(name,ix,len(r[4]))
        if any(m[2] in (201,221,222,223) for m in markers):cuts[name]=markers
    for i,j in [(10,2),(30,5),(30,6)]+[(int(m),int(v[2].split('/')[1])) for m,v in get("world_events.json")["eyes"].items()]:
        for n,page in enumerate(mapdata(i)['events'][str(j)]['pages'],1):
            markers=[]
            if i==30 and n==1:
                e=mapdata(i)['events'][str(j)]
                bed=dict(key=f"030/{j}/1",lines=[[],[],[]])
                beds[f"{e['x']},{e['y']}"]=bed
                branch=0
                for command in page["list"]:
                    op,args=command["code"],command["parameters"]
                    if op==355 and '"' in args[0]:
                        face="h"+args[0].split('"')[1]+".png"
                        if not (folder/face).exists():face=""
                    if op==101:bed["lines"][branch].append([args[0].rstrip("："),"",face])
                    if op==401:bed["lines"][branch][-1][1]+=args[0]
                    if op==102:bed["choices"]=args[0]
                    if op==402:branch=1+args[0]
            for k,c in enumerate(page["list"]):
                b,v=c["code"],c["parameters"]
                if b==223:v=[*struct.unpack('<4d',bytes.fromhex(v[0]['raw']['hex'])),v[1]]
                if b in (223,201,106,249):markers.append([0,k,b,v,[]])
                if b==249 and v[0]["name"]=="014-Inn01":cue("me",v[0],"rest_me")
            if markers:cuts[f"{i:03}/{j}/{n}"]=markers
    forest=mapdata(2)['events']['17']['pages'][0]['list']
    assert [x['code'] for x in forest[276:281]]==[221,121,235,222,249]
    save('forest_wipe.json',dict(mask=image('transitions',forest[279]['parameters'][0]),frames=40))
    save("beds.json",beds)
    save("cinematics.json",scenes)
    save("scene_cuts.json",cuts)
    doors={}
    for i in sorted(core):
        for j,e in mapdata(i)['events'].items():
            for n,page in enumerate(e['pages'],1):
                ls=page['list']
                calls=[c['parameters'][0] for c in ls if c['code']==117 and c['parameters'][0] in (1,2)]
                targets=[c['parameters'] for c in ls if c['code']==201 and c['parameters'][0]==0 and c['parameters'][1] in core]
                if calls and len(targets)==1:
                    key=f"{i:03}/{j}/{n}"
                    doors[key]=[calls[0],targets[0][1:]]
                    if key in ("004/5/2","005/3/2","015/12/2"):
                        assert [c["code"] for c in ls[:3]]==[117,223,106]
                        assert struct.unpack('<4d',bytes.fromhex(ls[1]["parameters"][0]["raw"]["hex"]))[:3]==(-255.,)*3
                        doors[key].extend([ls[1]["parameters"][1]/20.,ls[2]["parameters"][0]/20.])
    seq=[c for c in db('CommonEvents')[1]['list'] if c['code']==209][0]['parameters'][1]['list']
    assert [x['code'] for x in seq]==[44,17,15,18,15,19,15,0]
    assert seq==next(c for c in db('CommonEvents')[2]['list'] if c['code']==209)['parameters'][1]['list']
    save("door_transfers.json",dict(pages=doors,steps=[[seq[n]['code']-16,seq[n+1]['parameters'][0]/20.] for n in (1,3,5)],sound=cue("se",seq[0]["parameters"][0],"door_open")))
    cfg.write_text(json.dumps(audio,ensure_ascii=False,indent=2)+'\n','utf8')
    import sewer_scene
    sewer_scene.export(mod,mod.game,root)
    decos={'脚印','酒武药杂','幻想学院-窗2','古代素材事件图 (3)','古代素材事件图','165-Small07','四种光','185-Light02','火焰效果','食物1-小','KN_HoK科技风格 (82)','室江镇 门','牌子','274-Door05','桶子','隙间门'}
    images=get('page_images.json')
    decor={}
    from tiles import render
    from passages import table
    tilesets=db("Tilesets")
    for i,m in game['maps'].items():
        if m["tops"] and not m.get("tiles"):
            src=mapdata(int(i))
            tileset=tilesets[src["tileset_id"]]
            pri=table(tileset["priorities"])
            tiles=table(src["data"])
            # Only the visible upper layers mask actors. Preserve transparent margins.
            layer=[a if a>=384 and pri[a]>0 else 0 for a in tiles]
            name="front_"+i+".png"
            (folder/name).write_bytes(render(tileset,m["w"],m["h"],layer))
            m["foreground"]=name
        for id,e in mapdata(int(i))['events'].items():
            for index,p in enumerate(e['pages'],1):
                graphic=p['graphic']
                n=graphic['character_name']
                if n not in decos:continue
                file='c'+n+'.png'
                (folder/file).write_bytes(read('graphics/characters/'+n.lower()+'.png'))
                images[n]=file
                key=f'{int(i):03}/{id}/'
                if not any(a[3].startswith(key) for a in m['npcs']):m['npcs'].append([e['x'],e['y'],file,key+'1'])
                commands=p["move_route"]["list"] if p["move_type"]==3 else []
                alpha=next((x["parameters"][0] for x in commands if x["code"]==42),graphic["opacity"])
                blend=next((x["parameters"][0] for x in commands if x["code"]==43),graphic["blend_type"])
                path=[x["code"] for x in commands if x["code"] in [1,2,3,4]]
                decor[key+str(index)]=[p['step_anime'],p['move_speed'],p['always_on_top'],blend,alpha,path]
    patrols={}
    for i,id in [(10,10),(10,2)]:
        e=mapdata(i)['events'][str(id)]
        m=game["maps"][str(i)]
        key=f'{i:03}/{id}/'
        for index,page in enumerate(e['pages'],1):
            n=page['graphic']['character_name']
            images[n]='c'+n+'.png'
            (folder/images[n]).write_bytes(read('graphics/characters/'+n.lower()+'.png'))
            if not any(a[3].startswith(key) for a in m['npcs']):
                m['npcs'].append([e['x'],e['y'],images[n],key+'1'])
            if page["move_type"]==3:
                patrols[key+str(index)]={"speed":page["move_speed"],"commands":[[a["code"],a["parameters"]] for a in page["move_route"]["list"]]}
    save("patrols.json",patrols)
    save('page_images.json',images)
    save('decor.json',decor)
    save('game.json',game)
    print('Details',count,len(decor))
if __name__=='__main__':
    verify()
    export()
    folder=root/'assets'
    meta=folder/'source.json'
    doc=json.loads(meta.read_bytes())
    doc['outputs']={p.name:mod.digest(p.read_bytes()) for p in folder.iterdir() if p.is_file() and p.name!='source.json'}
    meta.write_text(json.dumps(doc,ensure_ascii=False,indent=2),'utf8')

if __name__=="__main__":
    import sync_hd
    sync_hd.sync()
