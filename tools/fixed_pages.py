from pathlib import Path
import json
from src import mapdata, root

assets=root/'assets'
def data(file):
    return json.loads((assets/(file+'.json')).read_bytes())

pages=set(data('game')['book'])|set(data('chapter_two')['places'])|set(data('interlude')['locals37'])|set(data('nao_rooms')['book'])
fixed=[]
for key in sorted(pages):
    if key.count('/')!=2 or not all(part.isdigit() for part in key.split('/')):continue
    mid,event,page=map(int,key.split('/'))
    if mid<=0:continue
    rows=mapdata(mid)['events'].get(str(event),{}).get('pages',[])
    if 1<=page<=len(rows) and rows[page-1]['direction_fix']:fixed.append(key)
(assets/'fixed_pages.json').write_text(json.dumps(fixed,separators=(',',':')),'utf8')
