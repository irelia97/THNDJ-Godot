extends "res://tests/interlude_save.gd"
var g

func approach(x,y):
 var old=g.goal
 g.goal=int(x+y*g.m.w)
 g.path()
 for tick in 900:
  g._process(.15)
  if g.walk.is_empty() and g.delay<=0:break
 assert(g.cell==g.guide_stop and g.mode=="field",str([g.map_id,g.at(g.cell),x,y,g.mode]))
 g.face_guide_stop()
 g.goal=old

func speak(x,y,key):
 approach(x,y)
 g.key(KEY_ENTER)
 print(key," ",g.mode," ",g.route[g.stage][5]," ",g.at(g.cell))
 assert(g.route[g.stage][5]==key and g.mode in ["talk","pick"])

func finish_lines(score=-1):
 var lines=0
 var seen=false
 while g.mode=="talk" and lines<80:
  g.dialogue.sync(g)
  if score>=0 and ("%d/5"%score) in g.dialogue.body:
   seen=true
   assert(g.dialogue.inks.size()>0)
  lines+=1
  g.key(KEY_ENTER)
 assert(g.mode=="field" and g.combat.state.flags["3"]==1)
 assert(score<0 or seen)
 return lines

func leave(id,x,y):
 if g.second.progress()==39:
  g.key(KEY_T)
  for tick in 300:
   g._process(.15)
   if g.map_id==id:break
 else:
  approach(9,17)
  assert(g.passages.contact(g,g.cell))
 assert(g.map_id==id and g.cell==int(x+y*g.m.w))

func visit(late):
 approach(23,63)
 g.key(KEY_ENTER)
 assert(g.map_id==31 and g.cell==9+17*g.m.w and g.song==20)
 for i in 2:
  var key="031/%d/"%(2+i)
  assert(g.npcs.any(func(a):return a[1].begins_with(key) and a[2].visible))
  speak(12-2*i,7,key+("2" if late else "1"))
  assert(g.save_game())
  g.restore()
  assert(g.map_id==31 and g.mode=="talk")
  assert(finish_lines()==9)
 leave(29,23,64)
 g.key(KEY_T)
 for tick in 1200:
  g._process(.15)
  if g.mode=="read" or (g.map_id==32 and g.mode=="field" and not g.town.auto):break
 if not late:
  assert(g.reading_event==g.interlude.INTRO)
  for line in g.reading.size():g.key(KEY_ENTER)
  for tick in 100:
   g._process(.1)
   if g.mode=="field":break
 assert(g.map_id==32)
 approach(15,26)
 g.key(KEY_ENTER)
 assert(g.mode=="mirror_confirm")
 g.key(KEY_ENTER)
 assert(g.map_id==33)
 assert(g.save_game())
 g.restore()
 assert(g.map_id==33 and g.mode=="field" and g.song==20)
 if not late:
  speak(9,9,"033/1/1")
  finish_lines()
 else:
  for score in [-1,4,6,5,5]:
   g.combat.state.variables["76"]=maxi(score,0)
   var count=g.combat.state.get("recipes",[]).size()
   var reward=score==5 and not g.combat.state.flags.get("38",0)
   speak(9,9,"033/1/4")
   while g.mode=="talk":g.key(KEY_ENTER)
   assert(g.mode=="pick" and g.save_game())
   g.restore()
   assert(g.mode=="pick")
   g.sel=0 if score<0 else 1
   g.key(KEY_ENTER)
   finish_lines(score)
   assert(g.combat.state.get("recipes",[]).size()==count+int(reward))
   if score>=0:
    assert(g.combat.state.dialogue_log.any(func(row):return ("%d/5"%score) in row[2]))
   if reward:
    assert(g.sys.db.recipes[int(g.combat.state.recipes.back())].formula==25)
   assert(bool(g.combat.state.flags.get("38",0))==(score==5))
 leave(32,15,27)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://visits-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 visit(false)
 g.key(KEY_T)
 for tick in 300:
  g._process(.15)
  if g.walk.is_empty() and g.delay<=0:break
 g.key(KEY_ENTER)
 assert(g.mode=="mirror_confirm")
 g.key(KEY_ENTER)
 assert(g.mode=="read" and g.reading_event==g.interlude.MIRROR)
 g.restore()
 g.combat.state.variables["25"]=39
 g.town.place(29,23,64,8)
 visit(true)
 for suffix in ["",".auto",".chronicle"]:
  if FileAccess.file_exists(g.SAVE+suffix):DirAccess.remove_absolute(g.SAVE+suffix)
 print("Room visits OK, dialogue reload, mirror, simulated evaluation 4, 6, 5, 5")
 quit()
