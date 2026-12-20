extends RefCounted
var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://art/battle/effects.json"))

func visible_keys(a,db):
 var keys=[]
 for k in a.effects:
  var opt=db.states[k].options
  if not ("h" in opt or "v" in opt or "n" in opt):keys.append(k)
 return keys

func stroke(h,p,coords,c,w=1.6):
 var pts=PackedVector2Array()
 for i in range(0,coords.size(),2):pts.append(p+Vector2(coords[i],coords[i+1]))
 h.draw_polyline(pts,c,w,true)

func row(h,keys,p,limit,unit,db,font):
 for i in mini(keys.size(),limit):
  var q=p+Vector2(i*23,0)
  if i==limit-1 and keys.size()>limit:
   for j in [-1,0,1]:h.draw_circle(q+Vector2(j*5,0),1.7,Color("98724e"))
   break
  var key=keys[i]
  draw(h,q,catalog.get(str(key),["gem",0]))
  var value=int(unit.effects[key])
  var opt=db.states[key].options
  if value<=0 or "a" in opt or "s" in opt or "d" in opt:continue
  var text=str(value)
  var size=11 if value<10 else 9
  var at=q+Vector2(-11,11)
  h.draw_string_outline(font,at,text,0,-1,size,4,Color("19122d"))
  h.draw_string(font,at,text,0,-1,size,Color("fff4bd"))

func shape(h,p,coords,c):
 var pts=PackedVector2Array()
 for i in range(0,coords.size(),2):pts.append(p+Vector2(coords[i],coords[i+1]))
 h.draw_colored_polygon(pts,c)

func draw(h,p,spec):
 var dir=int(spec[1])
 var bg=Color("124846") if dir>0 else Color("722032") if dir<0 else Color("293656")
 var rim=Color("52e2be") if dir>0 else Color("ff8d75") if dir<0 else Color("e6c68b")
 var c=Color("fff6d7")
 if spec[0]=="poison":
  bg=Color("351047")
  rim=Color("dc9bff")
 if dir>0:
  match spec[0]:
   "fist":
    bg=Color("932b20")
    rim=Color("ffb250")
   "staff":
    bg=Color("512382")
    rim=Color("e3a4ff")
   "boots":
    bg=Color("005563")
    rim=Color("68fff1")
 h.draw_circle(p,10.4,bg)
 h.draw_arc(p,10.,0,TAU,32,rim,1.25,true)
 match spec[0]:
  "fist":
   shape(h,p,[-6,-1,5,-1,5,2,2,5,-4,5,-6,2],c)
   for j in 4:
    var tip=[-5,-7,-6,-4][j]
    stroke(h,p,[-5+j*3,tip,-5+j*3,-1],c,2.4)
   stroke(h,p,[-7,-1,0,0,0,2],bg,1.2)
   stroke(h,p,[-7,0,-2,1],c,2.4)
   stroke(h,p,[-4,6,2,6],rim,1.7)
  "poison":
   shape(h,p,[-2,-6,2,-6,2,-3,6,0,6,4,3,7,-3,7,-6,4,-6,0,-2,-3],Color("fae6ff"))
   shape(h,p,[-5,1,-2,2,2,0,5,1,5,4,2,6,-2,6,-5,4],Color("a52add"))
   stroke(h,p,[-3.5,-6,3.5,-6],Color("eba6ff"),1.6)
   stroke(h,p,[-2,-8,2,-8],Color("f7bf7c"),2)
   h.draw_circle(p+Vector2(-2,3),1,Color.WHITE)
   h.draw_circle(p+Vector2(1,4),.7,Color("ffadff"))
  "staff":
   var brass=Color("ffcd64")
   stroke(h,p,[-4,7,1,-2],brass,2.3)
   h.draw_circle(p+Vector2(-4,7),1.35,c)
   var head=p+Vector2(2,-4)
   h.draw_arc(head,4.,-.48,3.85,22,brass,1.65,true)
   h.draw_circle(head,2.35,Color("ff8af6"))
   h.draw_circle(head+Vector2(-.55,-.65),1.15,Color.WHITE)
   stroke(h,p,[-2,0,2,2],c,1.4)
   h.skin.star(p.x-5,p.y-3,2.2,c)
  "boots":
   for offset in [Vector2(2,-3),Vector2(-3,3)]:
    var shoe=p+offset
    shape(h,shoe,[-2,-2,2,-2,2,0,5,1,5,3,-2,3],Color("ffbc52"))
    stroke(h,shoe,[-2,3,5,3],c,1.3)
    shape(h,shoe,[-1,1,-4,0,-6,-2,-3,-1,-5,-4,0,-2],Color("d6ffff"))
    stroke(h,shoe,[-2,-2,2,-2],c,1.2)
  "sword":
   stroke(h,p,[-5,5,4,-4],c,2.6)
   stroke(h,p,[-6,0,0,6],c)
   stroke(h,p,[1,-4,6,-6,4,-1],c)
  "shield","ward":
   stroke(h,p,[0,-6,6,-4,5,2,0,7,-5,2,-6,-4,0,-6],c)
   if spec[0]=="ward":h.skin.star(p.x,p.y,3,c)
   else:stroke(h,p,[0,-5,0,5],c)
  "skull":
   h.draw_circle(p+Vector2.UP,5.9,c)
   stroke(h,p,[-3,5,3,5],c,3)
   for j in [-1,1]:h.draw_circle(p+Vector2(j*2.5,-1),1.65,bg)
  "eye","blind":
   stroke(h,p,[-7,0,-3,-4,2,-4,7,0,3,4,-2,4,-7,0],c)
   h.draw_circle(p,2,c)
   if spec[0]=="blind":stroke(h,p,[-6,6,6,-6],rim,2)
  "mute":
   stroke(h,p,[-6,-2,-3,-2,1,-6,1,6,-3,2,-6,2,-6,-2],c)
   for j in [-1,1]:stroke(h,p,[3,j*2,7,-j*2],rim)
  "moon":
   h.draw_circle(p,6,c)
   h.draw_circle(p+Vector2(3,-2),5,bg)
  "bolt":
   stroke(h,p,[3,-7,-4,1,3,0,-3,7],c,2.4)
  "ice":
   for j in 3:
    var v=Vector2.from_angle(j*PI/3)*7
    h.draw_line(p-v,p+v,c,2,true)
  "cross":
   for j in 2:
    var v=Vector2.from_angle(j*PI/2)*6
    h.draw_line(p-v,p+v,c,3.6,true)
  "counter":
   stroke(h,p,[-5,-1,2,-1,5,2,4,5,-1,6],c,2)
   stroke(h,p,[-1,-6,-6,-1,-1,3],c,2)
  "fire","drop":
   h.draw_circle(p+Vector2(0,2),5,c)
   h.draw_colored_polygon(PackedVector2Array([p+Vector2(-5,1),p+Vector2(1,-7),p+Vector2(5,1)]),c)
   if spec[0]=="fire":h.draw_circle(p+Vector2(0,4),2.6,Color("f07133"))
  "stars":
   for j in [-1,1]:h.skin.star(p.x+3*j,p.y+2*j,4,c)
  "clock":
   h.draw_arc(p,6,0,TAU,24,c,1.5,true)
   stroke(h,p,[0,-4,0,0,3,2],c)
  "gem":
   stroke(h,p,[0,-7,5,0,0,7,-5,0,0,-7],c)
   h.draw_circle(p,1.6,rim)
  _:
   h.skin.star(p.x,p.y,7,c)
 if dir!=0:
  var q=p+Vector2(7,5)
  h.draw_circle(q,5,bg)
  stroke(h,q,[-3,0,0,-3*dir,3,0],rim,2)
  stroke(h,q,[0,-2*dir,0,3*dir],rim,2)

func describe(b,key,value):
 var state=b.db.states[key]
 var lines=[]
 var names={"maxhp":"体力上限","maxsp":"灵力上限","atk":"攻击","pdef":"物防","mdef":"魔防","str":"力量","dex":"灵巧","agi":"速度","int":"魔力","hit":"命中"}
 var modifiers=[]
 for stat in names:
  var delta=state[stat+"_rate"]-100
  if delta==0:continue
  if "b" in state.options and value>=0 and stat!="pdef":delta*=value+1
  modifiers.append(names[stat]+("提高" if delta>0 else "降低")+"%d%%"%abs(delta))
 if state.eva:modifiers.append("回避 %+d"%state.eva)
 for i in range(0,modifiers.size(),2):lines.append("　".join(modifiers.slice(i,i+2)))
 if state.restriction:lines.append(["","无法使用魔法类符卡","强制普通攻击敌人","强制攻击己方","无法行动"][int(state.restriction)])
 if state.slip_damage:lines.append("行动结束时损失约 5% 体力上限")
 if state.cant_evade:lines.append("无法回避攻击")
 if state.cant_get_exp:lines.append("无法获得经验")
 if state.guard_element_set:
  var elements=[]
  for id in state.guard_element_set:
   if id>0 and id<=8:elements.append(b.g.kit.rules.elements[id])
  if elements:lines.append("、".join(elements)+"属性伤害减半")
 if b.db.critical.has(key):
  var bonus=b.db.critical[key]
  if bonus[0]:lines.append("暴击率 %+d%%"%bonus[0])
  if bonus[1]:lines.append("暴击伤害加成 %+.2f倍"%bonus[1])
 if b.db.received.has(key):lines.append("受到暴击的概率 %+d%%"%b.db.received[key])
 match key:
  "19":lines.append("与链接的同伴分担伤害")
  "21":lines.append("暴击率变为 100%")
  "22":lines.append("火属性伤害倍率变为 200%")
  "23":lines.append("吸收水属性伤害")
  "28":lines.append("攻击必定命中")
  "36":lines.append("吸收土属性伤害")
  "90","91":lines.append("暴击率 +%d%%"%(value*(2 if key=="91" else 1)))
  "161":lines.append("反射魔法攻击")
  "351":lines.append("反射物理攻击")
  "173":lines.append("命中、暴击率 +%d%%"%value)
  "230":lines.append("暴击伤害加成 +%.1f倍"%(value*.1))
 if state.shock_release_prob:lines.append("受击时有 %d%% 概率解除"%state.shock_release_prob)
 if lines.is_empty():lines.append("战斗结束时解除" if state.battle_only else "战斗结束后保留")
 return lines

# Body cues have no sound or timers of their own. Drop the cue with the state.
func darkness(h,rect,t):
 var height=rect.size.y
 var width=clampf(minf(rect.size.x*.4,height*.19),10.,36.)
 var size=clampf(height*.085,5.,13.)
 var night=Color("281938")
 for j in 10:
  var phase=fposmod(t*.32+j*.3,1.)
  var side=-1. if j%2==0 else 1.
  var reach=lerpf(.74,1.06,phase)+.13*sin(t*2.+j*1.7)
  var pt=Vector2(rect.get_center().x+side*width*reach,rect.position.y+height*lerpf(.52,.045,phase))
  var fade=sin(phase*PI)
  for layer in 5:
   h.draw_circle(pt,size*(1.-layer*.15)*(.7+.3*fade),Color(night,.085*fade),true,-1,true)

func on_body(h,a,db,rect,t):
 var mid=rect.get_center()
 var crown=Vector2(mid.x,rect.position.y-9.)
 var radius=clampf(rect.size.x*.42,15.,38.)
 var currents={}
 for key in visible_keys(a,db):
  match int(key):
   22:continue # Additive flame atlas in Battle.update_fx.
   3:
    for j in 5:
     var u=fposmod(t*.79+j*.2,1.)
     var pt=mid+Vector2((radius+sin(t*5.+j)*4.)*(1 if j%2 else -1),(.48-u)*rect.size.y)
     h.draw_circle(pt,2.+u*3.,Color(.64,.16,.95,.65*sin(PI*u)))
     h.draw_arc(pt,2.+u*3.,PI,PI*1.6,10,Color(.98,.74,1.,sin(PI*u)),1.2,true)
   2,6:
    for j in 3:
     var angle=t*3.+j*TAU/3.
     var pt=crown+Vector2(cos(angle)*radius,sin(angle)*5.)
     var c=Color("ffdf68") if key=="2" else Color("ff97d3")
     shape(h,pt,[0,-6,1.6,-2,5,0,1.6,2,0,6,-1.6,2,-5,0,-1.6,-2],c)
   8:
    for j in [-1,1]:
     var x=j*radius
     var y=sin(t*21.+j)*12.
     stroke(h,mid,[x,y-14,x-5,y+1,x+4,y-2,x,y+14],Color(1.,.94,.4,.65+.35*sin(t*22.)),2.)
   26:
    for j in 5:
     var pt=mid+Vector2((j-2)*radius*.45,rect.size.y*.46)
     var length=rect.size.y*(.29+.2*abs(j-2))
     shape(h,pt,[-8,0,-6,-length*.6,0,-length,7,-length*.55,8,0],Color(.43,.88,1.,.53))
     stroke(h,pt,[-6,-length*.6,0,-length,2,-length*.4],Color(.92,1.,1.,.83))
   20,43,52,53:
    var c=Color("ff9847") if key=="20" else Color("8cdeff")
    c.a=.57+.24*sin(t*3.)
    var r=maxf(radius,rect.size.y*.53)
    for j in 3:h.draw_arc(mid,r,t+j*TAU/3.,t+j*TAU/3.+1.75,22,c,1.7,true)
   4:
    darkness(h,rect,t)
   5,7:
    var haze=Color("eda2dc") if key=="5" else Color("a1c8ff")
    for j in 4:
     var u=fposmod(t*.65+j*.25,1.)
     var pt=crown+Vector2(sin(t*3.+j)*radius,(1.-u)*17.)
     haze.a=sin(PI*u)*.72
     h.draw_arc(pt,2.+u*4.,t+j,t+j+4.,15,haze,1.6,true)
   _:
    var spec=catalog.get(key)
    if spec and spec[1]!=0:currents[int(spec[1])]=true
 # Combine like modifiers so a stack of buffs never obscures the body.
 for signum in currents:
  var tint=Color("73ffe6") if signum>0 else Color("ff8367")
  for j in 6:
   var u=fposmod(t*.85+j/6.,1.)
   var x=sin(j*2.4+t*.8)*radius*.83
   var pt=mid+Vector2(x,(.26+signum*(.25-u*.5))*rect.size.y)
   tint.a=sin(PI*u)*.86
   h.draw_line(pt,pt+Vector2(0,signum*5.),tint,1.3,true)
   h.draw_circle(pt,1.45,tint)
