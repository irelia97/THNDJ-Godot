extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://saloon-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 var s=g.combat.state
 s.variables["25"]=26
 s.variables["51"]=7
 s.tasks.push_front("11")
 g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.TOWN),true)
 g.ix=g.seq.size()
 g.town.place(37,28,37,8)
 assert(g.save_game())
 for branch in 2:
  g.restore()
  g.town.place(37,31,20,8)
  g.key(KEY_ENTER)
  settle_map_change(g)
  assert(g.map_id==43 and g.town.exits.size()==1)
  g.town.place(43,6,7,8)
  g.key(KEY_ENTER)
  assert(g.mode=="read" and g.reading_event=="043/6/1")
  g.key(KEY_ESCAPE)
  var old=g.kit.count(g.interlude.db.food)
  g.town.place(43,19,19,8)
  g.key(KEY_ENTER)
  assert(g.kit.count(g.interlude.db.food)==old+1)
  g.key(KEY_ENTER)
  assert(g.kit.count(g.interlude.db.food)==old+1)
  assert(g.passages.contact(g,5+20*23))
  settle_map_change(g)
  if branch:
   g.town.place(37,38,21,8)
   g.key(KEY_ENTER)
  else:
   g.key(KEY_T)
   for tick in 500:
    if g.mode!="field" and not g.cut.active:break
    g._process(.1)
  print("Car ",g.mode," ",g.cell," ",g.goal)
  assert(g.mode=="talk" and g.route[g.stage][5]==g.interlude.CAR)
  g.actions.finish()
  assert(g.track.cast["2"].visible and g.track.cast["2"].get_child(1).modulate.a==1.)
  var reveal=false
  for tick in 400:
   if g.map_id==44:break
   g._process(.2)
   if g.cinema.pics.size()==2:reveal=true
   if g.mode=="talk":g.key(KEY_X if branch else KEY_ENTER)
  print("Meeting ",g.map_id," ",g.mode," ",g.cell," ",reveal)
  if not branch and g.cut.enabled():assert(reveal)
  assert(g.map_id==44 and g.song==363)
  for dest in [43,44]:
   var im=g.field_art.picture("hall"+str(dest)).get_image()
   im.resize(560,560,Image.INTERPOLATE_LANCZOS)
   im.save_png("res://verification/reports/saloon-%d.png"%dest)
  assert(g.mode=="talk" and g.track.cast.size()==3)
  assert(g.seq.size()==80 and g.cell==10+12*20)
  for i in 160:
   if g.mode=="field":break
   g._process(.2)
   g.key(KEY_ENTER if branch==0 else KEY_X)
  s=g.combat.state
  print("Suite ",branch," ",g.mode," ",s.variables["25"]," ",s.flags["20"]," ",s.flags["3"])
  assert(g.mode=="field" and s.variables["25"]==27 and not s.flags["20"] and s.flags["3"])
  assert(s.variables["51"]==7 and g.track.cast.is_empty())
  g.town.place(44,7,12,8)
  g.key(KEY_ENTER)
  assert(g.mode=="read" and g.reading_event=="044/1/2")
  g.key(KEY_ESCAPE)
  assert(g.passages.contact(g,(4 if branch==0 else 13)+16*20))
  settle_map_change(g)
  assert(g.map_id==43)
  assert(g.passages.contact(g,g.cell))
  settle_map_change(g)
  assert(g.map_id==44 and g.mode=="field")
  if branch==1:assert(g.save_game())
 assert(g.map_id==44)
 for file in ["c梅莉.png","c莲子.png","c天子.png","c134-Butler01.png","c001-Fighter01.png","c通用-学生.png"]:
  var im=g.field_art.people.sheet(file).get_image()
  for j in 16:
   var frame=im.get_region(Rect2i(j%4*160,j/4*240,160,240))
   var box=frame.get_used_rect()
   assert(box.size.y>=190 and abs(box.end.y-226)<=2,str(file))
  im.save_png("res://verification/reports/cast-"+file)
 var plaza=g.field_art.picture("square45").get_image()
 plaza.resize(560,544,Image.INTERPOLATE_LANCZOS)
 plaza.save_png("res://verification/reports/square-45.png")
 for trial in [[0,1000,1,2],[1,999,1,1],[2,0,0,0],[3,2000,1,3],[4,100,1,2]]:
  g.restore()
  s=g.combat.state
  assert(g.map_id==44 and s.variables["25"]==27)
  s.variables["42"]=trial[2]
  s.gold=trial[1]
  s.loot["境界石"]=1
  var medals=g.kit.count("勇者徽章")
  g.key(KEY_T)
  for tick in 600:
   if g.mode!="field" and not g.cut.active:break
   g._process(.1)
  print("Exit ",g.map_id," ",g.mode," ",g.cell)
  assert(g.map_id==37 and g.mode=="talk" and g.cell==32+20*45)
  var picks=0
  var panels=0
  var received=false
  var revealed=false
  for tick in 700:
   if g.mode=="field":break
   g._process(.2)
   if g.hud.achievement_visible():
    g.key(KEY_ENTER)
    continue
   if g.cinema.pics.size():revealed=true
   if g.reward_visible() and g.event_rewards[0].count==2 and g.event_rewards[0].icon==g.kit.product("勇者徽章").icon:received=true
   match g.mode:
    "talk":g.key(KEY_ENTER if trial[0]==0 else KEY_X)
    "pick":
     g.sel=[[0],[1],[2,0],[2,1],[2,2,0]][trial[0]][picks]
     picks+=1
     g.key(KEY_ENTER)
    "task_intro":
     panels+=1
     g.key(KEY_ESCAPE)
  print("Contest ",trial[0]," ",g.map_id," ",g.mode," ",s.variables["25"]," ",s.variables["42"]," ",s.gold," ",g.kit.count("境界石")," ",panels)
  assert(g.map_id==45 and g.mode=="field" and s.variables["25"]==29)
  assert(g.npcs.any(func(a):return a[1]=="045/13/2" and a[2].visible))
  assert(not g.npcs.any(func(a):return a[1]=="045/3/1" and a[2].visible))
  if trial[0]==0 and g.cut.enabled():assert(revealed)
  assert(s.variables["42"]==trial[3] and s.variables["51"]==8)
  assert(s.gold==(trial[1]-1000 if trial[1]>=1000 else trial[1]))
  assert(g.kit.count("境界石")==int(trial[1]>=1000))
  assert(g.kit.count("勇者徽章")==medals+2 and s.titles.has("36")==bool(trial[1]<1000))
  assert(received or g.event_rewards.any(func(r):return r.count==2 and r.icon==g.kit.product("勇者徽章").icon))
  assert(s.tasks.count("12")==1 and panels==(2 if trial[0]==0 else 0) and s.flags["3"] and not s.flags["20"])
 assert(g.save_game())
 g.restore()
 assert(g.map_id==45 and g.combat.state.variables["25"]==29)
 for n in [29,33]:
  g.combat.state.variables["25"]=n
  g.passages.refresh(g)
  g.cell=15+8*35
  g.train.reset(g)
  g.street.talk_nearby(g,15+7*35)
  assert(g.mode=="read" and g.reading_event==("045/13/2" if n==29 else "045/13/3"))
  for j in 30:
   if g.mode=="field":break
   g.key(KEY_ENTER)
  assert(g.mode=="field")
 g.restore()
 assert(g.passages.contact(g,10+33*35))
 settle_map_change(g)
 assert(g.map_id==37)
 assert(g.passages.contact(g,29))
 settle_map_change(g)
 assert(g.map_id==45)
 DirAccess.remove_absolute(g.SAVE)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await create_timer(.75).timeout
 print("Contest V25=29 OK")
 quit()
