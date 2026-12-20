extends "res://tests/ring_check.gd"

func refresh():
 g.hud.queue_redraw()
 await process_frame
 await process_frame

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://archive_test"
 g.muted=true
 root.add_child(g)
 g.set_process(false)
 g.title.hide()
 b=g.combat
 setup(7,6)
 var s=b.state
 s.enemy_info={"10":1,"11":2}
 s.beasts={}
 g.open_section(8)
 var entries=g.kit.bestiary()
 assert(entries.size()==380 and entries.back().id==420)
 assert(g.sys.rows()[0]=="？？？" and g.sys.rows().back()=="？？？")
 assert(g.kit.global_seen()==2)
 g.player_key(KEY_ENTER)
 g.player_key(KEY_TAB)
 assert(g.sys.book_skill==-1 and g.sys.book_page==0 and g.sys.book_skills().is_empty())
 await refresh()
 g.player_key(KEY_R)
 assert(g.sys.index==20)
 g.player_key(KEY_Q)
 g.player_key(KEY_DOWN)
 assert(g.sys.index==2)
 g.sys.index=9
 for i in [9,10]:
  var e=entries[i]
  assert(g.sys.index==i and g.sys.rows()[i]==e.name and b.opponents.handles(e))
  await refresh()
  g.player_key(KEY_RIGHT)
 assert(b.opponents.tile(10,0)!=b.opponents.tile(11,0))
 g.sys.index=10
 g.player_key(KEY_TAB)
 assert(g.sys.book_page==1)
 await refresh()
 g.mode="field"
 s.gallery={"001":1,"003":1,"006":1,"011":1}
 g.open_gallery()
 var cards=g.hud.portraits
 assert(cards.TOTAL==75 and cards.unlocked(g,0))
 await refresh()
 g.player_key(KEY_RIGHT)
 g.player_key(KEY_ENTER)
 assert(g.page==1 and not g.gallery_full)
 await refresh()
 g.player_key(KEY_RIGHT)
 g.player_key(KEY_ENTER)
 assert(g.gallery_full)
 g.player_key(KEY_RIGHT)
 assert(g.page==5)
 await refresh()
 g.player_key(KEY_ESCAPE)
 g.player_key(KEY_LEFT)
 assert(g.page==4)
 g.page=0
 g.player_key(KEY_LEFT)
 assert(g.page==74 and not cards.unlocked(g,74))
 await refresh()
 g.player_key(KEY_R)
 assert(g.page==14)
 assert(s.gallery.size()==4 and s.enemy_info.size()==2)
 print("Archive slots OK 380/75")
 quit()
