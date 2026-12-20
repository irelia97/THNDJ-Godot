"""Append optional return visits to the built chapter without renumbering old pages."""
from src import db, root, read, mapdata, research, json, re
from runtime_images import make

keys="010/19/1 004/9/4 017/2/3 019/6/3 019/7/4 019/8/3 019/9/4 020/5/1 020/5/2 022/2/4 022/2/5 020/5/3 020/5/4 020/5/5 037/24/1 043/12/1".split()
def append_visits(data):
    assets=root/'assets'
    name='cM娘.png'
    path=assets/name
    path.write_bytes(read('graphics/characters/m娘.png'))
    data['hd'][name]=make(path)[1]
    data['images']['M娘']=name
    for mid,num,file in [(10,19,name),(43,12,name),(22,2,'c妖梦.png')]:
        e=mapdata(mid)['events'][str(num)]
        group=data['extra_npcs'].setdefault(str(mid),data['extra_npcs'].pop(mid,[]))
        row=[e['x'],e['y'],file,f'{mid:03}/{num}/1']
        if row not in group:group.append(row)
    for key in keys:
        mid,num,j=map(int,key.split('/'))
        e=mapdata(mid)['events'][str(num)]
        page=e['pages'][j-1]
        x,y=e['x'],e['y']
        seq,frames,origins=[],{},{}
        speaker=face=''
        for n,o in enumerate(page['list']):
            code,v=o['code'],o['parameters']
            if code==355 and v[0].startswith('chat('):
                f=v[0].split('"')[1]
                face='' if f=='nil' else 'h'+f+'.png'
                speaker=v[0].split('(')[1].split(',')[0]
            elif code==101:
                who,sep,line=v[0].partition('：')
                frames[len(seq)]=[speaker,{}]
                seq.append(['say',[who if sep else '',line if sep else who,face],[]])
            elif code==401:seq[-1][1][1]+=v[0]
            elif code in (111,411,412):seq.append([code,v,o['indent']])
            elif code in (121,122,123,126,355,209):
                if code==126:data['loot'][f'126/{v[0]}']=db('Items')[v[0]]['name']
                if code==209:
                    assert v[0] in (0,num)
                    g=page['graphic']
                    origins[str(num)]=[x,y,'c'+g['character_name']+'.png',g['direction'],g['pattern'],g['opacity'],page['move_speed'],page['through'],page['direction_fix']]
                    v=[num,[[a['code'],a['parameters']] for a in v[1]['list']],True]
                seq.append([code,v,n])
            else:assert code in (0,117,104,207,106,509,210), (key,code)
        data['places'][key]=[mid,x,y,page['trigger']]
        r=[mid,db('MapInfos')[str(mid)]['name'],x,y,seq,key,{},{}]
        track=[{},frames,origins]
        if key in [a[5] for a in data['routes']]:
            idx=next(i for i,a in enumerate(data['routes']) if a[5]==key)
            data['routes'][idx],data['tracks'][idx]=r,track
        else:
            data['routes'].append(r)
            data['tracks'].append(track)
    script=(research/'脚本文本/146.txt').read_text('utf8')
    part=script.split('@tasks_info[17] =')[0].split('@tasks_info[16] =')[-1]
    pairs=zip(re.findall('名称 = "([^"]+)"',part)[::-1],re.findall('简介 = "([^"]+)"',part)[::-1])
    data['tasks']['17']=[[re.sub(r'\\+c\[\d+\]','',x) for x in pair] for pair in pairs]+[['61',2]]
    assert len(data['tasks']['17'])==3
if __name__=='__main__':
    file=root/'assets/chapter_two.json'
    data=json.loads(file.read_bytes())
    append_visits(data)
    file.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf8')
