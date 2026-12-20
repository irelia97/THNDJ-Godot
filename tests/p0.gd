extends SceneTree
func _initialize():
 run.call_deferred()
var live="--capture" in OS.get_cmdline_user_args()
func capture_view(g,label):
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 assert(im!=null and im.save_png("res://verification/"+label+".png")==OK)
 print("Rendered ",label," ",im.get_size()," song=",g.song," ambience=",g.ambience)
var original=JSON.parse_string(FileAccess.get_file_as_string("res://verification/book_routes.json"))
func check_book(g,index,skip):
 var s=g.combat.state
 var expected=original["skip" if skip else "fresh"].states[index].duplicate(true)
 # One-off skip no longer persists the old S678 preference.
 expected[2][2]=0
 assert(g.song==1 and g.music.playing and g.music.stream.loop)
 assert(g.music.stream.data==FileAccess.get_file_as_bytes("res://assets/1.mp3"))
 var flags=[1,14,678,710,711].map(func(i):return int(s.flags.get(str(i),0)))
 var vars=[22,23,25,41].map(func(i):return int(s.variables.get(str(i),0)))
 var actual=[int(g.cell)%int(g.m.w),int(g.cell)/int(g.m.w),flags,vars,int(s.loot.get("英雄之书",0))]
 print("Book snapshot ",index," skip=",skip," ",actual)
 assert(JSON.stringify(actual)==JSON.stringify(expected.map(func(x):return x.map(func(i):return int(i)) if x is Array else int(x))))
func run():
 if live:root.always_on_top=true
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.muted=true
 g.SAVE="user://p0_test.json"
 for skip in [false,true]:
  g.mode="title"
  g.title.start=true
  g.title.choice=0
  g.title.ticks=88
  g.key(KEY_ENTER)
  assert(g.mode=="difficulty" and g.difficulty.selected==1)
  g.key(KEY_ENTER)
  assert(g.mode=="intro" and not g.intro.flow.has("prompt"))
  assert(g.intro.hint>0 and g.intro.layers.size()>0)
  g.intro.hold_skip(true,.45)
  g.intro.hold_skip(false,.1)
  assert(g.intro.held==0 and not g.intro.skipping)
  if skip:
   g.intro.hold_skip(true,1.1)
   assert(g.intro.wait_release and not g.intro.monologue.is_empty())
   g.intro.hold_skip(true,3.)
   assert(not g.intro.skipping and g.intro.held==0.)
   g.intro.hold_skip(false,.01)
   assert(not g.intro.wait_release)
  var pages=[]
  for tick in 10000:
   if g.mode!="intro":break
   g.intro._process(.05*Engine.time_scale)
   if g.intro.page>=0 and not pages.has(g.intro.page):
    pages.append(g.intro.page)
    assert(g.song==7)
  assert(pages==[0,1])
  assert(g.intro.monologue.transfer[0]==2 and g.combat.state.flags["14"]==1)
  assert(g.intro.flow.transfer[0]==9 and not g.combat.state.can_jump)
  assert(g.mode=="talk" and g.combat.state.flags["678"]==0)
  assert(g.forest_mask.visible and g.forest_mask.position==Vector2(640,288) and g.ambience==11)
  assert(g.combat.state.variables["492"]==1)
  assert(g.cell==15+5*g.m.w)
  assert(g.combat.state.variables["22"]==320 and g.combat.state.variables["23"]==192)
  if live and not skip:await capture_view(g,"forest")
  var task_visits=0
  for i in 3:
   assert(g.stage==i)
   if i==1:assert(g.cell==7+10*g.m.w and not g.forest_mask.visible)
   if g.mode=="field":
    g._process(.01)
    assert(g.backlog.visible and g.backlog.teaching)
    g.player_key(KEY_ENTER)
    assert(not g.backlog.visible and not g.combat.state.has("teach_pending"))
    g.key(KEY_T)
    var saw_card=false
    for tick in 1600:
     if g.mode=="chapter_card" and g.chapter.images.size()==2 and not saw_card:
      saw_card=true
      if live and not skip:await capture_view(g,"chapter")
     if g.walk.size() or g.town.auto:g._process(.17*Engine.time_scale if g.mode=="chapter_card" else .17)
     else:break
    assert(saw_card and g.chapter.flow.done)
    assert(i==1 and g.map_id==3 and g.mode in ["talk","reveal"] and g.song==1)
    if live and not skip:await capture_view(g,"town")
   var battle_seen=false
   for n in 600:
    if g.stage!=i:break
    if g.mode=="task_intro":
     assert(g.combat.state.tasks==([] if task_visits==0 else ["2","1"]))
     assert(g.combat.state.loot.get("英雄之书",0)==0)
     task_visits+=1
     g.key(KEY_ESCAPE)
     continue
    if g.mode=="battle" and not battle_seen:
     battle_seen=true
     assert(g.combat.state.round_no==0)
     if i==1:assert(g.song==-1 and g.ambience==8)
     if i==1:assert(g.combat.state.victory_me.name=="")
     if live and not skip:await capture_view(g,"tutorial"+str(i))
    if g.mode=="battle" and g.events.scene=="":
     var actor=g.combat.state.team[g.combat.state.who]
     g.sel=1 if actor.sp>=150 else 0
    g.key(KEY_ENTER)
   print(skip," stage ",g.stage," ",g.mode," map ",g.map_id," V25 ",g.combat.state.variables.get("25"))
   assert(g.stage==[1,2,41][i])
  assert(task_visits==2 and g.combat.state.loot["英雄之书"]==1)
  check_book(g,0,skip)
  var state=g.combat.state
  var team=[]
  for j in 2:
   var unit=g.combat.stats(j)
   team.append([unit.id,unit.level,g.combat.xp_for(unit.id),int(unit.hp),int(unit.sp)])
  print("Final party ",team)
  assert(JSON.stringify(team)==JSON.stringify([[3,2,50,820,350],[4,2,50,635,655]]))
  assert(state.self_switches["002/22/A"]==1 and not state.save_disabled)
  assert(state.victory_me.name=="004-Victory04" and state.victory_me.pitch==100)
  assert(state.bag[0]==3 and state.bag[1]==0 and state.loot["口服青霉素"]==2)
  assert(state.loot.get("看似无用的魔兽骨头",0)==0)
  assert(state.gold==2000 and g.combat.level(0)==2 and g.combat.level(1)==2)
  assert(g.combat.members()==[3,4])
  for enabled in [1,0]:
   g.key(KEY_C)
   g.player_key(KEY_RIGHT)
   g.key(KEY_ENTER)
   assert(g.combat.book_page==-2)
   g.combat.book_tick(.25)
   if enabled:
    assert(g.combat.book_page==0)
    g.key(KEY_ENTER)
    g.key(KEY_ENTER)
   assert(g.combat.book_page==2)
   if enabled:check_book(g,1,skip)
   assert(g.combat.book_choice==0)
   if not enabled:g.key(KEY_DOWN)
   g.key(KEY_ENTER)
   g.combat.book_tick(.5)
   assert(not g.combat.state.has("book_flow"))
   g.key(KEY_ESCAPE)
   check_book(g,3-enabled,skip)
   if live:await capture_view(g,("skip" if skip else "fresh")+"-711-"+str(enabled))
   g.save_game()
   g.combat.state.flags["711"]=9
   g.restore()
   assert(g.combat.state.flags["711"]==enabled and g.combat.state.flags["710"]==1 and g.combat.state.loot["英雄之书"]==1)
  var manual=FileAccess.get_file_as_bytes(g.SAVE)
  g.key(KEY_F7)
  assert(g.stage==2 and g.combat.state.variables["25"]==2)
  assert(g.combat.state.loot.get("英雄之书",0)==0)
  assert(not g.combat.state.save_disabled)
  g.combat.state.save_disabled=true
  g.key(KEY_F5)
  assert(FileAccess.get_file_as_bytes(g.SAVE)==manual)
  g.combat.state.save_disabled=false
  var revisits=0
  for i in 500:
   if g.stage==41:break
   if g.mode=="task_intro":
    revisits+=1
    g.key(KEY_ESCAPE)
   else:g.key(KEY_ENTER)
  assert(revisits==2 and g.stage==41)
  check_book(g,0,skip)
  assert(g.combat.state.self_switches["002/22/A"]==1 and not g.combat.state.save_disabled)
  assert(g.combat.state.gold==2000 and g.combat.level(0)==2)
  g.key(KEY_F9)
  check_book(g,3,skip)
  print("Auto checkpoint and manual restore OK ",skip)
  print("P0 OK skip=",skip)
  if live:await capture_view(g,"book-skip" if skip else "book")
 g.mode="title"
 g.title.choice=0
 g.title.ticks=88
 g.key(KEY_ENTER)
 assert(g.mode=="difficulty" and g.difficulty.selected==1)
 g.key(KEY_ENTER)
 assert(not g.intro.skipping)
 for tick in 10000:
  if g.intro.page>=0:break
  g.intro._process(.05*Engine.time_scale)
 assert(g.intro.page==0)
 g.player_key(KEY_SPACE)
 g.player_key(KEY_ENTER)
 assert(g.intro.page==0 and not g.dialogue.full and g.intro.timer==0.)
 for tick in 1000:
  if g.intro.page==1:break
  g.intro._process(.05*Engine.time_scale)
 assert(g.intro.page==1)
 g.intro.hold_skip(true,1.1)
 g.intro._process(2.)
 assert(g.mode=="talk" and g.combat.state.flags["14"]==1)
 g.restore()
 assert(g.combat.state.flags["678"]==0)
 print("One-shot intro skip and dialogue reveal OK")
 g.combat.state.flags["8"]=1
 g.events.parallel_tick(.75)
 assert(is_equal_approx(g.combat.state.heartbeat.wait,1.25))
 g.save_game()
 g.restore()
 g.events.parallel_tick(.5)
 assert(is_equal_approx(g.combat.state.heartbeat.wait,.75))
 g.combat.state.flags["8"]=0
 g.events.parallel_tick(.1)
 assert(not g.combat.state.has("heartbeat"))
 g.combat.state.variables["25"]=20
 g.enter(26)
 g.load_map(26,10,10)
 assert(g.events.field.any(func(o):return o[1].key=="Map026/20/1"))
 g.events.active="Map026/20/1"
 g.events.outcome="victory"
 g.events.finish()
 assert(g.combat.state.self_switches["026/20/A"]==1)
 g.save_game()
 g.enter(1)
 g.restore()
 assert(g.map_id==26 and not g.events.field.any(func(o):return o[1].key=="Map026/20/1"))
 print("Parallel wait, save/restore, Map026 self A OK")
 g.chapter.music.stop()
 g.music.stop()
 g.intro.se.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.36).timeout
 g.queue_free()
 await process_frame
 quit()
