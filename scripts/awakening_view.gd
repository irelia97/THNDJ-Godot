extends RefCounted
const MINT=Color("87ebcd")
const MUTED=Color("879cb0")
const CORAL=Color("ff9d9c")
const COLORS=[Color("ffae83"),Color("9cd2ff"),Color("98e4c6")]
const OPTIONS=["全部确定","撤销一次","全部放弃"]

func draw(a,h):
 var g=h.g
 var ui=h.moon
 a.areas.clear()
 var help="←→ 选择角色    Enter 进入潜能树    Esc 返回"
 if g.mode=="systems":help+="    Tab 援护"
 if a.page==a.ROSTER:
  ui.title("潜能觉醒","选择角色",help,0)
  if a.heroes.is_empty():ui.fit("暂无可觉醒的角色",500,340,340)
  for i in a.heroes.size():card(a,h,i)
  if a.warning!="":ui.fit(a.warning,80,634,1100,16,CORAL)
  return
 help="方向键 移动    Q/R 切换系别    Enter 查看说明    Esc "+("处理方案" if a.scheme.size() else "选择角色")
 if a.page==a.HELP:help="Enter 投入 1 点    方向键 关闭说明    Esc 关闭说明"
 if a.page==a.CONFIRM:help="↑↓ 选择    Enter 确定    Esc 继续分配"
 var name=g.texts.unit(g.combat.stats(a.actor))
 ui.title("潜能觉醒",name+"      本次投入  %d       剩余潜能点  %d"%[a.scheme.size(),a.points(g)],help,0)
 var ranks=a.ranks(g)
 for j in a.branches.size():tree(a,h,j,ranks)
 details(a,h,ranks)
 if a.page==a.CONFIRM:
  h.box(0,0,1280,641,Color("030814bc"))
  ui.plate(394,196,492,313,true)
  h.draw_string(h.serif,Vector2(394,247),"确认潜能方案",1,492,28,h.GOLD)
  h.draw_string(h.font,Vector2(394,285),name+"    ·    本次消耗 %d 点"%a.scheme.size(),1,492,18,h.PAPER)
  for j in 3:
   var y=307+j*58
   ui.row(431,y,418,OPTIONS[j],j==a.choice,"","",50)
   a.areas[Rect2(431,y,418,50)]=[a.page,j]

func card(a,h,i):
 var g=h.g
 var ui=h.moon
 var slot=a.heroes[i]
 var unit=g.combat.stats(slot)
 var key=str(int(unit.id))
 var owner=(int(unit.id)-1)%2
 var x=640-296*a.heroes.size()+i*592+10
 var active=a.actor==slot
 var color=h.GOLD if active else h.DIM
 ui.plate(x,114,572,494,active)
 a.areas[Rect2(x,114,572,494)]=[a.page,slot]
 var art=ui.growth_portrait(owner)
 h.skin.glow(x+146,316,179,Color("597d9c86"))
 h.skin.moon(x+155,246,104)
 h.skin.drift(x+20,150,245,389,21)
 var scale_factor=minf(276./art.get_width(),423./art.get_height())
 var size=art.get_size()*scale_factor
 h.draw_texture_rect(art,Rect2(Vector2(x+146-size.x/2.,550-size.y),size),false,Color.WHITE if active else Color("b5bfd0"))
 for k in 60:h.box(x+6,490+k,280,1,Color("162c40" if active else "0e1c30",k/60.))
 ui.fit(g.texts.unit(unit),x+292,189,265,30,color)
 h.txt(x+294,224,"Lv. %d"%unit.level,19,h.DIM)
 h.rule(x+294,248,242)
 var ranks=g.combat.state.get("talents",{}).get(key,{})
 var j=0
 for name in g.lessons.db.trees:
  if g.lessons.db.trees[name]!=owner+1:continue
  var spent=0
  var first=-1
  for n in g.sys.db.talents.size():
   var t=g.sys.db.talents[n]
   if t[0]!=name:continue
   if first<0:first=n
   spent+=ranks.get(t[1],0)
  var y=298+j*61
  h.art("talent_%d.png"%first,x+294,y-28,37,37)
  ui.fit(name,x+347,y,114,20,COLORS[j])
  h.draw_string(h.font,Vector2(x+448,y),"%d 点"%spent,2,87,18,h.PAPER)
  j+=1
 h.rule(x+294,460,242)
 h.txt(x+294,505,"剩余潜能点",19,h.DIM)
 h.draw_string(h.font,Vector2(x+457,507),str(int(g.combat.state.get("tp",{}).get(key,0))),2,78,30,color)
 if active:h.skin.ribbon(x+28,540,516,49,h.skin.red,true)
 h.draw_string(h.font,Vector2(x,573),"进入潜能树" if active else "选择角色",1,572,20,h.PAPER if active else MUTED)

func tree(a,h,j,ranks):
 var ui=h.moon
 var g=h.g
 var x=51+264*j
 var active=j==a.branch
 var data=g.sys.db.talents
 var tint=COLORS[j]
 ui.plate(x,112,254,498,active)
 if active:h.skin.ribbon(x+9,124,236,44,h.skin.red,true)
 h.draw_string(h.serif,Vector2(x,155),a.branches[j],1,254,24,h.PAPER if active else tint)
 h.draw_string(h.font,Vector2(x,191),"已投入  %d 点"%a.spent(g,j,ranks),1,254,16,h.GOLD if active else h.DIM)
 a.areas[Rect2(x,112,254,86)]=[a.page,j,a.cursors[j]]
 var positions={}
 var nodes={}
 for tier in range(1,6):
  var list=a.layer(g,j,tier)
  var y=237+80*(tier-1)
  h.draw_line(Vector2(x+17,y),Vector2(x+237,y),Color(tint,.09),1)
  for c in list.size():
   var n=list[c]
   var p=Vector2(x+127+(c-(list.size()-1)*.5)*minf(73.,239./list.size()),y)
   positions[data[n][1]]=p
   nodes[n]=p
 for name in positions:
  for parent in g.kit.rules.prereq[name]:
   if not positions.has(parent):continue
   var ink=tint if ranks.get(parent,0)>=g.kit.rules.prereq[name][parent] else Color("486077")
   h.draw_line(positions[parent],positions[name],ink,2,true)
 for n in nodes:
  var p=nodes[n]
  var t=data[n]
  var count=ranks.get(t[1],0)
  var focused=n==a.selected()
  var locked=a.locked(g,n,ranks,1)!="" and not count
  var color=h.GOLD if focused else (MINT if count else (MUTED if locked else tint))
  if focused:
   h.skin.glow(p.x,p.y,41,h.GOLD)
   h.jewel(p.x,p.y-27,4,h.GOLD)
  h.draw_rect(Rect2(p-Vector2(21,21),Vector2(42,42)),Color("0c1728"))
  h.art("talent_%d.png"%n,p.x-18,p.y-18,36,36,.58 if locked else 1.,locked)
  h.draw_rect(Rect2(p-Vector2(21,21),Vector2(42,42)),color,false,2.5 if focused else 1)
  h.box(p.x-21,p.y+21,42,19,Color("101e30"))
  h.draw_string(h.font,p+Vector2(-22,36),"%d/%d"%[count,t[3]],1,44,15,color)
  if n in a.scheme:h.jewel(p.x+18,p.y-18,5,MINT)
  a.areas[Rect2(p-Vector2(23,25),Vector2(46,66))]=[a.page,j,a.rows[j].find(n)]

func details(a,h,ranks):
 var g=h.g
 var ui=h.moon
 var n=a.selected()
 var t=g.sys.db.talents[n]
 var rank=ranks.get(t[1],0)
 var reason=a.locked(g,n,ranks,a.points(g))
 var inspect=a.page==a.HELP
 ui.plate(849,112,380,498,inspect)
 h.art("talent_%d.png"%n,874,140,60,60)
 ui.fit(g.texts.text("talent/%d/name"%n,t[1]),950,164,255,24,h.GOLD)
 ui.fit("%s   ·   第 %d 层"%[t[0],t[2]],951,195,250,16,h.DIM)
 h.rule(874,220,330)
 ui.fit("等级    %d / %d"%[rank,t[3]],874,255,165,19)
 if n in a.scheme:ui.fit("本次  +%d"%a.scheme.count(n),1063,255,136,17,MINT)
 var desc=g.texts.text("talent/%d/description"%n,t[4])
 var flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
 var size=18
 while size>12 and h.font.get_multiline_string_size(desc,0,330,size,-1,flags).y>190:size-=1
 h.draw_multiline_string(h.font,Vector2(874,292),desc,0,330,size,-1,h.PAPER,flags)
 # Show the source's per-rank values separately when there is room.
 if inspect and desc.count("【")==1 and h.font.get_multiline_string_size(desc,0,330,size,-1,flags).y<=110:
  var values=desc.get_slice("【",1).get_slice("】",0).split("；")
  if values.size()==int(t[3]) and values.size()>1 and values.size()<=3:
   for i in values.size():
    var w=330./values.size()
    var x=874+i*w
    var color=MINT if i<rank else (h.GOLD if i==rank else h.DIM)
    h.box(x,400,w-5,59,Color(color,.11))
    h.draw_string(h.font,Vector2(x,422),"等级 %d"%(i+1),1,w-5,14,color)
    h.draw_string(h.font,Vector2(x,448),values[i],1,w-5,18,color)
 h.rule(874,477,330)
 var req=g.lessons.db.levels[t[0]][int(t[2])-1]
 ui.fit("本系投入   %d / %d"%[a.spent(g,a.branch,ranks),req] if req else "基础潜能",874,506,328,16,h.DIM)
 var conditions=[]
 for name in g.kit.rules.prereq[t[1]]:
  conditions.append("%s %d/%d"%[name,ranks.get(name,0),g.kit.rules.prereq[t[1]][name]])
 ui.fit("    ".join(conditions) if conditions.size() else "无前置潜能",874,532,330,16,h.DIM)
 var status=reason if reason else ("投入 1 点" if inspect else "查看说明")
 if a.warning!="":status=a.warning
 h.skin.ribbon(868,548,342,45,h.skin.red if inspect else Color("24465a"),inspect)
 h.draw_string(h.font,Vector2(868,578),status,1,342,17,CORAL if a.warning else h.PAPER)
 a.areas[Rect2(868,548,342,45)]=[a.page,a.branch,a.cursors[a.branch]]

