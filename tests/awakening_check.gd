extends "res://tests/ring_check.gd"

func press(keys):
 for key in keys:g.player_key(key)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://awakening_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 setup(15,13)
 b.state.flags["75"]=1
 b.state.tp={"3":4,"4":0,"1":4,"2":0}
 var a=g.lessons.awakening
 press([KEY_C,KEY_LEFT,KEY_ENTER,KEY_ENTER])
 assert(a.page==a.TREE and a.selected()==0)
 var owner=a.id(g)
 press([KEY_ENTER,KEY_ENTER,KEY_ENTER,KEY_ENTER,KEY_ENTER])
 assert(a.points(g)==1 and a.scheme.size()==3 and a.warning!="")
 press([KEY_ESCAPE,KEY_DOWN,KEY_ENTER,KEY_ENTER])
 assert(a.selected()==2 and a.points(g)==0)
 press([KEY_ESCAPE,KEY_ESCAPE,KEY_ESCAPE])
 assert(a.page==a.TREE and a.scheme.size()==4)
 press([KEY_ESCAPE,KEY_ENTER])
 assert(a.points(g)==1 and a.scheme.size()==3)
 press([KEY_R,KEY_ENTER,KEY_ENTER,KEY_ESCAPE,KEY_ESCAPE,KEY_DOWN,KEY_ENTER])
 assert(a.page==a.TREE and a.scheme.is_empty() and a.points(g)==4)
 assert(b.state.get("talents",{}).get(owner,{}).is_empty())
 press([KEY_Q])
 assert(a.selected()==2)
 press([KEY_UP,KEY_ENTER,KEY_ENTER,KEY_ESCAPE,KEY_ESCAPE,KEY_UP,KEY_ENTER])
 assert(b.state.tp[owner]==3 and a.scheme.is_empty())
 press([KEY_Q])
 assert(a.layer(g,2,3)==[25,27,26])
 press([KEY_ESCAPE,KEY_LEFT,KEY_ENTER])
 assert(a.actor==1 and a.layer(g,2,2)==[54,52,53] and a.layer(g,2,3)==[56,57,55])
 press([KEY_ENTER,KEY_ENTER])
 assert(a.points(g)==0 and a.warning!="" and a.scheme.is_empty())
 press([KEY_ESCAPE,KEY_R])
 var seen={}
 for slot in a.heroes:
  a.select(g,slot)
  for j in 3:
   for i in a.rows[j].size():
    var n=a.selected()
    assert(not seen.has(n))
    seen[n]=true
    press([KEY_RIGHT])
   press([KEY_R])
 assert(seen.size()==62)
 if DisplayServer.get_name()!="headless":
  await photo("awakening-pointer")
  assert(g.field_menu.pointer(g,Vector2(442,157)))
  assert(a.branch==1)
  assert(g.field_menu.pointer(g,Vector2(345,477)))
  assert(a.selected()==45)
  assert(g.field_menu.pointer(g,Vector2(345,477)))
  assert(a.page==a.HELP)
  await photo("awakening-long")
  press([KEY_ESCAPE,KEY_ESCAPE])
  await photo("awakening-roster")
  assert(g.kit.pointer(Vector2(301,302)) and a.page==a.TREE and a.actor==0)
  await photo("awakening-tree")
  press([KEY_ENTER,KEY_ENTER,KEY_ESCAPE,KEY_ESCAPE])
  await photo("awakening-confirm")
  assert(g.field_menu.pointer(g,Vector2(480,444)))
  assert(a.page==a.TREE and a.scheme.is_empty() and b.state.tp[owner]==3)
 press([KEY_ESCAPE,KEY_ESCAPE,KEY_ESCAPE])
 assert(g.mode=="field")
 g.field_menu.open(g,true)
 g.field_menu.cursor=1
 press([KEY_ENTER,KEY_RIGHT])
 assert(a.actor==1 and a.page==a.ROSTER)
 press([KEY_ESCAPE])
 assert(g.mode=="pause" and g.field_menu.cursor==1)
 print("Awakening OK: 62 nodes, 6 trees, both entrances, staged spending, undo, discard and commit")
 g.queue_free()
 await create_timer(.45).timeout
 quit()
