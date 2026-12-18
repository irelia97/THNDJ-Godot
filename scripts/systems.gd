extends RefCounted
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/systems.json"))
var g
var index=0
var actor=0
var book_page=0
var book_skill=-1
var quantity=1
var target=0
var tab=""
var note=""
var stalls={}
var icons=["retro","talent","collect","log","title"]
func init():
 var s=g.combat.state
 if not s.has("spent"):s.spent={}
 if not s.has("recipes"):
  s.recipes=[]
 if not s.has("tastes"):s.tastes={}
 if not s.has("bonus"):s.bonus={}
 if not s.has("tasted"):s.tasted=false
 for id in g.town.db.stores:
  for r in g.town.db.stores[id]:
   if not s.shops.has(r.name):s.shops[r.name]=r.stock
 stalls={}
 for id in db.vendors:
  var row=db.vendors[id]
  if row[0]!=g.map_id:continue
  var k=int(row[2]*g.m.w+row[1])
  # The fisherman's south tile is water. Stand to his east, on the bank.
  stalls[id]=g.nearest(row[1]+1,row[2]) if id=="13" else g.nearest(row[1],row[2]+(2 if id=="2" else 1))
  if not g.npcs.any(func(n):return n[0]==k):g.actor(row[3],k)
var confirming=false
var confirm_yes=true
func open(name):
 confirming=false
 g.mode="systems"
 pending.fill(0)
 tab=name
 book_page=0
 book_skill=-1
 quantity=1
 target=0
 actor=0
 index=0
 note=""
func meet():
 for id in stalls:
  var anchor=stalls[id]
  if id=="13":
   var fisher=db.vendors[id]
   anchor=int(fisher[1]+fisher[2]*g.m.w)
  if g.at(g.cell).distance_to(g.at(anchor))>1.6:continue
  if id=="2":g.town.restaurant()
  else:g.town.visit(id)
  return true
 return false
func meal(all):
 var s=g.combat.state
 var cost=1875 if all else (150 if s.tasted else 0)
 if s.gold<cost:
  note="老板娘   钱不够，我们这里可是不赊账的。"
  return
 s.tasted=true
 s.gold-=cost
 g.combat.recover(0)
 var roll=randi_range(0,10)
 if not all:s.variables["29"]=roll
 var count=0
 for i in 10:
  if (all or roll==i) and not float(i) in s.recipes and not i in s.recipes:
   s.recipes.append(i)
   count+=1
 note="学会 %d 份配方"%count if all else ("品尝了没有特色的料理" if roll==10 else g.texts.item(db.recipes[roll].name)+("   已学会" if count else "   已知配方"))
 if tab=="室江餐馆" and g.mode=="systems":g.town.serve(all,false)
func craft(i,n=1):
 if n<1:return
 var s=g.combat.state
 var r=db.recipes[i]
 if not s.recipes.has(i) and not s.recipes.has(float(i)):
  note="请先在室江餐馆学习配方"
  return
 for need in r.needs:
  if s.loot.get(need[0],0)<need[1]*n:
   note="还缺 "+need[0]
   return
 if s.loot.get(r.name,0)+n>g.combat.item_limit():
  note="已达持有上限"
  return
 for need in r.needs:s.loot[need[0]]-=need[1]*n
 g.combat.gain(r.name,n)
 note=g.texts.ui("craft_ok",{"item":g.texts.item(r.name)})+" × %d"%n
func gain(r,n):
 return g.combat.F.food_gain(r.gain,n,int(g.combat.state.get("game_round",0)))
func eat(i,who):
 var s=g.combat.state
 var r=db.recipes[i]
 if s.loot.get(r.name,0)<1:
  note="没有成品"
  return
 if r.stat==0:
  g.kit.recipient=who
  g.kit.use_item(g.kit.product(r.name))
  note=g.kit.notice
  return
 var id=str(g.combat.members()[who])
 var key=id+"/"+str(int(r.id))
 var n=int(s.tastes.get(key,0))+1
 s.tastes[key]=n
 if not s.bonus.has(id):s.bonus[id]=[0,0,0,0,0,0]
 s.bonus[id][int(r.stat)-1]+=gain(r,n)
 s.loot[r.name]-=1
 g.effect("item_recover")
 note=g.texts.unit(g.combat.stats(who))+"   "+["体力","灵力","力量","灵巧","速度","智力"][int(r.stat)-1]+" +"+str(gain(r,n))
func talents():
 var ids=[]
 for n in db.talents.size():
  if g.lessons.db.trees[db.talents[n][0]]==actor+1:ids.append(n)
 return ids
func recover_tasks():
 # A later command on the same branch proves that this grant was reached.
 var state=g.combat.state
 if not state.has("history"):return
 var tasks_seen=state.get("tasks",[]).duplicate()
 for step in g.route:
  for ops in step[7].values():
   for op in ops:
    if op[1]!=355 or not str(op[2][0]).begins_with("get_task("):continue
    var id=op[2][0].substr(9,1)
    if id in tasks_seen:continue
    for other in ops:
     if other[0]<=op[0] or other[3]!=op[3]:continue
     if not state.history.has("%s:%d"%[step[5],other[0]]):continue
     tasks_seen.push_front(id)
     break
 if not tasks_seen.is_empty():state.tasks=tasks_seen

func task_done(key):
 var rows=g.first_tasks[str(key)]
 # The honey errand is granted with its report, without a variable threshold.
 if rows.size()<3:return rows[0][1].contains("任务报告")
 var condition=rows[2]
 return g.combat.state.variables.get(condition[0],0)>=condition[1]

func task_entry(key):
 var rows=g.first_tasks[str(key)]
 return rows[1 if rows.size()>1 and task_done(key) else 0]
func tasks():
 var result=[]
 for key in g.combat.state.get("tasks",[]):
  if g.first_tasks.has(key):result.append(task_entry(key))
 return result
func recipe_ids():
 var learned=g.combat.state.get("recipes",[])
 return range(db.recipes.size()).filter(func(i):return i in learned or float(i) in learned)

func rows():
 var b=g.combat
 match tab:
  "能力增强":return ["体质","力量","灵巧","速度","魔力"]
  "室江餐馆":return ["品尝料理    "+("150 金" if b.state.tasted else "首次免费"),"包场    1875 金","离开"]
  "物品制作":return recipe_ids().map(func(i):return db.recipes[i].name)
  "境界之力":return talents().map(func(i):return g.texts.text("talent/%d/type"%i,db.talents[i][0])+"   "+g.texts.text("talent/%d/name"%i,db.talents[i][1]))
  "符卡技能":
   var list=b.stats(actor).skills.map(func(i):return b.db.skills[str(int(i))].name)
   if actor==0 and b.level()>=2:list.append(g.texts.text("log/spark"))
   return list
  "系统管理":return [g.texts.ui("save"),g.texts.ui("load"),g.texts.ui("music"),g.texts.ui("title"),g.texts.ui("battle_speed",{"speed":g.speeds[1]}),g.texts.ui("field_speed",{"speed":g.speeds[0]})]+g.platform.options(g.texts)
  "旅行手札":return [g.texts.chapter(g.route[g.stage])]+tasks().map(func(t):return t[0])
  "图鉴收集":
   return g.kit.bestiary().map(func(e):return g.texts.unit(e))
 return []
func book_skills():
 var entries=g.kit.bestiary()
 var ids=[]
 if index<entries.size():
  for action in entries[index].actions:
   var id=str(int(action.skill_id))
   if action.kind==1 and id not in ids and g.combat.db.enemy_skills.has(id):ids.append(id)
 return ids

func input(k,step,ok):
 if tab=="能力增强" and confirming:
  if k==KEY_ESCAPE:confirming=false
  elif step:confirm_yes=not confirm_yes
  elif ok or k==KEY_9:
   confirming=false
   if confirm_yes:commit_points()
  return
 if tab=="图鉴收集" and book_skill>=0:
  if k==KEY_ESCAPE:book_skill=-1
  elif step:book_skill=posmod(book_skill+step,book_skills().size())
  return
 if k==KEY_ESCAPE:
  g.mode="field"
  return
 if tab=="图鉴收集":
  if ok and not book_skills().is_empty():
   book_skill=0
   return
  if ok or k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_TAB]:
   book_page=1-book_page
   return
  if k in [KEY_Q,KEY_R]:return
 if tab=="系统管理" and index>=6 and (ok or k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]):
  g.platform.change(g,index,-1 if k in [KEY_LEFT,KEY_A] else 1)
  return
 if tab=="系统管理" and index in [4,5] and (ok or k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]):
  g.change_speed(5-index,-1 if k in [KEY_LEFT,KEY_A] else 1)
  return
 if k==KEY_TAB and tab in ["符卡技能","能力增强"]:k=KEY_R
 if k==KEY_TAB:
  if tab=="境界之力":
   if g.combat.state.get("unlocked_assists",{}).values().has(true):
    g.lessons.open(g,"assists",true)
   else:note=g.kit.text("aid_locked")
  return
 if tab in ["物品制作","符卡技能"] and k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
  if tab=="物品制作":quantity=clampi(quantity+step,1,g.combat.item_limit())
  else:target=posmod(target+step,g.combat.members().size())
  note=""
  return
 if k in [KEY_Q,KEY_R]:
  pending.fill(0)
  actor=posmod(actor+(1 if k==KEY_R else -1),g.combat.members().size() if tab!="境界之力" else 2)
  if tab in ["符卡技能","境界之力"]:index=0
  pulse_row=-1
  target=actor
  note=""
 if tab=="能力增强" and k not in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
  allocate(k,ok)
  return
 if rows().is_empty():return
 if step:
  quantity=1
  index=posmod(index+step,rows().size())
  note=""
 if tab=="物品制作" and k==KEY_C:eat(recipe_ids()[index],actor)
 if not ok:return
 match tab:
  "室江餐馆":
   if index==2:g.mode="field"
   else:meal(index==1)
  "物品制作":craft(recipe_ids()[index],quantity)
  "符卡技能":note=g.kit.skill_use(actor,index,target)
  "境界之力":note=g.kit.text("learned" if g.kit.teach(talents()[index],actor) else "locked_talent")
  "系统管理":
   g.mode="field"
   if index==0:g.key(KEY_F5)
   if index==1:g.restore()
   if index==2:g.key(KEY_F8)
   if index==3:g.key(KEY_F12)
func panel(h):
 h.moon.system_page(self)
func click(pos):
 if minimap_visible and pos.distance_to(Vector2(1172,111))<=96:return KEY_M
 return KEY_ENTER
var minimap_visible=true
func chrome(h):
 if minimap_visible:h.skin.field(self)
 if g.backlog.visible or g.cut.active or g.cinema.active:return
 if g.player.visible:field_status(h)
 var rows=point_notices()
 for i in rows.size():
  var font=g.combat.ring.bold_font(h)
  var alpha=.64+.36*cos(g.clock*4.2)
  var pos=Vector2(32,674-(rows.size()-1-i)*27)
  h.draw_string_outline(font,pos,rows[i],0,-1,19,5,Color("211529",alpha))
  h.draw_string(font,pos,rows[i],0,-1,19,Color("ffe197",alpha))

# Same effective stats and persistent vitals as the out-of-battle item menu.
func field_status(h):
 var ring=g.combat.ring
 var count=g.combat.members().size()
 for i in count:
  var slot=(i+g.train.shown)%count
  var a=g.kit.actor(slot)
  var y=656-69*(count-1-i)
  h.skin.frame(1001,y-30,253,60,Color("151330"),26,i==0,.87)
  ring.face(h,a,Vector2(1031,y),24,false)
  ring.label(h,"Lv.%d"%a.level,1061,y+5,44,14,h.GOLD)
  for j in 2:
   var value=a.hp if j==0 else a.sp
   var cap=a.maxhp if j==0 else a.maxsp
   var color=(Color("ff7362") if value*4<=cap else Color("71e5b5")) if j==0 else Color("84caff")
   var line=y-16+j*24
   ring.label(h,"体力" if j==0 else "灵力",1108,line+6,33,13,color)
   h.draw_string(ring.bold_font(h),Vector2(1140,line+6),"%d / %d"%[value,cap],HORIZONTAL_ALIGNMENT_RIGHT,87,14,h.PAPER if j or value*4>cap else color)
   ring.decor.bar(h,1110,line+13,116,value,cap,color)

func point_notices():
 var members=g.combat.members()
 var s=g.combat.state
 var rows=[]
 for i in members.size():
  var id=str(members[i])
  var talent=s.flags.get("75",0) and not s.flags.get("217",0) and s.get("tp",{}).get(id,0)>0 and g.combat.F.has_id(g.combat.db.talent_users,members[i])
  var stat=unspent(i)>0
  if not stat and not talent:continue
  var values={"actor":g.texts.text("hero/"+id,g.combat.db.heroes[id].name)}
  if stat:rows.append(g.texts.ui("unspent",values))
  if talent:rows.append(g.texts.ui("unspent_talent",values))
 return rows

var pending=[0,0,0,0,0]
func unspent(slot):
 var id=str(g.combat.members()[slot])
 return (g.combat.level(slot)-1)*(5+(g.combat.state.get("game_round",0) if id in ["3","4"] else 0))+int(g.combat.state.variables.get(str(300+int(id)),0))-g.combat.state.spent.get(id,0)
func available():
 return unspent(actor)-pending.reduce(func(a,b):return a+b,0)
var pulse_row=-1
var pulse_direction=0
var pulse_until=0
func allocate(k,ok):
 if k in [KEY_LEFT,KEY_RIGHT]:
  pulse_row=index
  pulse_direction=1 if k==KEY_RIGHT else -1
  pulse_until=Time.get_ticks_msec()+175
 if k>=KEY_1 and k<=KEY_5:index=k-KEY_1
 if k==KEY_RIGHT or (k>=KEY_1 and k<=KEY_5):
  if available()>0:pending[index]+=1
 if k==KEY_LEFT:pending[index]=maxi(0,pending[index]-1)
 note=""
 if (ok or k==KEY_9) and pending.max()>0:
  confirming=true
  confirm_yes=true
  g.stop_repeat()

func confirm_rect(i):
 return Rect2(423+230*i,452,204,48)

func commit_points():
 var id=str(g.combat.members()[actor])
 var s=g.combat.state
 if available()<0:return
 if not s.bonus.has(id):s.bonus[id]=[0,0,0,0,0,0]
 for n in 5:
  s.spent[id]=s.spent.get(id,0)+pending[n]
  for j in 6:s.bonus[id][j]+=pending[n]*db.matrix[n][j]
 pending.fill(0)
 note="已确认分配"
func forecast():
 var a=g.combat.stats(actor)
 var v=[a.maxhp,a.maxsp,a.str,a.dex,a.agi,a.int]
 var text="可用点数   %d\n\n"%available()
 for n in 6:
  var delta=0
  for j in 5:delta+=pending[j]*db.matrix[j][n]
  text+=["体力","灵力","力量","灵巧","速度","魔力"][n]+"     %d   →   %d\n"%[v[n],v[n]+delta]
 return text+"\n左右增减，数字 1–5 添加，9 确认。\n切换角色会放弃未确认的点数。"
