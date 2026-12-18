"""Map016 show-animation commands, indexed by original event command."""
import json,struct
def export(mod,game,root):
    assets=root/'assets'
    cfg=root/'config/audio.json'
    audio=json.loads(cfg.read_bytes())
    def effect(key,name):
        f=next((game/'Audio/SE').glob(name+'.*'))
        dest='se_'+f.name
        (assets/dest).write_bytes(f.read_bytes())
        audio['effects'][key]=dict(file=dest,pitch=1.,volume_db=-5.,loop=False)
    effect('miss_swing','063-Swing02')
    events=mod.normalize(mod.marshal('Map016'))['events']['1']['pages'][0]['list']
    db=mod.normalize(mod.marshal('Animations'))
    spec={'commands':{},'animations':{}}
    for i,c in enumerate(events):
        if c['code']!=207:continue
        who,n=c['parameters']
        spec['commands'][i]=[who or 1,n]
        if n in spec['animations']:continue
        a=db[n]
        name=a['animation_name']+'.png'
        (assets/('a'+name)).write_bytes((game/'Graphics/Animations'/name).read_bytes())
        frames=[]
        for f in a['frames']:
            count=f['cell_max']
            data=bytes.fromhex(f['cell_data']['raw']['hex'])
            values=struct.unpack_from('<%dh'%(count*8),data,20)
            frames.append([values[j::count] for j in range(count) if values[j]>=0])
        cues=[]
        for t in a['timings']:
            se=t['se']
            if se['name']:
                key='se_'+se['name']
                effect(key,se['name'])
                cues.append([t['frame'],key,se['pitch']/100,se['volume']/100])
        spec['animations'][n]=['a'+name,a['position'],frames,cues]
    (assets/'sewer_scene.json').write_text(json.dumps(spec,ensure_ascii=False),'utf8')
    cfg.write_text(json.dumps(audio,ensure_ascii=False,indent=2)+'\n','utf8')
