extends "res://tests/interlude_save.gd"
var g
var seated=false
var reload_seat=false
var reload_result=false
var covers=[]

func play(option=-1,fast=false):
 var picked=false
 seated=false
 for tick in 360:
  if g.hud.achievement_visible():
   g._process(.3)
   g.key(KEY_ENTER)
   continue
  if g.mode=="field":break
  match g.mode:
   "talk":
    if reload_result and g.cinema.cover.a==1.:
     reload_result=false
     assert(g.save_game())
     var balance=g.combat.state.gold
     g.restore()
     assert(g.cinema.cover.a==1. and g.combat.state.gold==balance)
     assert(g.cinema.tone_layer.visible and g.cinema.tone_layer.color.b8==238)
    if g.map_id==43 and g.combat.state.flags.get("27",0) and not seated:
     assert(g.cell==17+9*23)
     assert(g.npcs.any(func(a):return a[1]=="043/9/1" and a[2].visible))
     assert(g.npcs.any(func(a):return a[1].begins_with("043/10/") and a[2].visible))
     seated=true
     if reload_seat:
      reload_seat=false
      assert(g.save_game())
      g.restore()
      assert(g.cell==17+9*23 and g.mode=="talk")
    g.key(KEY_X if fast else KEY_ENTER)
   "task_intro":g.key(KEY_ESCAPE)
   "pick":
    assert(not picked and option>=0 and g.item[1].size()==(2 if g.sys.restaurant_booked() else 3))
    picked=true
    if g.sys.restaurant_booked() and option==1:
     assert(g.save_game())
     g.restore()
     assert(g.item[1].size()==2)
    g.sel=option
    g.key(KEY_ESCAPE if option==1 else KEY_ENTER)
   "crossing":
    if g.map_id==43 and g.cinema.cover_left>0.:
     var target=g.cinema.cover_target.a
     if covers.is_empty() or covers.back()!=target:covers.append(target)
   _:assert(false,str(g.mode))
  g._process(.25)
 assert(g.mode=="field" and (option<0 or picked))
 assert(g.combat.state.flags["3"]==1)

func meal(option,gold,fast=false):
 var s=g.combat.state
 covers.clear()
 s.gold=gold
 s.vitals={"3":[1,1],"4":[1,1]}
 g.key(KEY_ENTER)
 assert(g.mode=="talk" and g.second.meal_event(g.route[g.stage][5]))
 play(option,fast)
 s=g.combat.state
 var paid=400 if option==0 and gold>=400 else (3500 if option==2 and gold>=3500 else 0)
 assert(s.gold==gold-paid and s.vitals.is_empty()==(paid>0))
 assert(g.cell==14+18*23 and not s.flags.get("27",0) and not s.flags.get("20",0))
 if not fast:
  assert(seated==(paid>0))
  if g.cut.enabled():assert(covers==([1.,0.,1.,0.] if paid else []))
 assert(g.cinema.cover.a==0. and not g.cinema.active)
 print("Meal ",option," ",gold," -> ",s.gold," ",s.variables.get("31",-1))

func buy_fish():
 var s=g.combat.state
 s.variables["25"]=29
 s.gold=2000
 g.town.place(37,26,32,8)
 g.key(KEY_ENTER)
 for i in 7:g.key(KEY_ENTER)
 assert(g.mode=="shop" and g.town.seller=="13")
 for id in [10,11,12,15,16]:
  var name=g.second.db.loot["126/"+str(id)]
  s.loot[name]=0
  g.town.cursor=g.kit.wares().find_custom(func(r):return r.id==id)
  assert(g.town.cursor>=0)
  g.key(KEY_ENTER)
  g.key(KEY_ENTER)
  assert(g.kit.count(name)==1)
 g.key(KEY_ESCAPE)
 for i in 3:g.key(KEY_ENTER)
 assert(s.gold==1340 and g.mode=="field")

func fish(actor):
 buy_fish()
 var s=g.combat.state
 s.variables["25"]=38
 s.variables["62"]=0
 s.variables["76"]=0
 s.flags["54"]=1
 s.flags["35"]=1
 s.self_switches.erase("049/3/A")
 s.tasks.erase("18")
 s.gold=0
 g.town.place(49,8,10,8)
 g.key(KEY_ENTER)
 assert(g.mode=="talk" and g.route[g.stage][5]=="049/3/1")
 play()
 assert(s.gold==5000 and s.variables["62"]==1 and not g.sys.task_done("18") and "18" in s.tasks)
 assert(not s.flags["35"])
 g.town.place(48,11,4,8)
 s.variables["24"]=1
 assert(g.passages.contact(g,g.cell))
 settle_map_change(g)
 assert(g.map_id==49 and s.flags["35"])
 var x=8 if actor==3 else 9
 var y=10 if actor==3 else 8
 for id in [10,11,12,15,16]:
  var name=g.second.db.loot["126/"+str(id)]
  assert(g.kit.count(name)==1)
  if id==16:g.combat.gain(name,-1,id)
 g.town.place(49,x,y,8)
 g.key(KEY_ENTER)
 play()
 assert(s.variables["62"]==1 and g.kit.count("鲤鱼")==1)
 g.combat.gain("多宝鱼",1,16)
 g.key(KEY_ENTER)
 play()
 assert(g.sys.task_done("18") and s.variables["76"]==actor-1)
 for id in [10,11,12,15,16]:assert(g.kit.count(g.second.db.loot["126/"+str(id)])==0)
 g.key(KEY_ENTER)
 play()
 assert(s.variables["62"]==2 and s.variables["76"]==actor-1 and s.gold==5000)
 print("Fish turn-in ",actor," OK")

func heaven_fish(actor):
 var s=g.combat.state
 s.variables["25"]=39
 s.variables["62"]=1
 s.variables["76"]=0
 s.variables["24"]=2
 s.flags["36"]=0
 s.flags["53"]=0
 s.flags["54"]=1
 g.town.place(29,2,59,8)
 g.key(KEY_ENTER)
 assert(g.map_id==29 and not s.flags["36"])
 s.flags["54"]=0
 s.flags["53"]=1
 g.key(KEY_ENTER)
 settle_map_change(g)
 assert(g.map_id==76 and s.flags["36"])
 assert(g.npcs.any(func(a):return a[1]=="076/3/1" and a[2].visible))
 g.goal=int((8+9*g.m.w) if actor==3 else (5+8*g.m.w))
 assert(g.search_path(g.passages.occupancy(g)))
 g.cell=g.guide_stop
 g.walk.clear()
 g.train.reset(g)
 g.face_guide_stop()
 var money=s.gold
 for id in [10,11,12,15]:g.combat.gain(g.second.db.loot["126/"+str(id)],1,id)
 g.key(KEY_ENTER)
 assert(g.route[g.stage][5]=="076/%d/1"%actor)
 play()
 assert(s.variables["62"]==1 and s.variables["76"]==0 and g.kit.count("鲤鱼")==1)
 g.combat.gain("多宝鱼",1,16)
 g.key(KEY_ENTER)
 play()
 assert(s.variables["62"]==2 and s.variables["76"]==actor-1)
 for id in [10,11,12,15,16]:assert(g.kit.count(g.second.db.loot["126/"+str(id)])==0)
 g.key(KEY_ENTER)
 play()
 assert(s.variables["76"]==actor-1 and s.gold==money)
 print("Heaven fish OK ",actor)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://nao-meal-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var file=FileAccess.open(g.SAVE,FileAccess.WRITE)
 file.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 file.close()
 g.restore()
 var s=g.combat.state
 s.variables["25"]=26
 s.flags["31"]=1
 g.town.place(43,5,20,8)
 g.goal=14+18*23
 assert(g.search_path(g.passages.occupancy(g)) and g.guide_stop==g.goal)
 g.town.place(43,14,18,6)
 meal(0,399)
 meal(1,400)
 meal(2,3499)
 assert(not g.sys.restaurant_booked())
 reload_result=g.cut.enabled()
 reload_seat=true
 meal(2,3500)
 assert(not reload_result and not reload_seat)
 assert(g.sys.restaurant_booked())
 for r in g.second.db.nao_recipes:
  var i=g.sys.db.recipes.find(r)
  assert(i in g.sys.recipe_ids())
  for need in r.needs:g.combat.gain(need[0],int(need[1]))
  var old=g.kit.count(r.name)
  g.sys.craft(i,1,true)
  assert(g.kit.count(r.name)==old+1,r.name)
 assert(g.kit.product("沙漠之舟").kind==2)
 meal(1,400)
 assert(g.save_game())
 g.restore()
 s=g.combat.state
 assert(g.sys.restaurant_booked() and not s.titles.has("35"))
 s.variables["25"]=29
 s.flags["31"]=0
 s.flags["32"]=1
 var seen={}
 g.second.meal_rng.seed=389
 for trial in 100:
  meal(0,400,trial>0)
  s=g.combat.state
  seen[int(s.variables["31"])]=true
  if seen.size()==8:break
 assert(seen.size()==8 and s.titles.has("35"))
 s.variables["25"]=38
 g.town.place(43,14,18,6)
 meal(1,400)
 assert(g.route[g.stage][5]=="043/1/2" and g.town.exits.size()==3)
 fish(3)
 fish(2)
 heaven_fish(2)
 heaven_fish(3)
 DirAccess.remove_absolute(g.SAVE)
 print("Nao meal and fish OK")
 g.queue_free()
 await process_frame
 quit()
