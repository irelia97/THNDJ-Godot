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
 setup(4,4)
 g.mode="field"
 b.state.flags["75"]=1
 b.state.seen_lines={g.data.book.keys()[0]:[0]}
 g.field_menu.open(g,true)
 await photo("archive74")
 g.field_menu.close(g)
 for i in [1,3,9]:
  g.open_section(i)
  g.field_menu.focus=g.field_menu.CONTENT
  await photo("panel74-"+str(i))
 g.sys.open("旅行手札")
 assert(g.sys.rows().size()==1+g.sys.tasks().size())
 await photo("travel74")
 g.sys.open("图鉴收集")
 b.state.beasts={}
 for group in b.db.groups.values():
  for e in group:b.state.beasts[str(int(e.id))]=1
 var seen={}
 var entries=g.kit.bestiary()
 for i in entries.size():
  var e=entries[i]
  g.sys.index=i
  if e.drops:assert(g.kit.product(e.drops[0][0]).icon!="",e.drops[0][0])
  if e.name=="旅行商少女":
   g.sys.book_page=0
   await photo("drop74")
  if e.name=="蘑菇":
   g.sys.book_page=1
   await photo("chart74")
  var ids=g.sys.book_skills()
  if ids.is_empty():continue
  g.player_key(KEY_ENTER)
  assert(g.sys.book_skill==0)
  var actor=e.duplicate()
  actor.effects={}
  b.ring.g=g
  b.ring.b=b
  for id in ids:
   var sk=b.db.enemy_skills[id]
   assert(g.kit.rules.skill_icons[id]!="")
   assert(b.ring.detail_rows(actor,sk,[actor]).size()>5)
   seen[id]=true
   if sk.name=="旋风" or sk.name.begins_with("紫色彼岸"):await photo("enemy74-"+id)
   g.player_key(KEY_DOWN)
  g.player_key(KEY_ESCAPE)
  assert(g.mode=="systems" and g.sys.book_skill==-1 and g.sys.index==i)
 print("Entries ",entries.size()," skills ",seen.size())
 g.mode="field"
 g.restoring_map=true
 for pt in [[3,45,27],[3,68,14],[3,68,33],[4,5,7],[4,11,15],[11,25,8],[5,27,19],[3,25,10],[3,8,30],[12,9,6]]:
  g.town.place(pt[0],pt[1],pt[2])
  g.mode="field"
  g.street.tick(g,.016)
  if pt[0]==3 and pt[1]==45:
   g.train.trail[1][0]=g.cell-1
   g.train.tick(g,1.)
  if pt[0]==4 and pt[2]==15:
   b.state.self_switches["004/4/A"]=1
   g.passages.refresh(g)
   g.train.tick(g,.1)
   assert(not g.player.get_child(1).visible)
  g.camera(true)
  await photo("town74-%d-%d"%[pt[0],pt[1]])
  if pt[0]==12:
   var torches=0
   for a in g.npcs:
    var sp=a[2].get_child(1)
    if not sp.has_meta("torch_phase"):continue
    torches+=1
    var frame=sp.frame
    g.street.tick(g,.115)
    assert(frame!=sp.frame)
   assert(torches>=2)
  if pt[0]==3 and pt[1]==68:
   assert(g.passages.rim(g,69+32*73))
   for gate in g.town.db.links["3"]:
    assert(not g.field_art.solids.has(int(gate[0]+73*gate[1])))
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
 await photo("white74")
 print("View OK")
 g.queue_free()
 await process_frame
 await create_timer(.35).timeout
 quit()
