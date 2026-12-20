"""Preserve the three MOD layers and the exact seams of the four-tile murals."""
from src import root, mapdata, json
from passages import table

def sample(a,b,c):
    t=c or b or a
    if 696<=t<=719:
        return [5+(t-696)%8//4,(t-696)%4,(t-696)//8]
    if 672<=t<=674 or 680<=t<=682 or 688<=t<=690:
        return [4,0,(t-672)//8]
    if 776<=t<=778 or 784<=t<=786 or 792<=t<=794:
        return [7,0,(t-776)//8]
    if t==144:return [2,0,0]
    if 144<t<192:return [8,0,0]
    if t==385:t=a
    if t in (384,404):return [1,int(b==385),0]
    if t in (392,393,394,400,401,402,408,409,410):return [9,0,0]
    if t in (832,240):return [3,int(b==385),0]
    if 336<=t<384:return [10,0,0]
    return [0,0,0]

fields={}
for i in [*range(53,67),72]:
    m=mapdata(i)
    data=table(m['data'])
    n=m['width']*m['height']
    fields[i]=[channel for k in range(n) for channel in sample(*data[k::n])]
    assert len(fields[i])==3*n
(root/'art/field/ruins.json').write_text(json.dumps(fields,separators=(',',':')),encoding='utf8')

