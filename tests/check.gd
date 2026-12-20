extends SceneTree
func complete_cut(g):
 if g.mode in ["win","lost"] and g.events.scene=="":
  for tick in 600:
   if g.combat.defeat_ready() and g.combat.elapsed>=g.combat.result_start:break
   acknowledge_cards(g)
   g._process(.1)
 acknowledge_cards(g)
 finish_transition(g)
 acknowledge_cards(g)

func acknowledge_cards(g):
 while g.hud.achievement_visible():
  g.hud.tick_achievements(2.)
  g.player_key(KEY_ENTER)

func finish_transition(g):
 for tick in 400:
  if not g.events.switching:break
  g._process(.05*Engine.time_scale)
 assert(not g.events.switching)
 for i in 3000:
  if not g.cinema.active:break
  g._process(.05*Engine.time_scale)
 assert(not g.cinema.active)
 if not g.cut.active:return
 var before=g.route[g.stage][5]
 var source_map=g.map_id
 var opaque=false
 for tick in 2000:
  if not g.cut.active:break
  if not g.cut.opening:assert(g.map_id==source_map)
  g._process(.05*Engine.time_scale)
  if g.cut.modulate.a==1.:opaque=true
 assert(opaque and not g.cut.active and not g.cut.visible)
 print("Verified cut ",before," ",source_map," -> ",g.map_id)

func _initialize():
 run.call_deferred()
func actor_silent(g):
 return g.combat.state.team[g.combat.state.who].effects.has("5")
func trace_action(g,trace):
 var s=g.combat.state
 assert(not s.has("battle_error"))
 var units=[]
 for u in s.team+s.foes:
  units.append([u.id,u.hp,u.maxhp,u.sp,u.maxsp,u.at,u.get("rt",0),u.get("rtp",0),u.get("casting",{}),u.effects,u.get("performed",{}),u.get("skills",[])])
 var row=[s.troop,g.turn,g.mode,s.round_no,s.moves,s.who,s.target,g.sel,g.events.scene,units,s.forced,s.flags,s.variables,s.loot,s.bag,s.gold,s.page_marks]
 trace.store_line(JSON.stringify(row,"",true,true))
func walk_to(g,goal):
 g.goal=int(goal)
 g.path()
 for tick in 1000:
  if g.walk.is_empty():break
  g._process(.17)
 assert(g.mode=="field" and g.cell==g.guide_stop)
 if g.cell!=goal:
  assert(g.at(g.cell).distance_to(g.at(goal))==1)
  assert(not g.passages.can_walk(g,g.cell,int(goal),g.passages.occupancy(g)))
func restock(g,amounts):
 assert(g.map_id==3 and g.mode=="field")
 for shop in [8,7]:
  var gate=g.town.exits.filter(func(pair):return pair[1][2]==shop)[0]
  walk_to(g,gate[0])
  g.town.interact()
  assert(g.map_id==shop)
  walk_to(g,g.town.vendor)
  g.town.interact()
  for line in 8:
   if g.mode!="read":break
   g.key(KEY_ENTER)
  assert(g.mode=="shop")
  var before=g.combat.state.gold
  var item=g.kit.wares()[0]
  var qty=mini(amounts[8-shop],g.kit.limit(item))
  if qty>0:
   for j in qty-1:g.key(KEY_RIGHT)
   g.key(KEY_ENTER)
   g.key(KEY_ENTER)
   assert(g.combat.state.gold==before-qty*item.price)
   print("Merchant receipt ",shop," ",item.name," x",qty," gold ",before," -> ",g.combat.state.gold)
  g.key(KEY_ESCAPE)
  for line in 8:
   if g.mode!="read":break
   g.key(KEY_ENTER)
  walk_to(g,g.town.exits[0][0])
  g.town.interact()
  assert(g.map_id==3)

func visit_pharmacy(g):
 assert(g.map_id==3)
 var next=g.goal
 var gate=g.town.exits.filter(func(pair):return pair[1][2]==7)[0]
 walk_to(g,gate[0])
 g.town.interact()
 assert(g.map_id==7)
 walk_to(g,g.town.vendor)
 g.town.interact()
 assert(g.mode=="read")
 g.key(KEY_ENTER)
 assert(g.mode=="shop")
 var cursor=g.town.goods().find_custom(func(r):return r.id==7 and r.kind==0)
 assert(cursor>=0)
 for i in cursor:g.key(KEY_DOWN)
 var before=g.combat.state.gold
 for i in 4:g.key(KEY_ENTER)
 assert(g.combat.state.gold==before-1200)
 g.key(KEY_ESCAPE)
 g.key(KEY_ENTER)
 walk_to(g,g.town.exits[0][0])
 g.town.interact()
 assert(g.map_id==3)
 walk_to(g,next)
 print("Pharmacy visit OK")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 if DisplayServer.get_name()!="headless":
  g.title.ticks=29
  for j in 12:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://opening.png")
  g.title.start=true
  g.title.ticks=88
  g.title.choice=4
  for j in 90:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://exit.png")
  g.title.choice=0
  for i in 15:
   if i==14:
    g.combat.state.variables["25"]=6
    g.enter(7)
    g.town.place(13,9,6)
   if i==1:
    g.key(KEY_ENTER)
    g.key(KEY_ENTER)
    g.intro.hold_skip(true,1.1)
    g.intro.hold_skip(false,.01)
    g.intro.hold_skip(true,1.1)
    g.intro._process(2.)
    for frame in 80:
     if g.cut.active:g._process(.05*Engine.time_scale)
    for j in 4:g.key(KEY_ENTER)
   if i==4:
    g.enter(14)
    g.open_section(1)
   if i==13:
    g.enter(3)
    g.combat.state.xp=200
    g.open_section(3)
    g.key(KEY_4)
   if i==12:
    g.enter(3)
    g.combat.state.gold=5000
    g.sys.meal(true)
    g.open_section(4)
    g.sys.index=9
   if i==10:
    g.enter(2)
    g.advance()
    g.key(KEY_ENTER)
    assert(g.mode=="reveal")
   if i==11:
    g.enter(1)
    g.ix=11
    g.advance()
   if i==9:
    g.enter(3)
    g.town.place(8,11,9)
    g.cell=g.town.vendor
    g.key(KEY_ENTER)
   if i==8:g.fight()
   if i==6:
    g.intro.hide()
    g.combat.state.xp=150
    g.enter(10)
    g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
    g.fight()
    g.combat.state.who=0
    g.combat.state.team[0].at=g.combat.state.maxat
    g.sel=2
    g.act()
    assert(g.combat.anim==2)
   if i==7:
    g.enter(20)
    g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
    g.fight()
    g.sel=1
    g.act()
   if i==5:
    g.title.choice=0
    g.intro.begin()
    for n in 115:g.intro._process(.05*Engine.time_scale)
   if i==2:g.enter(1)
   if i==3:
    g.enter(0)
    g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
    g.fight()
   for j in 90 if i in [0,5,10] else 28:await process_frame
   if i==6:
    g.combat.elapsed=.93
    await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("user://check%d.png"%i)
  print(OS.get_user_data_dir())
 else:
  var lean="--lean" in OS.get_cmdline_user_args()
  var natural=lean or "--natural" in OS.get_cmdline_user_args()
  var alternate="--alternate" in OS.get_cmdline_user_args()
  var heroic="--hero_route" in OS.get_cmdline_user_args()
  seed(205 if alternate else 105)
  g.events.rng.seed=205 if alternate else 105
  var a={"effects":{},"atk":300,"str":400,"agi":200,"int":0,"dex":0}
  var e={"pdef":100,"mdef":0,"effects":{},"element_ranks":[0,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3]}
  var skill=g.combat.db.skills["2"]
  assert(g.combat.skill_base(a,e,skill,52)==8370)
  assert(g.combat.skill_base(a,e,skill,53)==10850)
  assert(g.combat.skill_base(a,e,skill,53,-50)==-5425)
  assert(g.combat.portions(8370,skill.hits)==43942)
  assert(skill.hits.size()==10)
  g.combat.state.maxat=8000
  var bar={"at":4100,"agi":40,"guard":false}
  assert(g.combat.delay(bar)==98)
  bar.guard=true
  assert(g.combat.delay(bar)==49)
  bar.at=8035
  g.combat.consume(bar)
  assert(bar.at==35)
  assert(skill.id==2)
  var saved_flags=g.combat.state.get("flags",null)
  g.combat.state.flags={"217":0}
  assert(g.combat.stats(0).can_use_talent)
  g.combat.state.flags["217"]=1
  assert(not g.combat.stats(0).can_use_talent)
  if saved_flags==null:g.combat.state.erase("flags")
  else:g.combat.state.flags=saved_flags
  print("Talent switch 217 OK")
  print("AT and Skill 2 damage OK")
  var cuts="--test-transitions" in OS.get_cmdline_user_args()
  var route_name="lean" if lean else "natural" if natural else "cut_path" if cuts else "hero_route" if heroic else "alternate" if alternate else "normal"
  g.SAVE="user://test_"+route_name+".json"
  g.title.start=true
  g.title.ticks=88
  for entry in [2,3]:
   g.title.choice=entry
   g.key(KEY_ENTER)
   await process_frame
   assert(g.entries().size()==(0 if entry==2 else 37))
   g.key(KEY_ESCAPE)
   assert(g.mode=="title")
  g.title.start=false
  g.key(KEY_ENTER)
  g.title.ticks=88
  g.title.choice=0
  g.key(KEY_ENTER)
  assert(g.mode=="difficulty" and g.difficulty.selected==1)
  g.key(KEY_ENTER)
  assert(g.mode=="intro")
  assert(not g.intro.flow.has("prompt"))
  for i in 8000:
   g.intro._process(.05*Engine.time_scale)
   if g.mode!="intro":break
  if g.cut.active:
   assert(g.cut.opening and g.cut.modulate.a==1.)
   for frame in 80:
    if g.cut.active:g._process(.05*Engine.time_scale)
  assert(g.mode=="talk")
  g.key(KEY_X)
  assert(g.mode=="pick")
  g.key(KEY_DOWN)
  g.key(KEY_ENTER)
  g.save_game()
  var old=g.ix
  g.enter(9)
  g.restore()
  assert(g.ix==old and g.stage==0 and g.answers["111"]==1)
  print("Title, pick and restore OK")
  g.enter(1)
  assert(g.song==1)
  g.ix=11
  g.advance()
  assert(g.song==-1)
  g.ix=14
  g.advance()
  assert(g.bg.playing and g.song==-1)
  g.enter(2)
  g.ix=g.seq.size()
  g.advance()
  complete_cut(g)
  assert(g.stage==41 and g.song==1)
  print("Town map and merchant cues OK")
  # Forest chest pages require V25 >= 3 after the outfit change.
  g.combat.state.variables["25"]=3
  g.enter(2)
  g.cell=int(g.m.edges[g.chests[0][0]][0])
  assert(g.take_chest())
  var old_bag=g.combat.state.bag.duplicate()
  g.enter(2)
  g.cell=int(g.m.edges[g.chests[0][0]][0])
  assert(not g.take_chest() and old_bag==g.combat.state.bag)
  g.combat.state.gold=1000
  g.open_section(1)
  g.key(KEY_E)
  assert(g.combat.state.gear[0]==0 and g.combat.state.gold==1000)
  g.combat.state.loot[g.combat.db.heroes[str(g.combat.members()[0])].weapons[1].name]=1
  g.key(KEY_E)
  g.key(KEY_2)
  assert(g.combat.state.gear[0]==1 and g.combat.state.gold==1000)
  g.key(KEY_ESCAPE)
  print("Chests, equipment and panel isolation OK")
  g.combat.reset()
  g.enter(3)
  g.combat.state.gold=5000
  for id in [6,7,8]:
   var gate=g.town.exits.find_custom(func(x):return x[1][2]==id)
   assert(gate>=0)
   g.cell=g.town.exits[gate][0]
   g.key(KEY_ENTER)
   assert(g.map_id==id)
   g.cell=g.town.vendor
   g.key(KEY_ENTER)
   for j in {6:3,7:1,8:8}[id]:
    assert(g.mode=="read" and g.line_no==j)
    g.key(KEY_ENTER)
   assert(g.mode=="shop")
   var old_gold=g.combat.state.gold
   g.key(KEY_ENTER)
   assert(g.kit.confirming and g.combat.state.gold==old_gold)
   g.key(KEY_ENTER)
   assert(g.combat.state.gold<old_gold)
   g.key(KEY_ESCAPE)
   if id!=8:g.key(KEY_ENTER)
   assert(g.mode=="field")
   g.save_game()
   g.restore()
   assert(g.map_id==id)
   g.key(KEY_T)
   for tick in 300:
    if g.town.auto or g.walk.size():g._process(.18)
    else:break
   assert(g.map_id==3 and g.cell==g.goal)
  print("Town exits, shops and restore OK")
  for branch in [[0],[1,0],[1,1,0],[1,1,1]]:
   g.combat.reset()
   g.enter(1)
   g.advance(true)
   for n in branch:
    assert(g.mode=="pick")
    g.sel=n
    g.key(KEY_ENTER)
    if g.mode=="talk":g.advance(true)
   assert(g.mode=="battle")
   assert(g.combat.state.gold==[0,1000,5000,2000][[[0],[1,0],[1,1,0],[1,1,1]].find(branch)])
  g.enter(11)
  g.advance(true)
  g.sel=1
  g.key(KEY_ENTER)
  if g.mode=="talk":g.advance(true)
  complete_cut(g)
  assert(g.stage==12)
  print("Merchant branches and alternate route OK")
  g.combat.reset()
  var trace=FileAccess.open("res://verification/traces/"+route_name+".jsonl",FileAccess.WRITE)
  var battles=0
  var encounters=[]
  var retries=0
  var reveals=0
  for id in g.data.maps:
   g.load_map(int(id),10,10)
   await process_frame
  for i in [0,1,2,41,5,3,4,42]+range(6,11)+[31,11]+([] if alternate else [22])+range(12,22)+range(23,31):
   if i==0:g.enter(i)
   assert(g.stage==i)
   if i in [9,10,31,11,22,12]:
    assert(g.combat.members()==[3,4] and g.party.size()==2)
   if i==13:
    assert(g.combat.state.history.has("016/1/3:110"))
    assert(g.combat.members()==[3,4,5] and g.party.size()==3)
    print("Recruitment boundary OK")
   if heroic and i==41:
    assert(g.combat.state.loot.get("英雄之书",0)==1)
    g.key(KEY_C)
    g.player_key(KEY_RIGHT)
    g.key(KEY_ENTER)
    g.combat.book_tick(.25)
    for page in 3:g.key(KEY_ENTER)
    g.combat.book_tick(.5)
    g.key(KEY_ESCAPE)
    assert(g.combat.state.flags["711"]==1 and g.mode=="field")
   if heroic and i>=3:assert(g.combat.state.flags["711"]==1)
   if natural and not lean and i==22:
    if g.map_id==4:
     walk_to(g,g.town.exits[0][0])
     g.town.interact()
    restock(g,[16,12])
   if heroic and i==22:
    print("Before pharmacy ",g.map_id)
    if g.map_id==4:
     walk_to(g,g.town.exits[0][0])
     g.town.interact()
    visit_pharmacy(g)
   if i in [3,13,19,20]:print("Supplies ",i," ",g.combat.state.get("vitals",{})," ",g.combat.state.gold," ",g.combat.state.loot.get("口服青霉素",0))
   if i==13:assert(g.combat.level(2)==5)
   if i in [41,6,10,13,15,19,20,28] and g.mode=="field":
    g.open_section(3)
    for j in g.combat.members().size():
     for pt in int(g.sys.available()):
      g.key([KEY_2,KEY_5,KEY_2][j] if pt%3 else KEY_4)
     g.key(KEY_9)
     if g.sys.confirming:g.key(KEY_ENTER)
     g.key(KEY_R)
    g.key(KEY_ESCAPE)
   if i in [41,13,15,19,20] and g.mode=="field":
    g.open_section(1)
    for j in g.combat.members().size():
     if not g.combat.state.owned[j]:g.key(KEY_E)
     g.key(KEY_DOWN)
    g.key(KEY_ESCAPE)
   if not natural and i in [41,13,15,19,20] and g.mode=="field":
    # Automated route fixture only. No remote shopping in the player panel.
    var reserve=heroic and i==41
    for slot in [1,0]:
     var supply=g.combat.db.items[slot]
     var amounts=[9,6] if reserve else [5,4]
     for j in amounts[slot]:
      if g.combat.state.gold>=supply.price and g.combat.state.bag[slot]<g.combat.item_limit():
       g.combat.state.gold-=supply.price
       g.combat.gain(supply.name,1,1 if slot==0 else 4)
   if i in [2,5,3,42,6,11,15,16,17,24,25,28,29,30]:
    assert(g.mode in ["talk","reveal"])
   else:
    g.key(KEY_T)
   if i not in [2,5,3,42,6,11,15,16,17,24,25,28,29,30] and g.cell!=g.guide_stop and (g.walk.is_empty() or g.walk.back()!=g.guide_stop):print("BLOCKED ",i)
   var healed=false
   for tick in 1600:
    acknowledge_cards(g)
    if g.mode=="crossing" and g.passages.active:
     g._process(.05)
     if not g.passages.active and g.mode=="field":g.key(KEY_T)
     continue
    if g.stage in [39,43] and g.mode=="talk":
     assert(g.combat.members()==[3,4] and g.party.size()==2)
     g.key(KEY_ENTER)
     continue
    if natural and not lean and i==20 and not healed and g.map_id==3:
     g.town.auto=false
     restock(g,[10,8])
     healed=true
     g.key(KEY_T)
    if not lean and ((heroic or natural) and i==31 or natural and i==19) and not healed and g.map_id==12:
     g.town.auto=false
     g.town.next_gate=-1
     var eye=g.events.db.eyes["12"]
     walk_to(g,eye[0]+eye[1]*g.m.w)
     g.key(KEY_ENTER)
     assert(g.mode=="recovery")
     var used_eye=g.events.eye_key
     assert(not g.combat.state.self_switches.get(used_eye,0),str(used_eye))
     g.key(KEY_ENTER)
     assert(g.mode=="field" and g.combat.state.self_switches[used_eye]==1)
     print("Natural route recovery OK" if natural else "Hero route recovery OK")
     healed=true
     g.town.prepare()
     g.key(KEY_T)
    if g.walk.size() or g.town.auto:g._process(.17)
    elif g.mode=="field" and g.guide_enemy>=0 and g.cell==g.guide_stop and g.at(g.cell).distance_to(g.at(g.goal))>1:
     g.key(KEY_ENTER)
     assert(g.mode=="battle")
     var enemy_key=g.events.active
     print("Guide encounter ",enemy_key)
     if enemy_key=="Map015/9/1":assert(not g.events.can_escape())
     for action in 250:
      if g.mode=="field":break
      if g.mode in ["battle","win","lost"]:trace_action(g,trace)
      if g.mode=="lost":
       retries+=1
       print("Field retry ",enemy_key," stage ",i)
      if g.mode=="battle" and g.events.scene=="":
       var unit=g.combat.state.team[g.combat.state.who]
       g.sel=1 if unit.sp>=150 and not actor_silent(g) else 0
       if unit.hp<unit.maxhp*.55 and g.combat.state.bag[0]>0:g.sel=unit.skills.size()+2
      g.key(KEY_ENTER)
     if g.mode!="field":print("Guide fight ",g.mode," ",g.turn," ",g.logtext)
     assert(g.mode=="field")
     if enemy_key=="Map015/9/1":assert(g.combat.state.self_switches["015/9/A"]==1)
     g.key(KEY_T)
    else:break
   if i==21 and g.stage==35:
    assert(g.map_id==3 and g.mode=="talk")
    for line in 4:g.key(KEY_ENTER)
    assert(g.stage==21 and g.mode=="field" and g.map_id==3 and g.combat.state.self_switches["003/7/A"]==1)
    g.key(KEY_ENTER)
    assert(g.map_id==4)
    g.key(KEY_T)
    for tick in 300:
     if g.walk.is_empty():break
     g._process(.17)
    print("Honey reminder and second confirmation OK")
   if g.map_id!=int(g.route[i][0]):print("Travel ",[i,g.map_id,g.cell,g.goal,g.guide_stop,g.guide_enemy,g.town.next_gate,g.notice])
   assert(g.map_id==int(g.route[i][0]))
   if i==22:assert(g.combat.state.self_switches.get("019/5/A",0)==1)
   if i==12 and alternate:assert(not g.combat.state.self_switches.get("019/5/A",0))
   if i in [41,5,3,42,6]:
    assert(g.mode=="talk")
    assert(g.route[i][5]=={41:"007/4/1",5:"010/11/1",3:"003/28/1",42:"010/11/3",6:"011/12/1"}[i])
    print("Auto ",g.route[i][5]," at ",g.map_id," V25=",g.combat.state.variables["25"])
   if i in [10,11]:
    assert(g.mode=="talk" and g.ix==1)
    assert(g.cell==(269 if i==10 else 13+34*g.m.w))
   if i==22:
    assert(g.mode=="talk" and g.ix==1 and g.song==1)
    assert(g.route[i][5]=="022/2/1" and g.cell==9+10*g.m.w)
    g.actions.finish()
    assert(g.player.position==Vector3(9.5,0,10.5) and g.track.cast["3"].position==Vector3(10.5,0,10.5))
   elif i in g.town.ARRIVALS:
    assert(g.mode in ["talk","reveal"] and g.map_id==g.town.ARRIVALS[i][0])
    print("Autorun ",i," cell ",g.cell)
   elif i not in [1,2,41,5,3,42,6,10,11,29,30]:
    if g.cell!=g.guide_stop:print("Guide failed ",[i,g.map_id,g.cell,g.goal,g.guide_stop,g.notice])
    assert(g.cell==g.guide_stop and g.at(g.cell).distance_to(g.at(g.goal))<=1)
    if g.mode=="field":g.key(KEY_ENTER)
   for n in 1600:
    complete_cut(g)
    if g.stage!=i or g.mode=="end":break
    if g.mode=="task_intro":
     g.key(KEY_ESCAPE)
     continue
    if g.mode=="reveal":reveals+=1
    if g.mode in ["battle","lost","win"]:trace_action(g,trace)
    if g.mode=="win":
     print("Outcome ",int(g.item[3])," ",g.events.outcome," round ",g.combat.state.round_no," foes alive ",g.combat.alive(g.combat.state.foes).size())
    if g.mode=="battle" and g.events.scene=="":
     if g.turn==0:
      if encounters.is_empty() or encounters[-1]!=int(g.item[3]):
       encounters.append(int(g.item[3]))
       battles+=1

     var actor=g.combat.state.team[g.combat.state.who]
     var fallen=g.combat.state.team.find_custom(func(u):return u.hp==0)
     if fallen>=0 and g.combat.state.loot.get("口服青霉素",0)>0:
      g.key(KEY_I)
      g.combat.cursor=g.combat.remedies().find_custom(func(r):return r[0].id==7)
      assert(g.combat.cursor>=0)
      g.combat.recipient=fallen
      g.key(KEY_ENTER)
      continue
     g.sel=1 if actor.sp>=150 else 0
     if actor.skills.size()>1 and actor.sp>=100 and actor.skills[0]==1 and g.combat.alive(g.combat.state.foes).size()==1:g.sel=2
     if actor.skills.has(38) and actor.sp>=200:g.sel=actor.skills.find(38)+1
     if actor.id==5 and g.item[3]==17 and not heroic:g.sel=0
     if actor.sp<100 or (actor.skills.has(38) and actor.sp<200):
      if g.combat.state.bag[1]>0:g.sel=actor.skills.size()+3
      else:g.sel=0
     if actor.hp<actor.maxhp*.55 and g.combat.state.bag[0]>0:g.sel=actor.skills.size()+2
    if g.mode=="gallery":
     g.key(KEY_ESCAPE)
     continue
    if g.mode=="lost":retries+=1
    if alternate and i==11 and g.mode=="pick":g.sel=1
    if g.mode=="battle" and g.events.scene=="" and actor_silent(g):g.sel=0
    g.key(KEY_ENTER)
   await create_timer(.085).timeout
   var expected=[1,2,3,4,5,5,6,7,8,8,9,11 if alternate else 10,12,13,13,14,14,15,16,17,18,19,11,19,19,20,20,20,21,21,22,9]
   if g.stage==i and g.mode!="end":print("Stopped ",i," ",g.mode," ",g.ix," ",g.logtext," turn ",g.turn," ",g.combat.state.team.map(func(a):return [a.hp,a.sp]),g.combat.state.foes.map(func(e):return e.hp))
   assert(g.combat.state.variables["25"]==({41:3,5:3,42:5}.get(i,expected[i] if i<expected.size() else -1)))
   print(i," ",g.mode," ",battles," ",g.combat.level()," V25=",g.combat.state.variables.get("25",0))
  if heroic:print("Hero route S711=",g.combat.state.flags["711"]," shards=",g.combat.state.loot.get("托帕碎屑",0))
  print("Troops ",encounters," retries ",retries)
  assert(g.mode=="field" and g.stage==32 and battles==10)
  assert(g.map_id==29 and g.cell==47+66*g.m.w and g.party.size()==2)
  assert(g.combat.members()==[3,4] and g.combat.state.flags["3"]==1)
  assert(encounters==[1,2,8,15,13,16,17,19,18,27])
  print("battles ",battles," reveals ",reveals)
  assert(reveals>=4)
  # Continue from the same live party. Let the last walking step finish.
  complete_cut(g)
  g.key(KEY_T)
  for tick in 1200:
   acknowledge_cards(g)
   if g.mode!="field" or g.stage!=32:break
   if g.walk.is_empty() and g.delay<=0:
    if g.cell==g.guide_stop:break
    g.key(KEY_T)
   g._process(.05)
   if tick==200:print("Door approach ",g.cell," ",g.guide_stop," ",g.walk.size()," ",g.hud.achievement_visible()," ",g.backlog.visible," ",g.delay)
  if g.stage==32:g.key(KEY_ENTER)
  complete_cut(g)
  assert(g.stage==33 and g.map_id==30,str([g.mode,g.stage,g.map_id,g.cell,g.goal,g.guide_stop,g.delay]))
  var lessons_seen=[]
  var lesson_won=false
  for tick in 500:
   complete_cut(g)
   if g.mode in ["battle","win","lost"]:trace_action(g,trace)
   if g.mode=="field" and g.interlude.unlocked(g):break
   if g.mode in ["talents","assists"]:
    lessons_seen.append(g.mode)
    if g.mode=="talents":g.key(KEY_ESCAPE)
    g.key(KEY_ESCAPE)
   elif g.mode=="battle" and g.events.scene=="":
    var player_unit=g.combat.state.team[g.combat.state.who]
    var first_spell=g.combat.db.skills[str(int(player_unit.skills[0]))]
    g.sel=1 if player_unit.sp>=g.combat.cost(first_spell,player_unit) and not actor_silent(g) else 0
    g.key(KEY_ENTER)
   elif g.mode in ["talk","battle","win"]:
    if g.mode=="win":
     assert(g.combat.state.troop==28 and g.combat.state.foes[0].hp==0)
     lesson_won=true
    g.key(KEY_ENTER)
   else:break
  trace.close()
  assert(lesson_won and lessons_seen==["talents","assists"],str([g.mode,g.ix,lessons_seen]))
  assert(g.mode=="field" and g.stage==34 and g.combat.state.variables["25"]==24)
  print("Continuous route 11 battles V25=24 OK")
  if natural:print("No injected supplies ",g.combat.state.gold," retries ",retries)
  if cuts or natural:
   g.music.stop()
   g.bg.stop()
   g.title.sound.stop()
   g.content.stop()
   await create_timer(.45,true,false,true).timeout
   g.queue_free()
   await create_timer(.7,true,false,true).timeout
   await process_frame
   quit()
   return
  g.enter(7)
  var mob=g.events.field[0]
  var uid=mob[1].key
  g.cell=mob[0]
  g.key(KEY_ENTER)
  assert(g.mode=="battle" and g.events.active==uid)
  var escape_actor=g.combat.state.team[0]
  g.key(KEY_ESCAPE)
  g.combat.elapsed=100.
  g.combat.ring.tick(100.)
  g.combat.sync_escape()
  assert(g.combat.state.vitals[str(int(escape_actor.id))].slice(0,2)==[escape_actor.hp,escape_actor.sp])
  assert(g.mode=="field" and not g.combat.state.cleared.has(uid))
  g.key(KEY_ENTER)
  g.save_game()
  g.enter(2)
  g.restore()
  assert(g.mode=="battle" and g.events.active==uid)
  for j in 60:
   if g.mode!="battle":break
   g.key(KEY_ENTER)
  assert(g.mode=="win")
  g.key(KEY_ENTER)
  assert(g.mode=="field" and g.stage==7 and g.combat.state.cleared.has(uid))
  g.save_game()
  g.restore()
  assert(not g.events.field.any(func(a):return a[1].key==uid))
  print("Encounter escape, restore, victory, removal OK")
  g.enter(0)
  g.advance(true)
  while g.mode=="pick":
   g.key(KEY_ENTER)
   if g.mode=="talk":g.advance(true)
  assert(g.mode=="battle")
  g.combat.reset()
  g.fight()
  var current=g.combat.state.who
  g.events.scene=""
  g.sel=1
  g.act()
  g.events.scene=""
  var remaining=g.combat.state.team[current].sp
  var saved_hp=g.combat.state.foes[0].hp
  var saved_turn=g.turn
  var saved_cast=g.combat.state.team[current].get("rt",0)
  g.save_game()
  g.enter(2)
  g.restore()
  assert(g.mode=="battle" and g.turn==saved_turn and g.combat.state.team[current].get("rt",0)==saved_cast and g.combat.state.team[current].sp==remaining and g.combat.state.foes[0].hp==saved_hp)
  print("Battle restore OK")
  var b=g.combat
  var enemy=b.db.groups["15"][0].duplicate(true)
  b.ai.init_unit(enemy)
  enemy.hp=enemy.maxhp
  assert(b.ai.choose(enemy,4,10).skill_id==311)
  assert(b.ai.choose(enemy,4,10).skill_id!=311)
  var index=1-int(b.state.who)
  b.state.team[index].hp=0
  b.state.loot["口服青霉素"]=1
  g.key(KEY_I)
  b.cursor=b.remedies().find_custom(func(r):return r[0].id==7)
  assert(b.cursor>=0)
  b.recipient=index
  g.key(KEY_ENTER)
  assert(b.state.loot["口服青霉素"]==0 and b.state.team[index].hp>0)
  print("Enemy skill schedule and revive OK")
  g.combat.reset()
  g.enter(3)
  var s=g.combat.state
  s.gold=30000
  s.xp=50
  for id in ["13","14"]:
   g.cell=g.sys.stalls[id]
   g.key(KEY_ENTER)
   for line in (6 if id=="13" else 3):
    assert(g.mode=="read" and g.line_no==line)
    g.key(KEY_ENTER)
   assert(g.mode=="shop" and g.town.seller==id)
   for j in g.town.goods().size():
    g.town.cursor=j
    g.key(KEY_ENTER)
    if g.kit.confirming:g.key(KEY_ENTER)
   g.key(KEY_ESCAPE)
   for line in (3 if id=="13" else 1):
    assert(g.mode=="read")
    g.key(KEY_ENTER)
   assert(g.mode=="field")
  g.town.place(10,6,8)
  g.cell=g.sys.stalls["2"]
  g.key(KEY_ENTER)
  assert(g.mode=="read" and g.reading_event=="010/2/1")
  for n in 20:g.key(KEY_ENTER)
  assert(g.mode=="field" and s.tasted and s.self_switches["010/2/A"])
  g.cell=g.sys.stalls["2"]
  g.key(KEY_SPACE)
  for n in 4:g.key(KEY_ENTER)
  assert(g.mode=="systems" and g.sys.tab=="室江餐馆")
  g.key(KEY_DOWN)
  g.key(KEY_ENTER)
  assert(s.recipes.size()==10)
  g.key(KEY_ESCAPE)
  g.enter(6)
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
  g.fight()
  s.who=0
  g.sel=g.combat.actions().size()-1
  g.act()
  assert(s.loot["小火苗"]==99)
  g.enter(3)
  g.open_section(4)
  g.sys.index=9
  g.key(KEY_ENTER)
  assert(g.sys.confirming and s.loot["鲤鱼王"]>0)
  g.key(KEY_ENTER)
  assert(s.loot["鲤鱼，逆转的王牌"]==1 and s.loot["鲤鱼王"]==0)
  var agi=g.combat.stats(1).agi
  g.key(KEY_R)
  g.key(KEY_C)
  assert(g.combat.stats(1).agi==agi and s.loot["鲤鱼，逆转的王牌"]==1)
  g.kit.recipient=1
  g.kit.use_item(g.kit.product("鲤鱼，逆转的王牌"))
  assert(g.combat.stats(1).agi==agi+9 and s.bonus["4"][4]==9)
  assert(g.sys.gain(g.sys.db.recipes[9],11)==8)
  assert(g.sys.gain(g.sys.db.recipes[9],20)==1)
  g.key(KEY_ESCAPE)
  g.save_game()
  g.combat.reset()
  g.restore()
  assert(g.combat.stats(1).agi==agi+9)
  assert(g.combat.state.tastes["4/112"]==1)
  print("Fish market, restaurant, fire, recipe 10, AGI +9 and restore OK")
  g.open_section(3)
  g.key(KEY_R)
  for j in 6:g.key(KEY_4)
  assert(g.sys.available()==0 and g.sys.pending[3]==5)
  g.key(KEY_9)
  assert(g.sys.confirming and g.combat.stats(1).agi==agi+9)
  g.key(KEY_ENTER)
  assert(g.combat.stats(1).agi==agi+19)
  g.key(KEY_ESCAPE)
  g.save_game()
  g.restore()
  assert(g.combat.stats(1).agi==agi+19)
  print("Ability allocation OK")
  g.combat.reset()
  g.enter(9)
  assert(not g.events.use_switch())
  g.enter(0)
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
  g.fight()
  g.key(KEY_X)
  assert(g.events.scene=="1-0")
  g.key(KEY_DOWN)
  g.key(KEY_ENTER)
  g.key(KEY_X)
  assert(g.combat.state.flags["26"]==1)
  g.combat.state.foes[0].hp=6200
  g.events.after()
  assert(g.events.scene=="1-1")
  g.key(KEY_X)
  assert(g.combat.state.team[0].effects.has("12") and g.combat.state.team[1].effects.has("17"))
  g.enter(28)
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
  g.fight()
  g.mode="battle"
  g.combat.state.round_no=20
  g.events.after()
  assert(g.events.outcome=="timeout" and g.combat.state.variables["41"]==1)
  print("Door lock, tutorial choice, buffs, timeout OK")
 g.combat.anim=0
 for node in g.hud.get_children():
  if node is AudioStreamPlayer:node.stop()
 g.score_sound.stop()
 g.chapter.music.stop()
 g.music.stop()
 g.intro.se.stop()
 g.bg.stop()
 g.title.sound.stop()
 g.content.stop()
 await create_timer(.5).timeout
 g.queue_free()
 await create_timer(.5).timeout
 quit()
