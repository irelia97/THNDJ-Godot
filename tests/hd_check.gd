extends SceneTree
var g
var b
func _initialize():
 run.call_deferred()

func setup(stage,progress):
 b.reset()
 g.town.init_state()
 b.state.variables={"25":progress,"41":0}
 b.state.flags["3"]=1
 g.enter(stage)
 g.update_mask()
 g.until=0

var original="--original-art" in OS.get_cmdline_user_args()
func photo(label):
 if original:label="base-"+label
 for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
  root.content_scale_size=Vector2i(1280,720)
  root.size=size
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  print(label," ",im.get_size())
  assert(im.get_size()==size)
  assert(im.save_png("res://verification/reports/"+label+"-"+str(size.y)+".png")==OK)
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://hd_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.SAVE="user://hd_check_only.json"
 g.set_process(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 setup(0,0)
 g.advance()
 g.actions.finish()
 g.camera(true)
 g.dialogue.sync(g)
 g.dialogue.tick(g,5.)
 for name in ["2.png","hakiimoto.png","c妹红-幻想乡.png","ui_item_log.png"]:
  var texture=g.tex(name)
  if original:continue
  var row=g.hd[name]
  print(name," ",texture.get_size()," physical ",texture.get_image().get_size())
  assert(texture.get_size()==Vector2(row[1],row[2]))
  assert(g.source_image(name).get_size()==Vector2i(row[1]*row[3],row[2]*row[3]))
  # The field uses a separately drawn 5x walk sheet over the 4x archive.
  var scale=5 if name in g.field_art.people.walk.ROWS else row[3]
  assert(texture.get_image().get_size()==Vector2i(row[1]*scale,row[2]*scale))
 await photo("forest")
 var previous=g.hud.skin.last_box
 var speaker=g.track.highlight
 assert(is_instance_valid(speaker))
 speaker.position.x+=1.
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 assert(g.hud.skin.last_box.position.x>previous.position.x)
 speaker.position.x-=1.
 print("Follow OK")
 for i in 100:
  if g.mode=="pick":break
  g.advance()
 assert(g.mode=="pick")
 g.actions.finish()
 await photo("choices")
 for i in range(34,60):
  if g.seq[i][0]=="say" and "浩劫" in g.seq[i][1][1]:
   g.mode="talk"
   g.ix=i+1
   g.item=g.seq[i]
   g.actions.reset()
   g.track.frame()
   g.dialogue.sync(g)
   g.dialogue.tick(g,6.)
   g.camera(true)
   var pose=g.track.cast["18"].get_child(1)
   print("Seated ",i," ",pose.frame," ",pose.position.y)
   assert(pose.frame==1 and pose.position.y<.5)
   await photo("seated")
   break
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.dialogue.sync(g)
 g.dialogue.tick(g,4.)
 await photo("battle")
 if g.events.db.dialogue.has("1-0"):
  g.events.scene="1-0"
  for j in g.events.db.dialogue["1-0"].size():
   if g.dialogue.styles.has("battle/1-0/"+str(j)):
    g.events.line=j
    g.dialogue.sync(g)
    g.dialogue.tick(g,8.)
    assert(not g.dialogue.inks.is_empty())
    await photo("color")
    break
 g.events.scene=""
 setup(18,15)
 g.town.place(4,11,16)
 g.camera(true)
 assert(not g.party[1].visible)
 await photo("room")
 setup(4,3)
 g.town.place(2,30,1)
 g.camera(true)
 assert(g.street.swimmers.size()==4)
 await photo("mine")
 g.town.place(2,30,51)
 g.camera(true)
 g.street.tick(g,.6)
 await photo("fish")
 g.town.place(2,38,8)
 g.camera(true)
 await photo("chest")
 assert(g.take_chest())
 g.street.tick(g,.1)
 await photo("opened")
 await create_timer(1.65).timeout
 await photo("breeze")
 g.until=0
 g.town.place(3,48,30)
 g.camera(true)
 await photo("stream")
 assert(g.street.washer.get_child(1).frame==0)
 g.street.tick(g,.45)
 assert(g.street.washer.get_child(1).frame==2)
 await create_timer(.48).timeout
 await photo("stream2")
 g.town.place(3,47,7)
 g.camera(true)
 await photo("roof")
 g.hud.skin.chapter_start=Time.get_ticks_msec()-12000
 await photo("roof_late")
 g.town.place(3,72,21)
 g.cell=int(72+21*g.m.w)
 g.train.reset(g)
 assert(g.passages.contact(g,g.cell))
 g.dialogue.sync(g)
 g.dialogue.tick(g,4.)
 g.camera(true)
 await photo("conversation")
 g.key(KEY_ESCAPE)
 var granny=g.npcs.filter(func(row):return row[1]=="003/17/1")[0]
 g.cell=int(granny[0])+1
 g.train.reset(g)
 g.camera(true)
 g.read_event(granny[1])
 g.line_no=3
 g.dialogue.tick(g,6.)
 assert(g.hud.skin.speaker("老奶奶")==granny[2])
 await photo("granny")
 g.line_no=4
 g.dialogue.tick(g,6.)
 assert(g.hud.skin.speaker("妹红")==g.player)
 await photo("reply")
 print("HD rendering OK")
 g.music.stop()
 g.bg.stop()
 await create_timer(.4).timeout
 g.queue_free()
 await process_frame
 quit()
