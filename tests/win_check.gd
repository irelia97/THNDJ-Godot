extends SceneTree
func _initialize():
 run.call_deferred()
var capture="--capture-lessons" in OS.get_cmdline_user_args()
func snapshot(g,label):
 if not capture:return
 if g.mode=="battle":
  g.dialogue.sync(g)
  g.dialogue.reveal(g)
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var image=root.get_texture().get_image()
 assert(image.save_png("res://verification/reports/lesson-"+label+".png")==OK)

func settle(g):
 for tick in 3000:
  if g.hud.achievement_visible():
   g.hud.tick_achievements(2.)
   g.player_key(KEY_ENTER)
  elif g.mode=="win" and (not g.combat.defeat_ready() or g.combat.elapsed<g.combat.result_start):g._process(.1)
  elif g.cinema.active or g.cut.active or g.mode=="crossing":g._process(.1)
  else:return
 assert(false,"Timed out settling transitions")

func run():
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://verification/manual-win/checks.json"))
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://win-check-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 root.add_child(g)
 g.muted=true
 var b=g.combat
 b.reset()
 g.town.init_state()
 g.enter(28)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 var s=b.state
 s.actor_xp={}
 s.vitals={}
 s.bonus={}
 s.flags["711"]=1
 s.flags["217"]=0
 for a in data.party:
  var key=str(int(a[0]))
  s.actor_xp[key]=int(a[1])
  s.vitals[key]=[int(a[3]),int(a[4]),{}]
  s.bonus[key]=a[5].map(func(x):return int(x))
 s.flags["1"]=1
 var ref=data.outcome
 var names=["境界石","口服青霉素","金角鱼","鲤鱼王","明镜止水"]
 for key in ref.start.flags:s.flags[key]=int(ref.start.flags[key])
 for key in ref.start.variables:s.variables[key]=int(ref.start.variables[key])
 s.gold=int(ref.start.gold)
 for i in names.size():s.loot[names[i]]=int(ref.start.items[i])
 b.start()
 var units=s.team+s.foes
 print("Start ",s.troop," ",s.maxat," ",units.map(func(u):return [u.id,u.hp,u.sp,u.agi,u.effects]))
 assert(s.troop==27 and s.maxat==28400)
 for j in units.size():
  units[j].at=units[j].agi*data.random[j]
  if j<3:assert(units[j].level==data.party[j][2])
 var ticks=units.map(func(u):return b.delay(u)).min()
 for i in data.clocks.size():
  var frame=data.clocks[i]
  if frame[1]>s.round_no:
   s.round_no+=1
  if i==2:b.hero_turn()
  if i>=2 and i<=2+ticks:b.advance_clock(units,1)
  for j in units.size():
   var u=units[j]
   var row=frame[2][j]
   var got=[u.id,u.hp,u.sp,u.at]
   if got.map(func(x):return float(x))!=row.slice(0,4) or u.effects.keys().map(func(k):return int(k))!=row[6].map(func(k):return int(k)):
    print("Mismatch ",frame[0]," ",got,u.effects,row)
    quit(1)
    return
 assert(b.delay(units[1])==0)
 for c in data.casts:
  var u=units[int(c[1])].duplicate(true)
  u.effects.clear()
  for k in c[3]:u.effects[str(int(k))]=1
  var table=b.db.skills if u.actor else b.db.enemy_skills
  assert(b.ai.begin_cast(b,u,table[str(int(c[2]))],{}))
  assert(u.rtp==c[4],str(c))
 print("Manual opening ",data.clocks.size()," casts ",data.casts.size()," OK")
 # Restart at the recorded lethal hit. One prior move models the round boundary.
 for turn in range(2,int(ref.kill[1])+1):
  s.round_no=turn
  b.hero_turn()
 for j in units.size():
  var u=units[j]
  var row=ref.kill[2][j]
  u.hp=int(row[1])
  u.sp=int(row[2])
  u.at=int(row[3])
  u.effects=row[7].duplicate()
  b.ai.recalc(u)
 s.moves=1
 b.complete_action(units[0])
 g.events.after()
 print("Settlement ",s.round_no," ",s.variables.get("30"),s.actor_xp,s.loot,g.events.outcome)
 assert(s.round_no==ref.settled[1] and g.events.outcome=="victory")
 for j in 3:
  var u=units[j]
  var row=ref.settled[2][j]
  print(j," ",[u.hp,u.sp,u.at],row.slice(1,4))
  assert(u.hp==row[1] and u.sp==row[2] and u.at==row[3])
  assert(s.actor_xp[str(int(u.id))]==ref.xp[j])
 assert(s.variables["30"]==ref.timer)
 assert(s.loot.get("托帕碎屑",0)==ref.reward)
 g.ix=g.seq.find(g.item)+1
 var inputs=0
 while g.stage!=32 and inputs<600:
  if g.mode=="gallery":
   g.key(KEY_ESCAPE)
   continue
  settle(g)
  if g.stage==32:break
  assert(g.mode in ["win","talk","reveal"],g.mode)
  g.key(KEY_ENTER)
  inputs+=1
 assert(g.mode=="field" and g.stage==32)
 assert(s.variables["41"]==ref.score and s.flags["18"]==0)
 assert(s.flags["24"]==0 and s.flags["200"]==0)
 print("Manual settlement OK score=",int(s.variables["41"])," timer=",int(s.variables["30"]))
 var pos=ref.position
 assert(g.map_id==pos[0] and g.cell==pos[1]+pos[2]*g.m.w)
 assert(g.player.get_child(1).frame/4==int(pos[3])/2-1)
 assert(b.members()==[3,4] and g.party.size()==2)
 for k in ref.end.flags:assert(s.flags.get(k,0)==ref.end.flags[k],str(k))
 for k in ref.end.variables:assert(s.variables[k]==ref.end.variables[k],str(k))
 assert(s.gold==ref.end.gold,str(s.gold))
 for i in names.size():assert(s.loot[names[i]]==ref.end.items[i],names[i])
 assert(10 in s.recipes)
 print("Save6 chapter OK inputs=",inputs," gold=",s.gold)
 settle(g)
 g.key(KEY_F5)
 assert(g.mode=="files" and g.slots.writing)
 g.key(KEY_ENTER)
 assert(g.mode=="field" and g.slots.current>=2)
 g.key(KEY_ESCAPE)
 g.key(KEY_F9)
 assert(g.mode=="field" and g.stage==32 and g.map_id==29 and g.song==20)
 assert(g.party.size()==2 and b.members()==[3,4])
 assert(g.cell==pos[1]+pos[2]*g.m.w and g.player.get_child(1).frame==4)
 assert(b.state.gold==ref.end.gold and b.state.variables["25"]==22)
 g.key(KEY_T)
 for tick in 1200:
  if g.walk.is_empty():break
  g._process(.17)
 print("Room gate ",g.cell," ",g.goal," ",g.guide_stop)
 assert(g.mode=="field" and g.stage==32 and g.goal==42+60*g.m.w)
 var old185=b.state.variables.get("185",0)
 b.state.variables["185"]=11
 g._process(.25)
 assert(g.stage==32 and g.mode=="field")
 g.key(KEY_ENTER)
 assert(g.stage==32 and g.map_id==29)
 b.state.variables["185"]=old185
 g.key(KEY_ENTER)
 assert(g.stage==33 and g.mode=="talk" and g.map_id==30 and g.song==20)
 assert(g.cell==14+29*g.m.w and b.state.flags["3"]==0)
 var room_auto=FileAccess.get_file_as_string(g.SAVE+".auto")
 assert(g.saves.decode(g,g.saves.parse(room_auto))[1]==14+32*g.m.w)
 var lines=0
 while g.stage==33 and g.mode=="talk" and lines<80:
  lines+=1
  if lines in [20,32,47,51]:
   assert(FileAccess.file_exists("res://assets/"+b.state.scene_image))
  if lines==60:
   assert(b.state.goods["5"].size()==14)
   var before=FileAccess.get_sha256(g.SAVE)
   g.key(KEY_F5)
   assert(before==FileAccess.get_sha256(g.SAVE))
   assert(g.save_game())
   g.key(KEY_F9)
   assert(g.ix==60 and b.state.goods["5"]["0/32"]==10)
  g.key(KEY_ENTER)
  settle(g)
 assert(b.state.get("scene_image","")=="")
 print("Lesson ",g.stage," ",g.mode," ",g.cell," ",g.ix)
 assert(lines==79 and g.stage==34 and g.mode=="talk" and g.map_id==29)
 var arrival=g.saves.decode(g,g.saves.parse(FileAccess.get_file_as_string(g.SAVE+".auto")))
 assert(arrival[0]==34 and arrival[1]==39+62*g.m.w and arrival[2]=="checkpoint")
 assert(g.cell==38+63*g.m.w and b.state.variables["25"]==23 and b.state.flags["22"]==1)
 assert(b.state.goods["5"]["0/194"]==1 and b.state.goods["5"]["0/83"]==5)
 var file=FileAccess.open(g.SAVE+".auto",FileAccess.WRITE)
 file.store_string(room_auto)
 file.close()
 g.restore(true)
 assert(g.stage==33 and g.ix==1 and b.state.variables["25"]==22)
 g.advance(true)
 assert(b.state.variables["25"]==23 and b.state.goods["5"]["0/32"]==10)
 var stock_test={"variables":{"11":5}}
 g.town.change_stock(stock_test,["shop_change",5,0,32,-98])
 g.town.change_stock(stock_test,["shop_change",5,0,32,-10])
 assert(stock_test.goods["5"]["0/32"]==104)
 g.town.change_stock(stock_test,["shop_change",5,0,32,104])
 assert(stock_test.goods["5"].is_empty())
 print("Room OK 79 lines 14 stock changes V25=23")
 g.restore(true)
 assert(g.stage==34 and g.ix==1 and g.cell==38+63*g.m.w)
 seed(280024)
 var pages={}
 var pre_gold=b.state.gold
 var seen_pair=false
 var count=0
 var talks=0
 var panels=[]
 while g.mode!="field" and count<320:
  count+=1
  settle(g)
  if g.mode=="field":break
  match g.mode:
   "talk":
    talks+=1
    g.key(KEY_ENTER)
   "battle":
    if g.events.scene!="":
     var text=g.texts.text("battle/"+g.events.scene+"/"+str(g.events.line))
     assert(not text.is_empty() and "c[" not in text)
     if not pages.has(g.events.scene):await snapshot(g,g.events.scene)
     pages[g.events.scene]=b.state.round_no
     g.key(KEY_ENTER)
    else:
     var actor=b.state.team[b.state.who]
     if b.state.get("composites",{}).has("48"):seen_pair=true
     g.sel=1 if actor.sp>=b.cost(b.db.skills[str(int(actor.skills[0]))],actor) else 0
     g.key(KEY_ENTER)
   "win":
    assert(b.state.foes[0].hp==0 and b.state.cleared.has("34"))
    assert(b.state.gold==pre_gold+50 and b.state.variables["25"]==23)
    g.key(KEY_ENTER)
   "talents","assists":
    await snapshot(g,g.mode)
    panels.append(g.mode)
    assert(b.state.variables["25"]==23)
    if g.mode=="talents":
     assert(b.state.tp=={"3":3,"4":3})
     assert(b.state.flags["75"]==1 and not b.state.vitals.has("3") and not b.state.vitals.has("4"))
     assert(17 in b.stats(1).skills and 16 not in b.stats(1).skills)
    else:assert(b.state.unlocked_assists["0"])
    g.hud.queue_redraw()
    await process_frame
    if g.mode=="talents":
     for slot in 2:
      if slot:
       g.key(KEY_RIGHT)
       g.key(KEY_ENTER)
      for key in [KEY_ENTER,KEY_ENTER,KEY_ESCAPE,KEY_ESCAPE,KEY_UP,KEY_ENTER,KEY_ESCAPE]:g.key(key)
    else:
     g.key(KEY_ENTER)
     g.key(KEY_RIGHT)
    g.key(KEY_ESCAPE)
   _:
    print("Stopped ",g.mode," ",g.ix)
    break
 print("Result ",g.mode," ",g.ix," ",talks," ",pages," ",panels," ",b.state.variables["25"]," ",b.state.get("tp",{}))
 assert(g.mode=="field" and b.state.variables["25"]==24)
 assert(g.stage==34 and g.map_id==29 and b.state.flags["3"]==1 and b.state.flags["22"]==1)
 assert(talks==104 and pages=={"28-0":0,"28-1":3} and panels==["talents","assists"] and seen_pair)
 assert(b.state.tp=={"3":2,"4":2} and b.state.assists[0]==0)
 assert(b.state.talents["3"].values()==[1] and b.state.talents["4"].values()==[1])
 assert(not g.start_lesson())
 await snapshot(g,"end")
 assert(g.save_game())
 g.restore()
 assert(g.stage==34 and g.mode=="field" and g.ix==105 and b.state.variables["25"]==24)
 assert(b.state.gold==pre_gold+50 and b.state.tp["3"]==2 and b.state.assists[0]==0)
 assert(17 in b.stats(1).skills and 16 not in b.stats(1).skills)
 print("Troop 28 OK 104 lines skill 48 talents assists V25=24 restore OK")
 # Replay from the real checkpoint. Leave all points and slots unassigned.
 g.restore(true)
 assert(g.stage==34 and b.state.variables["25"]==23)
 var skipped=[]
 for tick in 240:
  settle(g)
  if g.mode=="field":break
  if g.mode in ["talents","assists"]:
   skipped.append(g.mode)
   if g.mode=="talents":g.key(KEY_ESCAPE)
   g.key(KEY_ESCAPE)
  elif g.mode=="talk" or (g.mode=="battle" and g.events.scene!=""):g.key(KEY_X)
  elif g.mode=="battle":
   var u=b.state.team[b.state.who]
   g.sel=1 if u.sp>=b.cost(b.db.skills[str(int(u.skills[0]))],u) else 0
   g.key(KEY_ENTER)
  elif g.mode=="win":g.key(KEY_ENTER)
  else:break
 assert(skipped==["talents","assists"] and g.mode=="field" and b.state.variables["25"]==24)
 assert(b.state.tp=={"3":3,"4":3} and b.state.unlocked_assists["0"] and 0 not in b.state.get("assists",[]))
 assert(b.state.gold==pre_gold+50)
 print("Unspent points and optional support OK")
 for score in [0,1,7,8,11,12,14,15]:
  b.reset()
  g.town.init_state()
  g.enter(30)
  s=b.state
  s.variables["41"]=score
  s.variables["25"]=21
  s.flags["51"]=score%2
  var before=s.gold
  g.advance(true)
  assert(g.mode=="gallery")
  g.key(KEY_ESCAPE)
  settle(g)
  assert(g.mode=="field" and g.stage==32 and s.variables["25"]==22 and s.gold==before+1000)
  assert(s.gallery.has("004") and s.gallery.has("005")==bool(score%2))
  assert(s.titles.has("1" if score%2 else "2"))
  for k in ["303","304"]:assert(s.variables.get(k,0)==(0 if score%2 else 15))
  assert(s.loot.get(names[0],0)==1)
  assert(s.loot.get(names[1],0)==(5 if score>=1 else 0))
  assert(s.loot.get(names[4],0)==(1 if score>=8 else 0))
  assert((10 in s.get("recipes",[]))==(score>=12))
  assert(s.loot.get(names[2],0)==(2 if score==15 else 0))
  assert(s.loot.get(names[3],0)==(1 if score==15 else 0))
 print("Chapter restore and 8 score thresholds OK")
 g.set_process(false)
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
  channel.stream=null
 await create_timer(.5,true,false,true).timeout
 for n in [0,2]:DirAccess.remove_absolute(g.slots.path(g,n))
 g.queue_free()
 await create_timer(.5,true,false,true).timeout
 quit()

