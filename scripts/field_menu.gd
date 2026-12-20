extends RefCounted
var page=""
var cursor=0
var labels=["pause_title","pause_load","pause_save","pause_options","pause_about","pause_cancel"]

var archive_index=-1

func open(g,archive=false):
 if g.mode=="field":g.slots.pending=g.slots.capture(g)
 page="archive" if archive else "pause"
 cursor=maxi(0,archive_index) if archive else 5
 archive_index=-1
 if archive and not available(g,cursor):cursor=2
 g.stop_repeat()
 g.controls.clear()
 g.mode="pause"
 g.effect("decision_se")
 g.hud.queue_redraw()

func close(g):
 page=""
 g.mode="field"
 g.controls.clear()
 g.hud.queue_redraw()

func available(g,i):
 if i==0:return not g.kit.journal().is_empty()
 if i==1:
  # S75 unlocks before V25 reaches 24. Preserve access in chapter-two saves.
  return bool(g.combat.state.flags.get("75",0)) or g.second.progress()>=24
 return true

func rows(g):
 if page=="archive":return range(5).map(func(i):return heading(g,7) if i==1 else g.texts.menu("footer",i))+["角色图鉴"]
 if page=="about":return [g.texts.ui("pause_back")]
 if page=="options":
  return [g.texts.ui("battle_speed",{"speed":g.speeds[1]}),g.texts.ui("field_speed",{"speed":g.speeds[0]})]+g.platform.options(g.texts)+[g.texts.ui("audio_off" if g.muted else "audio_on"),g.texts.ui("pause_back")]
 return labels.map(func(id):return g.texts.ui(id))

func back(g):
 if page in ["pause","archive"]:close(g)
 else:
  cursor=3 if page=="options" else 4
  page="pause"

func key(g,k):
 g.hud.queue_redraw()
 if k==KEY_F5:
  g.slots.open(g,true)
  return
 if k in [KEY_F9,KEY_F12] or (page=="pause" and k in [KEY_C,KEY_F]):
  close(g)
  g.key(k)
  return
 if page=="archive":
  if k==KEY_F:
   close(g)
   return
  if k in [KEY_LEFT,KEY_A]:k=KEY_UP
  if k in [KEY_RIGHT,KEY_D]:k=KEY_DOWN
 if k==KEY_ESCAPE:
  back(g)
  return
 var total=rows(g).size()
 if k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
  var direction=-1 if k in [KEY_UP,KEY_W] else 1
  cursor=posmod(cursor+direction,total)
  while page=="archive" and not available(g,cursor):cursor=posmod(cursor+direction,total)
  g.effect("cursor_se")
  return
 var ok=k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_Z]
 if page=="options" and cursor<total-1:
  if cursor<2 and k in [KEY_PLUS,KEY_KP_ADD,KEY_EQUAL,KEY_MINUS,KEY_KP_SUBTRACT]:k=KEY_LEFT if k in [KEY_MINUS,KEY_KP_SUBTRACT] else KEY_RIGHT
  if not ok and k not in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:return
  var step=-1 if k in [KEY_LEFT,KEY_A] else 1
  if cursor<2:g.change_speed(1-cursor,step)
  elif cursor==total-2:g.toggle_audio()
  else:g.platform.change(g,cursor+4,step)
  return
 if not ok:return
 if page=="archive":
  if not available(g,cursor):return
  if cursor==5:
   g.open_gallery()
   g.effect("decision_se")
   return
  close(g)
  if cursor==1:focus=CONTENT
  g.open_section(6+cursor)
  if g.mode!="field":archive_index=cursor
  return
 if page!="pause":
  back(g)
  return
 match cursor:
  0:
   close(g)
   g.key(KEY_F12)
  1:g.slots.open(g,false)
  2:g.slots.open(g,true)
  3,4:
   page="options" if cursor==3 else "about"
   cursor=0
  5:close(g)

func area(i,_count):
 if page=="options":return Rect2(313,144+49*i,654,44)
 if page=="about":return Rect2(440,473,400,44)
 return Rect2(621,199+i*56,397,48)

func shortcut_area(i):
 return Rect2(270+158*i,494,148,42)

func draw(h,g):
 var ui=h.moon
 h.box(0,0,1280,720,Color("050b1aba"))
 var list=rows(g)
 if page=="options":
  ui.plate(282,63,716,594,true)
  h.skin.moon(333,102,22)
  h.txt(369,114,g.texts.ui("pause_options"),29,h.PAPER,h.serif)
  h.draw_string(h.font,Vector2(540,111),"←→ 调整    Enter 切换    Esc 返回",2,412,16,h.DIM)
  h.rule(315,131,650)
  for i in list.size():
   var rect=area(i,list.size())
   var y=rect.position.y
   var active=i==cursor
   if active:h.skin.ribbon(313,y,654,44,h.skin.red,true)
   elif i in [1,4,7]:h.rule(338,y+46,600)
   var parts=list[i].replace("　"," ").split(" ",false)
   var label=parts[0]
   if i==list.size()-1:
    h.draw_string(h.font,Vector2(313,y+29),list[i],1,654,18,h.PAPER)
    continue
   var value=" ".join(parts.slice(1))
   ui.fit(label,346,y+29,254,19)
   if i in [0,1,5]:
    var count=10 if i==5 else 4
    var level=g.platform.voice/10 if i==5 else g.speeds[1-i]
    for n in count:
     h.box(586+n*150./count,y+19,150./count-4,7,Color("7de3ce") if n<level else Color("415672"))
   if active:
    h.txt(777,y+30,"‹",23,h.GOLD)
    h.txt(925,y+30,"›",23,h.GOLD)
   h.draw_string(h.font,Vector2(788,y+29),value,1,136,16 if value.length()>10 else 18,h.GOLD if active else h.PAPER)
  h.draw_string(h.font,Vector2(302,621),"F11  切换窗口与全屏" if cursor in [2,3] else "设置将自动保存",1,676,16,h.DIM)
  return
 if page=="about":
  ui.plate(353,161,574,390,true)
  h.skin.moon(640,237,43)
  h.skin.drift(383,185,514,260,21)
  var credits=g.texts.ui("pause_credits").split("\n")
  for i in credits.size():
   h.draw_string(h.serif if i==0 else h.font,Vector2(378,340+45*i),credits[i],1,524,26 if i==0 else 18,h.GOLD if i==0 else h.PAPER)
  ui.row(440,473,400,list[0],true)
  return
 ui.plate(226,107,828,506,true)
 h.skin.moon(279,152,24)
 h.txt(318,164,g.texts.ui("pause_"+page),30,h.PAPER,h.serif)
 h.draw_string(h.font,Vector2(614,159),g.texts.location(g.map_id,g.m.name),2,396,20,h.GOLD)
 h.rule(263,180,754)
 h.box(594,204,1,324,Color("677b8c85"))
 var archive=page=="archive"
 if archive:
  h.skin.glow(420,302,122,Color("a677c665"))
  h.skin.drift(263,214,310,280,18)
  for radius in [66,73]:
   h.draw_arc(Vector2(420,302),radius,0,TAU,96,Color(h.GOLD,.55),1,true)
  h.draw_set_transform(Vector2(420,302),0,Vector2.ONE*2.25)
  h.skin.emblem(cursor,Vector2.ZERO)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  h.draw_string(h.serif,Vector2(264,431),list[cursor],1,312,28,h.GOLD)
  var detail=["重温旅途中已经读过的对话","查看潜能树，分配潜能点","查阅已收录的敌人资料","查看委托内容与当前目标","查看称号条件和奖励","欣赏已收录的角色立绘"]
  h.draw_string(h.font,Vector2(256,478),detail[cursor],1,328,17,h.DIM)
 else:
  h.txt(270,233,"同行成员",19,h.GOLD)
  for i in mini(g.combat.members().size(),3):
   var a=g.combat.stats(i)
   var y=286+i*73
   g.combat.ring.face(h,a,Vector2(301,y),28)
   ui.fit(g.texts.unit(a),346,y-1,208,19)
   h.txt(347,y+23,"Lv. %d"%a.level,16,h.DIM)
  for i in 2:
   var pos=shortcut_area(i).position
   h.skin.ribbon(pos.x,pos.y,148,42,Color("27425a"),false)
   h.skin.hotkey(pos.x+17,pos.y+9,["C","F"][i])
   ui.fit([heading(g,ORDER[0]),g.texts.ui("pause_archive")][i],pos.x+53,pos.y+27,85,16)
 for i in list.size():
  var locked=archive and not available(g,i)
  var rect=area(i,list.size())
  var tail=("未解锁" if locked else "") if archive else ["F12","F9","F5","","","Esc"][i]
  ui.row(621,rect.position.y,397,list[i],i==cursor,tail,"",48,null,false,locked)
 h.rule(263,555,754)
 h.draw_string(h.font,Vector2(258,589),"↑↓ 选择      Enter 确认      Esc 返回",1,764,17,h.DIM)

const ORDER=[1,0,2,3,4]
func sections(g):
 return [1,0,2,3,4,7] if available(g,1) else ORDER

func tab(g):
 if g.mode=="systems" and g.sys.tab=="境界之力":return 7
 if g.mode=="bag" and not g.combat.state.has("book_flow"):return 0
 if g.mode=="panel":return 1
 if g.mode=="systems":return ["","","符卡技能","能力增强","物品制作"].find(g.sys.tab)
 return -1

func switch(g,i):
 g.mode="field"
 var pages=sections(g)
 g.open_section(pages[posmod(i,pages.size())])
 g.effect("cursor_se")
 g.hud.queue_redraw()

enum {TABS, GROUPS, CONTENT}
var focus=CONTENT
var from_bag=false

func heading(g,i):
 if i==7:return "潜能觉醒"
 return g.texts.menu("sidebar",i).get_slice(":",0).strip_edges()

func navigate(g,k):
 var i=tab(g)
 if i<0:return false
 if i==7 and focus==CONTENT and (g.lessons.awakening.page!=g.lessons.awakening.ROSTER or archive_index>=0):return false
 g.hud.queue_redraw()
 if g.mode=="systems" and (g.sys.confirming or g.sys.craft_warning!=""):return false
 if k==KEY_ESCAPE:
  if focus==TABS:close(g)
  elif from_bag:
   g.mode="bag"
   g.kit.slot=-1
   g.kit.picking=false
   from_bag=false
  elif (i==0 and g.kit.bag_target) or (i==1 and g.kit.slot>=0):return false
  elif i in [0,4] and focus==CONTENT:focus=GROUPS
  else:
   focus=TABS
   g.sys.pending.fill(0)
   g.kit.notice=""
  return true
 if focus==CONTENT:return false
 if i==4 and focus==GROUPS and k in [KEY_LEFT,KEY_RIGHT,KEY_TAB]:
  g.sys.select_craft_group(g.sys.craft_group+(-1 if k==KEY_LEFT else 1))
  return true
 if k in [KEY_DOWN,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_Z]:
  focus=GROUPS if focus==TABS and i in [0,4] else CONTENT
  g.effect("decision_se")
 elif k==KEY_UP:focus=TABS
 elif k in [KEY_LEFT,KEY_RIGHT]:
  if focus==GROUPS:return false
  switch(g,sections(g).find(i)+(-1 if k==KEY_LEFT else 1))
 return true

func tabs(h,g):
 var active=tab(g)
 if active<0:return
 var pages=sections(g)
 for slot in pages.size():
  var i=pages[slot]
  var x=652-88*pages.size()+176*slot
  var on=i==active
  var y=42 if on and focus==TABS else (36 if on else 32)
  var rim=h.GOLD if on else Color("9388a8")
  var points=PackedVector2Array([Vector2(x,-2),Vector2(x,y),Vector2(x+80,y+3 if on else y),Vector2(x+160,y),Vector2(x+160,-2)])
  h.draw_polygon(points,PackedColorArray([Color("7e2646"),Color("95304d"),Color("b74460"),Color("95304d"),Color("7e2646")]) if on else PackedColorArray([Color("122339")]))
  h.draw_polyline(points,rim,1.4,true)
  for dx in [5,155]:h.draw_line(Vector2(x+dx,0),Vector2(x+dx,y-3),Color(rim,.55),1,true)
  h.draw_string(h.font,Vector2(x,25 if on else 22),heading(g,i),1,160,17,h.PAPER if on else Color("c4d4de"))
  if on and focus==TABS:h.jewel(x+80,y+3,5,h.GOLD)

func pointer(g,pos):
 if g.mode=="chapters" or (g.mode=="book" and g.back!="field"):
  var first=int(g.page/10)*10
  for i in range(first,mini(first+10,g.entries().size())):
   if Rect2(74,131+46*(i-first),570,43).has_point(pos):
    if g.page==i:g.player_key(KEY_ENTER)
    else:
     g.page=i
     g.effect("cursor_se")
     g.hud.queue_redraw()
    break
  return true
 if g.mode=="assists":return g.lessons.pointer(g,pos)
 var tree=g.lessons.awakening
 if tree.active(g) and (g.mode=="talents" or tree.page!=tree.ROSTER):return tree.pointer(g,pos)
 if g.mode=="rewards":return g.hud.awards.pointer(g,pos)
 if g.mode=="systems" and g.sys.craft_warning!="":
  if g.sys.warning_button().has_point(pos):g.player_key(KEY_ENTER)
  return true
 if g.mode=="systems" and g.sys.confirming:
  for j in 2:
   if g.sys.confirm_rect(j).has_point(pos):
    g.sys.confirm_yes=j==0
    g.player_key(KEY_ENTER)
  return true
 if g.mode=="pause":
  if page=="pause":
   for i in 2:
    if shortcut_area(i).has_point(pos):
     key(g,[KEY_C,KEY_F][i])
     return true
  var n=rows(g).size()
  for i in n:
   if page=="archive" and not available(g,i):continue
   if area(i,n).has_point(pos):
    cursor=i
    key(g,KEY_LEFT if page=="options" and pos.x>=757 and pos.x<811 and i<n-1 else KEY_ENTER)
    break
  return true
 if tab(g)<0:return false
 var count=sections(g).size()
 var left=652-88*count
 if tab(g)>=0 and Rect2(left,0,176*count-16,45).has_point(pos):
  switch(g,int((pos.x-left)/176))
  from_bag=false
  focus=CONTENT
  return true
 if tab(g)>=0:focus=CONTENT
 if tab(g)==3:
  if Rect2(56,110,338,500).has_point(pos):g.player_key(KEY_TAB)
  for i in 5:
   if not Rect2(421,183+65*i,306,60).has_point(pos):continue
   g.sys.index=i
   if pos.x>=663:g.player_key(KEY_RIGHT)
   elif pos.x>=564 and pos.x<=615:g.player_key(KEY_LEFT)
   g.hud.queue_redraw()
  return true
 return false

func inlay(h,coords,fill):
 var line=PackedVector2Array()
 for i in range(0,coords.size(),2):line.append(Vector2(coords[i],coords[i+1]))
 h.draw_colored_polygon(line,fill)
 line.append(line[0])
 h.draw_polyline(line,h.GOLD,1.6,true)

func symbol(h,i):
 if i==7:
  h.skin.emblem(1,Vector2(80,64))
  return
 var tint=Color(["bb6176","7e85bc","ab679f","58b7b1","64a2cc"][i])
 h.draw_set_transform(Vector2(80,64))
 for r in range(44,24,-2):h.draw_circle(Vector2.ZERO,r,Color(tint,.035))
 match i:
  0: # tied travel purse
   inlay(h,[-10,-12,-17,-24,-6,-21,0,-26,8,-21,17,-24,10,-12,22,4,23,14,16,22,0,25,-16,22,-23,14,-22,4],tint)
   h.draw_line(Vector2(-13,-11),Vector2(13,-11),h.GOLD,4,true)
   h.draw_circle(Vector2(0,7),10,h.GOLD)
   h.draw_rect(Rect2(-3,4,6,6),tint)
   h.draw_polyline(PackedVector2Array([Vector2(10,-10),Vector2(25,-8),Vector2(27,3)]),h.GOLD,2,true)
  1: # portrait framed by a mirror
   h.draw_arc(Vector2.ZERO,25,0,TAU,64,h.GOLD,2,true)
   h.draw_circle(Vector2(0,-7),10,h.PAPER)
   inlay(h,[-18,16,-13,8,-6,5,0,12,6,5,13,8,18,16,9,22,0,24,-9,22],tint)
   h.draw_line(Vector2(-6,5),Vector2(5,20),h.GOLD,2,true)
  2:
   inlay(h,[-26,-15,-4,-25,12,12,-10,22],Color("55446f"))
   inlay(h,[0,-24,24,-17,12,25,-12,18],tint)
   h.skin.star(6,0,10,h.PAPER)
   h.skin.star(13,-10,4,h.GOLD)
  3:
   inlay(h,[0,-27,15,-6,0,14,-15,-6],tint)
   inlay(h,[0,-27,0,14,-8,-6],Color("c4fff1"))
   for y in [12,21]:
    h.draw_polyline(PackedVector2Array([Vector2(-23,y-9),Vector2(0,y+4),Vector2(23,y-9)]),h.GOLD,2.5,true)
  4:
   inlay(h,[-8,-23,8,-23,8,-9,22,14,18,22,-18,22,-22,14,-8,-9],Color("454169"))
   inlay(h,[-10,0,1,3,11,0,19,14,16,19,-16,19,-19,14],tint)
   h.draw_line(Vector2(-12,-23),Vector2(12,-23),h.GOLD,4,true)
   for v in [Vector2(-6,10),Vector2(4,14),Vector2(0,-6)]:h.draw_circle(v,2,h.PAPER)
 h.draw_set_transform(Vector2.ZERO)
