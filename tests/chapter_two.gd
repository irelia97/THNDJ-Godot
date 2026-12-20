extends "res://tests/interlude_save.gd"
var g
var commands="--commands" in OS.get_cmdline_user_args()

func fight_by_command():
 var b=g.combat
 var s=b.state
 var troop=s.troop
 for turn in 500:
  if g.mode!="battle":
   print("Result T",troop," ",g.mode," ",g.events.outcome," inputs ",turn," round ",s.round_no," party ",s.team.map(func(u):return [u.id,u.hp,u.sp])," foes ",s.foes.map(func(u):return u.hp))
   assert(not b.clear_requested)
   return
  if g.events.scene!="":
   g.key(KEY_ENTER)
   continue
  var a=s.team[s.who]
  var down=s.team.find_custom(func(u):return u.hp<=0 and (troop!=49 or u.id not in [8,10]))
  if troop==51:
   var weak=s.team.find_custom(func(u):return u.id in [3,4] and u.hp>0 and u.hp<u.maxhp*.69)
   var revive=down in [0,1] and g.kit.count("口服青霉素")>0
   if revive or (weak>=0 and g.kit.count("止痛剂")>0):
    g.key(KEY_I)
    b.cursor=b.remedies().find_custom(func(r):return r[0].id==(7 if revive else 2))
    assert(b.cursor>=0)
    b.recipient=down if revive else weak
   else:g.sel=a.skills.size()+1
  elif down>=0 and (troop!=45 or s.team[down].id in [3,4]) and g.kit.count("口服青霉素")>(0 if troop in [49,51] else 4):
   g.key(KEY_I)
   b.cursor=b.remedies().find_custom(func(r):return r[0].id==7)
   assert(b.cursor>=0)
   b.recipient=down
  else:
   var targets=b.alive(s.foes)
   var victim=targets[0]
   for e in targets:
    if e.hp<victim.hp:victim=e
   while s.foes[s.target]!=victim:b.target(1)
   g.sel=0
   var best=b.portions(b.normal(a,victim),a.hits)
   for i in a.skills.size():
    var skill=b.db.skills[str(int(a.skills[i]))]
    if int(skill.scope) not in [1,2] or b.cost(skill,a)>a.sp or b.blocked(a,skill)!="":continue
    if b.ai.restriction(a)==1 and skill.atk_f==0:continue
    var score=0
    for e in (targets if skill.scope==2 else [victim]):
     score+=b.portions(b.skill_base(a,e,skill,a.level),skill.hits)
    if score>best:
     best=score
     g.sel=i+1
   var hurt=a
   for unit in b.alive(s.team):
    if float(unit.hp)/unit.maxhp<float(hurt.hp)/hurt.maxhp:hurt=unit
   var priority=[]
   if a.id==7:priority.append(57 if targets.size()>1 and troop!=49 else 59)
   if a.id==6 and targets.size()>1 and troop!=49:priority.append(70)
   if a.id==10 and targets.size()>1:priority.append(92)
   if a.id==8:priority.append(84)
   if a.id==4:
    if troop==45 and s.team.any(func(u):return u.id==10):priority.append_array([31,23])
    if hurt.hp<hurt.maxhp*.55:
     priority.append(29)
     s.ally=s.team.find(hurt)
    if troop==49:
     if not victim.effects.has("4"):priority.append(17)
     priority.append_array([31,23])
    if targets.size()>1 and not victim.effects.has("4"):priority.append(17)
    if not a.effects.has("13"):priority.append(27)
    if not victim.effects.has("4"):priority.append(17)
   if a.id==3:
    if troop==45 and s.team.any(func(u):return u.id==10):priority.append_array([8,1])
    if troop==49:
     if victim.effects.has("22"):priority.append(5)
     elif a.sp>=300:priority.append(3)
     priority.append_array([8,2])
    if not a.effects.has("23"):priority.append(4)
    if targets.size()>1:priority.append(1)
    if victim.effects.has("22"):priority.append(5)
    elif a.sp>=300:priority.append(3)
   if troop==49 and a.id==6:priority.append(72)
   for id in priority:
    if id not in a.skills:continue
    var skill=b.db.skills[str(id)]
    if b.ai.restriction(a)==1 and skill.atk_f==0:continue
    if a.sp>=b.cost(skill,a) and b.blocked(a,skill)=="":
     g.sel=a.skills.find(id)+1
     break
  g.key(KEY_ENTER)
  g._process(1.)
 print("Command limit ",troop," ",g.logtext," ",s.foes.map(func(e):return e.hp))
 assert(false)

func inspect_dialogue(_branch):
 pass

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://chapter2-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var failed=false
 var alt="--alternate" in OS.get_cmdline_user_args()
 for branch in 2:
  if branch==0 and "--merry" in OS.get_cmdline_user_args():continue
  var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
  f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
  f.close()
  g.restore()
  if commands:
   seed(105+branch)
   g.events.rng.seed=105+branch
  if not prepare_route(branch):
   failed=true
   break
  var s=g.combat.state
  var prev=""
  var stuck=0
  var checked={}
  var guides=0
  var retries=0
  for tick in 5200:
   if g.hud.achievement_visible():
    g._process(.3)
    g.key(KEY_ENTER)
    continue
   var state=str([g.map_id,g.mode,g.stage,g.ix,g.cell])
   if prev==state:stuck+=1
   else:stuck=0
   prev=state
   if stuck==(600 if commands and g.mode in ["win","lost"] else 90) or (stuck==6 and g.mode=="field"):
    print("BLOCK ",g.map_id," ",g.mode," ",g.route[g.stage][5]," ",g.ix," pos ",g.at(g.cell)," goal ",g.at(g.goal)," target ",g.second.target," gate ",g.town.next_gate," ",g.notice)
    break
   if s.variables["25"]==38:break
   match g.mode:
    "talk":
     if "--inspect-dialogue" in OS.get_cmdline_user_args():
      await inspect_dialogue(branch)
      s=g.combat.state
     if g.route[g.stage][5]=="072/1/1" and g.ambience==365 and not checked.has("suika"):
      checked.suika=true
      assert(g.save_game())
      g.restore()
      s=g.combat.state
      assert(g.mode=="talk" and g.song==-1 and g.ambience==365 and g.bg.playing)
      print("T51 prelude BGS reload OK")
     if "--lines" in OS.get_cmdline_user_args() and g.ix%32==0:
      g.hud.queue_redraw()
      await process_frame
     g.key(KEY_ENTER if "--lines" in OS.get_cmdline_user_args() else KEY_X)
    "crossing":pass
    "task_intro":g.key(KEY_ESCAPE)
    "pick":
     if g.map_id==52 and not checked.has("pick"):
      checked.pick=true
      assert(g.save_game())
      g.restore()
      s=g.combat.state
      assert(g.mode=="pick")
     print("Choice ",g.route[g.stage][5]," ",g.item[1])
     g.sel=branch if g.map_id==52 and g.item[1][0].contains("天子") else 0
     if alt and g.map_id in [59,60,67,69]:g.sel=1
     g.key(KEY_ENTER)
    "battle":
     print("Battle ",g.item[3]," ",g.combat.members())
     if s.troop==51:
      assert(g.song==-1 and g.ambience==365)
     if "--lines" in OS.get_cmdline_user_args():
      g.hud.queue_redraw()
      await process_frame
     if commands:fight_by_command()
     else:g.key(KEY_F1)
    "lost":
     if g.combat.defeat_ready():
      retries+=1
      print("Retry ",g.item[3]," attempt ",retries)
      if retries>(120 if commands and s.troop==51 else (32 if commands else 3)):
       push_error("Retry limit")
       break
      g.key(KEY_ENTER)
      s=g.combat.state
    "win":
     retries=0
     g.key(KEY_ENTER)
    "field":
     if g.map_id in [52,53] and not checked.has(g.map_id):
      checked[g.map_id]=true
      var old=g.combat.members()
      assert(g.save_game())
      g.restore()
      s=g.combat.state
      assert(g.combat.members()==old)
     if commands and g.map_id==64 and g.cell==20+19*g.m.w and not checked.has("device") and g.walk.is_empty():
      checked.device=true
      walk_to(21,20)
      g.key(KEY_ENTER)
      assert(g.route[g.stage][5]=="064/46/1")
      print("Restore party before T49 ",s.vitals.keys())
      continue
     if g.walk.is_empty() and not g.town.auto:
      guides+=1
      if guides>50:break
      print("Guide ",g.map_id," ",s.variables["25"]," ",g.at(g.cell)," -> ",g.at(g.goal)," ",g.second.target)
      g.key(KEY_T)
    _:print("mode ",g.mode)
   g._process(.3)
  print("END ",branch," ",g.map_id," ",s.variables["25"]," ",s.variables["42"]," ",g.combat.members())
  if s.variables["25"]!=38:
   failed=true
   push_error("Chapter 2 did not reach the ending")
   break
  else:
   assert(g.map_id==30 and g.combat.members()==[3,4])
   if commands and branch:
    assert(checked.has("suika"))
    assert(s.flags.get("711",0)==0)
    print("Ghost outcome ",s.flags.get("34",0)," switch restored")
   assert(s.titles.has("3" if branch else "4"))
   assert(g.save_game())
   g.restore()
   assert(g.combat.state.variables["25"]==38)
   assert(g.combat.state.gold==s.gold and g.combat.state.tp==s.tp)
   if not "--late" in OS.get_cmdline_user_args():
    assert(g.combat.state.tasks.count("16" if branch else "15")==1)
    if branch:
     if alt:assert(s.variables["58"]==1 and s.variables["59"]==1 and not s.titles.has("37"))
     else:assert(s.variables["58"]==2 and s.variables["59"]==3 and s.titles.has("37"))
     assert(s.gallery.has("009") and s.gallery.has("010")==(not alt) and s.gallery.has("011")==(not alt))
     assert(s.unlocked_assists["2"] and s.unlocked_assists["3"])
  if "--revisit" in OS.get_cmdline_user_args() or "--fish" in OS.get_cmdline_user_args():revisit()
 for suffix in ["",".auto",".chronicle"]:
  if FileAccess.file_exists(g.SAVE+suffix):DirAccess.remove_absolute(g.SAVE+suffix)
 g.queue_free()
 await process_frame
 quit(1 if failed else 0)

func settle():
 for t in 1200:
  g._process(.1)
  if g.mode in ["talk","pick","battle"]:break
  if g.mode=="field" and g.walk.is_empty() and not g.town.auto and g.delay<=0:break
 print("Revisit ",g.map_id," ",g.mode," ",g.route[g.stage][5]," ",g.at(g.cell)," goal ",g.at(g.goal)," ",g.town.next_gate)

func revisit():
 assert(g.map_id==30)
 g.key(KEY_T)
 settle()
 assert(g.map_id==29 and g.mode=="talk")
 var count=0
 while g.mode=="talk" and count<60:
  count+=1
  g.advance()
  settle()
 assert(g.second.progress()==39 and g.combat.state.flags["3"]==1 and not g.combat.state.flags["20"])
 assert(g.save_game())
 g.restore()
 assert(g.map_id==29 and g.second.progress()==39)
 for i in 3:
  g.key(KEY_T)
  settle()
  if g.map_id==32 and g.cell==10+14*g.m.w:break
 assert(g.map_id==32 and g.cell==10+14*g.m.w)
 for dest in [36,32,36]:
  if g.map_id==36:g.passages.attempt(g,0,-1)
  g.key(KEY_ENTER)
  if dest==36:
   assert(g.mode=="mirror_confirm")
   g.key(KEY_ENTER)
  settle()
  assert(g.map_id==dest and g.mode=="field")
  assert(g.cell==(13+39*g.m.w if dest==36 else 10+14*g.m.w))
  assert(g.combat.state.variables["24"] in ([1,2] if dest==36 else [0,1,2]))
  assert(g.second.progress()==39)
  if dest==32:
   g.key(KEY_T)
   settle()
 assert(count==38)
 print("Revisit mirror OK ",count)
 g.key(KEY_T)
 for t in 1800:
  # Map changes before the plaza crossing finishes. Wait for player control.
  if g.map_id==45 and g.mode=="field":break
  if g.mode=="battle":
   if commands:fight_by_command()
   else:g.key(KEY_F1)
   g.key(KEY_ENTER)
   g.key(KEY_T)
  elif g.mode=="field" and not g.town.auto and g.walk.is_empty() and g.delay<=0:
   g.key(KEY_T)
  g._process(.16)
 print("Revisit plaza ",g.map_id," ",g.mode," ",g.at(g.cell)," ",g.at(g.goal)," ",g.town.next_gate)
 assert(g.map_id==45 and g.mode=="field" and g.second.progress()==39)
 walk_to(28,14)
 g.key(KEY_ENTER)
 if g.mode=="crossing":settle()
 assert(g.map_id==48)
 assert(g.save_game())
 g.restore()
 assert(g.map_id==48 and g.mode=="field" and g.second.progress()==39)
 print("Revisit mayor OK")
 if "--fish" in OS.get_cmdline_user_args():
  fish_trip()
  return
 for dest in [[48,11,4],[49,9,16],[45,26,10]]:
  assert(g.map_id==dest[0])
  g.goal=int(dest[1]+dest[2]*g.m.w)
  g.path()
  settle()
  if dest[0]!=45 and g.map_id==dest[0]:assert(g.passages.contact(g,g.cell))
 assert(g.map_id==45)
 g.face_guide_stop()
 g.key(KEY_ENTER)
 assert(g.mode=="talk" and g.route[g.stage][5]=="045/31/1")
 g.key(KEY_ENTER)
 assert(g.mode=="pick")
 g.key(KEY_ENTER)
 settle()
 assert(g.map_id==35 and g.mode=="field" and g.second.progress()==39)
 print("Revisit balloon OK")

func walk_to(x,y):
 var old=g.goal
 g.goal=int(x+y*g.m.w)
 for trial in 30:
  g.path()
  settle()
  if g.mode=="battle":
   if commands:fight_by_command()
   else:g.key(KEY_F1)
   g.key(KEY_ENTER)
   continue
  if g.cell==g.guide_stop:
   g.face_guide_stop()
   break
 assert(g.cell==g.guide_stop and g.mode=="field",str([g.map_id,x,y]))
 g.goal=old

func exit_at(x,y,id):
 walk_to(x,y)
 assert(g.passages.contact(g,g.cell))
 if g.mode=="crossing":settle()
 assert(g.map_id==id,str([g.map_id,id]))

func speak_at(x,y):
 walk_to(x,y)
 g.key(KEY_ENTER)
 print("Talk ",g.map_id," ",g.mode," ",g.reading_event," ",g.route[g.stage][5])
 assert(g.mode in ["read","talk"])
 for tick in 300:
  if g.mode=="field":return
  if g.mode=="task_intro":g.key(KEY_ESCAPE)
  elif g.mode in ["talk","read"]:g.key(KEY_ENTER)
  g._process(.25)
 assert(false,g.mode)

func fish_trip():
 var s=g.combat.state
 var away=s.flags.get("53",0)
 var money=s.gold
 speak_at(4,6)
 assert(s.variables["24"]==1)
 exit_at(11,4,49)
 speak_at(8,9)
 assert(s.gold==money+5000 and s.variables["62"]==1 and "18" in s.tasks)
 exit_at(7,12,48)
 exit_at(11,21,45)
 exit_at(10,33,37)
 exit_at(28,44,36)
 assert(g.npcs.any(func(a):return a[1]=="036/1/4" and a[2].visible))
 walk_to(13,38)
 g.key(KEY_ENTER)
 settle()
 assert(g.map_id==32)
 walk_to(8,13)
 g.key(KEY_ENTER)
 assert(g.mode=="mirror_confirm")
 g.key(KEY_ENTER)
 settle()
 assert(g.map_id==2)
 exit_at(25,53,3)
 var fisher=g.sys.db.vendors["13"]
 walk_to(fisher[1],fisher[2])
 g.key(KEY_ENTER)
 for i in 12:
  if g.mode!="read":break
  g.key(KEY_ENTER)
 assert(g.mode=="shop" and g.town.seller=="13")
 var counts={}
 for id in [10,11,12,15,16]:
  var name=g.second.db.loot["126/"+str(id)]
  counts[name]=g.kit.count(name)
  g.town.cursor=g.kit.wares().find_custom(func(r):return r.id==id)
  assert(g.town.cursor>=0)
  g.key(KEY_ENTER)
  g.key(KEY_ENTER)
  assert(g.kit.count(name)==counts[name]+1)
 g.key(KEY_ESCAPE)
 for i in 40:
  if g.mode!="read":break
  g.key(KEY_ENTER)
 assert(g.mode=="field" and s.gold==money+4340)
 assert(g.save_game())
 g.restore()
 s=g.combat.state
 exit_at(37,0,2)
 assert(g.npcs.any(func(a):return a[1]=="002/34/1" and a[2].visible))
 walk_to(36,31)
 g.key(KEY_ENTER)
 settle()
 assert(g.map_id==32)
 if away:
  exit_at(15,33,29)
  walk_to(2,58)
  g.key(KEY_ENTER)
  if g.mode=="crossing":settle()
  assert(g.map_id==76)
  assert(g.save_game())
  g.restore()
  s=g.combat.state
  assert(g.map_id==76 and g.npcs.any(func(a):return a[1]=="076/2/1" and a[2].visible))
  speak_at(5,8)
 else:
  walk_to(10,13)
  g.key(KEY_ENTER)
  assert(g.mode=="mirror_confirm")
  g.key(KEY_ENTER)
  settle()
  assert(g.map_id==36)
  exit_at(64,0,37)
  exit_at(29,0,45)
  walk_to(28,14)
  g.key(KEY_ENTER)
  if g.mode=="crossing":settle()
  assert(g.map_id==48)
  # Mirror travel rerolls V24. Talking to the mayor guarantees Tenshi is upstairs.
  speak_at(4,6)
  exit_at(11,4,49)
  speak_at(8,9)
 assert(g.sys.task_done("18") and s.variables["62"]==2)
 assert(s.variables["76"]==(1 if away else 2))
 for name in counts:assert(g.kit.count(name)==counts[name])
 assert(s.gold==money+4340)
 if away:exit_at(9,17,29)
 print("Fish trip OK ",away," ",s.variables["76"])

func allocate_points():
 var tree=g.lessons.awakening
 tree.open(g,false)
 for slot in 2:
  tree.select(g,slot)
  var name=["葬魂乱舞","天穹禁法"][slot]
  var index=g.sys.db.talents.find_custom(func(r):return r[1]==name)
  assert(tree.rows.any(func(row):return index in row))
  for t in tree.points(g):tree.scheme.append(index)
  assert(tree.commit(g))

func prepare_route(branch):
 var s=g.combat.state
 var start_level=23 if "--level23" in OS.get_cmdline_user_args() else 20
 if "--level28" in OS.get_cmdline_user_args():start_level=28
 for id in [3,4]:g.combat.set_level(id,start_level)
 g.combat.recover(0)
 if commands:
  allocate_points()
 s.variables["25"]=29
 s.variables["51"]=8
 s.variables["42"]=4
 s.tasks.push_front("12")
 g.combat.gain("矿泉水",1,25)
 g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.CONTEST),true)
 g.ix=g.seq.size()
 if commands:
  g.town.place(41,13,12,8)
  g.key(KEY_ENTER)
  for line in 16:
   if g.mode!="read":break
   g.key(KEY_ENTER)
  assert(g.mode=="shop")
  g.town.cursor=g.kit.wares().find_custom(func(r):return r.kind==0 and r.id==7)
  assert(g.town.cursor>=0)
  g.key(KEY_LEFT)
  g.key(KEY_ENTER)
  g.key(KEY_ENTER)
  print("Preparation ",start_level," gold ",s.gold," medicine ",g.kit.count("口服青霉素"))
  g.key(KEY_ESCAPE)
  for line in 16:
   if g.mode!="read":break
   g.key(KEY_ENTER)
  assert(g.mode=="field")
  if branch:
   g.town.place(42,13,12,8)
   g.key(KEY_ENTER)
   for line in 16:
    if g.mode!="read":break
    g.key(KEY_ENTER)
   assert(g.mode=="shop")
   g.key(KEY_TAB)
   g.town.cursor=g.kit.wares().find_custom(func(r):return r.name=="蜂王蜜")
   assert(g.town.cursor>=0)
   g.key(KEY_ENTER)
   g.key(KEY_ENTER)
   g.key(KEY_TAB)
   g.town.cursor=g.kit.wares().find_custom(func(r):return r.id==2)
   assert(g.town.cursor>=0)
   for n in 29:g.key(KEY_RIGHT)
   g.key(KEY_ENTER)
   g.key(KEY_ENTER)
   print("Healing stock ",g.kit.count("止痛剂")," gold ",s.gold)
   assert(g.kit.count("止痛剂")==30)
   g.key(KEY_ESCAPE)
   for line in 16:
    if g.mode!="read":break
    g.key(KEY_ENTER)
   assert(g.mode=="field")
 g.town.place(45,15,17,8)
 if "--late" in OS.get_cmdline_user_args():
  s.variables["25"]=34
  s.flags["53" if branch else "54"]=1
  s.ch2_party=[3,4,10,8] if branch else [3,4,6,7]
  s.gear.append(0)
  s.equip.append({})
  s.owned.append(false)
  g.town.place(59,51,33,8)
 return true
