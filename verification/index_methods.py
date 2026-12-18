"""Index Ruby syntax in MOD load order without executing game scripts."""
import csv,json,sys,subprocess,zlib,hashlib
from pathlib import Path
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here.parent/"tools"))
from src import scripts,paths,read
output=here/'source-map'
output.mkdir(exist_ok=True)
sources=[(f'{i:03}',name.decode(),zlib.decompress(b)) for i,(_,name,b) in enumerate(scripts)]
for name in sorted(k for k in paths if k.endswith('.ruby')):
    raw=read(name)
    try:raw.decode('utf8')
    except UnicodeDecodeError:raw=raw.decode('gb18030').encode()
    sources.append(('ext',name,raw))
def syntax(key,src):
    # Ruby 1.8 syntax, normalized on a parser-only copy preserving line numbers.
    import re
    if key=="016":src=re.sub(rb"(when +[0-9]+) *:",rb"\1 then ",src)
    if key=="099":src=src.replace(b"self.damage_effect (",b"self.damage_effect(")
    if key=="154":src=src.replace(b"self.contents.fill_rect (",b"self.contents.fill_rect(")
    return src.hex()
def parse(batch):
    code=(here/'index_methods.rb').read_text()+'\nJSON.generate(['+','.join("index_source('"+syntax(key,src)+"')" for key,_,src in batch)+'])'
    return json.loads(subprocess.check_output(['node','--no-warnings','verification/reference.cjs','--stdout'],input=code.encode()))
def writer(name,head):
    w=csv.writer((output/name).open('w',newline='',encoding='utf-8-sig'))
    w.writerow(head)
    return w
summary=writer('sources.csv',['序号','脚本','SHA256','行数','解析错误'])
methods=writer('methods.csv',['序号','脚本','行','类或模块','类型','名称','原名'])
calls=writer('calls.csv',['序号','脚本','行','类或模块','所在方法','调用名'])
errors=0
for start in range(0,len(sources),64):
    batch=sources[start:start+64]
    for (key,name,raw),(issues,rows) in zip(batch,parse(batch),strict=True):
        summary.writerow([key,name,hashlib.sha256(raw).hexdigest(),len(raw.splitlines()),issues])
        if issues:
            print(key,name,issues[:1])
            errors+=1
        for line,owner,kind,method,target in rows:
            if kind=='call':calls.writerow([key,name,line,owner,method,target])
            else:methods.writerow([key,name,line,owner,kind,method,target])
print(len(sources),'sources, parse issues:',errors)
if errors:raise SystemExit(1)
