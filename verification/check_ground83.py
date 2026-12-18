"""Run after tests/audit83.gd. Compare material masks, passage flags and rendered support under feet."""
from pathlib import Path
import json, csv
from PIL import Image
import numpy as np

base=Path(__file__).resolve().parents[1]
reports=base/'verification/reports'
def load(path):
    return json.loads(path.read_bytes())
maps=load(base/'assets/game.json')['maps']
layouts=load(base/'art/field/layout.json')
data=load(reports/'ground83.json')
prior=load(reports/'before83/ground83.json')
assert set(data)==set(maps)-{'9'}
summary=[]
for key in sorted(data,key=int):
    m=maps[key]
    rows=data[key]
    w,h=m['w'],m['h']
    assert len(rows)==w*h==len(prior[key])
    layers=layouts[key]['layers']
    im=np.asarray(Image.open(reports/f'ground83-{key}.png').convert('RGB'))
    tiles=im.reshape(h,16,w,16,3).transpose(0,2,1,3,4).reshape(-1,16,16,3)
    zone=set(m['zone'])
    checked=changed=support=ladder=0
    for k,(kind,mask,rim) in enumerate(rows):
        old=prior[key][k]
        assert old[1:]==[mask,rim], (key,k,'navigation changed')
        if old[0]!=kind:
            assert mask!=15
            changed+=1
        if mask==15 or rim or k not in zone:continue
        checked+=1
        patch=tiles[k,6:13,5:11]
        dark=(patch.max(2)<36).mean()>.10 or patch.std()<2
        if dark:
            if key=='29' and 397 in layers[k]:ladder+=1
            elif key=='29' and 502 in layers[k]:pass # pottery
            else:raise AssertionError((key,k%w,k//w,layers[k],kind))
        if kind!=old[0]:support+=1
        assert kind not in [29,42,63], (key,k,kind)
    summary.append([key,m['name'],len(rows),checked,changed,support,ladder])
with (reports/'ground83.csv').open('w',encoding='utf-8-sig',newline='') as file:
    out=csv.writer(file)
    out.writerow(['地图','名称','总格数','区域内非封闭格','材质变更','区域内非封闭格变更','悬梯深色背景'])
    out.writerows(summary)
print('maps',len(summary),'changed maps',sum(bool(r[4]) for r in summary),'totals',np.array([r[2:] for r in summary]).sum(0))
