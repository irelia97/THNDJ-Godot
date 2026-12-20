extends SceneTree
func _initialize():
 run.call_deferred()
func pad(g,button,down):
 var e=InputEventJoypadButton.new()
 e.button_index=button
 e.pressed=down
 g._unhandled_input(e)
func touch(g,pos,down):
 var e=InputEventScreenTouch.new()
 e.position=pos
 e.pressed=down
 g._unhandled_input(e)
func put(path,table):
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_string(JSON.stringify(table))
 f.close()
func snap(label):
 if "--capture" not in OS.get_cmdline_user_args():return
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 var image=root.get_texture().get_image()
 assert(image.save_png("res://verification/p06-"+label+".png")==OK)
 print(label," ",root.mode," ",root.size," ",root.content_scale_size)
func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://p06-test-"+str(Time.get_ticks_usec())
 g.muted=true
 root.add_child(g)
 assert(g.platform.display==1)
 var probe=load("res://scripts/platform_settings.gd").new()
 var temp=g.SAVE+".display-probe"
 var cfg=ConfigFile.new()
 cfg.set_value("platform","voice",80)
 assert(cfg.save(temp)==OK)
 probe.open(temp)
 assert(probe.display==1 and probe.voice==80)
 for saved in [0,2,1]:
  cfg.set_value("platform","display",saved)
  assert(cfg.save(temp)==OK)
  probe.open(temp)
  assert(probe.display==saved)
 assert(DirAccess.remove_absolute(temp)==OK)
 print("Borderless default and saved modes OK")
 g.content.root=g.SAVE+"-packs/"
 var local=g.content.root+"en/"
 var hd=g.content.root+"hd/"
 var folder=local+"voice/story/002/17/1"
 for dir in [folder,hd]:assert(DirAccess.make_dir_recursive_absolute(dir)==OK)
 var id="story/002/17/1/14"
 put(local+"lines.json",{id:"A test line","intro/0":"A longer line"})
 put(hd+"textures.json",{"portrait.png":"test.png"})
 assert(DirAccess.copy_absolute("res://assets/chest.ogg",folder+"/14.ogg")==OK)
 put(hd+"audio.json",{"5.mp3":"override.ogg"})
 assert(DirAccess.copy_absolute("res://assets/chest.ogg",hd+"override.ogg")==OK)
 var img=Image.create(8,16,false,Image.FORMAT_RGBA8)
 img.fill(Color.BLUE)
 assert(img.save_png(hd+"test.png")==OK)
 var table=JSON.parse_string(FileAccess.get_file_as_string("res://assets/lines_zh.json"))
 var extra=JSON.parse_string(FileAccess.get_file_as_string("res://verification/reports/original/chapter_lines.json"))
 var count=0
 for r in g.route:
  for i in r[4].size():
   var row=r[4][i]
   if not row[0] is String:continue
   var key=g.texts.line_id(r[5],r[4],i)
   if row[0]=="say":
    var body=row[1][1]
    if extra.has(key):assert(extra[key]==body)
    else:assert(table.get(key)==g.dialogue.color_code.sub(body,"",true).replace("\\","").trim_suffix("t"),str([r[5],i,key]))
    count+=1
   if row[0]=="pick":
    for j in row[1].size():
     var option=key+"/"+str(j)
     assert(extra.get(option,table.get(option))==row[1][j])
 print("Localized rows OK ",count)
 g.town.init_state()
 g.enter(0)
 g.open_section(5)
 assert(g.sys.rows().size()==11)
 g.sys.index=8
 pad(g,JOY_BUTTON_DPAD_RIGHT,true)
 pad(g,JOY_BUTTON_DPAD_RIGHT,false)
 assert(g.platform.locale=="en" and g.artwork("portrait.png").get_width()==8)
 assert(g.content.audio("5.mp3") is AudioStreamOggVorbis and g.content.audio("0.mp3") is AudioStreamMP3)
 assert(g.texts.text("missing","fallback")=="fallback")
 g.sys.index=9
 g.key(KEY_LEFT)
 assert(g.platform.voice==90)
 g.sys.index=7
 g.key(KEY_RIGHT)
 assert(g.platform.resolution==1)
 var settings=load("res://scripts/platform_settings.gd").new()
 settings.open(g.SAVE+".device")
 assert(settings.display==1)
 assert(settings.voice==90 and settings.locale=="en" and settings.resolution==1)
 for n in settings.SIZES.size():
  settings.resolution=n
  var fit=settings.dimensions(Vector2i(1280,720),Vector2i(1900,1000))
  assert(fit.x<=1900 and fit.y<=1000 and fit.x>0)
 await snap("menu")
 g.key(KEY_F11)
 assert(g.platform.display==0)
 settings.open(g.SAVE+".device")
 assert(settings.display==0)
 g.key(KEY_F11)
 assert(g.platform.display==1)
 if "--capture" in OS.get_cmdline_user_args():
  await snap("borderless")
  assert(root.mode==Window.MODE_FULLSCREEN)
  g.sys.index=6
  g.key(KEY_RIGHT)
  await snap("exclusive")
  assert(root.mode==Window.MODE_EXCLUSIVE_FULLSCREEN)
 g.key(KEY_F11)
 assert(g.platform.display==0)
 pad(g,JOY_BUTTON_B,true)
 pad(g,JOY_BUTTON_B,false)
 assert(g.mode=="field")
 var axis=InputEventJoypadMotion.new()
 axis.axis=JOY_AXIS_LEFT_X
 axis.axis_value=.85
 g._unhandled_input(axis)
 assert(g.controls.direction().x==1)
 axis.axis_value=.12
 g._unhandled_input(axis)
 assert(g.controls.direction()==Vector2.ZERO)
 g.advance()
 g.actions.tick(3.25)
 g.dialogue.sync(g)
 assert(g.dialogue.body=="A test line" and g.content.player.playing)
 assert(g.content.player.bus=="Voice")
 pad(g,JOY_BUTTON_A,true)
 assert(not g.dialogue.pending())
 g.repeat_dialogue(.4)
 assert(g.dialogue.body!="A test line" and not g.content.player.playing)
 for i in 100:
  g.actions.tick(.4)
  g.repeat_dialogue(.4)
 assert(g.mode=="pick" and g.held_confirm==0)
 pad(g,JOY_BUTTON_A,false)
 g.controls.device(true,false)
 g.controls.update_layout()
 var next=g.controls.zones[3][0].get_center()
 touch(g,next,true)
 touch(g,next,false)
 assert(g.sel==1)
 var confirm=g.controls.zones[4][0].get_center()
 touch(g,confirm,true)
 touch(g,confirm,false)
 assert(g.mode=="talk" and g.held_confirm==0)
 g.controls.update_layout()
 assert(g.controls.zones.size()==1)
 await snap("touch")
 g.controls.clear()
 for file in [folder+"/14.ogg",local+"lines.json",hd+"textures.json",hd+"test.png",hd+"audio.json",hd+"override.ogg",g.SAVE+".device"]:
  assert(DirAccess.remove_absolute(file)==OK)
 for dir in [folder,local+"voice/story/002/17",local+"voice/story/002",local+"voice/story",local+"voice",local,hd,g.content.root]:
  assert(DirAccess.remove_absolute(dir)==OK)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 g.score_sound.stop()
 await create_timer(.4).timeout
 g.queue_free()
 await process_frame
 print("Platform extensions OK")
 quit()
