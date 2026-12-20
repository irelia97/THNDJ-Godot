extends "res://tests/ring_check.gd"

func shot(name):
 if DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 assert(im.save_png("res://verification/reports/slots-"+name+".png")==OK)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://slots-test-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1280,720)
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.muted=true
 g.title.hide()
 b=g.combat
 var s=g.slots
 assert(not s.scan(g))
 setup(13,13)
 g.camera(true)
 b.state.gold=112
 s.seconds=3723
 await shot("field")
 g.player_key(KEY_ESCAPE)
 g.field_menu.cursor=2
 g.player_key(KEY_ENTER)
 assert(g.mode=="files" and s.index==2 and s.writing)
 await shot("new")
 g.player_key(KEY_ENTER)
 assert(g.mode=="field" and s.current==2 and s.scan(g) and s.first_free==3)
 var original=FileAccess.get_sha256(g.SAVE)
 g.player_key(KEY_F8)
 assert(s.current==2 and FileAccess.file_exists(s.path(g,1)))
 assert(g.save_game(true))
 assert(s.current==2 and FileAccess.get_sha256(g.SAVE)==original)
 print("Independent checkpoint, quick, manual and first free OK")
 g.player_key(KEY_ESCAPE)
 g.field_menu.cursor=1
 g.player_key(KEY_ENTER)
 assert(g.mode=="files" and not s.writing)
 g.player_key(KEY_2)
 assert(s.meta.duration=="01:02:03" and s.meta.party.size()==3)
 if DisplayServer.get_name()!="headless":assert(s.shot!=null)
 await shot("load")
 g.player_key(KEY_TAB)
 assert(s.writing and s.index==3)
 g.player_key(KEY_UP)
 g.player_key(KEY_ENTER)
 assert(s.confirming and not s.yes)
 await shot("confirm")
 g.player_key(KEY_ENTER)
 assert(not s.confirming and FileAccess.get_sha256(g.SAVE)==original)
 g.player_key(KEY_END)
 assert(s.index==500)
 b.state.gold=322
 g.player_key(KEY_ENTER)
 assert(s.current==500 and g.mode=="field" and s.scan(g) and s.stamps.has(500) and s.recent==500)
 b.state.gold=459
 g.player_key(KEY_F5)
 b.state.gold=1
 g.player_key(KEY_F9)
 assert(b.state.gold==459 and s.current==500 and FileAccess.get_sha256(g.SAVE)==original)
 print("F5 and F9, slot 500, no accidental overwrite OK")
 s.open(g,true)
 s.choose(g,500)
 b.state.gold=700
 g.player_key(KEY_ENTER)
 g.player_key(KEY_LEFT)
 g.player_key(KEY_ENTER)
 assert(g.mode=="field")
 g.restore(false,500)
 assert(b.state.gold==700)
 g.restore(false,1)
 assert(b.state.gold==112 and s.current==-1)
 b.state.save_disabled=true
 var quick=FileAccess.get_sha256(s.path(g,1))
 g.player_key(KEY_F8)
 g.player_key(KEY_F5)
 assert(g.mode=="field" and FileAccess.get_sha256(s.path(g,1))==quick)
 b.state.save_disabled=false
 b.state.variables["400"]=1
 g.player_key(KEY_F8)
 assert(FileAccess.get_sha256(s.path(g,1))==quick)
 b.state.variables["400"]=0
 g.open_section(5)
 g.player_key(KEY_ENTER)
 assert(g.mode=="files" and s.writing)
 g.player_key(KEY_ESCAPE)
 assert(g.mode=="systems")
 g.player_key(KEY_DOWN)
 g.player_key(KEY_ENTER)
 assert(g.mode=="files" and not s.writing)
 s.choose(g,2)
 g.player_key(KEY_ENTER)
 assert(g.mode=="field" and s.seconds==3723)
 var bad=FileAccess.open(s.path(g,4),FileAccess.WRITE)
 bad.store_string("broken")
 bad.close()
 s.open(g,true)
 s.choose(g,4)
 g.player_key(KEY_ENTER)
 assert(not s.confirming and g.mode=="files" and FileAccess.get_file_as_string(s.path(g,4))=="broken")
 g.player_key(KEY_ESCAPE)
 g.mode="title"
 g.title.ticks=88
 g.title.start=true
 g.title.choice=1
 g.title.choose(0,true)
 assert(g.mode=="files" and s.origin=="title")
 g.player_key(KEY_TAB)
 assert(not s.writing)
 s.choose(g,2)
 g.player_key(KEY_ENTER)
 assert(g.mode=="field" and b.state.gold==112 and s.current==2)
 print("Title, locked saves, bad files, confirmed overwrite and quick restore OK")
 setup(15,13)
 g.advance()
 var checkpoint=FileAccess.get_sha256(s.path(g,0))
 assert(b.state.history.has("023/4/1:0"))
 var resume=g.ix
 g.restore(true)
 assert(g.stage==15 and g.ix==resume and b.state.history.has("023/4/1:0"))
 assert(checkpoint==FileAccess.get_sha256(s.path(g,0)))
 print("Map023 checkpoint and resume without repeated save OK")
 for n in [0,1,2,4,500]:
  DirAccess.remove_absolute(s.path(g,n))
 g.content.stop()
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.35,true,false,true).timeout
 g.queue_free()
 await process_frame
 print("Save slots OK")
 quit()
