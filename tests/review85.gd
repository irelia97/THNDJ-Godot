extends "res://tests/ring_check.gd"

func snap(name):
 if DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 assert(im.save_png("res://verification/reports/85-"+name+".png")==OK)
 im.resize(800,450,Image.INTERPOLATE_LANCZOS)
 im.save_png("res://verification/85-"+name+".png")

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://review85_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1920,1080)
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 assert(b.opponents.CELLS[22][b.opponents.HOOD_SEAL][0]=="hood_seal")
 assert(b.opponents.tile(22,b.opponents.HOOD_SEAL).get_width()==766)
 setup(30,21)
 assert(g.song==9)
 g.advance()
 for i in 200:
  if not g.actions.waiting():break
  g.actions.tick(.1)
 g.camera(true)
 g.dialogue.sync(g)
 g.dialogue.tick(g,6.)
 await snap("island")
 var c=g.cinema
 g.ix=166
 assert(c.begin(g))
 for i in 1200:
  c.tick(.05)
  if c.current==820:break

 assert(c.current==820 and c.score.is_empty() and g.song==9 and g.music.playing)
 g.ix=236
 assert(c.begin(g))
 for i in 600:
  c.tick(.05)
  if c.current==1193:break
 assert(c.current==1193 and c.score.is_empty())
 await snap("finish")
 c.reset()
 print("Score cleared and track 9 restored")
 setup(15,13)
 b.state.flags["75"]=0
 assert(g.field_menu.sections(g).size()==5)
 b.state.flags["75"]=1
 b.state.tp={"3":3,"4":3,"1":3,"2":3}
 g.player_key(KEY_C)
 g.player_key(KEY_LEFT)
 assert(g.field_menu.tab(g)==7)
 var tree=g.lessons.awakening
 g.player_key(KEY_ENTER)
 assert(tree.page==tree.ROSTER and tree.heroes.size()==2)
 await snap("roster")
 g.player_key(KEY_ENTER)
 g.player_key(KEY_ENTER)
 assert(tree.page==tree.HELP and tree.points(g)==3)
 g.player_key(KEY_ENTER)
 assert(tree.points(g)==2 and b.state.tp[tree.id(g)]==3)
 await snap("tree")
 g.player_key(KEY_ESCAPE)
 g.player_key(KEY_DOWN)
 assert(tree.selected()==2)
 g.player_key(KEY_ENTER)
 g.player_key(KEY_ENTER)
 assert(tree.points(g)==2 and tree.warning!="")
 g.player_key(KEY_ESCAPE)
 g.player_key(KEY_R)
 assert(tree.branches[tree.branch]=="战斗系")
 g.player_key(KEY_ESCAPE)
 assert(tree.page==tree.CONFIRM and tree.choice==1)
 await snap("confirm")
 g.player_key(KEY_UP)
 g.player_key(KEY_ENTER)
 assert(b.state.tp[tree.id(g)]==2)
 g.player_key(KEY_ESCAPE)
 g.player_key(KEY_RIGHT)
 assert(tree.actor==1)
 g.player_key(KEY_ENTER)
 g.player_key(KEY_R)
 await snap("tree2")
 print("Tree unlock, spend, branch, actor OK")
 g.mode="field"
 b.state.titles={"31":true,"32":true,"1":true,"2":true,"3":true}
 g.hud.achievements=["31"]
 g.hud.achievement_age=2.
 await snap("popup")
 g.hud.clear_achievements()
 g.open_section(10)
 g.player_key(KEY_DOWN)
 g.player_key(KEY_DOWN)
 g.player_key(KEY_ENTER)
 assert(g.hud.awards.rows(g).size()==2 and g.hud.awards.browsing)
 await snap("awards")
 g.field_menu.pointer(g,Vector2(645,66))
 assert(g.hud.awards.details)
 await snap("details")
 for i in 3:g.player_key(KEY_ESCAPE)
 assert(g.mode=="field")
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 b.state.who=1
 var a=b.state.team[1]
 var sk=b.db.skills["25"]
 b.sequence(a,b.skill_targets(a,sk,b.state.foes[0]),sk,true)
 var f=b.tracks[0].light
 for delta in [-3,0,5]:
  b.elapsed=(f.start+f.hits[0]+delta)/40.
  b.update_fx(g.hud)
  await snap("rock"+str(delta))
 print("Awards and impact review OK")
 g.content.stop()
 g.queue_free()
 await create_timer(.5).timeout
 quit()

