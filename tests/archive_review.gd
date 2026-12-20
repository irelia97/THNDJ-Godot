extends "res://tests/save_slots.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://archive_review_"+str(Time.get_ticks_usec())+".json"
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(1920,1080)
 g.set_process(false)
 g.muted=true
 b=g.combat
 g.title.hide()
 setup(28,21)
 g.ix=75
 assert(g.cinema.begin(g))
 for t in 1400:
  g.cinema.tick(.05)
  if g.cinema.current==427 and g.cinema.delay<.87:break
 assert(g.cinema.current==427)
 await shot("memory")
 g.cinema.reset()
 setup(15,13)
 g.mode="field"
 g.camera(true)
 b.state.challengemode=true
 await shot("before")
 var s=g.slots
 s.open(g,true)
 assert(s.preview_shot!=null)
 g.player_key(KEY_ENTER)
 s.open(g,false)
 assert(s.shot!=null and s.meta.difficulty=="挑战模式")
 g.player_key(KEY_ENTER)
 assert(b.state.challengemode)
 s.open(g,false)
 s.choose(g,2)
 g.player_key(KEY_DELETE)
 assert(s.confirming and s.deleting and not s.yes)
 await shot("delete")
 g.player_key(KEY_ENTER)
 assert(FileAccess.file_exists(g.SAVE) and not s.confirming)
 s.pointer(g,Vector2(860,685))
 assert(s.deleting)
 g.player_key(KEY_ESCAPE)
 assert(FileAccess.file_exists(g.SAVE))
 g.player_key(KEY_DELETE)
 g.player_key(KEY_LEFT)
 g.player_key(KEY_ENTER)
 assert(not FileAccess.file_exists(g.SAVE) and s.current==-1 and s.shot==null)
 if s.stamps.has(0):
  s.choose(g,0)
  g.player_key(KEY_DELETE)
  s.pointer(g,Vector2(522,387))
 assert(not s.title_has_save)
 g.player_key(KEY_ESCAPE)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 for i in 3:
  b.state.easy_mode=i==0
  b.state.challengemode=i==2
  var target=b.state.team[0]
  target.hp=target.maxhp
  var dealt=b.settle(b.state.foes[0],target,100,0)
  print("Hit ",i," ",dealt)
  assert(dealt==[50,100,100][i])
 g.mode="title"
 g.title.start=true
 g.title.ticks=88
 g.title.choice=0
 g.player_key(KEY_ENTER)
 assert(g.mode=="difficulty")
 await shot("difficulty")
 g.player_key(KEY_LEFT)
 assert(g.difficulty.selected==0)
 g.player_key(KEY_ESCAPE)
 assert(g.mode=="title" and b.state.challengemode)
 g.player_key(KEY_ENTER)
 g.difficulty.pointer(g,Vector2(1000,590))
 g.difficulty.tick(.25)
 await shot("extra")
 g.player_key(KEY_ENTER)
 assert(g.mode=="files" and s.origin=="difficulty")
 if not s.originals.is_empty():
  g.player_key(KEY_TAB)
  assert(s.legacy)
  for n in s.originals:
   s.choose(g,n)
   print("Original ",n," ",s.meta)
   assert(not s.meta.is_empty())
   g.player_key(KEY_DELETE)
   assert(not s.confirming)
  await shot("legacy")
  g.player_key(KEY_TAB)
  assert(not s.legacy)
 g.player_key(KEY_ENTER)
 assert(g.mode=="files" and not s.writing)
 await shot("locked")
 g.player_key(KEY_ESCAPE)
 assert(g.mode=="difficulty")
 setup(15,13)
 g.mode="field"
 b.state.variables["25"]=22
 assert(g.save_game())
 g.mode="title"
 g.difficulty.open(g)
 g.player_key(KEY_DOWN)
 g.player_key(KEY_ENTER)
 g.player_key(KEY_ENTER)
 assert(g.mode=="files" and s.problem!="")
 g.player_key(KEY_ESCAPE)
 var state=b.state
 state.flags["455"]=1
 state.variables["400"]=10
 assert(g.difficulty.eligible(JSON.parse_string(JSON.stringify(state))))
 for invalid in [0,11,1.5,"1",null]:
  state.variables["400"]=invalid
  assert(not g.difficulty.eligible(state))
 state.variables["400"]=10
 state.easy_mode=true
 assert(not g.difficulty.eligible(state))
 state.game_round=1
 state.flags["455"]=0
 assert(not g.difficulty.eligible(state))
 state.easy_mode=false
 assert(g.difficulty.eligible(state))
 g.mode="field"
 assert(g.save_game())
 g.mode="title"
 g.difficulty.open(g)
 g.player_key(KEY_DOWN)
 g.player_key(KEY_ENTER)
 var check=FileAccess.get_sha256(g.SAVE)
 g.player_key(KEY_ENTER)
 assert(check==FileAccess.get_sha256(g.SAVE))
 DirAccess.remove_absolute(g.SAVE)
 assert(g.mode=="intro" and b.state.challengemode and not b.state.easy_mode)
 print("Archive, damage and difficulty OK")
 g.queue_free()
 await create_timer(.35).timeout
 quit()
