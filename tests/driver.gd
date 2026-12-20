extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://driver-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var file=FileAccess.open(g.SAVE,FileAccess.WRITE)
 file.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 file.close()
 g.restore()
 var b=g.combat
 var s=b.state
 s.flags.erase("75")
 s.variables["25"]=22
 assert(7 not in g.field_menu.sections(g))
 for n in range(24,40):
  s.variables["25"]=n
  assert(7 in g.field_menu.sections(g))
 s.ch2_party=[9,3,8]
 for id in s.ch2_party:b.set_level(id,20)
 g.open_section(7)
 assert(g.lessons.awakening.active(g) and g.lessons.awakening.heroes==[1])
 g.open_section(2)
 var spark=g.texts.text("log/spark")
 for i in 3:
  g.sys.actor=i
  assert((spark in g.sys.rows())==(i==1))
 assert(g.kit.skill_use(0,b.stats(0).skills.size(),0)==g.kit.text("unusable"))
 assert(g.kit.eligible(0,4,g.kit.product("明镜止水")))
 g.mode="field"
 g.town.place(65,10,23)
 g.item=g.route[g.second.stages["065/2/1"]][4].filter(func(x):return x[0] is String and x[0]=="fight")[0]
 b.start()
 for i in 3:
  s.who=i
  var count=s.team[i].skills.size()
  assert(((count+4) in b.ring.spell_ids())==(i==1))
 s.who=0
 var a=s.team[0]
 assert(a.id==9 and 85 in a.skills)
 b.sequence(a,[s.foes[0]],b.db.skills["85"],true)
 assert(b.tracks.any(func(t):return t.has("light") and t.light.get("vehicle",false)))
 b.elapsed=9999.
 assert(b.lights.current(b)==null and a.id==9 and int(a.id) in b.chapter_art.SHEETS)
 assert(b.chapter_art.sample(9,0,Vector2.ZERO,112)[0]==b.chapter_art.sample(10,0,Vector2.ZERO,112)[0])
 DirAccess.remove_absolute(g.SAVE)
 print("Driver, party skills and potential menu OK")
 g.queue_free()
 await process_frame
 quit()
