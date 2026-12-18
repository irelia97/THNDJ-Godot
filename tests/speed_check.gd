extends SceneTree
func _initialize():
 run.call_deferred()
func press(g,keycode,repeat=false):
 var ev=InputEventKey.new()
 ev.keycode=keycode
 ev.pressed=true
 ev.echo=repeat
 g._unhandled_input(ev)
func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://speed_test_"+str(Time.get_ticks_usec())
 root.add_child(g)
 g.muted=true
 assert(g.speeds==[1,1] and Engine.time_scale==1.)
 press(g,KEY_MINUS)
 assert(Engine.time_scale==1.)
 press(g,KEY_EQUAL)
 assert(g.speeds==[1,1] and not g.speed_label.visible)
 g.mode="field"
 press(g,KEY_EQUAL)
 press(g,KEY_PLUS)
 press(g,KEY_KP_ADD)
 press(g,KEY_EQUAL)
 assert(g.speeds==[4,1] and Engine.time_scale==4.)
 press(g,KEY_KP_SUBTRACT)
 press(g,KEY_MINUS,true)
 assert(Engine.time_scale==3.)
 g.mode="title"
 press(g,KEY_MINUS)
 assert(Engine.time_scale==1. and g.speeds==[3,1] and not g.speed_label.visible)
 g.enter(0)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 assert(Engine.time_scale==1.)
 press(g,KEY_PLUS)
 assert(Engine.time_scale==2. and g.speeds==[3,2])
 var begin=g.combat.elapsed
 for i in 5:await process_frame
 assert(g.combat.elapsed==begin)
 g.events.scene=""
 for i in 5:await process_frame
 assert(g.combat.elapsed>begin and g.music.pitch_scale==1.)
 g.mode="win"
 assert(Engine.time_scale==2.)
 g.mode="field"
 assert(Engine.time_scale==3.)
 press(g,KEY_ESCAPE)
 for i in 2:press(g,KEY_UP)
 press(g,KEY_ENTER)
 assert(g.field_menu.page=="options")
 press(g,KEY_LEFT)
 assert(g.speeds==[3,1])
 press(g,KEY_RIGHT)
 press(g,KEY_PLUS)
 assert(g.speeds==[3,3] and g.field_menu.cursor==0)
 press(g,KEY_DOWN)
 press(g,KEY_MINUS)
 assert(g.speeds==[2,3] and Engine.time_scale==2.)
 g.speeds=[1,1]
 g.load_speeds()
 assert(g.speeds==[2,3] and Engine.time_scale==2.)
 g.mode="battle"
 assert(Engine.time_scale==3.)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(g.SAVE+".speed"))
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.4,true,false,true).timeout
 g.queue_free()
 await process_frame
 assert(Engine.time_scale==1.)
 print("Independent speeds OK")
 quit()
