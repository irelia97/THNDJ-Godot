from pathlib import Path
import json
out=Path('../outputs/技能动作审阅-0.6.38')
d=json.loads(Path('assets/combat.json').read_text('utf8'))
rows=[]
tones=dict(zip("fire water venom void jade moon sakura steel prism wind frost earth".split(),"烈焰 水流 毒雾 暗影 碧光 月华 樱吹雪 刀光 五色光 旋风 冰霜 岩土".split()))
special={1:'迎空前冲，凤凰火焰铺向敌阵，落回原位。',2:'突入近身距离，连续出拳，连击结束后撤回。',3:'短步压前点燃目标，检查火种落下的时机。',35:'六个起手姿态连续切换，带残影扑向目标，接火拳后撤。',48:'妹红前跃，辉夜从后方升起配合，火光与月光交汇。',37:'蓄力拔刀，贴地突进，挥刀后带残影归位。',38:'握刀下蹲，画面压暗，分身闪至各目标身前。斜斩后归位，横向刀光收尾。',39:'短跃突进，刀弧随出刀方向切换，最后撤回。',40:'原地召出半灵，环绕自身强化。',41:'向前踏步，进入反击架势。此段展示发动动作。',42:'向前腾跃，在月光下挥刀斩向敌阵。',317:'前移后举刀，粉色光点旋入刀尖，回位时向四周迸散。',327:'跃起后下砸，检查落地与震动的时机。'}
for p in Path('verification/reports/cuts38').glob('*/data.json'):
 x=json.loads(p.read_text('utf8'));a,b,n=map(int,x['id'].split('-'))
 s=d['skills' if a<3 else 'enemy_skills'][str(n)]
 who='妹红 × 辉夜' if n==48 else ('特殊机制' if a==4 else {9:'妖梦 · 敌方',12:'幽幽子 · 一阶段',13:'幽幽子 · 二阶段'}.get(b,x['unit']) if a==3 else x['unit'])
 effect=tones[x['type']]
 params=[]
 for i,(start,hold,seq,end,dx,dy) in enumerate(x['plans']):
  route=f'突进至距目标 {abs(dx)} px' if dx<0 else f'前移 {dx} px' if dx else '原地'
  if n==317:route='特殊前移 108 px'
  params.append((['妹红　','辉夜　'][i] if n==48 else '')+route+f'　抬升 {dy} px　姿态编号 {start} → {hold} → [ '+ ' / '.join(map(str,seq))+f' ] → {end}')
 if a==4:move='由黑衣人代演，仅供核对机制特效。'
 else:
  move=special.get({309:37,310:38,311:39}.get(n,n))
  if not move:
   lead='蓄势后带残影突进' if dx<0 else '前移腾起' if dx and dy else '向前踏步' if dx else '原地浮起' if dy else '原地蓄势'
   move=lead+'，'+dict(sakura='挥刀带出樱色斩痕',steel='挥出刀弧',jade='展开碧色光环',moon='月光展开',fire='释放火光',prism='释放五色光弹',water='水流向目标汇聚',wind='旋风卷起',earth='岩土冲击落下',void='暗影扩散',venom='毒雾散开',frost='冰霜凝聚')[x['type']]+'，随后收势。'
 params.append('动画编号　'+str(s.get('animation1_id',0))+' / '+str(s.get('animation2_id',0))+'　·　效果触发 '+str(len(x['hits']))+' 次')
 x.update(name=s['name'].split(chr(92))[0].strip(),side='我方' if a<3 else '敌方' if a==3 else '机制演示',who=who,effect=effect,move=move,desc=s.get('description',''),params='\n'.join(params))
 assert all(0<=t<x['frames'] for t in x['hits']),x
 rows.append(((2.5 if n==48 else a,{9:-3,12:-2,13:-1}.get(b,b),n),x))
data=[x for _,x in sorted(rows)]
assert len(data)==103
page=Path('verification/review38.html').read_text('utf8').replace('__DATA__',json.dumps(data,ensure_ascii=False))
(out/'开始审阅.html').write_text(page,'utf8')
print(len(data),len(set(x['skill'] for x in data)),sum(x['frames'] for x in data)/40)
