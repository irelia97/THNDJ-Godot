extends SceneTree
var live="--capture" in OS.get_cmdline_user_args()
func _initialize():
 run.call_deferred()
func snap(label):
 if not live:return
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png("res://verification/dialogue-"+label+".png")==OK)
func send_key(g,k,down=true,echo=false):
 var e=InputEventKey.new()
 e.keycode=k
 e.pressed=down
 e.echo=echo
 g._unhandled_input(e)
func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://dialogue_sample_"+str(Time.get_ticks_usec())+".json"
 g.muted=true
 root.add_child(g)
 g.intro.begin()
 await snap("opening")
 for i in 8000:
  if g.intro.page==0:break
  g.intro._process(.05*Engine.time_scale)
 assert(g.intro.page==0)
 for rate in [1,2,3,4,3,2,1]:
  if rate!=g.speeds[0]:g.player_key(KEY_EQUAL if rate>g.speeds[0] else KEY_MINUS)
  assert(Engine.time_scale==rate and g.speeds[1]==1)
  var before=g.intro.timer
  for k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_Z]:g.player_key(k)
  assert(g.intro.page==0 and not g.dialogue.full and g.intro.timer==before)
  g.intro._process(.1*Engine.time_scale)
  g.dialogue.sync(g)
  assert(is_equal_approx(g.dialogue.elapsed,before+.1*rate))
 DirAccess.remove_absolute(ProjectSettings.globalize_path(g.SAVE+".speed"))
 g.intro._process(g.intro.duration()-g.intro.timer-1.)
 g.player_key(KEY_ENTER)
 assert(g.intro.page==0 and not g.dialogue.full)
 print("Monologue 1-4-1 speed and confirm isolation OK")
 await snap("voice")
 g.intro.hold_skip(true,1.01)
 g.intro._process(2.)
 assert(g.mode=="talk")
 g.actions.tick(3.25)
 var d=g.dialogue
 for mark in "（《「【“":
  var glyph=d.glyphs[mark]
  assert(glyph[4]+glyph[2]*3<glyph[6])
 d.sync(g)
 assert(d.pending() and d.opacity(0)==0.)
 d.tick(g,.06)
 assert(d.opacity(0)>0 and d.opacity(0)<1)
 var idx=g.ix
 g.player_key(KEY_ENTER)
 assert(g.ix==idx and not d.pending())
 if live:g.speed_until=0
 await snap("story")
 g.player_key(KEY_SPACE)
 assert(g.ix!=idx)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 for mark in "（《「【“":
  var glyph=d.glyphs[mark]
  assert(glyph[4]+glyph[2]*3<glyph[6])
 d.sync(g)
 assert(d.pending())
 var before=g.events.line
 g.player_key(KEY_SPACE)
 assert(not d.pending() and g.events.line==before)
 await snap("battle")
 if live:
  var saved_scene=g.events.scene
  g.events.scene=""
  await snap("commands")
  g.events.scene=saved_scene
  d.sync(g)
  d.reveal(g)
 g.player_key(KEY_ENTER)
 assert(g.events.line!=before)
 send_key(g,KEY_SPACE)
 for n in 30:
  if g.events.db.dialogue[g.events.scene][g.events.line][0]=="pick":break
  assert(not g.events.is_choice_prompt(g.events.db.dialogue[g.events.scene]))
  g.repeat_dialogue(.4)
 g.repeat_dialogue(1.)
 send_key(g,KEY_SPACE,true,true)
 assert(not g.held_confirm)
 send_key(g,KEY_SPACE,false)
 assert(g.events.db.dialogue[g.events.scene][g.events.line][0]=="pick")
 g.enter(0)
 g.advance()
 g.actions.tick(3.25)
 assert(g.mode=="talk")
 send_key(g,KEY_SPACE)
 var index=g.ix
 g.repeat_dialogue(.2)
 assert(g.ix==index)
 send_key(g,KEY_SPACE,false)
 g.repeat_dialogue(1.)
 assert(g.ix==index)
 send_key(g,KEY_ENTER)
 for n in 100:
  g.actions.tick(.4)
  if g.mode=="pick":break
  assert(not g.empty_choice_prompt())
  g.repeat_dialogue(.4)
 g.repeat_dialogue(1.)
 send_key(g,KEY_ENTER,true,true)
 assert(not g.held_confirm)
 assert(g.mode=="pick" and g.item[1].size()==3 and g.item[1][0]=="完全无视")
 await snap("choices")
 send_key(g,KEY_ENTER,false)
 send_key(g,KEY_ENTER)
 assert(g.mode!="pick" and not g.held_confirm)
 print("Hold dialogue OK")
 print("Direct story and battle choices OK")
 print("Dialogue reveal and skip OK")
 g.music.stop()
 g.bg.stop()
 g.intro.se.stop()
 g.title.sound.stop()
 await create_timer(.36).timeout
 g.queue_free()
 await process_frame
 quit()
