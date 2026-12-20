extends "res://tests/card_sand_review.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://ui-review-"+str(OS.get_process_id())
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
 setup(15,13)
 g.mode="field"
 var items=["好吃的栗子","特别的存储卡 -b","特别的手稿 -b","勇者徽章"]
 for item in items:
  var tex=g.artwork(g.kit.product(item).icon)
  assert(tex.get_size()==Vector2(24,24),item)
  assert(tex.get_image().get_size()==Vector2i(256,256),item)
 var id=str(g.rewards.filter(func(r):return r[1]=="开锁专精")[0][0])
 var card=g.tex("award_card"+id+".png")
 assert(card.get_size()==Vector2(400,110))
 assert(card.get_image().get_size()==Vector2i(1600,440))
 g.hud.achievements=[id,"31"]
 g.hud.tick_achievements(60.)
 for key in [KEY_Z,KEY_E,KEY_ESCAPE]:
  g.command(key,true)
  g.command(key,false)
 assert(g.hud.achievements.size()==2)
 var mouse=InputEventMouseButton.new()
 mouse.button_index=MOUSE_BUTTON_LEFT
 mouse.pressed=true
 g._unhandled_input(mouse)
 assert(g.hud.achievements.size()==2)
 if DisplayServer.get_name()!="headless":await shot("quest-award")
 g.command(KEY_SPACE,true)
 g.command(KEY_SPACE,false)
 assert(g.hud.achievements==["31"])
 g.hud.tick_achievements(10.)
 g.command(KEY_KP_ENTER,true)
 g.command(KEY_KP_ENTER,false)
 assert(g.hud.achievements.is_empty())
 if DisplayServer.get_name()!="headless":
  g.mode="panel"
  b.sheet=2
  g.kit.slot=-1
  g.field_menu.focus=g.field_menu.CONTENT
  g.hud.queue_redraw()
  await shot("quest-status")
  g.mode="field"
  for item in items:
   var r=g.kit.product(item)
   g.event_item(126+int(r.kind),int(r.id),item,1)
  assert(g.event_rewards.size()==4)
  for i in 4:assert(g.event_rewards[i].icon==g.kit.product(items[i]).icon)
  g.event_rewards[0].remaining=1.8
  g.hud.queue_redraw()
  await shot("quest-gain")
  g.mode="bag"
  g.kit.category=3
  g.kit.bag_index=g.kit.stock().find_custom(func(r):return r.name==items[0])
  g.hud.queue_redraw()
  await shot("quest-bag")
 print("Quest icons, title card and dismissal OK")
 quit()
