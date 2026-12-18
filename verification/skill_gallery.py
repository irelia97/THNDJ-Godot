from pathlib import Path
import html,json,re
from PIL import Image
folder=Path('verification/reports/skills')
data=json.loads(Path('assets/combat.json').read_bytes())
cards=[]
for side,table,label in [('party','skills','我方'),('enemy','enemy_skills','敌方')]:
 for k,row in sorted(data[table].items(),key=lambda pair:int(pair[0])):
  src=side+k+'.jpg'
  with Image.open(folder/src) as im:
   assert im.size==(1920,1080),(src,im.size)
   im.verify()
  name=html.escape(row['name'].split(chr(92))[0].strip())
  cards.append(f'<a href="{src}" data-side="{side}"><img loading="lazy" src="{src}" alt="{name}"><strong>{name}</strong><span>{label} · {k}　动画 {row["animation1_id"]} / {row["animation2_id"]}</span></a>')
(folder/'index.html').write_text('''<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>第一章 · 战斗演出检查</title>
<style>body{color:#ece5d5;background:#121421;max-width:1560px;margin:auto;padding:32px;font:16px/1.6 "Microsoft YaHei",sans-serif}h1{margin:0}main{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,330px),1fr));gap:22px}nav{position:sticky;top:0;padding:15px 0;background:#121421;z-index:1}button,input{background:#272a40;color:#f5dfac;border:1px solid #63678a;border-radius:6px;padding:10px;margin:3px}button{cursor:pointer}button.active{background:#f5dfac;color:#222}a{text-decoration:none;color:inherit;background:#212439;border-radius:10px;overflow:hidden}img{display:block;width:100%;aspect-ratio:16/9}span,strong{display:block;padding:6px 15px}span,p{color:#b7bcd1}span{font-size:14px;padding-top:0;padding-bottom:15px}</style>
<h1>第一章 · 战斗演出检查</h1><p>0.6.4 独立包实机抽帧　·　点击查看 1920 × 1080 原图。测试统一使用试剑场地，部分招式由脚本强制触发，截图取动画时长约 55% 的位置。</p>
<nav><button class=active data-k="">全部 82</button><button data-k=party>我方 31</button><button data-k=enemy>敌方 51</button><input placeholder="按名称或编号查找"><output></output></nav><main>'''+''.join(cards)+'''</main><script>
const input=document.querySelector('input'),buttons=[...document.querySelectorAll('button')];
function filter(){let n=0;for(const a of document.querySelectorAll('a')){a.hidden=!a.dataset.side.startsWith(document.querySelector('.active').dataset.k)||!a.textContent.includes(input.value.trim());if(!a.hidden)n++}document.querySelector('output').value='　'+n+' 项'}
for(const b of buttons)b.onclick=()=>{buttons.forEach(x=>x.classList.toggle('active',x===b));filter()};input.oninput=filter;filter()</script>''','utf8')
print(len(cards),'screens verified')
