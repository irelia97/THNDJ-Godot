from pathlib import Path
import json
d=Path(__file__).resolve().parent/'av27'
rows=json.loads((d/'pixels.json').read_text())
assert len(rows)==641
html="""<!doctype html><html lang="zh-CN"><meta charset="utf-8">
<title>黑衣人战斗 · 逐帧对照</title>
<style>
body{max-width:1350px;margin:4vh auto;background:#111821;color:#ebeff6;font:16px/1.6 system-ui;padding:0 3%}
h1{font-size:24px}main{display:flex;gap:16px}section{flex:1}img{width:100%;display:block;margin-top:8px}button,select{font:inherit;background:#273447;border:1px solid #567091;color:inherit;border-radius:5px;padding:4px 12px;margin-right:8px}input{width:100%;accent-color:#9fd4ff}p{color:#acc4da}strong{color:#b0dcff}
</style>
<h1>黑衣人战斗 · 逐帧对照</h1>
<p>同一锚点，640 × 480。每个动画帧取第二次画面刷新。使用左右方向键切换。</p>
<select id="pick"></select><button onclick="show(n-1)">上一帧</button><button onclick="show(n+1)">下一帧</button><button onclick="show(worst)">最大误差</button><strong id="info"></strong>
<main><section>MOD 原工程<img id="a"></section><section>Godot 移植版<img id="b"></section></main>
<input type="range" id="slider" min="0" max="640">
<p id="summary"></p>
<script>
const data=DATA;
let n=0;
const worst=data.reduce((k,v,i)=>v[2]>data[k][2]?i:k,0);
for(const [i,j] of data)if(!j)pick.add(new Option('动画 '+i,i));
function show(x){
 n=Math.min(data.length-1,Math.max(0,x));
 const [i,j,e,m]=data[n];
 pick.value=i;slider.value=n;
 info.textContent='帧 '+j+'　平均通道误差 '+e.toFixed(3)+' / 255　最大通道差 '+m;
 a.src='../../../P0-fresh-test/save/av-'+i+'-'+j+'.png';
 b.src='port-'+i+'-'+j+'.png';
}
pick.onchange=()=>show(data.findIndex(r=>r[0]==pick.value));
slider.oninput=()=>show(+slider.value);
document.onkeydown=e=>{if(['ArrowLeft','ArrowRight'].includes(e.key)){e.preventDefault();show(n+(e.key=='ArrowLeft'?-1:1))}};
summary.textContent='共 641 帧，完全一致 '+data.filter(r=>!r[3]).length+' 帧。平均通道误差 '+(data.reduce((s,r)=>s+r[2],0)/data.length).toFixed(4)+' / 255。此处仅对照动画层，未包含完整战斗场景。';
show(data.findIndex(r=>r[0]==108&&r[1]==115));
</script></html>"""
(d/'index.html').write_text(html.replace('DATA',json.dumps(rows)),encoding='utf8')
