extends "res://tests/chapter_positions.gd"
func play():
 for i in 1800:
  if g.mode=="field":return
  g._process(.2)
  if g.hud.achievement_visible():
   g.key(KEY_ENTER)
   continue
  match g.mode:
   "talk":
    await inspect_dialogue(2)
    g.key(KEY_ENTER)
   "pick":
    g.sel=0
    g.key(KEY_ENTER)
   "task_intro":g.key(KEY_ESCAPE)
   "battle":g.key(KEY_F1)
   "win","read":g.key(KEY_ENTER)
 assert(false,str([g.mode,g.map_id,g.ix]))

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://chapter-early-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 var s=g.combat.state
 s.variables["25"]=25
 s.variables["51"]=7
 g.interlude.travel(g,[0,0,37,28,44])
 await play()
 assert(s.variables["25"]==26)
 g.town.place(43,14,18,6)
 s.flags["31"]=1
 s.gold=5000
 g.key(KEY_ENTER)
 await play()
 g.town.place(37,38,21,8)
 g.key(KEY_ENTER)
 await play()
 assert(g.map_id==44 and s.variables["25"]==27)
 g.key(KEY_T)
 for i in 800:
  if g.mode!="field":break
  g._process(.1)
 await play()
 assert(g.map_id==45 and s.variables["25"]==29)
 print("Early positions OK ",lines.size())
 g.queue_free()
 await process_frame
 quit()
