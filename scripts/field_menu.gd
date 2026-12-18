extends RefCounted
var page=""
var cursor=0
var labels=["pause_title","pause_load","pause_save","pause_options","pause_about","pause_cancel"]

var archive_index=-1

func open(g,archive=false):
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
 if i==1:return bool(g.combat.state.flags.get("75",0))
 return true

func rows(g):
 if page=="archive":return range(5).map(func(i):return g.texts.menu("footer",i))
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
 if k in [KEY_F5,KEY_F9,KEY_F12]:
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
  close(g)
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
  1:
   close(g)
   g.restore()
  2:
   close(g)
   g.key(KEY_F5)
  3,4:
   page="options" if cursor==3 else "about"
   cursor=0
  5:close(g)

func area(i,count):
 return Rect2(448,360-count*25+38+i*50+(50 if page=="about" else 0),384,44)

func draw(h,g):
 h.box(0,0,1280,720,Color("080e1cae"))
 var list=rows(g)
 var half=80+25*list.size()+(60 if page=="about" else 0)
 g.combat.ring.decor.panel(h,417,360-half,446,2*half,true)
 var y=407-half
 h.skin.moon(485,y-9,17)
 h.draw_string(h.serif,Vector2(515,y),g.texts.ui("pause_"+page),1,250,26,h.GOLD)
 h.rule(462,y+18,356)
 if page=="about":h.moon.body(g.texts.ui("pause_credits"),474,y+54,342,17,4)
 for i in list.size():
  if page=="archive" and not available(g,i):continue
  var rect=area(i,list.size())
  if i==cursor:h.skin.ribbon(rect.position.x,rect.position.y,rect.size.x,44,h.skin.red,true)
  if page=="archive":
   h.skin.emblem(i,rect.position+Vector2(55,22))
  h.draw_string(h.font,rect.position+Vector2(12,29),list[i],1,360,18,h.PAPER)

const ORDER=[1,0,2,3,4]
func tab(g):
 if g.mode=="bag" and not g.combat.state.has("book_flow"):return 0
 if g.mode=="panel":return 1
 if g.mode=="systems":return ["","","符卡技能","能力增强","物品制作"].find(g.sys.tab)
 return -1

func switch(g,i):
 g.mode="field"
 g.open_section(ORDER[posmod(i,ORDER.size())])
 g.effect("cursor_se")
 g.hud.queue_redraw()

enum {TABS, GROUPS, CONTENT}
var focus=CONTENT
var from_bag=false

func heading(g,i):
 return g.texts.menu("sidebar",i).get_slice(":",0).strip_edges()

func navigate(g,k):
 var i=tab(g)
 if i<0:return false
 g.hud.queue_redraw()
 if i==3 and g.sys.confirming:return false
 if k==KEY_ESCAPE:
  if focus==TABS:close(g)
  elif from_bag:
   g.mode="bag"
   g.kit.slot=-1
   g.kit.picking=false
   from_bag=false
  elif (i==0 and g.kit.bag_target) or (i==1 and g.kit.slot>=0):return false
  elif i==0 and focus==CONTENT:focus=GROUPS
  else:
   focus=TABS
   g.sys.pending.fill(0)
   g.kit.notice=""
  return true
 if focus==CONTENT:return false
 if k in [KEY_DOWN,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_Z]:
  focus=GROUPS if focus==TABS and i==0 else CONTENT
  g.effect("decision_se")
 elif k==KEY_UP:focus=TABS
 elif k in [KEY_LEFT,KEY_RIGHT]:
  if focus==GROUPS:return false
  switch(g,ORDER.find(i)+(-1 if k==KEY_LEFT else 1))
 return true

func tabs(h,g):
 var active=tab(g)
 if active<0:return
 for slot in ORDER.size():
  var i=ORDER[slot]
  var x=212+176*slot
  var on=i==active
  var y=45 if on and focus==TABS else (39 if on else 33)
  var rim=h.GOLD if on else Color("9388a8")
  var points=PackedVector2Array([Vector2(x,-2),Vector2(x,y),Vector2(x+80,y-9),Vector2(x+160,y),Vector2(x+160,-2)])
  h.draw_polygon(points,PackedColorArray([Color("85355b"),Color("ce7299"),Color("b6537c"),Color("ce7299"),Color("85355b")]) if on else PackedColorArray([Color("383454")]))
  h.draw_polyline(points,rim,1.4,true)
  for dx in [5,155]:h.draw_line(Vector2(x+dx,0),Vector2(x+dx,y-3),Color(rim,.55),1,true)
  h.draw_string(h.font,Vector2(x,24 if on else 19),heading(g,i),1,160,16,h.PAPER if on else Color("e2d9ee"))

func pointer(g,pos):
 if tab(g)==3 and g.sys.confirming:
  for j in 2:
   if g.sys.confirm_rect(j).has_point(pos):
    g.sys.confirm_yes=j==0
    g.player_key(KEY_ENTER)
  return true
 if g.mode=="pause":
  var n=rows(g).size()
  for i in n:
   if page=="archive" and not available(g,i):continue
   if area(i,n).has_point(pos):
    cursor=i
    key(g,KEY_ENTER)
    break
  return true
 if tab(g)>=0 and Rect2(212,0,864,45).has_point(pos):
  switch(g,int((pos.x-212)/176))
  from_bag=false
  focus=CONTENT
  return true
 if tab(g)>=0:focus=CONTENT
 return false

func inlay(h,coords,fill):
 var line=PackedVector2Array()
 for i in range(0,coords.size(),2):line.append(Vector2(coords[i],coords[i+1]))
 h.draw_colored_polygon(line,fill)
 line.append(line[0])
 h.draw_polyline(line,h.GOLD,1.6,true)

func symbol(h,i):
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
