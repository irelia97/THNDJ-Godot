extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://punch_capture_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 root.size=Vector2i(1280,720)
 var path="res://verification/reports/fists/"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
 for stage in [0,7]:
  root.size=Vector2i(1280,720)
  setup(stage,0 if stage==0 else 6)
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0] if stage==0 else g.events.field[0][1].fight.duplicate(true)
  if stage==7:
   g.item[3]=6
   g.item[4]="b室江镇树林.jpg"
  g.fight()
  g.events.scene=""
  b.start_clock()
  settle_ui()
  b.state.who=0
  var unit=b.state.team[0]
  var target=b.state.foes[0]
  target.hp=target.maxhp
  b.sequence(unit,[target],null,true)
  var track=b.tracks.filter(func(t):return t.has("fists"))[0]
  var seen={}
  for i in 108:
   b.elapsed=track.combo_start/40.+i/60.
   b.update_fx(g.hud)
   if b.elapsed*40.<track.end_tick:
    var actors=b.slots.filter(func(x):return x.visible and x.texture==b.combo.texture)
    assert(actors.size()==1)
    seen[[actors[0].texture,actors[0].region_rect.position]]=true
   if DisplayServer.get_name()=="headless":continue
   g.hud.queue_redraw()
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   assert(im.save_jpg(path+"%04d.jpg"%(i+(0 if stage==0 else 108)),.96)==OK)
  assert(seen.size()>=6)
  b.events=[[0,1.,20,80,100],[-1,1.,10,90,100],[-2,1.,-10,100,90]]
  b.elapsed=.99
  assert(b.recoil(0)==0.)
  b.elapsed=1.06
  assert(b.recoil(0)<0. and b.recoil(-1)>0. and b.recoil(-2)==0.)
  b.elapsed=1.2
  assert(b.recoil(0)<0. and absf(b.recoil(0))<10.)
  b.elapsed=1.33
  assert(b.recoil(0)==0.)
  print("Hit recoil OK ",stage)
  print("Three punches OK ",stage," ",seen.size())
  b.slots[0].show()
  b.hide_fx()
  assert(b.slots.all(func(slot):return not slot.visible))
  b.events.clear()
  b.tracks.clear()
  target.hits=[[2,10]]
  target.effects.clear()
  target.element_set=[]
  b.ai.tape=[[100,99]]
  var old=unit.hp
  b.sequence(target,[unit],null,true)
  b.ai.tape=null
  assert(b.events.size()==1 and b.events[0][2]=="MISS" and old==unit.hp)
  b.elapsed=b.events[0][1]-.01
  b.update_fx(g.hud)
  assert(not b.events[0][6] and b.recoil(-1)==0.)
  b.elapsed+=.03
  g.muted=false
  b.update_fx(g.hud)
  assert(b.events[0][6])
  if DisplayServer.get_name()!="headless" or "--test-sound" in OS.get_cmdline_user_args():
   assert(g.effect_players.any(func(x):return is_instance_valid(x) and x.get_meta("cue")=="miss_swing"))
  g.muted=true
  await photo("swing-miss-"+str(stage))
  b.tracks.clear()
  b.events.clear()
  b.update_fx(g.hud)
  unit.hp=0
  b.state.team[1].hp=0
  await photo("fallen-"+str(stage))
  print("Miss and fallen OK ",stage)
 setup(15,12)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 settle_ui()
 assert(b.state.team.size()==3)
 for hero in b.state.team:hero.hp=0
 await photo("fallen-party")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()
