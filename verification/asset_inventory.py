"""Produce an evidence-based inventory. Run asset_trace.py first in the full workspace."""
import csv,json,re,hashlib
from pathlib import Path
from collections import Counter,defaultdict
from asset_trace import ROOT, OUT, TESTS
PATTERNS={
 'art/skill_fx/': 'combat_layers.gd',
 'art/ink/': 'game.gd',
 'art/dining/': 'moon_menu.gd / dining.gd',
 'art/battle/phoenix_':'phoenix.gd',
 'art/field/visitor_':'visitors.gd',
 'assets/profile_':'loadout.gd',
 'assets/fx_field_':'hit_audio.gd',
 'assets/front_':'game.gd（前景缓存键）',
 'fx3/':'combat_layers.gd'
}
D=ROOT/'docs/素材盘点'
D.mkdir(exist_ok=True)
def write(name,header,rows):
 with (D/(name+'.csv')).open('w',encoding='utf-8-sig',newline='') as f:
  w=csv.writer(f,lineterminator='\n')
  w.writerow(header)
  w.writerows(rows)
def read(p):return json.loads(p.read_bytes())
def loc(p):return p.relative_to(ROOT).as_posix()
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def count(items):return sum(x[3] for x in items)/1048576
packed=set()
trace=defaultdict(list)
checks=[]
for f in sorted(OUT.glob('*.log')):
 lines=f.read_text('utf8',errors='replace').splitlines()
 hits=set()
 for line in lines:
  if line.startswith('READ|'):hits.add(line[5:])
  if line.startswith('PACK|'):packed.add(line[5:])
 for path in hits:trace[path].append(f.stem)
 errors=[s for s in lines if 'ERROR:' in s or s=='TIMEOUT']
 results=[s for s in lines if not s.startswith(('READ|','PACK|')) and (' OK' in s or s.startswith(('END ','Pack OK','(2560,')))]
 checks.append([f.stem,TESTS.get(f.stem,''),len(hits),len(errors),'; '.join(results[-3:])])
assert len(packed)>1000 and len(trace)>300
write('测试读取',['测试','附加选项','读取路径数','报错数','末段标记'],checks)
index=defaultdict(list)
names=defaultdict(list)
for file in ['hd_ch1/index.json','assets/interlude.json','assets/nao_rooms.json','assets/chapter_two.json']:
 a=read(ROOT/file)
 for key,row in (a if file.startswith('hd') else a['hd']).items():
  path='hd_ch1/'+row[0]
  index[path].append(file)
  names[path].append(key)
  index['assets/'+key].append(file)
refs=defaultdict(set)
for folder in ['scripts','assets','config','art','fx3','shaders','text']:
 for f in (ROOT/folder).rglob('*'):
  if f.suffix not in ('.gd','.json','.tscn','.gdshader') or f.name=='source.json':continue
  s=f.read_text('utf-8-sig')
  if f.name in ('interlude.json','nao_rooms.json','chapter_two.json'):
   a=json.loads(s);a.pop('hd',None);s=json.dumps(a,ensure_ascii=False)
  for key in re.findall(r"""["']([^"'\n]{1,140})["']""",s):
   refs[key.removeprefix('res://')].add(loc(f))
retired=set()
s=(ROOT/'tools/chapter_pack.gd').read_text('utf8').split('const RETIRED={')[1].split('}')[0]
for folder,body in re.findall(r'"res://([^"]+)":\[([^\]]+)\]',s):
 for stem in re.findall('"([^"]+)"',body):retired.add(folder+'/'+stem)
archive={}
for f in sorted((ROOT.parent/'历史归档/素材备份').glob('*/plan.json')):
 for k,v in read(f).items():archive[v[2]]=(f.parent.name,k)
files=[]
for folder in ['art','assets','hd_ch1','dialogue_font','config','shaders','fx3','text']:
 for f in sorted((ROOT/folder).rglob('*')):
  if not f.is_file() or f.name.startswith('.') or f.suffix in ('.uid','.import','.bak'):continue
  path=loc(f)
  suffix=f.suffix.lower()
  key=f.stem
  typ='图像' if suffix in ('.png','.jpg','.webp','.svg') else '音频' if suffix in ('.ogg','.mp3','.wav') else '视频' if suffix=='.ogv' else '特效与着色器' if suffix in ('.gdshader','.gd','.tscn') else '数据与说明'
  h=digest(f)
  evidence=set()
  for tag in (path,f.name,key,str(Path(path).with_suffix('.png').as_posix()) if suffix=='.webp' else path):
   evidence.update(refs.get(tag,set()))
  evidence.discard(path)
  for prefix,script in PATTERNS.items():
   if path.startswith(prefix):evidence.add('拼名候选 '+script)
  if path.endswith('_portraits.webp') and folder=='art':evidence.add('拼名候选 battle_ring.gd')
  if path in ('assets/source.json','assets/lines_zh.json','art/battle/down-prompt.txt'):
   evidence.add('构建资料或说明，打包规则排除')
  if path=='shaders/title_logo.gdshader':retired.add(path.rsplit('.',1)[0])
  group='已读取' if trace[path] else '明确退役' if path.rsplit('.',1)[0] in retired else '原图或回退' if folder=='assets' and typ in ('图像','视频') and index[path] else '高清索引' if path in names else '有引用线索' if evidence else '仅入包' if path in packed else '未检出引用'
  files.append([path,group,typ,f.stat().st_size,'是' if path in packed else '否',' '.join(trace[path]),' '.join(sorted(set(index[path]))),' | '.join(sorted(set(names[path]))),' | '.join(sorted(evidence)[:4]),archive.get(h,[''])[0],h])
header=['工程路径','判定','类型','字节','打包规则纳入','实测读取组','索引来源','逻辑名','静态线索最多4条','匹配归档批次','SHA256']
write('工程素材总表',header,files)
for k,rows in [('实测读取',[x for x in files if x[1]=='已读取']),('退役与未检出',[x for x in files if x[1] in ('明确退役','未检出引用')]),('打包差异',[x for x in files if x[4]=='否' and (x[1]=='已读取' or x[0].startswith('fx3/'))])]:
 write(k,header,rows)
print('total',len(files),count(files),'pack',len(packed))
for key in dict.fromkeys(x[1] for x in files):
 subset=[x for x in files if x[1]==key]
 print(key,len(subset),round(count(subset),2),sum(x[4]=='是' for x in subset))
print('types',Counter(x[2] for x in files),'pack missing',Counter(x[0].split('/')[0] for x in files if x[4]=='否' and x[1]=='已读取'))
print('unknown', [x[0] for x in files if x[1]=='未检出引用'][:15])
paths={x[0] for x in files}
print('trace outside', [k for k,v in trace.items() if v and k not in paths][:20])
print('logs',[(x[0],x[3]) for x in checks if x[3]])
