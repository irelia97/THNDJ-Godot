extends SceneTree
var b
var units
var index
var stream
var impacts=[]
var end_effects=[]
var selections=0
var hits=0
func selected(kind,basic,skill,target):
 var a=stream[index].action
 assert(not a[0] and kind==a[3] and basic==a[4] and (kind!=1 or skill==a[5]) and target==a[7])
 selections+=1
func _initialize():
 run.call_deferred()
func hit(u,hp,_tick):
 hits+=1
 impacts.append([float(units.find_custom(func(x):return is_same(x,u))),float(hp)])
func compare():
 if index<0:return
 var step=stream[index]
 assert(impacts==step.hp,str([step.frame,impacts,step.hp]))
 assert(b.ai.tape.is_empty(),str([step.frame,b.ai.tape]))
 impacts=[]
func ready(a):
 compare()
 index+=1
 var step=stream[index]
 var act=step.action
 b.action_frame=int(step.frame)
 print("Action ",step.frame," ",a.id," ",a.actor)
 assert(a.actor==act[0] and a.id==act[1] and step.turn==b.state.round_no)
 for j in units.size():
  var u=units[j]
  var r=step.pre[j]
  assert(u.hp==r[1] and u.sp==r[2] and u.at==r[3],str([step.frame,j,u.hp,u.sp,u.at,r]))
  assert(u.effects.size()==r[7].size() and u.effects.keys().all(func(k):return u.effects[k]==r[7].get(k)))
  if u.has("casting"):
   assert(u.rt==r[4] and u.rtp==r[5],str([u.rt,u.rtp,r]))
   if is_same(u,a):assert(u.casting.skill_id==act[5] and u.casting.target_slot==act[7])
 var tape=step.tape.duplicate()
 if a.actor:
  assert(act[3]==0 and act[4]==0 and act[7]==0)
  for n in 7:assert(tape.pop_front()[0]==100)
 elif act[3]==0 and act[4]==0:
  # Basic attacks consume the same seven pre-damage draws after AI selection.
  for n in 7:
   assert(tape[2][0]==100)
   tape.remove_at(2)
 b.ai.tape=tape+step.finish
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.muted=true
 g.SAVE="user://tutorial-replay.json"
 b=g.combat
 b.ai.selected_action.connect(selected)
 b.victory_before_cleanup.connect(func():end_effects=units.map(func(u):return u.effects.duplicate()))
 b.turn_ready.connect(ready)
 b.hit_applied.connect(hit)
 var sample="tutorial"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--sample="):sample=arg.trim_prefix("--sample=")
 var tests=JSON.parse_string(FileAccess.get_file_as_string("res://verification/"+sample+".json"))
 for test in tests:
  if test.id==1:
   b.reset()
   g.town.init_state()
  g.enter(int(test.id)-1)
  b.ai.tape=test.rolls.duplicate()
  g.advance(true)
  for step in 12:
   if g.mode=="battle":break
   if g.mode=="pick":g.key(KEY_ENTER)
   elif g.mode=="reveal":g.key(KEY_X)
   else:g.advance(true)
  assert(g.mode=="battle" and b.state.troop==test.id)
  assert(b.ai.tape.is_empty())
  units=b.state.team+b.state.foes
  for j in units.size():assert(units[j].at==test.initial[j])
  stream=test.stream
  index=-1
  var lesson=sample=="client-fresh-battle"
  g.key(KEY_X)
  if test.id==1:
   if lesson:g.key(KEY_DOWN)
   g.key(KEY_ENTER)
   g.key(KEY_X)
  assert(g.events.scene=="")
  for n in stream.size():
   if g.mode!="battle":break
   g.sel=0
   g.act()
   if g.events.scene!="":g.key(KEY_X)
  compare()
  assert(index==stream.size()-1 and g.mode=="win")
  assert(b.state.round_no==test.final[0])
  for j in units.size():
   var u=units[j]
   var ref=test.final[1][j]
   assert(u.hp==ref[1] and u.sp==ref[2] and u.at==ref[3])
   # RGSS stops recording on transfer. Section 086:145 clears temporary states at battle_end.
   var states=end_effects[j]
   assert(states.size()==ref[7].size() and states.keys().all(func(k):return states[k]==ref[7].get(k)),str([j,states,ref[7]]))
   if u.actor:assert(u.effects.keys().all(func(k):return not b.db.states[k].battle_only))
  print("End tutorial ",int(test.id)," actions ",index+1," total hits ",hits)
  b.ai.tape=null
 if sample=="tutorial":assert(selections==2 and hits==34)
 print("Tutorial replay OK ",selections," choices ",hits," hits")
 g.music.stop()
 g.bg.stop()
 await create_timer(.35).timeout
 g.queue_free()
 await process_frame
 quit()
