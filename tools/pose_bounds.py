# Extract rectangle metadata only. Source atlases are immutable.
from pathlib import Path
import cv2, json
root=Path(__file__).resolve().parents[1]/'art/battle'
names=[["小蜜蜂","蜂后","蝙蝠","毛玉"],["影牙巨龙","冰霜巨龙","坚甲兽","鲤鱼王"],["史莱姆","蘑菇","小幽灵","暗影之眼"],["香霖子","妖梦","幽幽子","剑道馆弟子1"],["黑衣人1","拟态门徒","拟态魔","魔剑"]]
data={'enemies':{'b'+n+'.png':[i,j] for i,row in enumerate(names) for j,n in enumerate(row)},'bounds':{}}
for name in ['foe'+str(i) for i in range(5)]+['out'+k for k in 'ABCD']+['mokou_combo','mimic2','caps2']:
    image=cv2.imread(str(root/(name+'.png')),-1)
    mask=(image[:,:,3]>80).astype('uint8')
    _,labels,stats,centers=cv2.connectedComponentsWithStats(mask)
    side=2 if name in ['mimic2','caps2'] else 4
    rects=[None]*(side*side)
    for key,(x,y,w,h,area) in enumerate(stats.tolist()):
        if not key or area<4000:continue
        col,row=(centers[key]*side/[mask.shape[1],mask.shape[0]]).astype(int)
        index=row*side+col
        assert rects[index] is None
        rects[index]=[x,y,w,h]
    # Include the detached wisps in the swordswoman's silhouette.
    if name=='foe3':
        for i,left in [(5,323),(6,633),(7,984)]:
            r=rects[i]
            r[2]+=r[0]-left
            r[0]=left
    assert all(rects)
    data['bounds'][name]=rects
(root/'pose_bounds.json').write_text(json.dumps(data,ensure_ascii=False),'utf8')
