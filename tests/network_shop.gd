extends "res://tests/room_visits.gd"

func settle():
 for tick in 600:
  if g.mode!="crossing" and not g.actions.waiting():return
  g._process(.25)
 assert(false)

func next(k=KEY_ENTER):
 g.key(k)
 settle()

func until(mode,skip=false):
 for i in 240:
  if g.mode==mode:return
  assert(g.mode=="talk",str([g.mode,g.ix,mode]))
  next(KEY_X if skip else KEY_ENTER)
 assert(false)

func open_pc(choice):
 approach(12,10)
 next()
 until("pick")
 print("Computer ",g.map_id," ",g.mode," ",g.route[g.stage][5]," ",g.at(g.cell))
 assert(g.mode=="pick" and g.cinema.pics.has(1))
 var desk=[g.player.position,g.party[1].position]
 assert(desk[0].z>12.9 and desk[1].z>12.9 and desk[0].distance_to(desk[1])>=.99,str(desk))
 assert(g.save_game())
 g.restore()
 assert(g.mode=="pick" and g.cinema.pics.has(1))
 assert(desk==[g.player.position,g.party[1].position])
 g.sel=choice
 next()
 if not choice:
  next()
  assert(g.mode=="talk" and g.cinema.pics.has(1))
  assert(g.save_game())
  g.restore()
  assert(g.mode=="talk" and g.cinema.pics.has(1))
 until("field" if choice else "shop")
 if not choice:assert(g.town.service=="network")

func buy():
 var rows=g.kit.wares()
 var n=rows.find_custom(func(r):return r.id==194)
 assert(n>=0 and rows[n].price==4500)
 g.town.cursor=n
 next()
 assert(g.kit.confirming)
 next()
 assert(g.combat.state.goods["5"]["0/194"]==0)
 assert(g.kit.count(rows[n].name)==1 and g.kit.product(rows[n].name).price==3000)
 next(KEY_ESCAPE)
 until("pick")
 assert(g.item[1][0]=="←交换")
 assert(g.save_game())
 g.restore()
 assert(g.mode=="pick")

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://network-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 approach(42,60)
 next()
 print("Home ",g.map_id," ",g.at(g.cell)," ",g.mode)
 assert(g.map_id==30)
 open_pc(1)
 open_pc(0)
 var gold=g.combat.state.gold
 assert(gold<4500)
 g.town.cursor=g.kit.wares().find_custom(func(r):return r.id==194)
 next()
 assert(not g.kit.confirming and g.combat.state.gold==gold)
 next(KEY_TAB)
 g.town.cursor=g.kit.wares().find_custom(func(r):return r.name=="铁矿石")
 assert(g.town.cursor>=0)
 next(KEY_RIGHT)
 next(KEY_RIGHT)
 next()
 next()
 assert(g.combat.state.gold==gold+900 and g.combat.state.goods["5"]["0/77"]==13)
 next(KEY_TAB)
 buy()
 assert(g.combat.state.gold==gold+900-4500)
 next()
 until("field")
 assert(g.combat.state.flags["256"] and g.combat.state.flags["3"])
 assert(g.kit.count("特别的存储卡 -b")==1 and g.kit.count("温热的内裤")==0)
 print("Trade OK ",g.at(g.cell))
 g.key(KEY_T)
 for tick in 1700:
  g._process(.15)
  if g.mode=="read":break
 assert(g.mode=="read" and g.reading_event==g.interlude.INTRO)
 for i in g.reading.size():g.key(KEY_ENTER)
 settle()
 g.key(KEY_T)
 for tick in 300:
  g._process(.15)
  if g.walk.is_empty() and g.delay<=0:break
 g.key(KEY_ENTER)
 assert(g.mode=="mirror_confirm")
 g.key(KEY_ENTER)
 assert(g.mode=="read" and g.reading_event==g.interlude.MIRROR)
 for i in g.reading.size():g.key(KEY_ENTER)
 assert(g.mode=="chapter_card" and g.combat.state.goods["5"].has("0/194"))
 print("S256 from trade to chapter title OK")
 g.restore()
 assert(g.mode=="pick" and g.item[1][0]=="←交换")
 g.sel=1
 next()
 while g.mode=="talk":next(KEY_X)
 print("T211 ",g.mode," ",g.item[3])
 assert(g.item[3]==211)
 for i in 250:
  if g.mode!="battle":break
  g._process(.3)
  g.key(KEY_ENTER)
 print("Outcome ",g.mode," ",g.events.outcome," ",g.logtext)
 assert(g.mode=="win" and g.events.outcome=="defeat")
 for i in 180:
  if g.mode!="win":break
  g._process(.3)
  next()
 assert(g.mode=="talk" and g.item[1][1].begins_with("对不起"))
 until("title")
 assert(g.cinema.pics.is_empty() and not g.combat.state.flags.get("256",0))
 # Check the alternate event page with debug clear. This troop is
 # immortal and may KO the party before the first input on its own.
 g.restore()
 assert(g.mode=="pick" and g.item[1][0]=="←交换")
 g.sel=1
 next()
 while g.mode=="talk":next(KEY_X)
 assert(g.item[3]==211)
 if g.mode=="win" and g.events.outcome=="defeat":
  g.stop_defeat()
  g.combat.start()
  g.events.start()
 assert(g.mode=="battle")
 g.key(KEY_F1)
 assert(g.mode=="win" and g.events.outcome=="victory")
 for i in 180:
  if g.mode!="win":break
  g._process(.3)
  next()
 assert(g.mode=="talk" and g.item[1][1]=="好！赢了！！")
 until("title")
 assert(not g.combat.state.flags.get("256",0))
 print("T211 debug victory page and title OK")
 for suffix in ["",".auto",".chronicle"]:
  if FileAccess.file_exists(g.SAVE+suffix):DirAccess.remove_absolute(g.SAVE+suffix)
 print("Network shop and T211 OK")
 quit()
