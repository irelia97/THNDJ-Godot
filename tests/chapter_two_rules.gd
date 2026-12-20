extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://rules2-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 var b=g.combat
 var base=b.state.duplicate(true)
 for route in ["53","54"]:
  for score in [-1,0,1,7,8,11,12,15,16,17]:
   b.state=base.duplicate(true)
   var s=b.state
   s.variables["25"]=37
   s.flags[route]=1
   s.variables["42"]=score
   s.gold=0
   s.loot={}
   s.tp={"3":0,"4":0}
   s.recipes=[]
   g.town.place(33,9,17,8)
   for step in 4:
    if g.mode=="field":break
    g.advance(true)
   print("Grade ",route," ",score," gold ",s.gold," score ",s.variables["42"]," TP ",s.tp)
   assert(s.variables["25"]==38 and s.gold==4000 and s.variables["42"]==maxi(0,score))
   assert(s.tp["3"]==3 and s.tp["4"]==3)
   assert(g.kit.count("口服青霉素")==(5 if score>=1 else 0))
   assert(g.kit.count("光子推进器")==int(score>=8))
   assert(s.recipes.size()==int(score>=12))
   assert(g.kit.count("金角鱼")==2*int(score==16))
   assert(g.kit.count("皇家鹰鸣赤霞珠葡萄酒")==int(score==16))
   g.hud.clear_achievements()
 b.state=base.duplicate(true)
 var s=b.state
 for id in [3,4]:b.set_level(id,20)
 for flag in [0,1]:
  s.flags["711"]=flag
  g.item=g.route[g.second.stages["065/2/1"]][4].filter(func(x):return x[0] is String and x[0]=="fight")[0]
  b.start()
  for turn in range(1,7):
   s.round_no=turn
   b.hero_turn()
   b.hero_turn()
   if flag and turn in [2,3,6]:
    assert(s.forced.size()==(2 if turn==6 else 1))
    for entry in s.forced:assert(entry.skill==1385 and entry.slot>=2)
    b.drain_forced()
   else:assert(s.forced.is_empty())
  s.flags["711"]=flag
  s.flags["1"]=1
  s.flags["34"]=0
  g.item=g.route[g.second.stages["072/1/1"]][4].filter(func(x):return x[0] is String and x[0]=="fight")[0]
  b.start()
  assert(s.flags["721"]==1-flag and s.flags["711"]==1-flag)
  assert(s.foes[0].effects.has("38"))
  var opening_count=s.variables["30"]
  assert(b.remaining_turns()==opening_count)
  if capture and flag==0:
   b.start_clock()
   b.elapsed=1.
   b.queue_track(1,400,Vector2.ZERO,true,false)
   b.tracks.back().title=[0,9999,"天穹禁法",true]
   await snapshot(g,"deadline")
   b.tracks.pop_back()
  for retry in 2:
   g.mode="lost"
   b.start()
   assert(s.flags["711"]==1-flag and s.flags["721"]==1-flag)
   assert(s.variables["30"]==opening_count and not s.abort_page)
  for turn in range(1,21):
   s.round_no=turn
   b.hero_turn()
   if turn<20:
    assert(not s.abort_page)
    assert(b.remaining_turns()==20-turn,str([turn,s.variables["30"],b.remaining_turns()]))
  assert(s.flags["34"]==1 and s.abort_page and s.variables["30"]==0)
  s.flags["711"]=flag
  s.flags["34"]=0
  b.start()
  var old=g.kit.count("托帕碎屑")
  s.foes[0].hp=0
  b.troop_pages(1,true)
  b.troop_pages(1,true)
  assert(g.kit.count("托帕碎屑")==old+flag*2 and not s.flags["34"])
 print("Chapter two grade and boss rules OK")
 DirAccess.remove_absolute(g.SAVE)
 g.queue_free()
 await process_frame
 quit()
