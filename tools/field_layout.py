# Read source map metadata without changing the MOD or its exported graphics.
from src import db,mapdata,core,json,Path
from passages import table
result={}
for i in sorted(core):
 m=mapdata(i)
 tileset=db('Tilesets')[m['tileset_id']]
 a=table(m['data'])
 n=m['width']*m['height']
 result[str(i)]={'set':tileset['tileset_name'],'auto':tileset['autotile_names'],'layers':[list(a[k::n]) for k in range(n)]}
Path('art/field/layout.json').write_text(json.dumps(result,ensure_ascii=False,separators=(',',':')),'utf8')
