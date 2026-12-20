extends RefCounted
# Scene_TalentsMenu / Scene_Talents, MOD scripts 236–239.
enum {ROSTER, TREE, HELP, CONFIRM}
# TALENT_DISPLAY_ORDER overrides declaration order on these tiers.
const ORDER={"强效坚韧":0,"蓬莱之火":1,"杀意回复":2,
 "脉冲之星":0,"符力掌握":1,"机械拆解":2,
 "灵体分流":0,"幻想光波":1,"高维空间":2}
var page=ROSTER
var heroes=[]
var actor=0
var branches=[]
var rows=[]
var branch=0
var cursors=[]
var scheme=[]
var choice=1
var warning=""
var areas={}
var view=preload("res://scripts/awakening_view.gd").new()

func active(g):
 return g.mode=="talents" or (g.mode=="systems" and g.sys.tab=="境界之力")

func open(g,tutorial):
 heroes.clear()
 for i in g.combat.members().size():
  if g.combat.F.has_id(g.combat.db.talent_users,g.combat.members()[i]):heroes.append(i)
 scheme.clear()
 areas.clear()
 page=TREE if tutorial and not heroes.is_empty() else ROSTER
 if not heroes.is_empty():select(g,heroes[0])

func select(g,slot):
 actor=slot
 branch=0
 warning=""
 branches.clear()
 rows.clear()
 cursors.clear()
 var owner=1+(int(g.combat.members()[actor])-1)%2
 for name in g.lessons.db.trees:
  if g.lessons.db.trees[name]!=owner:continue
  branches.append(name)
  var ids=[]
  for n in g.sys.db.talents.size():
   if g.sys.db.talents[n][0]==name:ids.append(n)
  var data=g.sys.db.talents
  ids.sort_custom(func(x,y):
   if data[x][2]!=data[y][2]:return data[x][2]<data[y][2]
   return ORDER.get(data[x][1],x)<ORDER.get(data[y][1],y))
  rows.append(ids)
  cursors.append(0)

func selected():
 return rows[branch][cursors[branch]]

func id(g):
 return str(int(g.combat.members()[actor]))

func points(g):
 return int(g.combat.state.get("tp",{}).get(id(g),0))-scheme.size()

func ranks(g):
 var result=g.combat.state.get("talents",{}).get(id(g),{}).duplicate()
 for n in scheme:
  var name=g.sys.db.talents[n][1]
  result[name]=result.get(name,0)+1
 return result

func spent(g,tree,levels):
 var total=0
 for n in rows[tree]:total+=levels.get(g.sys.db.talents[n][1],0)
 return total

func locked(g,n,levels,available):
 var t=g.sys.db.talents[n]
 if levels.get(t[1],0)>=t[3]:return "已达到最高等级"
 var needed=g.lessons.db.levels[t[0]][int(t[2])-1]-spent(g,branches.find(t[0]),levels)
 if needed>0:return "本系还需投入 %d 点"%needed
 var requirements=g.kit.rules.prereq[t[1]]
 for parent in requirements:
  if levels.get(parent,0)<requirements[parent]:return "需要%s达到 %d 级"%[parent,requirements[parent]]
 if available<=0:return "潜能点不足"
 return ""

func layer(g,tree,tier):
 return rows[tree].filter(func(n):return g.sys.db.talents[n][2]==tier)

func move_cursor(g,k,step):
 var list=rows[branch]
 var n=selected()
 var tier=int(g.sys.db.talents[n][2])
 var delta=step
 if k in [KEY_DOWN,KEY_UP] and tier+step in range(1,6):
  var src=layer(g,branch,tier)
  var dst=layer(g,branch,tier+step)
  var col=src.find(n)
  # Match the source's integer column offsets on uneven rows.
  var width=0
  for j in range(1,6):width=maxi(width,layer(g,branch,j).size())
  var offset=width%2
  if step>0:
   delta=clampi(offset+(src.size()-1)/2+dst.size()/2,src.size()-col,src.size()-col+dst.size()-1)
  else:
   delta=-clampi(offset+src.size()/2+(dst.size()-1)/2,col+1,dst.size()+col)
 cursors[branch]=posmod(cursors[branch]+delta,list.size())

func commit(g):
 var state=g.combat.state
 if points(g)<0:return false
 var levels=state.get("talents",{}).get(id(g),{}).duplicate()
 for n in scheme:
  if locked(g,n,levels,1)!="":return false
  var name=g.sys.db.talents[n][1]
  levels[name]=levels.get(name,0)+1
 if not state.has("talents"):state.talents={}
 state.talents[id(g)]=levels
 state.tp[id(g)]=points(g)
 scheme.clear()
 g.effect("learn_se")
 return true

func input(g,key,step,ok):
 var k={KEY_W:KEY_UP,KEY_S:KEY_DOWN,KEY_A:KEY_LEFT,KEY_D:KEY_RIGHT}.get(key,key)
 var back=k==KEY_ESCAPE
 var turn=int(k in [KEY_R,KEY_PAGEDOWN])-int(k in [KEY_Q,KEY_PAGEUP])
 warning=""
 g.hud.queue_redraw()
 if page==CONFIRM:
  if back:
   page=TREE
   g.effect("cancel_se")
  elif step:
   choice=posmod(choice+step,3)
   g.effect("cursor_se")
  elif ok:
   page=TREE
   if choice==0:
    if not commit(g):
     warning="方案已失效，请撤销后重新分配"
     g.effect("buzzer_se")
   else:
    if choice==1:scheme.pop_back()
    else:scheme.clear()
    g.effect("cancel_se")
  return
 if page==ROSTER:
  if back:
   g.effect("cancel_se")
   if g.mode=="talents":g.advance()
   else:g.mode="field"
  elif k==KEY_TAB and g.mode=="systems":
   if g.combat.state.get("unlocked_assists",{}).values().has(true):g.lessons.open(g,"assists",true)
   else:
    warning=g.kit.text("aid_locked")
    g.effect("buzzer_se")
  elif not heroes.is_empty():
   if turn or k in [KEY_LEFT,KEY_RIGHT]:
    select(g,heroes[posmod(heroes.find(actor)+turn+step,heroes.size())])
    g.effect("cursor_se")
   elif ok:
    select(g,actor)
    page=TREE
    g.effect("decision_se")
  return
 if page==HELP and (step or turn or back):
  page=TREE
  g.effect("cancel_se")
  return
 if back:
  page=ROSTER if scheme.is_empty() else CONFIRM
  choice=1
  g.effect("cancel_se")
 elif turn:
  branch=posmod(branch+turn,branches.size())
  g.effect("cursor_se")
 elif step:
  move_cursor(g,k,step)
  g.effect("cursor_se")
 elif ok:
  if page==TREE:
   page=HELP
   g.effect("decision_se")
  else:
   warning=locked(g,selected(),ranks(g),points(g))
   if warning=="":
    scheme.append(selected())
    g.effect("decision_se")
   else:g.effect("buzzer_se")

func pointer(g,pos):
 for rect in areas:
  if not rect.has_point(pos):continue
  var hit=areas[rect]
  if hit[0]!=page:continue
  if page==CONFIRM:choice=hit[1]
  elif page==ROSTER:select(g,hit[1])
  else:
   if hit[1]!=branch or hit[2]!=cursors[branch]:
    branch=hit[1]
    cursors[branch]=hit[2]
    page=TREE
    warning=""
    g.effect("cursor_se")
    g.hud.queue_redraw()
    return true
  g.player_key(KEY_ENTER)
  break
 return true

