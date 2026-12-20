extends "res://tests/chapter_two.gd"

var contest_save=""

func prepare_route(branch):
 commands=true
 if contest_save.is_empty():
  if not reach_contest():
   push_error("Failed to reach task 12 with supplies and both badges")
   return false
  if not g.save_game():return false
  contest_save=FileAccess.get_file_as_string(g.SAVE)
 else:
  var file=FileAccess.open(g.SAVE,FileAccess.WRITE)
  file.store_string(contest_save)
  file.close()
 g.restore()
 seed(105+branch)
 g.events.rng.seed=105+branch
 var s=g.combat.state
 print("Contest reload ",branch," ",g.map_id," ",s.variables["25"]," gold ",s.gold," medicine ",g.kit.count("口服青霉素"))
 return g.map_id==45 and s.variables["25"]==29 and g.kit.gear(0,4)=="勇者徽章" and g.kit.gear(1,4)=="勇者徽章"

func reach_contest():
 seed(105)
 g.events.rng.seed=105
 var b=g.combat
 enter_desert(g)
 allocate_points()
 var opened=b.state.opened.size()
 var boxes=g.chests.size()
 var last=""
 var trips=0
 # Re-enter through the southern town exit to reset command-116 encounters.
 var target_level=24
 var idle=0
 var shops=[]
 var retries=0
 var wins=0
 for tick in 90000:
  g._process(.2)
  if g.hud.achievement_visible():
   g.key(KEY_ENTER)
   continue
  var s=b.state
  var step=str([g.map_id,g.mode,s.variables["25"]])
  if step!=last and g.map_id!=36:
   print(step," ",g.at(g.cell)," gold ",s.gold," ",b.members()," ",s.tasks)
   last=step
  match g.mode:
   "read","talk":g.key(KEY_ENTER)
   "win":
    wins+=1
    g.key(KEY_ENTER)
   "pick":
    g.sel=0
    g.key(KEY_ENTER)
   "task_intro":g.key(KEY_ESCAPE)
   "shop":
    if g.map_id==41:
     stock("矿泉水",1)
     stock("口服青霉素",5)
    else:stock("止痛剂",30)
    shops.append(g.map_id)
    g.key(KEY_ESCAPE)
   "battle":
    idle=0
    fight_by_command()
   "lost":
    if b.defeat_ready():
     retries+=1
     g.key(KEY_ENTER)
   "field":
    if not g.walk.is_empty() or g.town.auto or g.delay>0:continue
    idle+=1
    if idle>1800:break
    if g.map_id==36:
     if explore():continue
     if s.variables["25"]==26:
      if g.cell in [63,64]:g.passages.contact(g,g.cell)
      else:travel(64)
      continue
    if g.map_id==37 and s.variables["25"]==26:
     if mini(b.level(),b.level(1))<target_level:
      if g.cell in [27+44*45,28+44*45]:
       trips+=1
       print("Return ",trips," levels ",b.level()," ",b.level(1)," gold ",s.gold)
       g.passages.contact(g,g.cell)
      else:travel(28+44*45)
      continue
     if shops.size()<2:
      var door=g.interlude.rooms.links["37"].filter(func(r):return r[2]==41+shops.size())[0]
      approach(int(door[0]+(door[1]+1)*g.m.w))
      continue
    if g.map_id in [41,42]:
     if g.map_id in shops:
      var exit_cell=g.town.exits[0][0]
      if g.cell==exit_cell:g.passages.contact(g,g.cell)
      else:travel(exit_cell)
     else:approach(g.town.vendor+int(g.m.w))
     continue
    if s.variables["25"]==29:
     print("Contest ",s.variables.get("51")," ",s.tasks," water ",g.kit.count("矿泉水"))
     print("Badges ",g.kit.count("勇者徽章")," ",b.level()," ",b.level(1))
     print("Opening wins ",wins," retries ",retries," trips ",trips," desert chests ",s.opened.size()-opened)
     if boxes==0 or s.opened.size()-opened!=boxes:return false
     if shops!=[41,42] or s.variables["51"]!=8 or s.tasks.count("12")!=1:return false
     if g.kit.count("矿泉水")<1 or g.kit.count("止痛剂")<30 or g.kit.count("勇者徽章")!=2:return false
     for slot in 2:
      if not g.kit.swap(slot,4,g.kit.product("勇者徽章")):return false
     return true
    g.key(KEY_T)
 print("Blocked ",g.mode," ",g.at(g.cell)," ",g.at(g.goal)," ",g.notice)
 return false

func travel(dest):
 var old=g.goal
 g.goal=int(dest)
 g.path()
 if g.walk.is_empty():
  g.face_guide_stop()
 g.goal=old
 if g.walk.is_empty():g.key(KEY_ENTER)

func explore():
 var dest=-1
 var distance=INF
 for pair in g.chests:
  if g.combat.state.opened.has(pair[1][3]):continue
  var d=g.at(g.cell).distance_to(g.at(pair[0]))
  if d<distance:
   distance=d
   dest=pair[0]
 for obj in g.events.field:
  if not obj[2].visible:continue
  var d=g.at(g.cell).distance_to(g.at(obj[0]))
  if d<distance:
   distance=d
   dest=obj[0]
 if dest<0:return false
 if distance<=1:g.key(KEY_ENTER)
 else:travel(dest)
 return true

func approach(cell):
 if g.cell!=cell:
  travel(cell)
  return
 g.player.get_child(1).frame=12
 g.key(KEY_ENTER)

func stock(item,amount):
 var rows=g.kit.wares()
 g.town.cursor=rows.find_custom(func(r):return r.name==item)
 assert(g.town.cursor>=0)
 var qty=mini(amount-g.kit.count(item),g.kit.limit(rows[g.town.cursor]))
 if qty<=0:return
 var before=g.kit.count(item)
 var gold=g.combat.state.gold
 for i in qty-1:g.key(KEY_RIGHT)
 g.key(KEY_ENTER)
 g.key(KEY_ENTER)
 assert(g.kit.count(item)==before+qty and g.combat.state.gold==gold-qty*rows[g.town.cursor].price)
 print("Bought ",item," ",qty," total ",g.kit.count(item))
