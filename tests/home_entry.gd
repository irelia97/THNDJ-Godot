extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://home-entry-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var args=OS.get_cmdline_user_args()
 if "--source" in args:
  # Never write into the source slot.
  var source=args[args.find("--source")+1]
  var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
  f.store_string(FileAccess.get_file_as_string(source))
  f.close()
  g.restore()
 else:
  g.combat.reset()
  g.town.init_state()
  g.combat.state.variables["25"]=22
  g.enter(32)
  g.town.place(29,47,66,4)
 assert(g.mode=="field" and g.stage==32 and g.map_id==29)
 assert(g.song==20 and g.music.stream.loop)
 var w=int(g.m.w)
 assert(g.goal==42+60*w)
 var fronts=g.field_art.detail.props.filter(func(r):return r[0]=="depths" and r[1]==14 and r[3]>6)
 assert(fronts.any(func(r):return r[2].is_equal_approx(Vector2(42.5,60.98))))
 g.goal=42+61*w
 g.path()
 for i in 300:
  g._process(.15)
  if g.walk.is_empty() and g.delay<=0:break
 assert(g.cell==42+61*w)
 g.goal=42+60*w
 g.passages.attempt(g,0,-1)
 g.key(KEY_ENTER)
 assert(g.map_id==30 and g.stage==33 and g.song==20 and g.mode=="talk")
 print("Home entry OK 029/6/1 -> 030/4/1, Music Box 20")
 for suffix in ["",".auto",".chronicle"]:
  if FileAccess.file_exists(g.SAVE+suffix):DirAccess.remove_absolute(g.SAVE+suffix)
 g.queue_free()
 await process_frame
 quit()
