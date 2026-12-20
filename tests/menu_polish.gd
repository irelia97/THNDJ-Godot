extends "res://tests/ring_check.gd"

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
  g.repeat_navigation(.29)
  assert(g.town.cursor==posmod(first+delta,g.kit.wares().size()))
  for n in 5:g.repeat_navigation(.09)
  g.command(code,false)
  g.repeat_navigation(.5)
  assert(g.town.cursor==posmod(first+delta*6,g.kit.wares().size()))
 g.town.cursor=0
 var maximum=g.kit.limit(g.kit.wares()[0])
 assert(maximum>1)
 for code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
  var direction=1 if code in [KEY_RIGHT,KEY_D] else -1
  g.kit.amount=maximum if direction>0 else 1
  g.command(code,true)
  var expected=1 if direction>0 else maximum
  g.repeat_navigation(.29)
  assert(g.kit.amount==expected)
  for n in 5:
   g.repeat_navigation(.09)
   expected=1+posmod(expected-1+direction,maximum)
   assert(g.kit.amount==expected)
  g.command(code,false)
  g.repeat_navigation(.5)
  assert(g.kit.amount==expected and not g.held_navigation)
 g.kit.amount=1
 g.town.cursor=3
 g.command(KEY_ENTER,true)
 assert(g.kit.confirming)
 g.command(KEY_DOWN,true)
 g.repeat_navigation(.5)
 assert(not g.kit.confirm_yes and not g.held_navigation)
 g.command(KEY_ESCAPE,true)
 g.command(KEY_ESCAPE,true)
 print("Shop hold OK")
 setup(4,4)
 b.set_level(b.members()[0],18)
 b.state.recipes=range(11)
 b.gain(b.db.spark.name,8)
 b.gain("鲤鱼",2)
 b.gain("鳗鱼",1)
 g.field_menu.focus=g.field_menu.CONTENT
 for section in [0,2,4]:
  g.open_section(section)
  var size=g.kit.stock().size() if section==0 else g.sys.rows().size()
  assert(size>=3)
  for code in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
   var delta=1 if code in [KEY_DOWN,KEY_S] else -1
   var start=g.kit.bag_index if section==0 else g.sys.index
   g.command(code,true)
   g.repeat_navigation(.29)
   assert((g.kit.bag_index if section==0 else g.sys.index)==posmod(start+delta,size))
   for i in 4:g.repeat_navigation(.09)
   g.command(code,false)
   g.repeat_navigation(.5)
   assert((g.kit.bag_index if section==0 else g.sys.index)==posmod(start+5*delta,size))
  if section==0:
   g.kit.bag_index=g.kit.stock().find_custom(func(r):return r.name==b.db.spark.name)
   assert(g.kit.bag_index>=0)
   var icon=g.kit.stock()[g.kit.bag_index].icon
   assert(icon!="" and g.artwork(icon)!=null and icon==g.hud.moon.ingredient_icon(b.db.spark.name))
   await photo("menu-spark-bag")
 g.command(KEY_DOWN,true)
 g.mode="field"
 assert(not g.held_navigation)
 print("Inventory, skills and crafting navigation OK")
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
 # Verify the current vector icon rather than sample points from the retired raster.
 var reference=Image.new()
 assert(reference.load_svg_from_string(FileAccess.get_file_as_string("res://art/ink/i物理-火.svg"))==OK)
 bird.clear_mipmaps()
 assert(bird.get_size()==Vector2i(256,256) and bird.get_data()==reference.get_data())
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
 for tab in ["bag","spell"]:
  b.ring.tab=tab
  g.command(KEY_DOWN,true)
  assert(g.held_navigation==KEY_DOWN)
  g.repeat_navigation(.31)
  g.command(KEY_DOWN,false)
  assert(not g.held_navigation)
 print("Menu icons and teaching OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()
