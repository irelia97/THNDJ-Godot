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
# Shared menu surfaces. Keep geometry independent of the focus and input state.
func plate(x,y,w,d,active=false):
 var style=StyleBoxFlat.new()
 style.bg_color=Color("162c40fb") if active else Color("0e1c30f4")
 style.set_corner_radius_all(8)
 style.set_border_width_all(1)
 style.border_color=h.GOLD if active else Color("446071")
 style.shadow_size=7
 style.shadow_color=Color("03091166")
 h.draw_style_box(style,Rect2(x,y,w,d))
 for side in [-1.,1.]:
  var u=x+w*.5+side*(w*.5-18.)
  h.draw_line(Vector2(u,y),Vector2(u-side*minf(62.,w*.16),y),Color(h.GOLD,.78),1.4,true)
  h.jewel(u,y,3.,h.GOLD)
  h.jewel(u,y+d,2.,Color(h.GOLD,.65))

func backdrop():
 h.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(1280,0),Vector2(1280,720),Vector2(0,720)]),
  PackedColorArray([Color("142537fa"),Color("19394cf9"),Color("0b1429fb"),Color("0d1125fa")]))
 var orb=Vector2(1060,276)
 for i in [0,6,29]:
  h.draw_arc(orb,330.+i,0.,TAU,144,Color("8dded72a"),1.,true)
 for i in 72:
  var dir=Vector2.from_angle(i*TAU/72.)
  h.draw_line(orb+dir*336.,orb+dir*(352. if i%6==0 else 342.),Color("ebcb8d35"),1.,true)
 skin.drift(4,0,1270,708,32)
 h.box(0,630,1280,90,Color("081223bc"))

func key_help(text):
 if text=="":return
 var normalized=text.replace("↑ ↓","↑↓").replace("← →","←→").replace("Q / R","Q/R")
 var parts=Array(normalized.split("  ",false)).map(func(s):return s.strip_edges()).filter(func(s):return s!="")
 var widths=[]
 var total=0.
 for part in parts:
  var key=part.get_slice(" ",0)
  var desc=part.substr(key.length()).strip_edges()
  if desc=="" or key.length()>9:
   fit(text,84,681,1110,18,h.PAPER)
   return
  var w=h.font.get_string_size(key,0,-1,16).x+20.
  widths.append(w)
  total+=w+10.+h.font.get_string_size(desc,0,-1,17).x+30.
 if total>1140.:
  fit(text,84,681,1110,18,h.PAPER)
  return
 var x=82.
 var style=StyleBoxFlat.new()
 style.bg_color=Color("233e51")
 style.border_color=Color("648493")
 style.set_corner_radius_all(5)
 style.set_border_width_all(1)
 for i in parts.size():
  var key=parts[i].get_slice(" ",0)
  var desc=parts[i].substr(key.length()).strip_edges()
  h.draw_style_box(style,Rect2(x,657,widths[i],30))
  h.draw_string(h.font,Vector2(x,678),key,1,widths[i],16,h.GOLD)
  x+=widths[i]+10.
  h.txt(x,679,desc,17,h.PAPER)
  x+=h.font.get_string_size(desc,0,-1,17).x+30.

func title(name,subtitle="",help="",split=550):
 backdrop()
 var tab=g.field_menu.tab(g)
 if tab>=0:
  name=g.field_menu.heading(g,tab)
  g.field_menu.symbol(h,tab)
  if g.field_menu.focus==g.field_menu.TABS:help="←→ 切换页签    Enter 进入    Esc 返回探索"
  elif g.field_menu.focus==g.field_menu.GROUPS:help="←→ 切换分类    Enter 浏览配方    Esc 返回页签" if tab==4 else "←→ 切换分类    Enter 浏览物品    Esc 返回页签"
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
  skin.butterfly(split+2,132,10,-.3)
 h.rule(75,642,1130)
 skin.star(64,642,5,h.GOLD)
 skin.star(1216,642,5,h.GOLD)
 key_help(help)
func fit(s,x,y,w,z=20,color=Color("fff6dc")):
 var size=z
 while size>13 and h.font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:size-=1
 h.draw_string(h.font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,w,size,color)
func body(s,x,y,w,z=18,lines=5):
 h.draw_multiline_string(h.font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,w,z,lines,h.PAPER,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)
func row(x,y,w,text,active,tail="",icon="",height=43,typeface=null,spell=false,disabled=false):
 var face=typeface if typeface!=null else h.font
 if active and g.field_menu.tab(g)>=0 and g.field_menu.focus!=g.field_menu.CONTENT:
  h.box(x+6,y+2,w-12,height-4,Color("29546585"))
  h.draw_circle(Vector2(x+13,y+height*.55),3,h.GOLD)
 elif active:
  skin.ribbon(x,y,w,height,skin.red,true)
  h.jewel(x+12,y+height*.5,4,h.GOLD)
 else:
  h.box(x+22,y+height,w-44,1,Color("908eb524"))
 var pos=x+(24 if spell else 31)
 if icon!="":
  h.art(icon,pos,y+(height-29)*.5,29,29,.72 if disabled else 1.,disabled)
  pos+=40
 var tw=0 if tail=="" else minf(w*.50,face.get_string_size(tail,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+15)
 var margin=16 if spell else 31
 var space=x+w-pos-tw-margin-2
 var size=16 if spell else 18
 while size>13 and face.get_string_size(text,0,-1,size).x>space:size-=1
 var gray=Color("c1c1c1") if active else Color("939393")
 h.draw_string(face,Vector2(pos,y+height*.68),text,0,space,size,gray if disabled else h.PAPER)
 if tail!="":h.draw_string(face,Vector2(x+w-tw-margin,y+height*.65),tail,HORIZONTAL_ALIGNMENT_RIGHT,tw,16,gray if disabled else (Color("ffe7ac") if active else h.DIM))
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
  change(pos,top,176,label(k),int(a[k]),int(b[k]))

func change(x,y,w,name,before,after):
 var diff=after-before
 var tone=Color("7ef0c6") if diff>0 else Color("ff9c98")
 if diff:
  h.box(x-4,y-22,w+4,30,Color(tone,.09))
  h.box(x-4,y-22,2,30,tone)
 fit(name,x+3,y,40,17,h.DIM)
 h.draw_string(h.font,Vector2(x+44,y),"%d"%before,2,39,17,h.PAPER)
 if diff:fit("→ %d (%+d)"%[after,diff],x+87,y,w-88,17,tone)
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
 var i=INGREDIENTS.find(item)
 return "res://art/dining/ingredients%d.png"%i if i>=0 else g.kit.product(item).icon
func recipe_text(r,field="name"):
 var kind=g.sys.recipe_kind(r)
 if kind==0:return g.texts.text("recipe/%d/%s"%[r.id,field],r[field])
 if field=="name":return g.texts.item(r.name)
 return g.texts.text("goods/%s/%d/description"%["Weapons" if kind==1 else "Armors",r.id],r.description)

func dish_icon(index):
 var recipe=g.sys.db.recipes[index]
 if recipe.has("formula"):return recipe.icon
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
 confirmation_buttons(sys,"确认强化")

func craft_prompt(sys):
 var id=sys.craft_ids()[sys.index]
 var recipe=sys.db.recipes[id]
 var card=sys.craft_rect()
 var top=card.position.y
 h.box(0,0,1280,720,Color("06071caa"))
 plate(card.position.x,top,card.size.x,card.size.y,true)
 h.art(dish_icon(id),422,top+20,58,58)
 fit(recipe_text(recipe),493,top+57,267,24,h.GOLD)
 h.draw_string(h.font,Vector2(762,top+57),"× %d"%sys.quantity,2,94,23,h.GOLD)
 h.rule(423,top+82,434)
 var warning=sys.craft_warning!=""
 var missing=sys.craft_warning.begins_with("还缺")
 var heading="材料不足" if missing else sys.craft_warning
 h.txt(424,top+110,heading if warning else "消耗材料",17,Color("ff9299") if warning else h.DIM)
 h.draw_string(h.font,Vector2(660,top+110),"持有 / 需要" if warning else "持有量 → 剩余",2,196,17,h.DIM)
 var y=top+144
 for need in recipe.needs:
  var have=g.kit.count(need[0])
  var cost=need[1]*sys.quantity
  h.art(ingredient_icon(need[0]),423,y-23,29,29)
  fit(g.texts.item(need[0]),465,y,158,18)
  if warning:
   var ink=Color("ff9299") if have<cost else Color("a7e4ce")
   if have<cost:h.draw_string(h.font,Vector2(625,y),"缺 %d"%(cost-have),2,90,18,ink)
   h.draw_string(h.font,Vector2(722,y),"%d / %d"%[have,cost],2,134,18,ink)
  else:
   h.draw_string(h.font,Vector2(625,y),"× %d"%cost,2,74,18,h.GOLD)
   h.draw_string(h.font,Vector2(702,y),"%d → %d"%[have,have-cost],2,154,18,h.PAPER)
  y+=32
 if warning:
  var button=sys.warning_button()
  skin.frame(button.position.x,button.position.y,204,48,skin.rose,9,true)
  h.draw_string(h.font,button.position+Vector2(0,31),"知道了",1,204,19,Color("372039"))
 else:confirmation_buttons(sys,"确认制作")

func confirmation_buttons(dialog,action):
 for j in 2:
  var rect=dialog.confirm_rect(j)
  var active=dialog.confirm_yes==(j==0)
  skin.frame(rect.position.x,rect.position.y,rect.size.x,rect.size.y,skin.rose if active else skin.jade,9,active)
  h.draw_string(h.font,rect.position+Vector2(0,32),action if j==0 else "取消",1,rect.size.x,20,Color("321834") if active else h.PAPER)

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
 var key={"系统管理":"systems","能力增强":"stats","室江餐馆":"restaurant","物品制作":"craft","符卡技能":"skills","图鉴收集":"collection"}[sys.tab]
 var help={"systems":"settings","stats":"stats","craft":"craft","skills":"skills","restaurant":"guide","collection":"guide"}.get(key,"menu")
 var heading=g.texts.unit(a)+"    ·    Lv. %d"%a.level
 if key=="stats":
  growth(sys,a)
  return
 if key=="collection":
  if sys.book_skill>=0:
   enemy_skills(sys,g.kit.bestiary()[index])
   return
  help="beast_help" if sys.book_skills() else "beast_pages"
  var seen=g.kit.global_seen()
  heading="已收录  %d / %d     全篇 %d%%"%[seen,g.kit.rules.book_total,int(100*seen/g.kit.rules.book_total)]
 if key=="systems":heading=g.texts.location(g.map_id,g.m.name)
 if key=="restaurant":heading=g.texts.ui("money",{"amount":int(s.gold)})
 var hints=label(help)
 if key=="collection":
  hints="方向键 选择    Q/R 翻页    Esc 返回"
  if g.kit.book_visible(g.kit.bestiary()[index]):
   hints="方向键 选择    Q/R 翻页    Tab 资料翻页    "+("Enter 查看技能    " if sys.book_skills() else "")+"Esc 返回"
 if list.is_empty():hints="Esc 返回"
 if key=="craft":
  hints="Tab 分类    Esc 返回"
  if not list.is_empty():
   hints="Tab 分类    ↑↓ 配方    ←→ 数量    Enter 制作    Esc 返回"
 title(g.texts.ui(key),heading,hints,0 if list.is_empty() and key!="craft" else 586)
 if key=="craft":
  for i in sys.CRAFT_GROUPS.size():
   var box=sys.craft_group_rect(i)
   var selected=sys.craft_group==i
   skin.ribbon(box.position.x,box.position.y,box.size.x,box.size.y,Color("82364c") if selected else Color("20354c"),selected)
   if selected and g.field_menu.focus==g.field_menu.GROUPS:h.jewel(box.get_center().x,box.end.y+3,5,h.GOLD)
   h.draw_string(h.font,box.position+Vector2(0,25),sys.CRAFT_GROUPS[i],1,box.size.x,18,h.GOLD if selected else h.PAPER)
  if list.is_empty():
   h.draw_string(h.font,Vector2(75,350),"尚未学会这类配方",1,482,21,h.DIM)
   skin.moon(902,345,64)
   h.draw_string(h.font,Vector2(605,464),"按 Tab 切换分类",1,594,19,h.DIM)
   return
 if list.is_empty():
  var prompt={"skills":[label("empty_skill"),"习得符卡后，可在这里查看消耗和效果。"],"craft":["尚未学会配方","在室江餐馆品尝料理，有机会学会新的配方。"],"collection":["暂无图鉴记录","遇到敌人后，可在这里查看已收录的资料。"]}.get(key,["暂无记录",""])
  empty_state(prompt[0],prompt[1])
  return
 var capacity=11 if key=="systems" else 10
 if key=="craft":capacity=sys.CRAFT_PAGE
 if key=="collection":capacity=sys.BOOK_PAGE_SIZE
 var first=int(index/capacity)*capacity
 for n in range(first,mini(first+capacity,list.size())):
  if key=="collection":
   var entry=g.kit.bestiary()[n]
   var analysed=g.kit.book_visible(entry) and g.kit.book_rank(entry.id)==2
   row(65+255*(n%2),130+46*int((n-first)/2),251,"%03d   %s"%[n+1,list[n]],n==index,"済" if analysed else "","",43,null,true,list[n]=="？？？")
   continue
  var tail=""
  var name=list[n]
  var icon=""
  if key=="craft":
   var recipe=sys.db.recipes[sys.craft_ids()[n]]
   icon=dish_icon(sys.craft_ids()[n])
   name=recipe_text(recipe)
   tail="× %d"%g.kit.count(recipe.name)
  if key=="skills" and n<a.skills.size():
   var sk=b.db.skills[str(int(a.skills[n]))]
   name=g.texts.skill(sk.id,sk.name)
   icon=g.kit.rules.skill_icons.get(str(int(sk.id)),"")
   tail="%d 灵力"%b.cost(sk,a)
  elif key=="skills":
   icon=g.kit.rules.skill_icons["34"]
   tail="%d 灵力"%b.db.spark.cost
  var highlight=n==index and (key!="craft" or g.field_menu.focus==g.field_menu.CONTENT)
  row(73,(173 if key=="craft" else 130)+(42 if key=="systems" else 46)*(n-first),485,name,highlight,tail,icon,39 if key=="systems" else 43)
 var x=639
 var desc=""
 if key=="craft":
  recipe_page(sys,id)
  return
 fit(list[index],x,166,527,23,h.GOLD)
 h.rule(x,188,531)
 match key:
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
  "collection":
   var e=g.kit.bestiary()[index]
   var count=s.get("beasts",{}).get(str(int(e.id)),0)
   if g.kit.book_visible(e):
    beast_details(e,x,count,sys.book_page)
   else:
    skin.moon(894,375,74)
    desc="？？？"
  "restaurant":
   desc=label("dine_booked" if sys.restaurant_booked() else "dine")
   var known=sys.recipe_ids()
   var learned=0
   for i in 10:
    var px=x+i%5*106
    var py=348+i/5*98
    var on=i in known
    if on:learned+=1
    if on:skin.glow(px+50,py+22,47,Color("e4a14a66"))
    h.art(dish_icon(i),px+13,py,73,52,1. if on else .58,not on)
    fit(g.texts.item(sys.db.recipes[i].name) if on else "未习得",px+10,py+74,94,15,h.PAPER if on else h.DIM)
   h.rule(x,289,529)
   h.txt(x,322,"本店配方    %d / 10"%learned,18,h.GOLD)
  "systems":
   if index in [6,7]:desc=g.texts.ui("display_hint")
   if index==8:desc=g.texts.ui("language_hint")
   if index==9:desc=g.texts.ui("voice_hint")
   if index==2:desc="切换游戏声音，探索时也可按 F6。"
   if index==3:desc="返回标题页前请先保存进度。"
   if index==10:desc="控制战斗中符卡详细属性的显示。"
   if index in [4,5]:desc=g.texts.ui("speed_hint")
   if index in [0,1]:
    var files=g.slots
    desc=""
    fit("存档列表",x,242,160,18,h.DIM)
    fit("自动存档   ·   快速存档   ·   手动进度 002 – 500",x,309,530,22,h.PAPER)
    var recent=files.label(files.recent) if files.recent>=0 else g.texts.ui("no_save")
    fit("最近保存    "+recent,x,351,520,19,h.DIM)
    h.rule(x,397,530)
    fit("选择已有进度时会询问是否覆盖" if index==0 else "读取后将丢失未保存的进度",x,456,528,18,Color("ffd295"))
   else:
    var values=[g.texts.ui("audio_off" if g.muted else "audio_on"),"返回标题页","× %d"%g.speeds[1],"× %d"%g.speeds[0]]+g.platform.options(g.texts)
    h.rule(x,355,530)
    skin.glow(903,441,109,Color("557da869"))
    h.draw_string(h.font,Vector2(x,442),values[index-2],1,529,24,h.GOLD)
    if index in [4,5,9]:
     var steps=10 if index==9 else 4
     var level=g.platform.voice/10 if index==9 else g.speeds[5-index]
     for j in steps:
      h.box(703+j*400./steps,481,400./steps-6,10,Color("88e4cb") if j<level else Color("394c63"))
    elif index==3:h.draw_string(h.font,Vector2(x,506),"未保存的进度将丢失",1,529,17,Color("ffadaa"))
    else:skin.butterfly(903,499,14,-.2)
 body(desc,x,232,530,18,6)
 fit(sys.note,x,579,530,18,h.GOLD)
 if list.size()>capacity:h.txt(510,633,"%d / %d"%[index+1,list.size()],15,h.DIM)

func records():
 var award=g.mode=="rewards"
 var ls=g.entries()
 g.page=clampi(g.page,0,maxi(0,ls.size()-1))
 title(label("codex" if award else "chronicle"),"" if ls.is_empty() else "%03d   /   %03d"%[g.page+1,ls.size()],label("pages" if award else "read_pages"),-1 if ls.is_empty() else 565)
 if ls.is_empty():
  skin.moon(631,292,64)
  h.draw_string(h.serif,Vector2(240,425),"尚未获得称号" if award else "暂无剧情记录",1,800,28,h.PAPER)
  return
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
  row(74,130+(n-start)*46,465,"%03d    "%(n+1)+name,g.page==n,tail,g.kit.TITLE_ICON if award else "")
  if n!=g.page:continue
  if award:h.art(g.kit.TITLE_ICON,627,149,34,34)
  fit(name,669 if award else 627,178,500 if award else 542,25,h.GOLD)
  h.rule(627,206,533)
  if award:
   body(g.texts.text("title/%s/condition"%l[0],l[2]),627,254,526,19,7)
   var icon=g.kit.reward_icon(str(l[0]))
   var offset=52 if icon!="" else 0
   if icon!="":h.art(icon,627,443,40,40)
   fit(g.kit.reward_text(str(l[0])),627+offset,471,530-offset,19,h.GOLD)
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
  if not g.hd.is_empty() and g.combat.opponents.handles(e):
   g.combat.opponents.draw(h,e,0,Vector2(x+110,351),143)
  else:h.art(e.img,x+10,202,201,151)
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

var growth_art={}
func growth_portrait(slot):
 if not growth_art.has(slot):
  var file=["profile_藤原 妹红.png","p辉夜登场立体绘.png","profile_魂魄 妖梦.png"][slot]
  var image=g.source_image(file)
  image=image.get_region(image.get_used_rect())
  image.fix_alpha_edges()
  image.generate_mipmaps()
  growth_art[slot]=ImageTexture.create_from_image(image)
 return growth_art[slot]

func growth(sys,a):
 var mint=Color("83f1c3")
 var selected=sys.index
 var free=sys.available()
 var spent=sys.unspent(sys.actor)-free
 title("", "", "↑↓ 选择属性    ←→ 调整点数    Enter 确认    Tab 切换角色    Esc 返回",0)
 h.txt(900,79,"本次投入",17,h.DIM)
 h.draw_string(h.font,Vector2(985,80),"%d"%spent,2,39,23,h.PAPER)
 h.txt(1058,79,"可用点数",18,h.GOLD)
 h.draw_string(g.combat.ring.bold_font(h),Vector2(1140,81),"%d"%free,2,72,29,h.GOLD)
 plate(56,110,338,501)
 var portrait=growth_portrait(sys.actor)
 var frame=Rect2(64,119,322,388)
 skin.glow(225,284,230,Color("5885b36b"))
 skin.moon(286,211,73)
 skin.drift(66,120,316,380,21)
 var w=frame.size.y*portrait.get_width()/float(portrait.get_height())
 h.draw_texture_rect(portrait,Rect2(frame.get_center().x-w*.5,frame.position.y,w,frame.size.y),false)
 h.draw_rect(frame,Color(h.GOLD,.68),false,1.)
 for i in 60:h.box(64,447+i,322,1,Color("0e1c30",float(i*i)/3600.))
 h.rule(80,510,290)
 skin.butterfly(225,509,11,-.32)
 h.draw_string(h.serif,Vector2(64,554),g.texts.unit(a),1,322,27,h.PAPER)
 h.draw_string(h.font,Vector2(64,589),"‹      Lv. %d      ›"%a.level,1,322,20,h.GOLD)
 plate(410,110,328,501)
 plate(754,110,468,501)
 h.txt(440,155,"分配属性",22,h.GOLD,h.serif)
 h.txt(609,154,"本次",17,h.DIM)
 h.rule(434,170,280)
 for i in 5:
  var y=212+65*i
  var active=selected==i
  if active:skin.ribbon(420,y-30,308,60,skin.red,true)
  else:h.box(439,y+32,265,1,Color("839bc32d"))
  h.art(stat_icon(ATTRIBUTES[i]),445,y-17,34,34)
  h.txt(491,y+7,ATTRIBUTES[i],20,h.PAPER)
  for dir in [-1,1]:
   var x=639+49*dir
   var lit=active and sys.pulse_row==i and sys.pulse_direction==dir and Time.get_ticks_msec()<sys.pulse_until
   var enabled=free>0 if dir==1 else sys.pending[i]>0
   var color=h.GOLD if enabled else Color(h.DIM,.42)
   if lit:skin.glow(x,y,24,h.GOLD)
   h.draw_circle(Vector2(x,y),14,color,false,1.4,true)
   h.box(x-6,y-1,12,2,color)
   if dir==1:h.box(x-1,y-6,2,12,color)
  h.draw_string(h.font,Vector2(614,y+7),"%d"%sys.pending[i],1,50,21,mint if sys.pending[i] else h.DIM)
 h.rule(434,516,280)
 h.txt(439,551,ATTRIBUTES[selected]+"  +1",18,h.GOLD)
 var effects=[]
 for j in 6:
  var inc=sys.db.matrix[selected][j]
  if inc:effects.append(VALUES[j]+" +%d"%inc)
 fit("   ".join(effects),439,586,274,16,mint)
 h.txt(782,155,"强化预览",22,h.GOLD,h.serif)
 for col in 3:h.txt([920,1040,1141][col],154,["当前","强化后","增量"][col],16,h.DIM)
 h.rule(779,170,418)
 for j in 6:
  var y=211+69*j
  var base=int(a[["maxhp","maxsp","str","dex","agi","int"][j]])
  var delta=0
  for i in 5:delta+=int(sys.pending[i]*sys.db.matrix[i][j])
  var affected=sys.db.matrix[selected][j]>0
  if affected:
   h.box(766,y-29,444,58,Color("26556974"))
   h.box(766,y-25,3,50,h.GOLD)
  h.art(stat_icon(VALUES[j]),784,y-16,32,32)
  h.txt(828,y+7,VALUES[j],19,h.PAPER if affected else h.DIM)
  h.draw_string(h.font,Vector2(880,y+7),str(base),2,77,20,h.DIM)
  h.txt(981,y+6,"→",19,mint if delta else h.DIM)
  h.draw_string(h.font,Vector2(1012,y+7),str(base+delta),2,80,21,mint if delta else h.PAPER)
  h.draw_string(h.font,Vector2(1103,y+7),"+%d"%delta if delta else "—",2,79,17,mint if delta else Color(h.DIM,.5))
 if sys.note!="":fit(sys.note,772,604,430,15,h.GOLD)
 if sys.confirming:allocation_prompt(sys,a)

func empty_state(heading,hint,center=Vector2(640,342)):
 var x=center.x
 var y=center.y
 skin.glow(x,y-52,130,Color("6082b079"))
 for radius in [63,69]:
  h.draw_arc(center-Vector2(0,52),radius,-2.7,2.1,68,Color(h.GOLD,.48),1,true)
 skin.moon(x,y-52,42)
 skin.butterfly(x+46,y-103,10,.34)
 h.draw_string(h.serif,Vector2(x-256,y+64),heading,1,512,26,h.PAPER)
 h.draw_string(h.font,Vector2(x-267,y+110),hint,1,534,17,h.DIM)

func quantity_picker(origin,qty,limit):
 var enabled=limit>1
 for i in 2:
  var rect=g.kit.arrow_rect(origin,i)
  h.skin.ribbon(rect.position.x,rect.position.y,rect.size.x,rect.size.y,Color("36526a") if enabled else Color("142335"),false)
  h.draw_string(h.font,rect.position+Vector2(0,25),"‹" if i==0 else "›",1,40,22,h.GOLD if enabled else Color("536575"))
 h.draw_string(h.font,origin+Vector2(42,27),"%d"%qty,1,58,24,h.GOLD)

func recipe_page(sys,id):
 var recipes=sys.craft_ids()
 var n=recipes[sys.index]
 var r=sys.db.recipes[n]
 var limit=sys.craft_limit()
 var qty=sys.quantity
 var mint=Color("87e4c6")
 var coral=Color("ff9596")
 h.txt(479,635,"%d / %d"%[sys.index+1,recipes.size()],15,h.DIM)
 skin.glow(686,182,64,Color("efbd7759"))
 h.art(dish_icon(n),626,127,116,92)
 fit(recipe_text(r),766,163,426,25,h.GOLD)
 body(recipe_text(r,"description"),766,195,422,17,2)
 h.rule(626,239,564)
 var offset=0
 if sys.recipe_kind(r)!=0:
  var data=g.kit.equipment_data(g.kit.product(r.name))
  var values=g.kit.equipment_stats(data)
  var effects=g.kit.equipment_effects(data)
  for j in values.size():
   var x=626+142*(j%4)
   var y=266+30*(j/4)
   var v=values[j][1]
   h.box(x,y-20,135,26,Color("21374b"))
   fit(label(values[j][0]),x+7,y,63,16,h.DIM)
   h.draw_string(h.font,Vector2(x+70,y),"%+d"%v,2,57,17,mint if v>0 else coral)
  offset=30*ceili(values.size()/4.)
  if effects!="":
   fit(effects,629,266+offset,557,17,h.GOLD)
   offset+=30
  if offset:h.rule(626,242+offset,564)
 h.txt(629,271+offset,"所需材料",18,h.PAPER)
 h.draw_string(h.font,Vector2(912,271+offset),"持有 / 需要",2,277,16,h.DIM)
 for i in r.needs.size():
  var need=r.needs[i]
  var x=625+288*(i%2)
  var y=287+offset+53*(i/2)
  var have=g.kit.count(need[0])
  var cost=int(need[1])*qty
  var ink=mint if have>=cost else coral
  h.box(x,y,276,46,Color(ink,.075))
  h.box(x,y,3,46,Color(ink,.7))
  h.art(ingredient_icon(need[0]),x+11,y+5,36,36)
  fit(g.texts.item(need[0]),x+54,y+29,126,16)
  h.draw_string(h.font,Vector2(x+178,y+29),"%d / %d"%[have,cost],2,88,16,ink)
 h.rule(626,511,564)
 h.txt(628,548,"制作数量",18,h.DIM)
 quantity_picker(g.kit.CRAFT_PICKER,qty,limit)
 var status="可制作 %d 份"%limit if limit else ("持有量已满" if g.kit.count(r.name)>=g.combat.item_limit() else "材料不足")
 h.draw_string(h.font,Vector2(930,547),status,2,256,19,mint if limit else coral)
 if r.stat>0:
  var count=g.combat.state.tastes.get(id+"/"+str(int(r.id)),0)
  h.draw_string(h.font,Vector2(913,587),label("next")+" +%d"%sys.gain(r,count+1),2,273,16,h.GOLD)
 fit(sys.note,629,587,278 if r.stat>0 else 559,17,h.GOLD)
 if sys.confirming or sys.craft_warning!="":craft_prompt(sys)

var previews={}
func scene_preview(r):
 # Only retain the cropped chapter thumbnails, never full map textures.
 var key=r[5]
 if not previews.has(key):
  var map=g.data.maps[str(int(r[0]))]
  var image=g.source_image("%d.png"%r[0])
  var tile=image.get_width()/float(map.w)
  var w=mini(image.get_width(),mini(int(17*tile),int(image.get_height()*1.8)))
  var size=Vector2i(w,int(w/1.8))
  var p=Vector2i(Vector2(r[2]+.5,r[3]+.5)*tile)-size/2
  p=p.clamp(Vector2i.ZERO,image.get_size()-size)
  var region=image.get_region(Rect2i(p,size))
  if region.get_width()>960:region.resize(960,533,Image.INTERPOLATE_LANCZOS)
  region.generate_mipmaps()
  if previews.size()>=6:previews.erase(previews.keys()[0])
  previews[key]=ImageTexture.create_from_image(region)
 return previews[key]

func excerpt(key):
 var lines=g.data.book[key]
 for i in mini(10,lines.size()):
  var line=g.texts.text(g.texts.book_id(key,i),lines[i][1]).replace("\n"," ").strip_edges()
  if line.replace("…","").replace("。","").length()>2:return line.left(15)+("…" if line.length()>15 else "")
 return lines[0][1].left(15)

func chapter_browser():
 var chapters=g.mode=="chapters"
 var ls=g.entries()
 var first=int(g.page/10)*10
 title("章节选段" if chapters else "剧情手册","%03d   /   %03d"%[g.page+1,ls.size()],"↑↓ 选择    Q/R 翻页    Enter 进入    Esc 返回",672)
 if ls.is_empty():return
 for i in range(first,mini(first+10,ls.size())):
  var key=ls[i]
  var y=131+46*(i-first)
  var map=int(g.route[key][0]) if chapters else int(key.get_slice("/",0))
  var place=g.texts.location(map,g.data.maps[str(map)].name)
  var name=g.texts.chapter(g.route[key]) if chapters else excerpt(key)
  var tail=place if chapters else g.texts.text("speaker/"+g.data.book[key][0][0],g.data.book[key][0][0])
  if tail=="":tail=place
  row(74,y,570,"%03d     %s"%[i+1,name],i==g.page,tail,"",43)
 var key=ls[g.page]
 if chapters:
  var r=g.route[key]
  fit(g.texts.chapter(r),724,166,278,26,h.GOLD)
  h.draw_string(h.font,Vector2(1001,166),travel_area(r[0]),2,180,17,h.DIM)
  h.rule(724,191,456)
  var frame=Rect2(725,220,455,253)
  h.draw_texture_rect(scene_preview(r),frame,false)
  h.draw_rect(frame,Color(h.GOLD,.74),false,1.5)
  for p in [frame.position,frame.end,Vector2(725,473),Vector2(1180,220)]:skin.star(p.x,p.y,6,h.GOLD)
  body(g.texts.text("journal/"+r[5],travel_area(r[0])),726,519,452,19,3)
 else:
  var lines=g.data.book[key]
  var map=int(key.get_slice("/",0))
  fit(g.texts.location(map,g.data.maps[str(map)].name),723,167,321,24,h.GOLD)
  h.draw_string(h.font,Vector2(1011,166),"%d 句"%lines.size(),2,166,17,h.DIM)
  h.rule(724,191,456)
  var start=0
  while start+1<lines.size() and start<8 and lines[start][1].replace("…","").strip_edges()=="":start+=1
  for i in range(start,mini(start+3,lines.size())):
   var y=235+(i-start)*122
   h.jewel(733,y-6,4,h.GOLD)
   fit(g.texts.text("speaker/"+lines[i][0],lines[i][0]),750,y,396,18,h.GOLD)
   body(g.texts.text(g.texts.book_id(key,i),lines[i][1]),750,y+34,428,17,3)
