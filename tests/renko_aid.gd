extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://renko-aid-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 var b=g.combat
 b.state.variables["25"]=34
 b.state.ch2_party=[3,4]
 for id in [10,8]:
  g.second.roster(id,false,true)
  b.set_level(id,20)
 var slot=b.members().find(8)
 assert(83 in b.stats(slot).skills and 82 not in b.stats(slot).skills)
 g.second.start("053/3/2")
 for tick in 500:
  if g.mode=="field":break
  if g.mode=="talk":g.key(KEY_X)
  elif g.mode=="pick":g.key(KEY_ENTER)
  g._process(.2)
 assert(g.mode=="field" and g.save_game())
 g.restore()
 slot=b.members().find(8)
 assert(82 in b.stats(slot).skills and 83 not in b.stats(slot).skills)
 g.item=g.route[g.second.stages["059/23/2"]][4].filter(func(r):return r[0] is String and r[0]=="fight")[0]
 b.start()
 var s=b.state
 s.who=slot
 var renko=s.team[slot]
 var skill=b.db.skills["82"]
 g.sel=renko.skills.find(82)+1
 assert(b.actions()[g.sel].contains("科学急救"))
 var sp=renko.sp
 for u in s.team:u.hp=1
 s.bag[0]=3
 assert(b.blocked(renko,skill)=="missing")
 b.act(true)
 assert(s.bag[0]==3 and renko.sp==sp and s.team.all(func(u):return u.hp==1))
 s.bag[0]=4
 assert(b.blocked(renko,skill)=="")
 b.act(true)
 print("Aid ",s.team.map(func(u):return u.hp)," SP ",sp-renko.sp," bandages left ",s.bag[0])
 assert(s.bag[0]==0 and sp-renko.sp==30 and not s.loot.has("速效绷带"))
 assert(s.team.all(func(u):return u.hp>1))
 assert(b.blocked(renko,skill)=="missing")
 DirAccess.remove_absolute(g.SAVE)
 print("Renko aid OK")
 quit()
