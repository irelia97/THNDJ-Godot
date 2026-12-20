extends "res://tests/interlude_save.gd"

func fight_to_win(g):
 var b=g.combat
 var troop=int(b.state.troop)
 var retries=0
 for step in 600:
  if g.mode=="lost" and retries<12:
   retries+=1
   g.key(KEY_ENTER)
   continue
  if g.mode=="win":
   assert(b.alive(b.state.foes).is_empty() and not b.clear_requested)
   print("Normal victory ",troop," commands ",step," round ",b.state.round_no," retries ",retries)
   return
  if g.mode!="battle":break
  if g.events.scene=="":
   var a=b.state.team[b.state.who]
   var fallen=b.state.team.find_custom(func(unit):return unit.hp<=0)
   if fallen>=0 and g.kit.count("口服青霉素")>0:
    g.key(KEY_I)
    b.cursor=b.remedies().find_custom(func(r):return r[0].id==7)
    assert(b.cursor>=0)
    b.recipient=fallen
   else:
    g.sel=0
    for id in ([1,2,3] if a.id==3 else [17,16,23]):
     if not a.skills.has(id):continue
     var skill=b.db.skills[str(id)]
     if b.ai.restriction(a)==1 and skill.atk_f==0:continue
     if a.sp>=b.cost(skill,a) and b.blocked(a,skill)=="":
      g.sel=a.skills.find(id)+1
      break
    if a.hp<a.maxhp*.45 and b.state.bag[0]>0:g.sel=a.skills.size()+2
  g.key(KEY_ENTER)
 print("Failed ",troop," ",g.mode," ",g.logtext," ",b.state.team.map(func(u):return [u.hp,u.sp])," ",b.state.foes.map(func(u):return u.hp))
 assert(false,"No victory")

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://desert-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 seed(105)
 g.events.rng.seed=105
 var b=g.combat
 enter_desert(g)
 print("Loaded ",g.chests.size()," chests, ",g.events.field.size()," mobs, exits ",g.town.exits)
 assert(g.chests.size()==6 and g.events.field.size()==22)
 # Exercise a complete grid step in the field update, without a random encounter.
 var seen={}
 for obj in g.events.field:
  var file=obj[1].img
  if file not in ["c小蛇.png","c蝎子.png"] or seen.has(file):continue
  seen[file]=true
  var node=obj[2]
  var sprite=node.get_child(1)
  var start=node.position
  var delay=obj[3]
  var initial=sprite.frame
  obj[3]=10.
  node.position-=Vector3.RIGHT
  sprite.frame=8
  for frame in [9,10,11,8]:
   g.events.tick(.251/3.5,false)
   assert(sprite.frame==frame)
  assert(node.position.is_equal_approx(start))
  sprite.frame=initial
  obj[3]=delay
 assert(seen.size()==2)
 print("Desert movement and settle OK")
 assert(g.save_game())
 for pair in g.chests:
  var k=pair[0]
  var side=[k-1,k+1,k-80,k+80].filter(func(q):return q in g.m.zone or float(q) in g.m.zone)
  assert(side.size())
  g.cell=int(side[0])
  g.train.reset(g)
  var gain=pair[1][4][0]
  var old=b.state.gold if gain[0]==125 else g.kit.count(gain[2])
  assert(g.take_chest() and not g.take_chest())
  assert((b.state.gold if gain[0]==125 else g.kit.count(gain[2]))==old+gain[3])
 var tree=g.lessons.awakening
 tree.open(g,false)
 for slot in 2:
  tree.select(g,slot)
  var name=["葬魂乱舞","天穹禁法"][slot]
  var index=g.sys.db.talents.find_custom(func(r):return r[1]==name)
  assert(tree.rows.any(func(row):return index in row))
  for t in tree.points(g):tree.scheme.append(index)
  assert(tree.commit(g))
 var done=[]
 for obj in g.events.field:
  var id=int(obj[1].fight[3])
  if id in done:continue
  done.append(id)
  g.events.challenge(obj)
  assert(g.mode in ["battle","lost"] and b.state.troop==id and g.events.can_escape(),str([g.mode,b.state.troop,id]))
  assert(g.song==362 and b.state.foes.size()==(3 if id==33 else 2))
  for slot in b.state.foes.size():assert(b.point(slot).x>=200.)
  assert(b.remaining_turns()==-1)
  if capture:
   await snapshot(g,"fight-"+str(id))
   if id==33:DirAccess.copy_absolute("res://verification/reports/interlude-fight-33.png","res://verification/reports/detail-fight-33.png")
  fight_to_win(g)
  g.key(KEY_ENTER)
  assert(g.mode=="field" and not obj[2].visible and b.state.cleared.has(obj[1].key))
 print("Desert fights ",done)
 assert(done.size()==5)
 g.restore()
 for facing in [Vector2i.DOWN,Vector2i.RIGHT]:
  g.passages.attempt(g,facing.x,facing.y)
  var origin=g.cell
  var occupied=g.passages.occupancy(g)
  var step=facing.x+facing.y*int(g.m.w)
  var stop=origin
  for i in 2:
   if not g.passages.can_walk(g,stop,stop-step,occupied):break
   stop-=step
  if facing==Vector2i.RIGHT:assert(stop==10+39*80)
  g.events.challenge(g.events.field[0])
  b.begin_escape()
  for t in 200:
   if g.mode!="battle":break
   g._process(.2)
  print("Escape ",facing," ",origin," -> ",g.cell," expected ",stop)
  assert(g.mode=="field" and g.cell==stop)
  g.restore()
 for choice in 2:
  g.restore()
  g.key(KEY_T)
  print("Guide ",g.walk.size()," ",g.goal," ",g.town.auto," ",g.town.next_gate," ",g.town.exits," ",b.state.variables["25"])
  for tick in 1200:
   if g.mode in ["battle","lost"]:
    fight_to_win(g)
    g.key(KEY_ENTER)
    g.key(KEY_T)
   elif g.mode!="field" and not g.cut.active:break
   g._process(.16)
  print("Town arrival ",g.map_id," ",g.mode," ",g.cell," ",g.town.auto," ",g.delay)
  assert(g.map_id==37 and g.mode=="talk")
  var battles=0
  var picked=0
  for tick in 160:
   if g.mode=="field":break
   g._process(.16)
   match g.mode:
    "pick":
     picked+=1
     if capture and choice==0:await snapshot(g,"town-choice")
     g.sel=choice
     g.key(KEY_ENTER)
    "battle","lost":
     assert(b.state.troop==34 and not g.events.can_escape())
     battles+=1
     if capture:await snapshot(g,"merchant")
     fight_to_win(g)
    "task_intro":g.key(KEY_ESCAPE)
    "talk","win":g.key(KEY_ENTER)
    _:assert(false,g.mode)
  var s=b.state
  print("Town ",choice," ",g.mode," battles ",battles," ",s.variables.get("25")," ",s.variables.get("42")," ",s.tasks)
  assert(g.mode=="field" and picked==1 and battles==1-choice)
  assert(s.variables["25"]==26 and s.variables["42"]==2-choice and s.variables["51"]==7)
  assert(s.tasks.count("11")==1 and s.flags["3"] and not s.flags["20"])
  assert(s.goods["7"].size()==19 and s.goods["6"].size()==6)
  if capture:await snapshot(g,"town")
  for x in [27,28]:
   assert(g.passages.contact(g,x+44*45))
   settle_map_change(g)
   assert(g.map_id==36 and g.cell==x+36 and g.events.field.size()==22)
   assert(g.passages.contact(g,x+36))
   settle_map_change(g)
   assert(g.map_id==37 and g.cell==x+44*45 and g.mode=="field")
 var actors=0
 for name in g.field_art.people.PEOPLE:
  if not g.field_art.people.PEOPLE[name][0].begins_with("nao_"):continue
  var sheet=g.field_sheet(name)
  var full=sheet.get_image()
  assert(full.get_size()==Vector2i(640,960))
  for i in 16:
   var bounds=full.get_region(Rect2i(i%4*160,i/4*240,160,240)).get_used_rect()
   assert(bounds.size.y>=160 and abs(bounds.end.y-226)<=2 and bounds.size.x>45)
  actors+=1
 print("HD townspeople ",actors)
 assert(actors==9)
 g.town.place(37,26,32,8)
 g.key(KEY_ENTER)
 print("Vendor ",g.mode," ",g.reading_event)
 assert(g.mode=="read" and g.reading_event=="037/3/1")
 for j in 7:g.key(KEY_ENTER)
 print("Vendor service ",g.mode," ",g.town.seller)
 assert(g.mode=="shop" and g.town.seller=="13")
 g.key(KEY_ESCAPE)
 for j in 3:g.key(KEY_ENTER)
 assert(g.mode=="field" and b.state.flags["3"])
 var score=b.state.variables["42"]
 for j in 2:
  g.town.place(37,39,7,8)
  g.key(KEY_ENTER)
  if g.mode=="read":g.key(KEY_ESCAPE)
  print("Poster ",g.mode," ",b.state.variables.get("56")," ",b.state.variables["42"])
  assert(b.state.variables["56"]==1 and b.state.variables["42"]==score+1)
 g.town.place(37,38,20,8)
 var item=g.chests[0][1][4][0]
 var before=g.kit.count(item[2])
 assert(g.take_chest() and not g.take_chest())
 assert(g.kit.count(item[2])==before+2)
 assert(g.save_game())
 g.restore()
 assert(g.map_id==37 and g.mode=="field" and b.state.variables["25"]==26)
 # At V25=26 the girl faces left. Approach from the right on both inventory branches.
 for with_letter in [false,true]:
  if with_letter:g.combat.gain("剑道馆大家写的信",1,130)
  var parcel_count=g.kit.count("纪梨乃的包裹")
  g.cell=20+35*45
  g.train.reset(g)
  g.player.get_child(1).frame=4
  var entry_stage=g.stage
  g.key(KEY_ENTER)
  assert(g.mode=="talk" and g.route[g.stage][5]=="037/24/1")
  for j in 120:
   if g.mode=="field":break
   g.key(KEY_ENTER)
   g._process(.3)
  assert(g.mode=="field" and g.stage==entry_stage and g.second.progress()==26)
  assert(g.kit.count("纪梨乃的包裹")==parcel_count+int(with_letter))
 DirAccess.remove_absolute(g.SAVE)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await create_timer(.75).timeout
 print("Desert and town V25=26 OK")
 quit()

