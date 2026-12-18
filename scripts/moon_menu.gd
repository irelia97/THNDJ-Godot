extends RefCounted
var g
var h
var skin
var journal=preload("res://scripts/travel_journal.gd").new()
func bind(canvas):
 h=canvas
 g=h.g
 skin=h.skin
func label(key):
 return g.texts.text("panel/"+key,key)
func plate(x,y,w,d,active=false):
 var style=StyleBoxFlat.new()
 style.bg_color=Color("322843ed") if active else Color("141932ee")
 style.set_corner_radius_all(26 if d>100 else 17)
 style.set_border_width_all(1)
 style.border_color=Color("e7ba86") if active else Color("66638b")
 style.shadow_size=8
 style.shadow_color=Color("060a1f70")
 h.draw_style_box(style,Rect2(x,y,w,d))
func title(name,subtitle="",help="",split=550):
 h.box(0,0,1280,720,Color("090c21ec"))
 for j in 36:
  var u=j/35.
  h.box(0,j*20,1280,20,Color(.29,.22,.48,.3*(1.-u)))
 for i in 3:h.draw_arc(Vector2(1047,252),321+i*9,0,TAU,142,Color("bea1dc40"),1.,true)
 skin.drift(12,0,1256,718,87)
 var tab=g.field_menu.tab(g)
 if tab>=0:
  name=g.field_menu.heading(g,tab)
  g.field_menu.symbol(h,tab)
  if tab==3:
   if g.field_menu.focus==g.field_menu.CONTENT:
    h.draw_string(g.combat.ring.bold_font(h),Vector2(311,69),help,1,410,18,h.PAPER)
   help=""
  if tab!=0 and g.field_menu.focus!=g.field_menu.CONTENT:help=""
 elif g.mode=="systems" and g.sys.tab=="图鉴收集":
  skin.emblem(2,Vector2(80,62))
 elif g.field_menu.archive_index>=0:
  skin.emblem(g.field_menu.archive_index,Vector2(80,62))
 else:
  skin.moon(80,60,30)
  skin.star(90,48,8,h.GOLD)
 h.txt(130,82 if tab>=0 else 77,name,37,h.PAPER,h.serif)
 h.draw_string(h.font,Vector2(483,70),subtitle,HORIZONTAL_ALIGNMENT_RIGHT,726,20,h.GOLD)
 if split>0:
  plate(56,110,split-64,501)
  plate(split+12,110,1210-split,501)
  skin.butterfly(split-8,130,15,-.3)
 h.rule(75,642,1130)
 skin.star(64,642,5,h.GOLD)
 skin.star(1216,642,5,h.GOLD)
 fit(help,84,683,1110,18,h.DIM)
func fit(s,x,y,w,z=20,color=Color("fff6dc")):
 var size=z
 while size>13 and h.font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:size-=1
 h.draw_string(h.font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,w,size,color)
func body(s,x,y,w,z=18,lines=5):
 h.draw_multiline_string(h.font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,w,z,lines,h.PAPER,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)
func row(x,y,w,text,active,tail="",icon="",height=43,typeface=null,spell=false):
 var face=typeface if typeface!=null else h.font
 if active and g.field_menu.tab(g)>=0 and g.field_menu.focus!=g.field_menu.CONTENT:
  h.box(x+21,y+height-1,w-42,1,Color("d0a77488"))
  h.draw_circle(Vector2(x+13,y+height*.55),3,h.GOLD)
 elif active:
  skin.ribbon(x,y,w,height,skin.red,true)
  skin.butterfly(x+13,y+height*.54,9,-.4)
 else:
  h.box(x+22,y+height,w-44,1,Color("908eb524"))
 var pos=x+(24 if spell else 31)
 if icon!="":
  h.art(icon,pos,y+(height-29)*.5,29,29)
  pos+=40
 var tw=0 if tail=="" else minf(w*.50,face.get_string_size(tail,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+15)
 var margin=16 if spell else 31
 var space=x+w-pos-tw-margin-2
 var size=16 if spell else 18
 if not spell:
  while size>12 and face.get_string_size(text,0,-1,size).x>space:size-=1
 h.draw_string(face,Vector2(pos,y+height*.68),text,0,space,size,h.PAPER)
 if tail!="":h.draw_string(face,Vector2(x+w-tw-margin,y+height*.65),tail,HORIZONTAL_ALIGNMENT_RIGHT,tw,16,h.GOLD if active else h.DIM)
func gauge(x,y,w,value,cap,color):
 h.box(x,y,w,6,Color("080f29"))
 var fill=w*clampf(float(value)/maxf(1.,cap),0.,1.)
 if fill>0:
  h.box(x,y,fill,6,color)
  h.box(x,y,fill,2,Color(1,1,1,.32))
  skin.star(x+fill,y+3,4,Color(h.PAPER,.78))
func comparison(a,b,x,y):
 for i in 8:
  var k=["atk","pdef","mdef","eva","str","dex","agi","int"][i]
  var pos=x+(i%2)*183
  var top=y+int(i/2)*37
  h.txt(pos,top,label(k),17,h.DIM)
  h.txt(pos+40,top,int(a[k]),17)
  var diff=int(b[k])-int(a[k])
  if diff:fit("→ %d (%+d)"%[b[k],diff],pos+77,top,99,16,Color("88efd0") if diff>0 else Color("ff939d"))
func stats(a,x,y):
 for i in 8:
  var k=["atk","pdef","mdef","eva","str","dex","agi","int"][i]
  var base=x+i%4*137
  var top=y+int(i/4)*58
  h.txt(base,top,label(k),16,h.DIM)
  h.txt(base,top+26,int(a[k]),21)
func turn_order(order):
 plate(24,451,1232,45)
 h.txt(44,480,g.texts.text("log/order"),16,h.GOLD)
 for i in mini(7,order.size()):
  var a=order[i]
  var x=144+i*158
  var color=Color("a5e5f8") if a[2] else Color("ffafab")
  if i==0:skin.glow(x,474,25,color)
  skin.star(x,474,6,color)
  fit(a[1],x+12,480,87,16,color)
  h.txt(x+103,480,int(a[0]),14,h.DIM)
func battle_choices(b):
 var a=b.state.team[b.state.who]
 var options=b.actions()
 var first=int(g.sel/8)*8
 var desc=""
 var target=g.texts.unit(b.state.foes[b.state.target])
 if g.sel>0 and g.sel<=a.skills.size():
  var id=int(a.skills[g.sel-1])
  var sk=b.db.skills[str(id)]
  desc=g.texts.text("skill/%d/description"%id,sk.description)
  var scope=int(sk.scope)
  if scope in [3,5]:target=g.texts.unit(b.state.team[b.ally_slot(scope)])
  elif scope in [2,4,6,7]:target=label("scope"+str(scope))
 elif g.sel==a.skills.size()+1:
  target=g.texts.unit(a)
  desc=g.texts.text("log/defend")
 elif g.sel>a.skills.size()+1:
  target=g.texts.unit(a)
 else:desc=g.texts.text("log/attack")
 for i in range(first,mini(first+8,options.size())):
  var x=37+(i%4)*209
  var y=558+int((i-first)/4)*67
  if i==g.sel:
   skin.ribbon(x,y,201,52,skin.red,true)
   skin.butterfly(x+9,y+23,9,-.2)
  else:plate(x,y,201,52)
  fit(options[i],x+18,y+33,166,17,h.GOLD if i==g.sel else h.PAPER)
 plate(889,553,351,136,true)
 fit("%02d/%02d   ·   "%[g.sel+1,options.size()]+target,910,582,303,18,h.GOLD)
 body(desc if desc!="" else options[g.sel],910,611,307,16,3)
func travel_area(id):
 var name=g.texts.location(id,g.data.maps[str(int(id))].name)
 var area=g.texts.text("journal/area/%d"%int(id))
 return name if area=="" else name+" · "+area

func travel_direction(dest):
 var delta=g.at(dest)-g.at(g.cell)
 if delta.length_squared()<.01:return g.texts.text("journal/arrived")
 var octant=posmod(roundi(atan2(delta.z,delta.x)*4./PI),8)
 return g.texts.text("journal/direction/%d"%octant)

func travel_details():
 var r=g.route[g.stage]
 var current=travel_area(g.map_id)
 var goal=travel_area(r[0])
 var lines=[["current",current],["goal",goal]]
 var info=g.texts.text("journal/"+r[5],g.texts.chapter(r))
 if g.stage in [7,8,9]:
  for id in ["13","14"]:
   var on=g.combat.state.self_switches.get(g.events.LEVERS[id],0)==1
   lines.append(["west" if id=="13" else "east",g.texts.text("journal/on" if on else "journal/off")])
 if not g.chests.is_empty():
  var opened=g.chests.filter(func(pair):return g.combat.state.opened.has(pair[1][3])).size()
  lines.append(["boxes","%d / %d"%[opened,g.chests.size()]])
 return [info,lines]

const ATTRIBUTES=["体质","力量","灵巧","速度","魔力"]
const VALUES=["体力","灵力","力量","灵巧","速度","魔力"]
const INGREDIENTS=["鲤鱼","鳗鱼","带鱼","金角鱼","河豚","电鳗","虹鳟","多宝鱼","安康鱼","鲤鱼王","宝石铃兰","调味料包"]
func ingredient_icon(item):
 if item=="小火苗":return "res://art/dining/food11.png"
 var i=INGREDIENTS.find(item)
 return "res://art/dining/ingredients%d.png"%i if i>=0 else g.kit.product(item).icon
func dish_icon(index):
 return "res://art/dining/food%d.png"%index

func stat_icon(key):
 return "i界面-"+key+".png"

func allocation_prompt(sys,a):
 h.box(0,0,1280,720,Color("06071caa"))
 plate(380,184,520,350,true)
 fit("确认强化     "+g.texts.unit(a),422,238,436,24,h.GOLD)
 h.rule(422,257,436)
 var total=0
 var slot=0
 for j in 5:
  if sys.pending[j]==0:continue
  var x=427+224*(slot%2)
  var y=302+42*(slot/2)
  h.art(stat_icon(ATTRIBUTES[j]),x,y-25,32,32)
  h.txt(x+44,y,sys.rows()[j],20)
  h.txt(x+117,y,"+%d"%sys.pending[j],20,h.GOLD)
  total+=sys.pending[j]
  slot+=1
 h.txt(424,428,"消耗 %d 点，剩余 %d 点"%[total,sys.available()],19,h.DIM)
 for j in 2:
  var rect=sys.confirm_rect(j)
  var active=sys.confirm_yes==(j==0)
  skin.frame(rect.position.x,rect.position.y,rect.size.x,rect.size.y,skin.rose if active else skin.jade,9,active)
  h.draw_string(h.font,rect.position+Vector2(0,32),"确认强化" if j==0 else "返回调整",1,rect.size.x,20,Color("321834") if active else h.PAPER)

func system_page(sys):
 if sys.tab=="旅行手札":
  journal.draw(self,false)
  return
 var b=g.combat
 var s=b.state
 var actor=sys.actor
 var a=g.kit.actor(actor)
 var id=str(a.id)
 var list=sys.rows()
 var index=sys.index
 var key={"系统管理":"systems","能力增强":"stats","室江餐馆":"restaurant","物品制作":"craft","符卡技能":"skills","境界之力":"talents","图鉴收集":"collection"}[sys.tab]
 var help={"systems":"settings","stats":"stats","craft":"craft","skills":"skills","talents":"talent","restaurant":"guide","collection":"guide"}.get(key,"menu")
 var heading=g.texts.unit(a)+"    ·    Lv. %d"%a.level
 if key=="stats":heading+="      "+label("available")+"   %d"%sys.available()
 if key=="talents":heading+="      TP   %d"%s.get("tp",{}).get(id,0)
 if key=="collection":
  if sys.book_skill>=0:
   enemy_skills(sys,g.kit.bestiary()[index])
   return
  help="beast_help" if sys.book_skills() else "beast_pages"
  heading=label("beast_local")+" %d     "%list.size()+label("beast_all")+" %d%%"%int(100*g.kit.global_seen()/g.kit.rules.book_total)
 if key=="systems":heading=g.texts.location(g.map_id,g.m.name)
 if key=="restaurant":heading=g.texts.ui("money",{"amount":int(s.gold)})
 title(g.texts.ui(key),heading,label(help),586)
 if list.is_empty():
  if key=="skills":h.txt(95,180,label("empty_skill"),18,h.DIM)
  return
 var capacity=11 if key=="systems" else 10
 var first=int(index/capacity)*capacity
 var talent_ids=sys.talents() if key=="talents" else []
 for n in range(first,mini(first+capacity,list.size())):
  var tail=""
  var name=list[n]
  var icon=stat_icon(ATTRIBUTES[n]) if key=="stats" else ""
  if key=="craft":
   var recipe=sys.db.recipes[sys.recipe_ids()[n]]
   icon=dish_icon(sys.recipe_ids()[n])
   name=g.texts.text("recipe/%d/name"%recipe.id,recipe.name)
   tail="× %d"%g.kit.count(recipe.name)
  if key=="talents":
   var t=sys.db.talents[talent_ids[n]]
   tail="%d / %d"%[s.get("talents",{}).get(id,{}).get(t[1],0),t[3]]
  if key=="skills" and n<a.skills.size():
   var sk=b.db.skills[str(int(a.skills[n]))]
   name=g.texts.skill(sk.id,sk.name)
   icon=g.kit.rules.skill_icons.get(str(int(sk.id)),"")
   tail="%d 灵力"%b.cost(sk,a)
  elif key=="skills":
   icon=g.kit.rules.skill_icons["34"]
   tail="%d 灵力"%b.db.spark.cost
  row(73,130+(42 if key=="systems" else 46)*(n-first),485,name,n==index,tail,icon,39 if key=="systems" else 43)
  if key=="stats":
   var y=152+46*n
   var active=n==index and g.field_menu.focus==g.field_menu.CONTENT
   var ink=h.GOLD if active else h.DIM
   for direction in [-1,1]:
    var p=Vector2(470+42*direction,y)
    var lit=active and sys.pulse_row==n and sys.pulse_direction==direction and Time.get_ticks_msec()<sys.pulse_until
    if lit:skin.glow(p.x,p.y,21,h.GOLD)
    var dx=direction*(5 if lit else 4)
    h.draw_polyline(PackedVector2Array([p+Vector2(-dx,-7),p+Vector2(dx,0),p+Vector2(-dx,7)]),Color.WHITE if lit else ink,4 if lit else 2,true)
   h.draw_string(h.font,Vector2(444,y+7),str(sys.pending[n]),1,52,20,ink)
 var x=639
 var desc=""
 var inset=0
 if key=="stats":
  h.art(stat_icon(ATTRIBUTES[index]),x,136,37,37)
  inset=48
 if key=="craft":
  h.art(dish_icon(sys.recipe_ids()[index]),x,128,51,51)
  inset=65
 fit(list[index],x+inset,166,527-inset,23,h.GOLD)
 h.rule(x,188,531)
 match key:
  "stats":
   b.ring.face(h,a,Vector2(315,472),76)
   h.draw_string(h.font,Vector2(80,585),g.texts.unit(a),1,470,22,h.GOLD)
   var preview=a.duplicate()
   for j in 6:
    var k=["maxhp","maxsp","str","dex","agi","int"][j]
    for n in 5:preview[k]+=sys.pending[n]*sys.db.matrix[n][j]
    var y=245+48*j
    h.art(stat_icon(VALUES[j]),x,y-25,32,32)
    h.txt(x+43,y,["体力","灵力",label("str"),label("dex"),label("agi"),label("int")][j],19,h.DIM)
    h.txt(x+125,y,int(a[k]),20)
    h.txt(x+245,y,"→",19,h.DIM)
    h.txt(x+310,y,int(preview[k]),20,h.GOLD if a[k]!=preview[k] else h.PAPER)
    if a[k]!=preview[k]:h.txt(x+435,y,"+%d"%(preview[k]-a[k]),17,Color("87e6bf"))
  "skills":
   if index<a.skills.size():
    var sk=b.db.skills[str(int(a.skills[index]))]
    desc=g.texts.text("skill/%d/description"%sk.id,sk.description)
    h.art(g.kit.rules.skill_icons[str(int(sk.id))],635,199,62,62)
    body(desc,712,215,464,15,4)
    b.ring.g=g
    b.ring.b=b
    var team=range(b.members().size()).map(func(i):return g.kit.actor(i))
    var rows=b.ring.detail_rows(a,sk,team)
    var dy=mini(23,int(211./rows.size()))
    for j in rows.size():
     fit(rows[j][0],x,289+dy*j,148,15,h.DIM)
     fit(rows[j][1],x+155,289+dy*j,379,15)
    b.ring.draw_history(h,a,sk,x,488)
    var m=team[sys.target]
    var target=label("target")+g.texts.unit(m)+"  体力 %d/%d"%[m.hp,m.maxhp] if g.kit.field_spell(sk) else label("battle_only")
    fit("灵力 %d/%d    ·    "%[a.sp,a.maxsp]+target,x,565,530,16,h.GOLD)
    fit(sys.note,x,594,530,16,h.GOLD)
    return
   else:
    h.art(g.kit.rules.skill_icons["34"],635,199,62,62)
    body(g.texts.text("skill/34/description"),710,225,446,17,4)
    fit("%d 灵力    ·    %s × %d"%[b.db.spark.cost,g.texts.item(b.db.spark.name),b.spark_quantity()],x,336,520,18,h.GOLD)
    fit("灵力 %d/%d    ·    持有 %d"%[a.sp,a.maxsp,g.kit.count(b.db.spark.name)],x,380,520,17,h.DIM)
  "talents":
   var n=talent_ids[index]
   var t=sys.db.talents[n]
   desc=g.texts.text("talent/%d/description"%n,t[4])
   var spent=0
   var ranks=s.get("talents",{}).get(id,{})
   for r in sys.db.talents:
    if r[0]==t[0]:spent+=ranks.get(r[1],0)
   var req=g.lessons.db.levels[t[0]][int(t[2])-1]
   h.txt(x,405,label("need")+"    %d / %d"%[spent,req],18,h.GOLD)
   var y=450
   for name in g.kit.rules.prereq[t[1]]:
    fit(label("prereq")+"    "+name+"     %d / %d"%[ranks.get(name,0),g.kit.rules.prereq[t[1]][name]],x,y,518,17,h.DIM)
    y+=26
  "craft":
   var r=sys.db.recipes[sys.recipe_ids()[index]]
   desc=g.texts.text("recipe/%d/description"%r.id,r.description)
   var y=306
   for need in r.needs:
    var have=g.kit.count(need[0])
    var total=need[1]*sys.quantity
    h.art(ingredient_icon(need[0]),x,y-23,29,29)
    fit(g.texts.item(need[0]),x+42,y,325,17)
    h.draw_string(h.font,Vector2(x+372,y),"%d / %d"%[have,total],HORIZONTAL_ALIGNMENT_RIGHT,146,17,Color("a7e4ce") if have>=total else Color("ff9299"))
    y+=32
   h.rule(x,518,530)
   h.txt(x,550,label("qty")+"   ‹  %d  ›"%sys.quantity,18,h.GOLD)
   if r.stat>0:
    var count=s.tastes.get(id+"/"+str(int(r.id)),0)
    fit(label("next")+" +%d"%sys.gain(r,count+1),x+303,550,228,18,h.GOLD)
  "collection":
   var e=g.kit.bestiary()[index]
   var count=s.get("beasts",{}).get(str(int(e.id)),0)
   if g.kit.book_rank(e.id)>0:
    beast_details(e,x,count,sys.book_page)
   else:
    skin.moon(894,375,74)
    desc=label("unknown")
  "restaurant":desc=label("dine")
  "systems":
   if index in [6,7]:desc=g.texts.ui("display_hint")
   if index==8:desc=g.texts.ui("language_hint")
   if index==9:desc=g.texts.ui("voice_hint")
   if index in [4,5]:desc=g.texts.ui("speed_hint")
   skin.moon(878,398,86)
   skin.drift(675,331,417,143,26)
 body(desc,x,232,530,18,2 if key=="craft" else 6)
 fit(sys.note,x,579,530,18,h.GOLD)
 if key=="stats" and sys.confirming:allocation_prompt(sys,a)
 if list.size()>10:h.txt(560,633,"%d / %d"%[index+1,list.size()],15,h.DIM)

func records():
 var award=g.mode=="rewards"
 var ls=g.entries()
 title(label("codex" if award else "chronicle"),"" if ls.is_empty() else "%03d   /   %03d"%[g.page+1,ls.size()],label("pages" if award else "read_pages"),565)
 if ls.is_empty():return
 var start=int(g.page/10)*10
 for n in range(start,mini(start+10,ls.size())):
  var l=ls[n]
  var name=""
  var tail=""
  if award:
   name=g.texts.text("title/%s/name"%l[0],l[1])
   if g.combat.state.get("titles",{}).has(str(l[0])):tail="✓"
  else:
   var idx=g.route.find_custom(func(r):return r[5]==l)
   name=g.texts.chapter(g.route[idx]) if idx>=0 else g.texts.location(int(l.left(3)),g.data.maps[str(int(l.left(3)))].name)
   tail="%d"%g.kit.review(l).size()
  row(74,130+(n-start)*46,465,"%03d    "%(n+1)+name,g.page==n,tail)
  if n!=g.page:continue
  fit(name,627,178,542,25,h.GOLD)
  h.rule(627,206,533)
  if award:
   body(g.texts.text("title/%s/condition"%l[0],l[2]),627,254,526,19,7)
   fit(g.kit.reward_text(str(l[0])),627,471,530,19,h.GOLD)
   h.txt(627,551,label("unlock" if tail!="" else "locked"),17,h.DIM)
  else:
   var lines=g.kit.review(l)
   for j in mini(lines.size(),4):
    fit(lines[j][0]+"    "+g.texts.text(g.kit.review_key(l,j),lines[j][1]),627,257+j*69,540,17)

func beast_details(e,x,count,page):
 var badge=label("beast_done") if g.kit.book_rank(e.id)==2 else ""
 fit(badge+"    %d / 2"%(page+1),x+383,166,143,16,h.GOLD)
 var unit={"effects":{},"element_ranks":e.element_ranks}
 var races=[]
 for i in range(9,17):
  var rate=g.combat.F.element_rate(unit,i,g.combat.db.states)
  var name=g.texts.text("beast/element/"+str(i))
  if rate>=150:races.append(name)
 if page==0:
  h.art(e.img,x+10,202,201,151)
  fit("Lv. %d     "%e.level+label("count")+"  %d"%count,x+234,237,280,18,h.GOLD)
  fit("体力 %d     灵力 %d"%[e.maxhp,e.maxsp],x+234,271,290,17)
  fit("EXP %d     "%e.exp+label("beast_gold")+" %d"%e.gold,x+234,305,294,17)
  fit(label("beast_race")+"   "+(" · ".join(races) if races else label("beast_empty")),x+234,339,286,17)
  stats(e,x,390)
  h.rule(x,502,531)
  fit(label("beast_drop"),x,551,64,19,h.GOLD)
  if e.drops:
   var item=e.drops[0][0]
   h.art(g.kit.product(item).icon,x+65,524,40,40)
   fit(g.texts.item(item),x+117,551,411,19)
  else:fit(label("beast_empty"),x+65,551,440,19)
  return
 body(g.texts.text("beast/"+str(int(e.id)),label("beast_missing")),x,225,525,17,5)
 var moves=[]
 for action in e.actions:
  var id=int(action.skill_id)
  var name=label("basic"+str(int(action.basic))) if action.kind==0 else g.texts.skill(id,g.texts.text("beast/move/"+str(id)))
  if name not in moves:moves.append(name)
 fit(label("beast_moves"),x,338,510,18,h.GOLD)
 body("  ·  ".join(moves),x,364,521,16,2)
 fit(label("beast_rates"),x,425,155,17,h.GOLD)
 g.kit.element_chart(h,unit,Vector2(x+265,498),true)

func enemy_skills(sys,e):
 var b=g.combat
 var ids=sys.book_skills()
 var actor=e.duplicate()
 actor.effects={}
 b.ring.g=g
 b.ring.b=b
 title("敌方技能",g.texts.unit(e)+"     Lv. %d"%e.level,"↑↓ 选择技能     ESC 返回图鉴",586)
 for i in ids.size():
  var sk=b.db.enemy_skills[ids[i]]
  var cost="全部" if sk.all_sp else (str(int(sk.sp_cost)) if sk.sp_cost else "")
  row(73,130+i*46,485,g.texts.text("beast/move/"+ids[i],sk.name),i==sys.book_skill,cost,g.kit.rules.skill_icons.get(ids[i],""))
 var key=ids[sys.book_skill]
 var selected=b.db.enemy_skills[key]
 h.art(g.kit.rules.skill_icons[key],639,135,38,38)
 fit(g.texts.text("beast/move/"+key,selected.name),688,166,390,23,h.GOLD)
 fit("%d / %d"%[sys.book_skill+1,ids.size()],1102,166,77,17,h.DIM)
 h.rule(639,188,531)
 var rows=b.ring.detail_rows(actor,selected,[actor])
 var step=mini(38,int(386./rows.size()))
 for j in rows.size():
  fit(rows[j][0],639,222+j*step,153,17,h.DIM)
  fit(rows[j][1],796,222+j*step,379,17)
