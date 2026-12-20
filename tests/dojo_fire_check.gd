extends "res://tests/ring_check.gd"

func capture(label):
 if DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/dojo-"+label+".png")

var poses=[]
func draw_stuns():
 var h=g.hud
 for i in 5:
  b.idle.paint(b,h,i+1,Vector2(155+i*220,158),115,.65,Color.TRANSPARENT,false,true)
 for i in poses.size():
  b.dizzy_boss(h,poses[i],Vector2(130+i%4*320,326+158*(i/4)),124,Color.TRANSPARENT)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://ward_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(960,540)
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 b=g.combat
 setup(24,19)
 g.town.place(24,19,11)
 var fire=g.dojo_fire
 assert(fire.wall!=null and fire.age<0. and fire.shards.size()>100)
 var n=0
 for a in g.npcs:
  if a[2].get_child(1).has_meta("fire_phase"):
   n+=1
   assert(not a[2].get_child(1).visible and a[2].get_child(-1) is MeshInstance3D)
 assert(n==5,str(n))
 g.actions.reset()
 g.ix=16
 g.mode="field"
 g.cam.position=Vector3(19.5,14,17.)
 g.cam.size=13.
 await capture("fire")
 g.item=g.seq[15]
 g.muted=false
 g.commands()
 assert(fire.age<0.)
 var cue=g.actions.clips.filter(func(c):return c[0]=="ward_break")[0]
 g.actions.elapsed=cue[1]+5
 g.actions.sample()
 assert(fire.age==.125)
 if "--test-sound" in OS.get_cmdline_user_args():assert(g.effect_players.filter(func(x):return x.get_meta("cue")=="ward_break" and x.playing).size()==1)
 await capture("break")
 for channel in g.effect_players:
  if is_instance_valid(channel):channel.stop()
 g.muted=true
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 g.actions.finish()
 await capture("after")
 assert(fire.age==1. and fire.wall.get_shader_parameter("ward")==0.)
 g.load_map(24,19,11)
 assert(fire.wall.get_shader_parameter("ward")==0.)
 print("Dojo flames, timed barrier sound, shards and reload OK")
 g.hud.hide()
 for row in [[25,19,48],[26,12,56],[27,23,9]]:
  setup(row[0],20)
  g.town.place(row[0],row[1],row[2])
  g.cam.position=Vector3(row[1]+.5,14,row[2]+8.4)
  g.cam.size=17.
  await capture("map"+str(row[0]))
 g.hud.show()
 g.item=["fight",0,0,21,"b剑道馆暗.jpg"]
 b.state.foes=b.db.groups["21"].duplicate(true)
 b.state.troop=21
 for id in [25,26,27]:
  g.map_id=id
  assert(b.stage_layout()==b.ring.cfg.stages.spirit_dojo)
  for i in 4:assert(b.point(i).y>=323 and b.point(i).y<=550)
 g.map_id=19
 assert(b.stage_layout()==b.ring.cfg.stages.dojo)
 print("Spirit dojo floor OK")
 for id in b.BOSSES:
  for group in b.db.groups.values():
   var slot=group.find_custom(func(u):return u.id==id)
   if slot>=0:
    poses.append(group[slot])
    break
 assert(poses.size()==b.BOSSES.size())
 for id in range(1,6):
  for tick in 48:
   assert(b.idle.frame(id,tick/20.,true)[0]!=b.idle.frame(id,tick/20.)[0])
 g.world.hide()
 g.hud.draw.connect(draw_stuns)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await capture("stuns")
 print("Five actor variants and all boss stuns OK")
 g.hud.draw.disconnect(draw_stuns)
 g.map_id=27
 g.fight()
 b.elapsed=100.
 b.ring.tick(100.)
 b.state.team[1].effects["2"]=1
 await capture("battle")
 g.queue_free()
 await process_frame
 await create_timer(.3).timeout
 quit()
