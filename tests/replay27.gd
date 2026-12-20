extends SceneTree
func _initialize():
 run.call_deferred()
var index=-1
var waiting=false
var stream
var units
var b
var impacts=[]
var hits=0
var damage=0
var drop
var burns=0
func run():
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://verification/manual-win/checks.json"))
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.muted=true
 g.SAVE="user://replay27_"+str(Time.get_ticks_usec())+".json"
 b=g.combat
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
 drop=ref.drop
 var names=["境界石","口服青霉素","金角鱼","鲤鱼王","明镜止水"]
 for key in ref.start.flags:s.flags[key]=int(ref.start.flags[key])
 for key in ref.start.variables:s.variables[key]=int(ref.start.variables[key])
 s.gallery=ref.start.gallery.duplicate()
 s.gallery_mod=ref.start.mods.duplicate()
 s.titles=ref.start.titles.duplicate()
 s.unlocked_assists=ref.start.assists.duplicate()
 s.gold=int(ref.start.gold)
 for i in names.size():s.loot[names[i]]=int(ref.start.items[i])
 b.start()
 units=s.team+s.foes
 print("Start ",s.troop," ",s.maxat," ",units.map(func(u):return [u.id,u.hp,u.sp,u.agi,u.effects]))
 assert(s.troop==27 and s.maxat==28400)
 for j in units.size():
  units[j].at=units[j].agi*data.random[j]
  if j<3:assert(units[j].level==data.party[j][2])
 stream=JSON.parse_string(FileAccess.get_file_as_string("res://verification/manual-win/stream.json"))
 var inventory=ref.start.consumables
 s.bag=[int(inventory[0]),int(inventory[2])]
 for i in [1,3]:s.loot[b.db.remedies[str([1,2,4,103][i])].name]=int(inventory[i])
 b.turn_ready.connect(ready)
 b.hit_applied.connect(record_hit)
 g.ix=g.seq.find(g.item)+1
 b.start_clock()
 var commands=0
 while g.mode=="battle" and commands<47:
  assert(waiting)
  waiting=false
  commands+=1
  var act=stream[index].action
  var a=s.team[s.who]
  match int(act[3]):
   0:
    assert(act[4]==1)
    g.sel=a.skills.size()+1
    b.act()
   1:
    g.sel=a.skills.find(int(act[5]))+1
    assert(g.sel>0)
    b.act()
   2:
    b.pouch=true
    b.recipient=int(act[7])
    b.cursor=b.remedies().find_custom(func(x):return x[0].id==act[6])
    assert(b.cursor>=0)
    b.item_input(KEY_ENTER,0,true)
  g.events.after()
 verify_hits()
 assert(index==46 and g.mode=="win" and g.events.outcome=="victory")
 assert(s.round_no==10 and s.variables["30"]==10 and units[3].hp==0)
 assert(b.ai.tape.is_empty())
 b.ai.tape=null
 assert(s.bag[0]==ref.end.consumables[0] and s.bag[1]==ref.end.consumables[2])
 for i in [1,3]:assert(s.loot[b.db.remedies[str([1,2,4,103][i])].name]==ref.end.consumables[i])
 for i in 3:
  var unit=units[i]
  var row=ref.settled[2][i]
  assert(unit.hp==row[1] and unit.sp==row[2] and unit.at==row[3])
  assert(s.actor_xp[str(int(unit.id))]==ref.xp[i])
 assert(commands==29 and burns==3 and hits==76 and damage==41)
 assert(s.loot["托帕碎屑"]==ref.reward)
 var keys=0
 while g.stage!=32 and keys<600:
  if g.mode=="gallery":
   g.key(KEY_ESCAPE)
   continue
  assert(g.mode in ["win","talk","reveal"])
  g.key(KEY_ENTER)
  keys+=1
 assert(g.mode=="field" and g.stage==32 and g.map_id==ref.position[0] and g.cell==ref.position[1]+ref.position[2]*g.m.w)
 assert(g.player.get_child(1).frame/4==int(ref.position[3])/2-1)
 assert(s.gold==ref.end.gold and b.members()==[3,4])
 for k in ref.end.variables:assert(s.variables[k]==ref.end.variables[k])
 for k in ref.end.flags:assert(s.flags.get(k,0)==ref.end.flags[k])
 for j in names.size():assert(s.loot[names[j]]==ref.end.items[j])
 assert(s.gallery.size()==ref.end.gallery.size() and s.gallery.keys().all(func(k):return s.gallery[k]==ref.end.gallery.get(k)) and s.gallery_mod==ref.end.mods)
 assert(s.titles==ref.end.titles and s.unlocked_assists==ref.end.assists)
 print("Continuous chapter OK ",keys," confirmations V25=",s.variables["25"])
 print("Troop 27 continuous replay OK ",commands," commands ",hits," boss hits ",damage," party hits")
 while g.hud.achievement_visible():
  g.hud.tick_achievements(2.)
  g.player_key(KEY_ENTER)
 g.key(KEY_V)
 assert(g.mode=="gallery" and s.gallery.size()==5)
 while g.hud.achievement_visible():
  g.hud.tick_achievements(2.)
  g.player_key(KEY_ENTER)
 g.key(KEY_ENTER)
 assert(g.gallery_full)
 g.key(KEY_ESCAPE)
 g.key(KEY_ESCAPE)
 assert(g.mode=="field" and g.stage==32)
 g.key(KEY_F7)
 assert(g.stage==30 and g.mode in ["talk","reveal"] and b.state.variables["25"]==21)
 assert(b.state.gallery.size()==3)
 g.advance(true)
 assert(g.mode=="gallery")
 g.key(KEY_ESCAPE)
 assert(g.mode=="field" and g.stage==32 and b.state.gold==ref.end.gold and b.state.titles==ref.end.titles)
 print("Gallery, title, assist and chapter autosave OK")
 g.set_process(false)
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
  channel.stream=null
 await create_timer(.35,true,false,true).timeout
 g.queue_free()
 await create_timer(.65,true,false,true).timeout
 await process_frame
 quit()

var ticks=[]
func record_hit(u,hp,tick):
 ticks.append(float(tick))
 var slot=units.find_custom(func(x):return is_same(x,u))
 impacts.append([float(slot),float(hp)])
func verify_hits():
 if index<0:return
 var step=stream[index]
 var expected=[]
 if step.action[0]:
  for hp in step.hits:expected.append([3.,hp])
  hits+=expected.size()
 else:
  expected=step.damage.duplicate()
  damage+=expected.size()
  if not step.cast:
   assert(step.hits.size()==1 and units[3].hp==step.hits[0])
   assert(step.burn.size()==1)
   expected.append([3.,step.hits[0]])
   var fx=b.tracks.back()
   assert(fx.id=="465" and not fx.sound and is_same(fx.unit,units[3]))
   var saved=b.elapsed
   b.elapsed=(fx.at-1)/40.
   assert(b.shown_hp(0)==step.hits[0]+2167)
   b.elapsed=fx.at/40.
   assert(b.shown_hp(0)==step.hits[0])
   b.elapsed=saved
   print("Burn HP verified ",step.frame," +",step.burn[0]," HP ",units[3].hp)
   burns+=1
 assert(impacts==expected,str([step.frame,impacts,expected]))
 assert(ticks==step.times+step.burn,str([step.frame,ticks,step.times]))
 ticks=[]
 impacts=[]
func ready(a):
 verify_hits()
 index+=1
 var step=stream[index]
 b.action_frame=int(step.frame)
 var act=step.action
 print("Step ",step.frame," ",a.id," ",act[5])
 assert(a.id==act[1] and b.state.round_no==step.turn)
 for j in 4:
  var u=units[j]
  var row=step.pre[j]
  assert(u.hp==row[1] and u.sp==row[2] and u.at==row[3],str([j,u.hp,u.sp,u.at,row]))
  assert(u.effects.size()==row[7].size() and u.effects.keys().all(func(k):return u.effects[k]==row[7].get(k)))
  if u.has("casting"):assert(u.rt==row[4] and u.rtp==row[5])
  else:assert(row[5]==0)
 if a.has("casting"):
  if a.actor:assert(a.skills[int(a.casting.command)-1]==act[5])
  else:assert(a.casting.skill_id==act[5] and a.casting.target_slot==act[7])
 waiting=a.actor and not a.has("casting") and a.hp>0
 if b.ai.tape!=null:assert(b.ai.tape.is_empty(),str(b.ai.tape))
 var tape=step.tape.duplicate()
 if act[3]!=1:tape=[]
 elif a.actor and not step.cast and b.db.skills[str(int(act[5]))].scope==1:
  for i in 7:assert(tape.pop_front()[0]==100)
 b.ai.tape=tape+step.finish
 if index==stream.size()-1:b.ai.tape.append_array(drop)
