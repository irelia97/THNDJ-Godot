extends "res://tests/ring_check.gd"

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

 g.set_process(false)
 g.set_process_unhandled_input(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.title.hide()
 setup(7,6)
 g.town.place(3,45,27)
 g.mode="field"
 var grid=Control.new()
 g.hud.add_child(grid)
 var sheets=[]
 for n in ["c辉夜.png","c辉夜-幻想乡（2）.png","c妹红.png","c妹红-幻想乡.png","c妖梦.png"]:
  var tex=g.field_sheet(n)
  assert(tex.has_meta("stride_rate"))
  var sheet=tex.get_image()
  sheet.clear_mipmaps()
  for d in 4:
   var first=sheet.get_region(Rect2i(160,d*240,160,240))
   var other=sheet.get_region(Rect2i(480,d*240,160,240))
   if d in [1,2] and "妹红" in n:assert(first.get_data()!=other.get_data())
   if "妖梦" in n and d in [0,3]:
    var head=Rect2i(0,0,160,74)
    assert(first.get_region(head).get_data()==other.get_region(head).get_data())
  sheets.append(tex)
 grid.draw.connect(func():
  grid.draw_rect(Rect2(0,0,1280,720),Color("273637"))
  for j in sheets.size():
   for i in 12:
    var src=Rect2(i%4*32,[0,1,3][int(i/4)]*48,32,48)
    grid.draw_texture_rect_region(sheets[j],Rect2(6+106*i,144*j,96,144),src)
 )
 await photo("gait75")
 grid.queue_free()
 await process_frame
 print("Gait OK")
 setup(7,6)
 g.item=g.events.field[0][1].fight.duplicate(true)
 g.item[3]=15
 g.item[4]="b室江镇树林.jpg"
 g.fight()
 g.events.scene=""
 b.start_clock()
 b.elapsed=100.
 b.ring.tick(100.)
 assert(g.artwork("b妖梦.png").get_height()==312)

 b.ring.tab="enemy"
 b.ring.steps.clear()
 b.state.foes[0].effects={"22":3,"14":3}
 b.state.team[0].effects={"3":3,"2":2}
 b.state.team[1].effects={"43":2,"17":3}
 b.events=[[0,0.,463,500,963]]
 b.schedule_total(0,true,0.)
 b.tick_totals(.1)
 b.update_fx(g.hud)
 var flame=b.slots.back()
 assert(flame.visible and flame.texture!=null)
 var start=flame.region_rect
 await photo("states75")
 g.clock+=.23
 b.update_fx(g.hud)
 assert(flame.region_rect!=start)
 b.state.foes[0].effects.erase("22")
 b.update_fx(g.hud)
 assert(not flame.visible)
 await photo("clean75")
 var pos=b.total_center(0,170.)
 assert(pos.x>=97. and pos.x<=873. and pos.y>=142. and pos.y<=556.)
 assert(absf(pos.x-b.point(0).x)<1.)
 assert(pos.y+42.<b.ring.target_tip(0).y-17.)
 b.ring.tab="spell"
 g.sel=1
 pos=b.total_center(0,170.)
 assert(not b.menu_overlaps(Rect2(pos-Vector2(97,32),Vector2(194,78))))
 b.ring.tab="enemy"
 g.sel=0
 g.queue_free()
 await process_frame
 await create_timer(.35).timeout
 quit()
