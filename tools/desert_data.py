"""MOD 8.13fix Map036 encounters and the first merchant fight on Map037."""
from src import db, json, paths, read
from combat_data import export_combat


def build(assets, include, desert, land):
    old=json.loads((assets/'combat.json').read_bytes())
    delta={}
    def put(name,content):
        if name=='combat.json':
            combat=json.loads(content)
            for key in ('groups','enemy_skills','fx','flashes','hues'):
                delta[key]={i:v for i,v in combat[key].items() if i not in old[key]}
            return name
        path=assets/name
        if not path.exists():path.write_bytes(content)
        return name

    def pic(folder,name):
        if not name:return ''
        for ext in ('.png','.jpg'):
            if ('graphics/'+folder+'/'+name+ext).lower() in paths:
                key=folder[0]+name+ext
                include(key,folder)
                return key
        raise FileNotFoundError((folder,name))

    export_combat([[None]*4+[[['fight',None,None,i] for i in range(29,35)]]],put,pic)
    fights={}
    for tid in range(29,35):
        lead=delta['groups'][str(tid)][0]
        fights[tid]=['fight',lead['name'],lead['img'],tid,pic('battlebacks','沙漠')]
    put('ch2-battle.mp3',read('audio/bgm/第2章战斗.mp3'))
    mobs=[]
    for key,e in desert['events'].items():
        page=e['pages'][0]
        commands=page['list']
        if page['condition']['variable_value']!=25:continue
        file=pic('characters',page['graphic']['character_name'])
        name=f'036/{key}/1'
        if commands[0]['code']==301:
            t,escape,lose=commands[0]['parameters']
            assert escape and not lose and commands[2]['code']==116
            retreat=commands[5]['parameters'][1]['list']
            assert [v['code'] for v in retreat]==[13,13,0]
            mobs.append(dict(key='Map'+name,x=e['x'],y=e['y'],img=file,fight=fights[t],minimum=25,
                             can_escape=True,trigger=page['trigger'],motion=page['move_type'],
                             frequency=page['move_frequency'],erase=True,local=[],score=0,retreat=2))
        elif commands[0]['code'] in (125,126):
            assert commands[1]['code']==123 and commands[1]['parameters']==['A',0]
            v=commands[0]['parameters']
            loot=[125,0,'',v[2]] if commands[0]['code']==125 else [126,v[0],db('Items')[v[0]]['name'],v[3]]
            land['chests'].append([e['x'],e['y'],file,name,[loot],page['graphic']['pattern']])
    assert len(mobs)==22 and len(land['chests'])==6
    return delta,mobs,fights[34]
