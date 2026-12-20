extends RefCounted
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/systems.json"))
var g
var index=0
var actor=0
var book_page=0
var book_skill=-1
var quantity=1
var craft_warning=""
const CRAFT_GROUPS=["显示全部","料理","饰品防具","武器"]
const CRAFT_PAGE=9
var craft_group=0

func craft_group_rect(i):
 return Rect2(73+122*i,126,119,36)

func select_craft_group(i):
 if confirming or craft_warning!="":return
 craft_group=posmod(i,CRAFT_GROUPS.size())
 index=0
 quantity=1
 note=""
 g.stop_repeat()
 g.effect("cursor_se")
 g.hud.queue_redraw()

func recipe_kind(r):
 return int(r.get("kind",2 if r.get("equipment",false) else 0))

func craft_ids():
 var ids=recipe_ids()
 if craft_group==0:return ids
 return ids.filter(func(i):
  var r=db.recipes[i]
  # The inventory uses 1 for weapons and 2 for armour, opposite to MOD 207.
  return [1,3,2][recipe_kind(r)]==craft_group)

func craft_limit():
 var ids=craft_ids()
 if index<0 or index>=ids.size():return 0
 var recipe=db.recipes[ids[index]]
 var loot=g.combat.state.loot
 var limit=g.combat.item_limit()-int(loot.get(recipe.name,0))
 for need in recipe.needs:
  limit=mini(limit,floori(loot.get(need[0],0)/float(need[1])))
 return maxi(0,limit)

func can_adjust(step):
 return quantity>1 if step<0 else quantity<craft_limit()

func warning_button():
 return Rect2(538,craft_rect().end.y-82,204,48)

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
 if name=="系统管理":
  if g.mode=="field":g.slots.pending=g.slots.capture(g)
  g.slots.scan(g)
 confirming=false
 g.mode="systems"
 pending.fill(0)
 tab=name
 craft_group=0
 if tab=="境界之力":g.lessons.awakening.open(g,false)
 book_page=0
 book_skill=-1
 quantity=1
 craft_warning=""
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
func restaurant_booked():
 return g.combat.state.get("booked_restaurants",{}).has(str(g.map_id))

var meal_learned=0
func learn_recipe(id):
 var s=g.combat.state
 if not s.has("recipes"):s.recipes=[]
 if id in s.recipes or float(id) in s.recipes:return false
 s.recipes.append(id)
 return true

func meal(all):
 var s=g.combat.state
 if all and restaurant_booked():return
 var cost=1875 if all else (150 if s.tasted else 0)
 if s.gold<cost:
  note="老板娘   钱不够，我们这里可是不赊账的。"
  return
 s.tasted=true
 g.event_sound(125,g.combat.gain_gold(-cost))
 if all:
  if not s.has("booked_restaurants"):s.booked_restaurants={}
  s.booked_restaurants[str(g.map_id)]=true
 g.combat.recover(0)
 var known=recipe_ids()
 var missing=range(10).filter(func(i):return i not in known)
 meal_learned=0
 if not all:
  # Keep the ordinary meal chance, but draw special dishes only from unknown recipes.
  var roll=10 if missing.is_empty() or randi_range(0,10)==10 else missing.pick_random()
  s.variables["29"]=roll
  missing=[] if roll==10 else [roll]
 for i in missing:
  if learn_recipe(i):meal_learned+=1
 note="恢复了体力与灵力"
 if meal_learned>0:g.effect("learn_se")
 if meal_learned>0:note="学会 %d 份配方"%meal_learned if all else g.texts.item(db.recipes[missing[0]].name)+"   已学会"
 if tab=="室江餐馆" and g.mode=="systems":g.town.serve(all,false)
func craft_error(i,n):
 if n<1:return "请选择制作数量"
 var s=g.combat.state
 var r=db.recipes[i]
 if not s.recipes.has(i) and not s.recipes.has(float(i)):
  return "请先在室江餐馆学习配方"
 for need in r.needs:
  if s.loot.get(need[0],0)<need[1]*n:
   return "还缺 "+g.texts.item(need[0])
 if s.loot.get(r.name,0)+n>g.combat.item_limit():
  return "已达持有上限"
 return ""

func craft(i,n=1,approved=false):
 note=craft_error(i,n)
 if note!="":
  craft_warning=note
  g.stop_repeat()
  g.effect("buzzer_se")
  return
 if not approved:
  confirming=true
  confirm_yes=true
  g.effect("decision_se")
  return
 var s=g.combat.state
 var r=db.recipes[i]
 for need in r.needs:s.loot[need[0]]-=need[1]*n
 g.combat.gain(r.name,n)
 note=g.texts.ui("craft_ok",{"item":g.texts.item(r.name)})+" × %d"%n
 # MOD 207 plays the save cue once after the entire batch.
 quantity=mini(quantity,maxi(1,craft_limit()))
 g.effect("craft_se")
func gain(r,n):
 return g.combat.F.food_gain(r.gain,n,int(g.combat.state.get("game_round",0)))
func eat(i,who):
 var s=g.combat.state
 var r=db.recipes[i]
 if recipe_kind(r)!=0:
  note="请在装备菜单穿戴"
  return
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
func recover_tasks():
 # A later command on the same branch proves that this grant was reached.
 var state=g.combat.state
 if not state.has("history"):return
 var tasks_seen=state.get("tasks",[]).duplicate()
 for step in g.route:
  for ops in step[7].values():
   for op in ops:
    if op[1]!=355 or not str(op[2][0]).begins_with("get_task("):continue
    var id=op[2][0].trim_prefix("get_task(").trim_suffix(")")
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
  "室江餐馆":
   var options=["品尝料理    "+("150 金" if b.state.tasted else "首次免费")]
   if not restaurant_booked():options.append("包场    1875 金")
   options.append("离开")
   return options
  "物品制作":return craft_ids().map(func(i):return db.recipes[i].name)

  "符卡技能":
   var unit=b.stats(actor)
   var list=unit.skills.map(func(i):return b.db.skills[str(int(i))].name)
   if b.knows_spark(unit):list.append(g.texts.text("log/spark"))
   return list
  "系统管理":return [g.texts.ui("save"),g.texts.ui("load"),g.texts.ui("music"),g.texts.ui("title"),g.texts.ui("battle_speed",{"speed":g.speeds[1]}),g.texts.ui("field_speed",{"speed":g.speeds[0]})]+g.platform.options(g.texts)
  "旅行手札":return [g.texts.chapter(g.route[g.stage])]+tasks().map(func(t):return t[0])
  "图鉴收集":
   return g.kit.bestiary().map(func(e):return g.texts.unit(e) if g.kit.book_visible(e) else "？？？")
 return []
# Two columns, ten rows per page in both archives.
const BOOK_PAGE_SIZE=20
func book_move(current,k,step,total):
 if k in [KEY_Q,KEY_R]:
  var pages=ceili(total/float(BOOK_PAGE_SIZE))
  var next=posmod(int(current/BOOK_PAGE_SIZE)+(1 if k==KEY_R else -1),pages)
  return mini(total-1,next*BOOK_PAGE_SIZE+current%BOOK_PAGE_SIZE)
 if k in [KEY_DOWN,KEY_UP,KEY_W,KEY_S]:
  var col=current%2
  return col+2*posmod(int(current/2)+step,int((total+1-col)/2))
 return posmod(current+step,total)

func book_skills():
 var entries=g.kit.bestiary()
 var ids=[]
 if index<entries.size() and g.kit.book_visible(entries[index]):
  for action in entries[index].actions:
   var id=str(int(action.skill_id))
   if action.kind==1 and id not in ids and g.combat.db.enemy_skills.has(id):ids.append(id)
 return ids

func input(k,step,ok):
 if tab=="物品制作" and k in [KEY_C,KEY_Q,KEY_R]:return
 if craft_warning!="":
  if ok or k==KEY_ESCAPE:
   craft_warning=""
   note=""
   g.effect("cancel_se")
  return
 if confirming:
  if k==KEY_ESCAPE:confirming=false
  elif step:confirm_yes=not confirm_yes
  elif ok or (tab=="能力增强" and k==KEY_9):
   confirming=false
   if not confirm_yes:g.effect("cancel_se")
   elif tab=="物品制作":craft(craft_ids()[index],quantity,true)
   else:commit_points()
  return
 if tab=="物品制作" and k==KEY_TAB:
  select_craft_group(craft_group+1)
  return
 if tab=="图鉴收集" and book_skill>=0:
  if k==KEY_ESCAPE:book_skill=-1
  elif step:book_skill=posmod(book_skill+step,book_skills().size())
  return
 if k==KEY_ESCAPE:
  g.mode="field"
  return
 if tab=="图鉴收集":
  if step or k in [KEY_Q,KEY_R]:
   index=book_move(index,k,step,g.kit.bestiary().size())
   return
  if not g.kit.book_visible(g.kit.bestiary()[index]):return
  if ok and not book_skills().is_empty():book_skill=0
  elif ok or k==KEY_TAB:book_page=1-book_page
  return
 if tab=="系统管理" and index>=6 and (ok or k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]):
  g.platform.change(g,index,-1 if k in [KEY_LEFT,KEY_A] else 1)
  return
 if tab=="系统管理" and index in [4,5] and (ok or k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]):
  g.change_speed(5-index,-1 if k in [KEY_LEFT,KEY_A] else 1)
  return
 if k==KEY_TAB and tab in ["符卡技能","能力增强"]:k=KEY_R
 if tab in ["物品制作","符卡技能"] and k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
  if tab=="物品制作":
   quantity=g.kit.next_quantity(quantity,step,craft_limit())
  else:target=posmod(target+step,g.combat.members().size())
  note=""
  return
 if k in [KEY_Q,KEY_R]:
  pending.fill(0)
  actor=posmod(actor+(1 if k==KEY_R else -1),g.combat.members().size())
  if tab=="符卡技能":index=0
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
 if not ok:return
 match tab:
  "室江餐馆":
   if index==rows().size()-1:g.mode="field"
   else:meal(index==1)
  "物品制作":craft(craft_ids()[index],quantity)
  "符卡技能":note=g.kit.skill_use(actor,index,target)

  "系统管理":
   if index in [0,1]:
    g.slots.open(g,index==0)
    return
   g.mode="field"
   if index==2:g.toggle_audio()
   if index==3:g.key(KEY_F12)
func panel(h):
 h.moon.system_page(self)
func click(pos):
 if minimap_visible and pos.distance_to(Vector2(1172,111))<=96:return KEY_M
 return KEY_ENTER
var minimap_visible=true
func show_minimap():
 return minimap_visible and g.mode=="field" and not (g.cut.active or g.cinema.active or g.cinema.mask.visible or g.curtain.visible or g.events.switching or g.actions.waiting() or g.chapter.visible)
const FIELD_CARD_LEFT=26
const FIELD_CARD_WIDTH=248
const FIELD_CARD_STEP=FIELD_CARD_WIDTH+10
func chrome(h):
 if g.backlog.visible or g.cut.active or g.cinema.active:return
 if show_minimap():
  h.drew_minimap=true
  h.skin.field(self)
 # Keep the party row clear of the virtual movement buttons.
 var y=588 if g.controls.touch else 664
 if g.player.visible:field_status(h,y)
 var rows=point_notices()
 if rows.is_empty():return
 var font=g.combat.ring.bold_font(h)
 var alpha=.64+.36*cos(g.clock*4.2)
 var size=19
 for row in rows:
  while size>12 and font.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>FIELD_CARD_WIDTH-4:size-=1
 for i in rows.size():
  var pos=Vector2(FIELD_CARD_LEFT,y-46-(rows.size()-1-i)*(size+8))
  h.draw_string_outline(font,pos,rows[i],0,-1,size,5,Color("211529",alpha))
  h.draw_string(font,pos,rows[i],0,-1,size,Color("ffe197",alpha))

# Same effective stats and persistent vitals as the out-of-battle item menu.
func field_status(h,y):
 var ring=g.combat.ring
 var count=g.combat.members().size()
 for i in count:
  var slot=(i+g.train.shown)%count
  var a=g.kit.actor(slot)
  var x=FIELD_CARD_LEFT+FIELD_CARD_STEP*i
  h.skin.frame(x,y-30,FIELD_CARD_WIDTH,60,Color("0b192c"),14,i==0,.95)
  ring.face(h,a,Vector2(x+30,y),24,false)
  ring.label(h,g.texts.unit(a),x+58,y-5,71,13,h.PAPER)
  ring.label(h,"Lv.%d"%a.level,x+58,y+17,71,13,h.GOLD)
  if i==0:h.jewel(x+2,y,4,h.GOLD)
  for j in 2:
   var value=a.hp if j==0 else a.sp
   var cap=a.maxhp if j==0 else a.maxsp
   var color=(Color("ff7362") if value*4<=cap else Color("71e5b5")) if j==0 else Color("84caff")
   var line=y-16+j*24
   var gauge=x+FIELD_CARD_WIDTH-113
   ring.label(h,"体力" if j==0 else "灵力",gauge,line+6,28,13,color)
   var digits="%d/%d"%[value,cap]
   var font=ring.bold_font(h)
   var size=13
   while size>8 and font.get_string_size(digits,0,-1,size).x>75:size-=1
   h.draw_string(font,Vector2(gauge+28,line+6),digits,HORIZONTAL_ALIGNMENT_RIGHT,75,size,h.PAPER if j or value*4>cap else color)
   ring.decor.bar(h,gauge+2,line+13,100,value,cap,color)

func point_notices():
 var members=g.combat.members()
 var s=g.combat.state
 var rows=[]
 for i in members.size():
  var id=str(members[i])
  var talent=g.field_menu.available(g,1) and not s.flags.get("217",0) and s.get("tp",{}).get(id,0)>0 and g.combat.F.has_id(g.combat.db.talent_users,members[i])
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

func craft_rect():
 var height=216+32*db.recipes[craft_ids()[index]].needs.size()
 return Rect2(380,360-height/2,520,height)

func confirm_rect(i):
 return Rect2(423+230*i,craft_rect().end.y-82 if tab=="物品制作" else 452,204,48)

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
