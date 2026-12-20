extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://token_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true

 g.set_process(false)
 g.set_process_unhandled_input(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.title.hide()
 setup(15,12)
 for id in b.members():b.set_level(id,6)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 b.ring.tick(12.)
 for casting in [false,true]:
  for phase in [0.,.5,1.]:
   var marks=b.ring.layout([[phase,casting,true],[phase,casting,true],[phase,casting,true]],304.,661.)
   assert(absf(marks[1].x-marks[0].x)==46. and absf(marks[2].x-marks[1].x)==46.)
 await photo("equal-tokens")
 var faces={}
 for group in b.db.groups.values():
  for unit in group:
   var index=b.ring.battle_head(unit)
   if index>=0:faces[index]=unit
 assert(faces.size()==5)
 assert(faces[0].img=="b妖梦.png" and faces[1].img=="b幽幽子.png")
 assert(faces[2].id==22 and faces[3].id==10 and faces[4].id==11)
 var panel=Control.new()
 g.hud.add_child(panel)
 panel.draw.connect(func():
  panel.draw_rect(Rect2(240,210,800,258),Color("14152a"))
  for i in 5:
   var x=340+i*150
   assert(b.ring.enemy_face(panel,faces[i],Vector2(x,296),62,false))
   panel.draw_string(b.ring.bold_font(g.hud),Vector2(x-75,390),["魂魄妖梦","西行寺幽幽子","黑衣人","珠姬","纪梨乃"][i],HORIZONTAL_ALIGNMENT_CENTER,150,18,b.ring.gold)
   b.ring.token(panel,faces[i],Vector2(x,430),false,false)
 )
 await photo("five-heads")
 print("Tokens OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()
