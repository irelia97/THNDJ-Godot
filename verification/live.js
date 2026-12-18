let rows=[],previous=false,sending=false,activeVersion='',syncing=false;
const base=new Map(data.map(x=>[x.id,{...x}]));
const forClip=id=>rows.filter(x=>x.id===id).reverse();
const published=id=>forClip(id).filter(x=>x.state==='已更新');
function loadClip(x){
 const done=published(x.id),rev=done[previous?1:0],orig=base.get(x.id);
 activeVersion=done[0]?.uid||'';
 Object.assign(x,orig);
 if(rev)Object.assign(x,{frames:rev.frames,hits:rev.hits,prep:rev.prep,move:rev.change,params:'第 '+(done.length-Number(previous))+' 版　·　'+rev.uid});
 v.pause();v.removeAttribute('poster');v.src=rev?'versions/'+rev.uid+'.mp4':'media/'+x.id+'.mp4';
 $('compare').disabled=!done.length;$('compare').classList.toggle('on',previous);
 text('compare',previous?'返回新版':'对比上版');renderJobs()
}
const navHistory=document.createElement('select')
navHistory.style.maxWidth='195px'
navHistory.onchange=()=>{
 const x=data.find(x=>x.id===navHistory.value)
 if(x){$('reset').click();select(x,true)}
 navHistory.selectedIndex=0
}
$('connection').after(navHistory)
function renderJobs(){
 navHistory.replaceChildren(new Option('最近提交　'+rows.length,''))
 for(const r of [...rows].reverse())navHistory.add(new Option(r.state+' · '+r.who+' / '+r.skill,r.id))
 navHistory.hidden=!rows.length

 const all=forClip(current.id),waiting=all.find(r=>r.state!=='已更新')
 $('send').disabled=sending||!!waiting||$('compare').classList.contains('on');
 text('hint',$('compare').classList.contains('on')?'正在看上版，返回新版后可以继续提交。':waiting?(waiting.state==='已提交'?'已保存到本机。请回聊天说“已提交”。':'修改中，完成后将自动播放新版。'):all.length?'已更新，可对比上版或继续提意见。':'每次提交一条，自动附上当前帧。提交后回聊天提醒我。')
 const hist=$('history');hist.replaceChildren()
 for(const r of all){
  const detail=document.createElement('details'),title=document.createElement('summary');
  title.textContent=r.state+'　·　'+r.frame+'f　'+r.note.slice(0,22)
  detail.append(title,document.createTextNode(r.note+(r.change?'\n修改说明　'+r.change:'')))
  const btn=document.createElement('button');btn.textContent='跳到反馈帧';btn.onclick=()=>jump(r.frame)
  detail.append(document.createElement('br'),btn);hist.append(detail)
 }
}
function switchClip(old,at,play){
 previous=old;select(current);previous=false;
 if(old)text('meta','正在查看上版');
 v.currentTime=(Math.min(at,current.frames-1)+.05)/40;
 if(play)v.play().catch(()=>{})
}
$('compare').onclick=()=>switchClip(!$('compare').classList.contains('on'),frame(),!v.paused)
async function sync(){
 if(syncing)return;
 syncing=true;
 try{
  const response=await fetch('/jobs',{cache:'no-store'});if(!response.ok)throw Error();
  const fresh=await response.json()
  text('connection','本机已连接　·　'+fresh.filter(x=>x.state!=='已更新').length+' 条处理中或待处理')
  if(JSON.stringify(rows)!==JSON.stringify(fresh)){
   rows=fresh;
   const latest=published(current.id)[0]
   if(latest && latest.uid!==activeVersion)switchClip(false,0,true)
   else renderJobs()
  }
 }catch{text('connection','本机服务断开，正在重连')}
 finally{syncing=false}
}
$('send').onclick=async()=>{
 const x=current,raw=$('note').value,at=frame();v.pause()
 if(!raw.trim()){text('hint','请先填写本次修改意见。');$('note').focus();return}
 sending=true;$('send').disabled=true;
 try{
  const res=await fetch('/submit',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({id:x.id,note:raw,frame:at})})
  if(!res.ok && res.status!==409)throw Error()
  const r=await res.json()
  if(res.ok&&notes[x.id]?.note===raw){
   notes[x.id]={note:'',state:'需修改'};store();draw()
   if(current===x)$('note').value=''
  }
  rows=rows.filter(z=>z.uid!==r.uid).concat(r);
  sending=false;renderJobs();await sync()
 }catch{sending=false;renderJobs();text('hint','提交失败，草稿已保留。请检查本机服务后重试。')}
}
$('note').addEventListener('keydown',e=>{if(e.ctrlKey&&e.key==='Enter'&&!e.isComposing){e.preventDefault();$('send').click()}})
$('note').placeholder='写下本次想改的地方。Ctrl + Enter 提交，自动附上当前帧。'
stats();draw();select(data.find(x=>x.id===localStorage.lastClip)||data[0]);update();sync();setInterval(sync,1800)
