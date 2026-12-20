extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://menu_views_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 setup(15,13)
 var s=b.state
 s.unlocked_assists={"0":true,"1":true}
 g.lessons.open(g,"assists",true)
 g.player_key(KEY_ENTER)
 await photo("aid-party")
 g.player_key(KEY_DOWN)
 g.player_key(KEY_RIGHT)
 g.player_key(KEY_ENTER)
 print("Aid ",s.assists,g.lessons.actor,g.lessons.cursor,g.mode)
 assert(s.assists[0]==0 and s.assists[1]==1)
 await photo("aid-single")
 g.mode="field"
 g.field_menu.open(g)
 await photo("pause")
 g.field_menu.page="options"
 g.field_menu.cursor=0
 await photo("options")
 g.field_menu.open(g,true)
 await photo("archive")
 g.mode="field"
 g.open_section(0)
 await photo("inventory")
 g.open_section(8)
 await photo("collection-start")
 s.recipes=[9]
 var r=g.sys.db.recipes[9]
 for need in r.needs.slice(0,4):b.gain(need[0],need[1]*2)
 g.open_section(4)
 await photo("recipe")
 for need in r.needs:b.gain(need[0],need[1]*3)
 if not g.field_menu.pointer(g,Vector2(850,535)):g.kit.pointer(Vector2(850,535))
 assert(g.sys.quantity==2)
 await photo("recipe-ready")
 g.sys.open("室江餐馆")
 s.recipes=[0,2,4,7,8,9]
 await photo("restaurant-list")
 g.open_section(5)
 g.sys.index=4
 await photo("system-speed")
 g.menu("chapters")
 await photo("chapter-select")
 g.mode="title"
 g.menu("book")
 await photo("manual")
 g.field_menu.pointer(g,Vector2(140,193))
 assert(g.page==1)
 for k in g.entries():
  assert(not g.data.book[k].is_empty())
  g.hud.moon.excerpt(k)
 print("Readable events ",g.entries().size())
 if DisplayServer.get_name()!="headless":
  g.menu("chapters")
  for n in g.entries():
   assert(g.hud.moon.scene_preview(g.route[n])!=null)
  assert(g.hud.moon.previews.size()<=6)
 g.queue_free()
 await create_timer(.5).timeout
 print("Menu views OK")
 quit()
