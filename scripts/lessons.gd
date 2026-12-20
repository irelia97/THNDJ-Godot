extends RefCounted
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/lessons.json"))
var awakening=preload("res://scripts/awakening.gd").new()
var actor=0
var cursor=0

var from_menu=false
func open(g,scene,menu=false):
 from_menu=menu
 actor=0
 cursor=0
 g.mode=scene
 if scene=="talents":awakening.open(g,true)
 g.stop_repeat()

func choices(g):
 var rows=[]
 for i in db.assists.size():
  if g.combat.state.unlocked_assists.get(str(i),false):rows.append(i)
 return rows

func input(g,k,step,ok):
 g.hud.queue_redraw()
 if step:g.effect("cursor_se")
 if k==KEY_ESCAPE:
  if from_menu:
   g.mode="systems"
   from_menu=false
  else:g.advance()
  return
 if k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
  actor=posmod(actor+step,g.combat.members().size())
  return
 var rows=choices(g)
 if rows.is_empty():return
 cursor=posmod(cursor+step,rows.size())
 if not ok:return
 var s=g.combat.state
 var index=rows[cursor]
 if not s.has("assists"):s.assists=[-1,-1,-1,-1]
 var previous=s.assists.find_custom(func(v):return int(v)==index)
 if previous>=0:s.assists[previous]=-1
 if previous!=actor:s.assists[actor]=index
 g.effect("cancel_se" if previous==actor else "decision_se")

func seat(i):
 return Rect2(77,191+i*89,374,77)
func aid(i):
 return Rect2(494,147+i*60,334,52)
const ACTION=Rect2(496,521,328,55)
func pointer(g,pos):
 for i in g.combat.members().size():
  if seat(i).has_point(pos):actor=i
 for i in choices(g).size():
  if aid(i).has_point(pos):cursor=i
 if ACTION.has_point(pos):g.player_key(KEY_ENTER)
 g.hud.queue_redraw()
 return true

func draw(g,h):
 var ui=h.moon
 var slots=g.combat.state.get("assists",[])
 var rows=choices(g)
 ui.title(g.texts.ui(g.mode),"","↑↓ 选择援护    ←→ 切换角色    Enter 装备或卸下    Esc 返回",0)
 ui.plate(56,110,416,501)
 h.txt(88,159,"队伍配置",24,h.GOLD,h.serif)
 h.rule(88,174,350)
 for i in g.combat.members().size():
  var rect=seat(i)
  var y=rect.position.y
  var unit=g.combat.stats(i)
  var support=int(slots[i]) if i<slots.size() else -1
  if i==actor:h.skin.ribbon(77,y,374,77,h.skin.red,true)
  else:h.box(98,y+80,332,1,Color("34475c"))
  g.combat.ring.face(h,unit,Vector2(130,y+38),27)
  ui.fit(g.texts.unit(unit),176,y+33,242,20)
  var caption=g.texts.text("assist/%d/name"%support,db.assists[support].name) if support>=0 and support<db.assists.size() else "未装备"
  ui.fit(caption,176,y+59,239,16,h.GOLD if support>=0 else h.DIM)
 ui.plate(484,110,738,501)
 if rows.is_empty():
  ui.fit(ui.label("locked"),526,204,600)
  return
 for i in rows.size():
  var n=rows[i]
  var equipped=slots.find_custom(func(v):return int(v)==n)
  var tail="待命"
  if equipped>=0 and equipped<g.combat.members().size():tail=g.texts.unit(g.combat.stats(equipped))
  ui.row(494,aid(i).position.y,334,g.texts.text("assist/%d/name"%n,db.assists[n].name),i==cursor,tail,"",52)
 var n=rows[cursor]
 var row=db.assists[n]
 var owner=slots.find_custom(func(v):return int(v)==n)
 var art=h.portraits.portrait(g,["003","005"][n])
 var frame=Rect2(852,148,344,414)
 h.draw_texture_rect_region(art[0],frame,art[1])
 h.draw_rect(frame,h.GOLD,false,1.5)
 for p in [frame.position,frame.end,Vector2(852,562),Vector2(1196,148)]:h.skin.star(p.x,p.y,7,h.GOLD)
 h.skin.butterfly(1024,562,12,-.3)
 ui.fit(g.texts.text("assist/%d/name"%n,row.name),517,329,297,27,h.GOLD)
 h.rule(517,348,284)
 h.txt(518,387,"全队生效" if row.party else "仅装备者生效",17,Color("8cead6"))
 ui.body(g.texts.text("assist/%d/desc"%n,row.desc),518,429,291,19,3)
 h.skin.ribbon(496,521,328,55,h.skin.red,true)
 var label="卸下援护" if owner==actor else ("转交给" if owner>=0 else "装备给")+g.texts.unit(g.combat.stats(actor))
 h.draw_string(h.font,Vector2(496,555),label,1,328,19,h.PAPER)
