extends SceneTree

func _initialize():
 run.call_deferred()

var capture="--capture-hall" in OS.get_cmdline_user_args()
func snapshot(g,label):
 g.dialogue.sync(g)
 if not g.chapter.narrating:g.dialogue.reveal(g)
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var frame=root.get_texture().get_image()
 frame.resize(960,540,Image.INTERPOLATE_LANCZOS)
 frame.save_png("res://verification/reports/interlude-"+label+".png")

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://interlude-check-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 var pages=g.chapter.read_voices(g.vm.pages["009/1/1"])
 for id in [9,19]:
  var ref=g.intro.script_data[3][str(id)]
  var row=pages[id]
  assert(row.frames==ref.frames and row.fade==ref.fade,str([id,row.frames,ref.frames]))
  assert(row.points.size()==ref.points.size())
  for j in row.points.size():assert(row.points[j]==ref.points[j])
 var raw=FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json")
 var old=g.saves.parse(raw).data
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(raw)
 f.close()
 for i in range(2):
  g.restore()
  assert(g.stage==34 and g.mode=="field" and not g.saves.fallback)
  var s=g.combat.state
  assert(s.variables["25"]==24 and s.variables["51"]==6)
  assert(s.team.size()==2)
  for j in range(2):
   for field in ["id","skills","level","hp","sp"]:
    assert(s.team[j][field]==old.state.team[j][field],field)
  for key in ["22","75","3"]:
   assert(s.flags[key]==1)
  for key in ["gold","loot","actor_xp","tp","unlocked_assists","recipes","titles","equip","tasks","skill_changes"]:
   assert(s[key]==old.state[key],key)
  assert(FileAccess.get_file_as_string(g.SAVE)==raw)
  assert(g.save_game())
  raw=FileAccess.get_file_as_string(g.SAVE)
  var saved=g.saves.parse(raw).data
  assert(saved.event_id==old.event_id and saved.map==29 and saved.cell==old.cell)
  s.variables["25"]=0
  s.gold=0
 print("Interlude save roundtrip OK")
 g.restore()
 assert(g.song==20 and g.music.stream.loop)
 # Align the painted front doors with the event cells, not the roof midpoint.
 var fronts=g.field_art.detail.props.filter(func(r):return r[0]=="depths" and r[1]==14 and r[3]>6)
 assert(fronts.size()==2)
 for door in [Vector2(42.5,60.98),Vector2(12.5,32.98)]:
  assert(fronts.any(func(r):return r[2].is_equal_approx(door)))
 g.town.place(29,42,61,8)
 g.key(KEY_ENTER)
 assert(g.song==20)
 assert(g.map_id==30 and g.mode=="field")
 assert(g.passages.contact(g,14+32*int(g.m.w)))
 assert(g.map_id==29 and g.cell==42+61*g.m.w and g.song==20)
 g.restore()
 g.key(KEY_T)
 print("Guide ",g.cell," -> ",g.goal," steps ",g.walk.size())
 for tick in 1000:
  if g.mode=="read":break
  g._process(.15)
 print("Arrival ",g.map_id," ",g.mode," ",g.cell)
 assert(g.mode=="read" and g.map_id==32 and g.cell==15+29*g.m.w)
 assert(g.reading.size()==18 and g.combat.state.flags["3"]==0)
 if "--capture-hall" in OS.get_cmdline_user_args():
  g.dialogue.sync(g)
  if not g.chapter.narrating:g.dialogue.reveal(g)
  g.hud.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://verification/reports/interlude-hall.png")
 for line in 18:g.key(KEY_ENTER)
 assert(g.mode=="crossing")
 for tick in 20:
  g._process(.1)
  if g.mode=="field":break
 var state=g.combat.state
 assert(g.mode=="field" and state.self_switches["032/11/A"]==1 and state.flags["3"]==1)
 assert(state.recipes.size()==old.state.recipes.size()+9)
 assert(state.tp==old.state.tp and state.gold==old.state.gold)
 assert(g.save_game())
 g.restore()
 assert(g.mode=="field" and g.map_id==32 and g.cell==15+29*g.m.w)
 assert(g.passages.contact(g,15+33*int(g.m.w)))
 assert(g.map_id==29 and g.cell==48+13*g.m.w)
 assert(g.passages.contact(g,48+12*int(g.m.w)))
 print("Revisit ",g.mode," ",g.map_id," ",g.combat.state.recipes," vs ",state.recipes)
 assert(g.mode=="field" and g.map_id==32 and g.combat.state.recipes.map(func(i):return int(i))==state.recipes.map(func(i):return int(i)))
 for i in range(11,20):
  var r=g.sys.db.recipes[i]
  assert(g.kit.product(r.name).kind==r.kind)
  for need in r.needs:g.combat.state.loot[need[0]]=need[1]
  g.sys.craft(i,1,true)
  assert(g.kit.count(r.name)==1)
  for need in r.needs:assert(g.kit.count(need[0])==0)
  assert(not g.combat.remedies().any(func(pair):return pair[0].name==r.name))
 print("Mirror hall roundtrip and nine equipment formulas OK")
 for choice in 2:
  g.restore()
  var s=g.combat.state
  s.flags["256"]=choice
  var before=s.goods["5"].get("0/194",0)
  var score=s.variables.get("42",0)
  g.key(KEY_T)
  for t in 160:
   g._process(.15)
   if g.walk.is_empty() and g.delay<=0:break
  print("Mirror ",g.cell," ",g.goal," ",g.player.get_child(1).frame)
  g.key(KEY_ENTER)
  assert(g.mode=="mirror_confirm")
  g.key(KEY_ENTER)
  assert(g.mode=="read" and g.reading_event=="032/2/1")
  for j in g.reading.size():g.key(KEY_ENTER)
  assert(g.mode=="chapter_card")
  assert(s.goods["5"].get("0/194",0)==before-1+choice)
  var seen={}
  var captured=false
  for t in 800:
   if g.mode!="chapter_card":break
   g._process(.1)
   if capture and choice==0 and not captured and g.chapter.images.size()==3 and g.chapter.images[2].alpha>.97:
    captured=true
    await snapshot(g,"title")
   if g.chapter.flow.has("voice"):
    var id=g.chapter.flow.voice
    if not seen.has(id) and g.chapter.verse_time>6.:
     assert(g.chapter.verse=="\n".join(g.interlude.db.poem[str(int(id))]))
     if capture and choice==0:await snapshot(g,"voice-"+str(id))
     seen[id]=true
  print("Desert ",g.map_id," ",g.mode," ",seen,g.chapter.flow.error)
  assert(seen.size()==2 and g.map_id==36 and g.mode=="talk")
  if capture and choice==0:
   for j in 40:g._process(.15)
   await snapshot(g,"desert")
  var picks=0
  for t in 130:
   g._process(.25)
   match g.mode:
    "talk":g.key(KEY_ENTER)
    "pick":
     if capture and choice==0:await snapshot(g,"choice")
     g.sel=choice
     picks+=1
     g.key(KEY_ENTER)
    "task_intro":g.key(KEY_ESCAPE)
    _:break
  print("Result ",g.mode," ",g.ix," ",s.variables.get("25")," ",s.variables.get("42")," ",s.tasks)
  assert(picks==1 and g.mode=="field" and s.variables["25"]==25)
  assert(s.variables["42"]==score+choice and s.tasks.count("10")==1 and s.flags["20"]==0 and s.flags["3"]==1)
  if choice==1:
   assert(g.save_game())
   g.restore()
   assert(g.mode=="field" and g.map_id==36 and g.combat.state.variables["25"]==25)
 DirAccess.remove_absolute(g.SAVE)
 print("Chapter 2 opening both choices and reload OK")
 quit()

func enter_desert(g):
 var b=g.combat
 # Start at the actual interlude save, including the mirror dialogue and task panels.
 assert(g.map_id==29 and b.state.variables["25"]==24)
 g.key(KEY_T)
 for tick in 1200:
  g._process(.15)
  if g.mode=="read":break
 assert(g.reading_event==g.interlude.INTRO)
 for line in g.reading.size():g.key(KEY_ENTER)
 for tick in 100:
  g._process(.1)
  if g.mode=="field":break
 g.key(KEY_T)
 for tick in 300:
  g._process(.15)
  if g.walk.is_empty() and g.delay<=0:break
 g.key(KEY_ENTER)
 assert(g.mode=="mirror_confirm")
 g.key(KEY_ENTER)
 assert(g.mode=="read" and g.reading_event==g.interlude.MIRROR)
 for line in g.reading.size():g.key(KEY_ENTER)
 for tick in 1200:
  g._process(.15)
  match g.mode:
   "talk":g.key(KEY_ENTER)
   "pick":
    g.sel=1
    g.key(KEY_ENTER)
   "task_intro":g.key(KEY_ESCAPE)
   "field":break
 print("Interlude to desert ",g.mode," ",g.map_id," ",g.cell," ",b.state.variables.get("42"))
 assert(g.map_id==36 and g.mode=="field" and b.state.variables["25"]==25)
 assert(b.state.variables["42"]==1 and b.state.tasks.count("10")==1)

func settle_map_change(game):
 for i in 100:
  if not game.cut.active:return
  game._process(.1)
 assert(false,"Transfer did not settle")
