extends "E:/THNDJ/TH813HD/tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://menu_polish_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.key(KEY_TAB)
 assert(g.mode=="title")
 g.title.hide()
 setup(4,4)
 g.town.place(4,9,8)
 g.camera(true)
 await photo("menu-armor")
 g.player_key(KEY_M)
 assert(g.mode=="field" and not g.sys.minimap_visible)
 await photo("menu-hidden")
 g.player_key(KEY_M)
 g.player_key(KEY_TAB)
 assert(g.mode=="field" and g.sys.minimap_visible)
 for id in [6,7,8]:
  var gate=g.town.db.links[str(id)][0]
  var x=int(gate[0])
  var y=int(gate[1])-2
  g.town.place(id,x,y)
  var w=int(g.m.w)
  var occupied=g.passages.occupancy(g)
  for offset in range(-5,6):
   var tile=x+offset+y*w
   assert(g.passages.can_walk(g,tile-w,tile,occupied))
   assert(g.passages.can_walk(g,tile,tile-w,occupied))
   if offset:assert(not g.passages.can_walk(g,tile,tile+w,occupied))
  g.town.place(id,x-3,y)
  assert(g.cell==x-3+y*w)
  if id==6:await photo("menu-floor")
 print("Shop floor and map OK")
 setup(3,3)
 var s=b.state
 s.gold=4120
 g.town.place(8,11,9)
 g.cell=g.town.vendor
 g.camera(true)
 g.key(KEY_ENTER)
 assert(g.reading_event=="008/1/1")
 for j in 8:
  assert(g.mode=="read" and g.line_no==j)
  g.dialogue.sync(g)
  g.key(KEY_ENTER)
 assert(g.mode=="shop")
 g.town.cursor=0
 for code in [KEY_DOWN,KEY_UP,KEY_S,KEY_W]:
  var first=g.town.cursor
  var delta=1 if code in [KEY_DOWN,KEY_S] else -1
  g.command(code,true)
  g.repeat_shop(.29)
  assert(g.town.cursor==posmod(first+delta,g.kit.wares().size()))
  for n in 5:g.repeat_shop(.09)
  g.command(code,false)
  g.repeat_shop(.5)
  assert(g.town.cursor==posmod(first+delta*6,g.kit.wares().size()))
 g.town.cursor=3
 g.command(KEY_ENTER,true)
 assert(g.kit.confirming)
 g.command(KEY_DOWN,true)
 g.repeat_shop(.5)
 assert(not g.kit.confirm_yes and not g.held_shop)
 g.command(KEY_ESCAPE,true)
 g.command(KEY_ESCAPE,true)
 print("Shop hold OK")
 setup(3,3)
 b.set_level(b.members()[0],6)
 g.field_menu.focus=g.field_menu.CONTENT
 g.open_section(3)
 var before=g.sys.unspent(0)
 for n in 5:g.player_key(KEY_1+n)
 await photo("menu-stats")
 g.player_key(KEY_ENTER)
 assert(g.sys.confirming and g.sys.unspent(0)==before)
 await photo("menu-confirm")
 g.player_key(KEY_TAB)
 g.player_key(KEY_ESCAPE)
 assert(not g.sys.confirming and g.sys.actor==0 and g.sys.pending==[1,1,1,1,1])
 g.player_key(KEY_9)
 g.field_menu.pointer(g,g.sys.confirm_rect(1).get_center())
 assert(not g.sys.confirming and g.sys.unspent(0)==before)
 g.player_key(KEY_ENTER)
 g.field_menu.pointer(g,g.sys.confirm_rect(0).get_center())
 assert(not g.sys.confirming and g.sys.unspent(0)==before-5)
 g.player_key(KEY_ENTER)
 assert(not g.sys.confirming)
 print("Stat confirmation OK")
 b.state.loot["英雄之书"]=1
 g.open_section(0)
 assert(g.kit.stock()[0].icon=="i界面-英雄之书.png")
 await photo("menu-book")
 var bird=g.artwork("i物理-火.png").get_image()
 assert(bird.get_pixel(90,154).r<.45 and bird.get_pixel(180,66).r>.6)
 if DisplayServer.get_name()!="headless":bird.save_png("res://verification/reports/menu-fire.png")
 b.state.enemy_info={}
 for id in g.kit.rules.book_order:b.state.enemy_info[str(int(id))]=2
 g.open_section(8)
 for i in g.kit.bestiary().size():
  g.sys.index=i
  if g.sys.book_skills().size()>1:break
 g.key(KEY_ENTER)
 assert(g.sys.book_skill==0)
 await photo("menu-enemy")
 setup(1,1)
 g.backlog.open(g,true)
 assert("按 Q 切换领队" in g.texts.ui("teach_keys"))
 await photo("menu-help")
 g.player_key(KEY_ENTER)
 setup(0,0)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 for i in 100:
  if g.events.scene=="":break
  g.key(KEY_ENTER)
 settle_ui()
 assert(g.events.scene=="" and b.ring.tab=="wheel")
 await photo("menu-speed")
 print("Menu icons and teaching OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

