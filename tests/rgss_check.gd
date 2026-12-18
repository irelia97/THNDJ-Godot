extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://verification/rgss.json"))
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.muted=true
 g.SAVE="user://rgss_replay.json"
 var b=g.combat
 var total=0
 for label in data:
  for key in data[label].clocks:
   var frames=data[label].clocks[key]
   b.reset()
   g.town.init_state()
   g.enter(int(key)-1)
   g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
   g.fight()
   assert(b.state.round_no==0 and b.state.troop==int(key))
   var units=b.state.team+b.state.foes
   assert(units.size()==frames[0].size())
   # Only the initial random AT is supplied by the original engine.
   for j in units.size():units[j].at=frames[0][j][2]
   var batch=units.duplicate(true)
   var delay=units.map(func(u):return b.delay(u)).min()
   b.advance_clock(batch,delay+1)
   for n in frames.size():
    if n>0:b.advance_clock(units,1)
    for j in units.size():
     var row=frames[n][j]
     var u=units[j]
     if u.hp!=row[0] or u.sp!=row[1] or u.at!=row[2] or u.effects.keys().map(func(k):return int(k))!=row[3].map(func(k):return int(k)):
      print("Mismatch ",label," troop=",key," frame=",n," unit=",j," expected ",row," got ",[u.hp,u.sp,u.at,u.effects])
      quit(1)
      return
    total+=1
   for j in units.size():assert(batch[j].at==units[j].at)
   print(label," troop=",key," snapshots=",frames.size())
 print("RGSS first command clocks matched ",total)
 g.music.stop()
 g.bg.stop()
 await create_timer(.4).timeout
 g.queue_free()
 await process_frame
 quit()
