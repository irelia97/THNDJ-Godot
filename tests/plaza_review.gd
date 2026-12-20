extends "res://tests/ring_check.gd"

func shot(label):
 if DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 img.save_png("res://verification/reports/"+label+".png")

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://frontier-test-"+str(OS.get_process_id())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1280,720)
 g.set_process(false)
 g.title.hide()
 g.muted=true
 b=g.combat
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 b.state.variables["25"]=27
 g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.CONTEST),true)
 g.ix=0
 g.town.place(45,15,17,8)
 g.interlude.start_cast(g,g.interlude.db.contest_track)
 g.update_mask()
 print('Contest ',g.mode,' ',g.ix)
 g.actions.finish()
 # Isolate the stage for art review without the speech bubble.
 g.player.position=g.at(15+8*35)
 g.player.hide()
 g.hud.hide()
 g.camera(true)
 await shot("plaza-review")
 g.hud.show()
 b.state.variables["25"]=25
 g.track.clear()
 g.actions.reset()
 g.mode="field"
 g.stage=g.route.find_custom(func(r):return r[5]==g.interlude.DESERT)
 g.town.place(35,54,10,2)
 g.item=g.interlude.db.mobs.filter(func(m):return int(m.fight[3])==33)[0].fight.duplicate(true)
 g.fight()
 b.ring.tick(12.)
 await shot("sand-fight")
 print("Terrain ",g.item," ",b.state.team.size())
 b.events=[[0,1.,100,0,100,7]]
 b.schedule_fades(0)
 for t in [.9,1.,1.54,2.1]:
  b.elapsed=t
  print("Opacity ",t," ",b.foe_alpha(0))
  if t<=1.:assert(b.foe_alpha(0)==1.)
  if t==1.54:
   assert(absf(b.foe_alpha(0)-.5)<.04)
   await shot("sand-fade")
  if t==2.1:assert(not b.foe_visible(0))
 DirAccess.remove_absolute(g.SAVE)
 quit()
