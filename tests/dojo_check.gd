extends "res://tests/scene_cut_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://dojo_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 # Byte-for-byte references from 8.13fix, checked independently of the route data.
 assert(FileAccess.get_sha256("res://assets/c幽幽子.png")=="8aabcabe73507e7985a3030ad0d26f6308ed76461d97c3214e9c0e95b3511031")
 assert(FileAccess.get_sha256("res://assets/1.mp3")=="c8426071af8c74aca5ce37efcd32b37d896df0673c577bccf44efd23ab61a75b")
 assert(FileAccess.get_sha256("res://assets/14.mp3")=="7d56fa55206da9e97d3411ca15a3b1f38cb159b2f3fea0e9ca0e8b4fab9c989b")
 for skip in [false,true]:
  setup(22,10)
  b.state.flags["51"]=1
  g.town.place(19,15,26)
  assert(g.stage==43 and g.mode=="talk" and b.members()==[3,4])
  assert(g.song==1)
  var entry=g.cell
  var target=g.goal
  assert(g.save_game())
  g.key(KEY_F9)
  assert(g.stage==43 and g.mode=="talk" and g.cell==entry and g.ix==1)
  assert(g.party.size()==2 and b.members()==[3,4])
  for step in 70:
   if g.mode=="field":break
   g.actions.finish()
   g.key(KEY_X if skip else KEY_ENTER)
  assert(g.mode=="field" and g.stage==22 and g.map_id==19 and g.goal==target)
  assert(b.state.self_switches.get("019/5/A",0)==1 and not b.state.has("side_return"))
  assert(b.members()==[3,4] and g.party.size()==2)
  # Re-enter through the south gate after a detour to the pharmacy.
  g.town.place(7,11,8)
  assert(g.save_game())
  g.key(KEY_T)
  g._process(.17)
  g.key(KEY_F9)
  assert(g.map_id==7 and g.stage==22 and g.walk.is_empty() and not g.town.auto)
  assert(g.guide_enemy==-1 and g.guide_stop==-1)
  assert(b.state.self_switches.get("019/5/A",0)==1)
  if skip:g.key(KEY_Q)
  travel(22)
  assert(g.mode=="talk" and g.ix==1 and g.song==1)
  g.actions.finish()
  assert(g.player.position==Vector3(9.5,0,10.5))
  assert(g.track.cast["3"].position==Vector3(10.5,0,10.5))
  var director=g.track.cast["2"]
  assert(director.position==Vector3(9.5,0,7.5) and director.get_child(1).frame==12)
  assert(g.train.shown==0 and director.get_child(1).texture==g.field_sheet("c幽幽子.png"))
  assert(FileAccess.get_sha256("res://art/field/director.png")=="68065c45287c1c6b4ef289f3e414839234d36b6d9c0c4da235b76e22f1e5bf80")
  assert(g.field_art.people.PEOPLE["c幽幽子.png"][0]=="director")
  if skip:
   # Simulate a misplaced player in a pre-0.6.24 conversation save.
   g.actions.poses["-1"][1]=0
   assert(g.save_game())
   g.key(KEY_F9)
   assert(g.ix==1 and g.mode=="talk" and g.player.position==Vector3(9.5,0,10.5))
  if not skip:
   for step in 180:
    if g.ix>=51:break
    if g.cut.active or g.cinema.active:g._process(.17)
    else:
     g.actions.finish()
     g.key(KEY_ENTER)
    if g.ix<=49:assert(g.song==1)
   assert(g.ix==51 and g.song==14)
  play_scene(skip,"022/2/1")
  assert(g.stage==12 and b.members()==[3,4])
  assert(g.map_id==22 and g.song==14)
  b.state.cleared["Map015/9/1"]=true
  travel(16)
  g.actions.finish()
  assert(g.cell==149)
  play_scene(skip,"016/1/3")
  assert(g.stage==13 and b.members()==[3,4,5] and g.party.size()==3 and b.level(2)==5)
  assert(g.save_game())
  g.key(KEY_F9)
  assert(g.stage==13 and b.members()==[3,4,5] and g.party.size()==3 and b.level(2)==5)
  travel(5)
  play_scene(skip,"005/6/1")
  assert(g.stage==14)
  travel(19)
  assert(g.cell==1039 and g.track.cast.has("10"))
  assert(g.mode=="talk" and g.route[g.stage][5]=="019/10/2")
  assert(g.song==12)
  print("Dojo restore and recruitment OK skip=",skip)
 DirAccess.remove_absolute(g.SAVE)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 g.content.stop()
 await create_timer(.4,true,false,true).timeout
 g.queue_free()
 await create_timer(.7,true,false,true).timeout
 quit()

func travel(dest):
 g.key(KEY_T)
 var last=-1
 for tick in 1800:
  if last!=g.map_id:
   last=g.map_id
   print("Travel ",[g.stage,last,g.cell,g.goal,g.mode,g.guide_enemy])
  g._process(.17)
  if g.mode=="field" and g.walk.is_empty() and g.guide_enemy>=0 and g.cell==g.guide_stop:
   g.key(KEY_T)
   assert(not g.town.auto and g.guide_enemy>=0)
   var row=int(g.player.get_child(1).frame/4)
   assert(g.cell+[int(g.m.w),-1,1,-int(g.m.w)][row]==g.guide_enemy)
   # Simulate removal of this blocker only. Combat runs in check.gd.
   print("Adjacent blocker ",g.guide_enemy," auto=",g.town.auto)
   for obj in g.events.field:
    if obj[0]==g.guide_enemy:obj[2].hide()
   g.key(KEY_T)
  if g.mode=="talk" or (g.mode=="field" and g.walk.is_empty() and not g.town.auto):break
 print("Arrival ",[g.stage,g.map_id,g.cell,g.goal,g.mode,g.notice,g.guide_enemy])
 if dest in [16,19,22]:assert(g.map_id==dest and g.mode=="talk")
 else:assert(g.map_id==dest and g.at(g.cell).distance_to(g.at(g.goal))<=1)

func play_scene(skip,event):
 assert(g.route[g.stage][5]==event)
 if g.mode=="field":g.key(KEY_ENTER)
 assert(g.mode=="talk")
 var start=g.stage
 for tick in 500:
  if g.stage!=start and not g.cut.active:return
  if g.cut.active or g.cinema.active:g._process(.17)
  else:
   g.actions.finish()
   g.key(KEY_X if skip else KEY_ENTER)
 assert(false,"Scene stalled "+event+" "+g.mode)
