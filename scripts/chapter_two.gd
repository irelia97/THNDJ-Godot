extends RefCounted
# The MOD page key and command cursor are also the save anchor.
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/chapter_two.json"))
var sound=JSON.parse_string(FileAccess.get_file_as_string("res://assets/chapter_audio.json"))
const BEDS={"砕月":365,"010-River01":366,"004-Wind04":361,"002-Wind02":11,"16 一条美雲 ～真実を盗む大ドロボウ":8}
var facing=JSON.parse_string(FileAccess.get_file_as_string("res://assets/party_facing.json"))
var stages={}
var songs={}
var g
var destination=[]
var target=""
const COMPUTER="030/4/2"
const COMPUTER_LATE="030/4/3"
const RETURN_PAGES=["032/1/1","002/34/1","010/19/1","004/9/4","017/2/3","019/6/3","019/7/4","019/8/3","019/9/4","020/5/1","020/5/2","022/2/4","022/2/5","020/5/3","020/5/4","020/5/5","037/24/1","043/12/1"]
const VISITS=[COMPUTER,COMPUTER_LATE,"029/7/1","031/1/1","031/2/1","031/2/2","031/3/1","031/3/2",
 "032/12/1","033/2/1","033/1/1","033/1/4"]
var initial_stage=0
var meal_rng=RandomNumberGenerator.new()

# A dialogue can be triggered from the edge of a scrolling map. Frame the
# actual stage, including the actors on foot when the player is the van.
const SHOTS={
 "030/4/2":Vector2(13.,10.55),"030/4/3":Vector2(13.,10.55),
 "043/12/1":Vector2(9.,8.4),"010/19/1":Vector2(22.,11.5),
 "045/25/1":Vector2(15.,9.5),"065/2/1":Vector2(10.5,15.6),
 "065/2/2":Vector2(10.5,15.6),"067/2/1":Vector2(16.,10.5),
 "070/2/1":Vector2(12.,12.5),"071/7/1":Vector2(13.,12.5),
 "072/1/1":Vector2(10.5,14.)
}

func scene_frame():
 var key=g.route[g.stage][5]
 if SHOTS.has(key):g.camera(true)
 # Restore visibility from the command cursor, including a mid-dialogue load.
 if key in ["065/2/2","073/2/1","033/1/2","033/1/3"]:
  g.player.visible=key!="033/1/2"
  for j in range(g.ix-1,-1,-1):
   var row=g.seq[j]
   if not row[0] is String and row[0]==208:
    g.player.visible=row[1][0]!=0
    break
 if g.actions.at_home_desk():
  g.player.position=g.actions.stage_position("-1",g.at(g.cell))
  g.party[1].position=g.actions.stage_position("party1",g.at(g.cell+1))
  g.train.separate(g)
 if key=="043/4/4" and g.party.size()>1:
  g.party[1].position=g.at(g.train.trail[1][0])+Vector3(-.95,0,.35)
 if key=="030/8/1" and not g.actions.poses.has("8"):
  var p=g.actions.pose("8")
  g.actions.draw_pose("8",p,g.actions.location(p))

func restore_bridge(poses):
 # Older builds deferred the in-map transfer until the end of this page.
 if g.route[g.stage][5]!="065/2/2" or g.map_id!=65 or g.ix<75:return
 var w=int(g.m.w)
 if g.cell not in [9+22*w,8+22*w,8+17*w,8+19*w]:return
 var x=11 if g.ix<=107 else 10
 var y=18 if g.ix<=210 else (10 if g.ix<=251 else 12)
 g.cell=x+y*w
 g.train.reset(g)
 if poses.has("-1"):
  poses["-1"][0]=x
  poses["-1"][1]=y

func actor_origin(id,origin):
 # The exported movement origin describes page one. The active MOD page
 # chooses the cast, initial facing and opacity for the selected route.
 var cell=int(origin[0]+origin[1]*g.m.w)
 for e in g.passages.maps[str(g.map_id)].cells.get(str(cell),[]):
  if e.key!="%03d/%s"%[g.map_id,id]:continue
  var page=g.passages.page(e,g.combat.state)
  if page==null:break
  var v=page.graphic
  if not g.passages.images.has(v[0]):break
  origin[2]=g.passages.images[v[0]]
  origin[3]=v[1]
  origin[4]=v[2]
  origin[5]=v[3]
  origin[7]=page.through
  var npc=g.npcs.filter(func(a):return a[1]==page.id and a[2].visible)
  if not npc.is_empty():
   var actor=npc[0]
   if actor[2].has_meta("origin_cell"):
    origin[0]=int(actor[0])%int(g.m.w)
    origin[1]=int(actor[0])/int(g.m.w)
   if actor[2].get_child(1)==g.street.listener:origin[3]=2+2*int(g.street.listener.frame/4)
  break
 return origin

func meal_event(key):
 return key in ["043/1/1","043/1/2"]

func choice_row(row):
 if row[0] is String and row[0]=="say" and "\\v[76]" in row[1][1]:
  row=row.duplicate(true)
  row[1][1]=row[1][1].replace("\\v[76]",str(int(g.combat.state.variables.get("76",0))))
  return row
 if row[0] is String and row[0]=="pick" and meal_event(g.route[g.stage][5]) and g.sys.restaurant_booked():
  row=row.duplicate()
  row[1]=row[1].slice(0,2)
 return row

func install(game):
 g=game
 initial_stage=g.route.size()
 g.data.maps.merge(db.maps)
 g.passages.maps.merge(db.floor)
 g.passages.images.merge(db.images)
 g.first_tasks.merge(db.tasks)
 g.media.audio.effects["me_002-Victory02"]={"file":"ch2-balloon.wav","pitch":1.,"loop":false,"volume_db":-6}
 g.media.audio.effects["se_067-Animal02"]={"file":"se_067-Animal02.ogg","pitch":1.,"loop":false,"volume_db":-6}
 g.media.audio.effects["ruin_trap"]={"file":"fx_a攻击-剑-重-001.wav","pitch":1.,"loop":false,"volume_db":-5}
 g.media.audio.effects["room_mirror"]={"file":"fx_m魔法-爆气-中-004.wav","pitch":1.,"loop":false,"volume_db":-5}
 g.media.audio.effects["rescue_blast"]={"file":"fx_050-Explosion03.ogg","pitch":1.,"loop":false,"volume_db":-5}
 for cue in sound.fx:
  # Source volume and pitch are applied once, at the event command.
  g.media.audio.effects[cue]={"file":sound.fx[cue],"pitch":1.,"loop":false,"volume_db":-5}
 g.media.animation.route_audio.merge(sound.moves,true)
 for cue in ["pc-Windows 启动时奏乐","pc-Decision2","pc-m魔法-冥-中-015","pc-s系统-警告-中-006","pc-054-Cannon03"]:
  g.media.audio.effects[cue]={"file":cue+(".ogg" if cue=="pc-054-Cannon03" else ".wav"),"pitch":1.,"loop":false,"volume_db":-5}
 g.gallery.merge(db.gallery)
 g.kit.rules.classes.merge(db.classes)
 g.kit.rules.prizes["3"]=["ASSIST_ROLE_ID",2,1]
 g.sys.db.recipes.append(db.recipe)
 # Keep previous recipe indices unchanged in existing saves.
 g.sys.db.recipes.append_array(db.errand_recipes)
 g.sys.db.recipes.append_array(db.nao_recipes)
 g.sys.db.recipes.append(db.visit_recipe)
 for mid in db.extra_npcs:g.data.maps[mid].npcs.append_array(db.extra_npcs[mid])
 if not g.hd.is_empty():g.hd.merge(db.hd)
 for name in db.songs:
  var row=db.songs[name]
  var id=400+songs.size()
  songs[name]=id
  g.media.audio.tracks[str(id)]={"file":row[0],"pitch":row[1],"loop":true,"volume_db":-15}
 for cue in [[365,"ch2-suika.mp3"],[366,"ch2-river.ogg"]]:
  g.media.audio.tracks[str(cue[0])]={"file":cue[1],"pitch":1.,"loop":true,"volume_db":-15}
 for mid in db.maps:
  g.town.db.links[mid]=[]
  if db.maps[mid].fog[0]!="":g.fog.maps[mid]=db.maps[mid].fog
  var id=int(mid)
  if id in [35,67,68,71]:g.media.audio.map_bgs[mid]=361
  var song=db.maps[mid].song
  if song=="" and id in [68,71]:song=db.maps["67"].song
  if song=="" and id>=54 and id<=66:song=db.maps["53"].song
  g.media.audio.maps[mid]=g.media.audio.maps["29"] if id in [31,76] else songs.get(song,360)
  if id==73:g.media.audio.maps[mid]=-1
  if id in [69,72]:g.media.audio.maps[mid]=-1
  if id==70:g.media.audio.maps[mid]=songs["10.向こう側の月"]
 for k in db.combat:g.combat.db[k].merge(db.combat[k])
 for id in db.combat.fx:
  var fx=db.combat.fx[id]
  g.media.battle_fx[id]={"texture":fx[0],"frames":fx[1],"position":fx[2],"sounds":fx[3],"flashes":db.combat.flashes[id],"hue":db.combat.hues[id],"cell_size":192,"columns":5,"scale":1.,"opacity":1.,"offset":[0,0],"pitch":1.,"volume":1.}
 for id in db.combat.groups:
  # The MOD system battle BGM is empty. T51 retains the map event BGS.
  var cue=sound.battle.get(id,[])
  g.media.audio.battle[id]=songs[cue[0]] if cue.size() else -1
  g.media.audio.battle_gain[id]=cue[1]/100. if cue.size() else 1.
 g.media.audio.battle_bgs["51"]=BEDS["砕月"]
 for r in db.routes:
  stages[r[5]]=g.route.size()
  g.route.append(r)
 g.track.db.append_array(db.tracks)
 # The priest appears at V25=38 but belongs to the unported troop 53.
 # Activate its collision only when the encounter is registered.
 if not stages.has("036/40/1"):
  for ev in g.passages.maps["36"].cells.get(str(53+30*80),[]):
   if ev.key=="036/40":ev.pages[0].solid=false

func progress():
 return int(g.combat.state.get("variables",{}).get("25",0))

func active():
 return progress() in [29,30,31,32,33,34,35,36,37,38,39]

func page_at(k):
 for unit in g.street.patrols:
  if g.street.encounters.has(unit.actor[1]) and unit.actor[0]==k:
   var origin=unit.actor[2].get_meta("origin_cell")
   for e in g.passages.maps[str(g.map_id)].cells.get(str(origin),[]):
    if "Map"+e.key==unit.key:return g.passages.page(e,g.combat.state)
 var map=g.passages.maps[str(g.map_id)]
 for e in map.cells.get(str(int(k)),[]):
  var p=g.passages.page(e,g.combat.state)
  if p!=null and g.street.encounters.has(p.id) and g.street.patrols.any(func(u):return u.actor[1]==p.id):continue
  if p!=null and stages.has(p.id) and not g.combat.state.get("erased2",{}).has(p.id):
   return p
 return null

func start(key,confirmed=false):
 if not confirmed and g.map_id==32 and g.interlude.DESTINATIONS.has(key):
  return g.interlude.ask_mirror(g,key)
 g.walk=[]
 g.town.auto=false
 g.track.clear()
 g.actions.reset()
 g.enter(stages[key],true)
 if db.places.has(key) and db.places[key][3]==0:
  g.street.face_player(g,key)
 destination=[]
 g.advance()
 return true

func arrival():
 if not active() or g.restoring_map:return false
 if progress()>=38:
  if progress()==38 and g.map_id==29:return start("029/9/3")
  return false
 for k in db.places:
  var v=db.places[k]
  if v[0]!=g.map_id or v[3]!=3:continue
  var p=page_at(int(v[1]+v[2]*g.m.w))
  if p!=null and p.id==k:return start(k)
 return false

func interact(k,button=false):
 if g.mode!="field":return false
 var n=progress()
 if g.map_id==37 and button and n>=26:
  var local=page_at(k)
  if local!=null and local.id in ["037/24/1","037/35/1"]:
   if n<29:g.combat.state.local_return=g.route[g.stage][5]
   return start(local.id)
 if n<29 and n!=24 and not (g.map_id==43 and n in [26,27]):return false
 if n>39:return false
 var p=page_at(k)
 if p==null or p.trigger==3 or (not button and p.trigger==0):return false
 if p.id in RETURN_PAGES:
  if n==24 and p.id=="032/1/1" and not g.combat.state.self_switches.get(g.interlude.DONE,0):return false
  return n in [24,38,39] and start(p.id)
 if p.id in VISITS:
  if p.id==COMPUTER_LATE:return n in [38,39] and start(p.id)
  if n not in [24,39]:return false
  if p.id=="029/7/1" and not g.combat.state.flags.get("51",0):return false
  if p.id=="032/12/1" and n==24 and not g.combat.state.self_switches.get(g.interlude.DONE,0):return false
  return start(p.id)
 if n<29 and not meal_event(p.id):return false
 if p.id=="029/16/1" and (n!=39 or not g.combat.state.flags.get("53",0)):return false
 # At the chapter boundary allow local errands and two-way travel only.
 if n>=38 and not meal_event(p.id) and g.map_id!=49 and p.id not in [
  "029/15/1","073/7/1","073/8/1","073/9/1","073/10/1",
  "032/1/1","002/34/1",
  "029/16/1","076/1/1","076/2/1","076/3/1","030/3/2","032/2/2","036/1/4","045/31/1","035/13/1","035/14/1","035/24/1","036/39/1","036/6/2",
  "051/1/1","051/8/1","052/1/1"]:return false
 return start(p.id)

func condition(v):
 var s=g.combat.state
 var id=str(int(v[1]))
 match int(v[0]):
  0:return s.flags.get(id,0)==1-v[2]
  1:
   var a=s.variables.get(id,0)
   var b=v[3]
   return [a==b,a>=b,a<=b,a>b,a<b,a!=b][int(v[4])]
  4:
   var slot=g.combat.members().find(int(v[1]))
   if slot<0:return false
   if v[2]==4:
    for n in range(1,5):
     var armor=g.kit.product(g.kit.gear(slot,n))
     if armor.kind==2 and armor.id==v[3]:return true
    return false
   return v[2]==0
  6:return int(g.player.get_child(1).frame/4)==int(v[2])/2-1
  7:return s.gold>=v[1] if v[2]==0 else s.gold<=v[1]
  8:return g.kit.count(db.loot["126/"+id])>0
 return false

func jump(depth,ends):
 while g.ix<g.seq.size():
  var row=g.seq[g.ix]
  if not row[0] is String and int(row[0]) in ends and row[2]==depth:return
  g.ix+=1

func roster(id,remove,initialize):
 var s=g.combat.state
 var ids=g.combat.members()
 if not s.has("ch2_gear"):s.ch2_gear={}
 for i in ids.size():s.ch2_gear[str(ids[i])]=[s.gear[i],s.equip[i],s.owned[i]]
 if remove:ids.erase(id)
 elif id not in ids:
  ids.append(id)
  if initialize:
   g.combat.set_level(id,20 if id==9 else 1)
   g.combat.recover(id)
 s.ch2_party=ids
 while s.gear.size()<ids.size():
  s.gear.append(0)
  s.equip.append({})
  s.owned.append(false)
 for i in ids.size():
  var row=s.ch2_gear.get(str(ids[i]),[0,{},false])
  s.gear[i]=row[0]
  s.equip[i]=row[1]
  s.owned[i]=row[2]

func script(line,skip=false):
 var s=g.combat.state
 if line=="auto_save":g.save_game(true)
 elif line.begins_with("gtr("):g.kit.award(line.get_slice("(",1).get_slice(")",0))
 elif line.begins_with("get_task("):
  var id=line.get_slice("(",1).get_slice(")",0)
  g.accept_task(id,skip)
 elif line.begins_with("$game_actors[3].tp"):
  if not s.has("tp"):s.tp={}
  for id in ["3","4"]:s.tp[id]=s.tp.get(id,0)+3
 elif line.begins_with("$game_party.learn_recipe"):
  var formula=int(line.get_slice("[",1).get_slice("]",0))
  for i in g.sys.db.recipes.size():
   if g.sys.db.recipes[i].get("formula",-1)==formula:g.sys.learn_recipe(i)
 elif line.begins_with("$game_party.add_cg"):
  if not s.has("gallery"):s.gallery={}
  s.gallery[line.get_slice('"',1)]=1
 elif line.begins_with("$game_system.shop_change"):
  var args=Array(line.get_slice("(",1).get_slice(")",0).split(","))
  g.town.change_stock(s,["shop_change"]+args)

# Anchor omitted commands to the existing cursor so saves and jumps keep their indices.
func sound_commands(key,index,instant):
 var state=g.combat.state
 for cmd in sound.beds.get(key,{}).get(str(index),[]):
  var args=cmd[1]
  match int(cmd[0]):
   245:
    var cue=args[0]
    g.ambient(BEDS[cue.name],cue.volume/100.)
   246:
    if instant:g.ambient(-1)
    else:g.fade_audio(g.bg,args[0])
   247:
    state.ch2_memory=[g.song,g.music_gain,g.ambience,g.ambient_gain,g.music_position(),g.bg.get_playback_position()]
   248:
    if state.has("ch2_memory"):
     var saved=state.ch2_memory
     g.audio(int(saved[0]),saved[4] if saved.size()>4 else 0.,saved[1])
     g.ambient(int(saved[2]),saved[3])
     if saved.size()>5 and g.bg.playing:g.bg.seek(saved[5])
     state.erase("ch2_memory")

func advance(skip):
 var s=g.combat.state
 var key=g.route[g.stage][5]
 g.actions.finish()
 if key=="029/9/3" and g.ix==0 and not skip:g.cinema.cover=Color.BLACK
 if skip:g.cinema.reset()
 g.world.visible=true
 var cues=db.timings.get(key,{})
 var sounds=sound.extra.get(key,{})
 var previous=g.ix-1
 while g.ix<g.seq.size():
  # A jump over a branch also skips the waits at the end of that branch.
  if not skip and not cues.is_empty() and previous+1==g.ix:
   if g.cinema.chapter_cue(g,cues.get(str(g.ix),[])):return
  if not skip and previous+1==g.ix and sounds.has(str(g.ix)):
   var group=sounds[str(g.ix)]
   if group.size()>1:
    if g.cinema.chapter_cue(g,g.cinema.queue+group):return
   elif g.cinema.queue.is_empty() or not g.seq[g.ix][0] is String:
    var args=group[0][2]
    g.effect(args[0],args[2]/100.,args[1]/100.,group[0][1]==249)
  previous=g.ix
  if g.cinema.queue.is_empty() or not g.seq[g.ix][0] is String:sound_commands(key,g.ix,skip)
  if g.ix in facing.get(key,[]):g.train.face_leader(g)
  var row=g.seq[g.ix]
  g.ix+=1
  var v=row[1]
  if row[0] is String:
   if not g.cinema.queue.is_empty():
    g.ix-=1
    g.cinema.active=true
    g.mode="crossing"
    return
   if meal_event(key) and g.sys.restaurant_booked() and g.ix in [4,5]:continue
   g.item=choice_row(row)
   g.sel=0
   if row[0]=="say" and skip:
    g.backlog.story(g)
    continue
   if row[0]=="fight":g.fight()
   elif row[0]=="pick":g.mode="pick"
   else:
    g.mode="talk"
    g.track.frame()
    g.actions.dialogue_reactions(key,g.ix-1,true)
    g.actions.tick(0.)
    if g.empty_choice_prompt():continue
   return
  match int(row[0]):
   111:
    if not condition(v):
     jump(row[2],[411,412])
     g.ix+=1
   411:jump(row[2],[412])
   402:
    if g.answers.get(str(int(v[0])),-1)!=v[1]:jump(row[2],[402,404])
   601:
    if key==COMPUTER and g.events.outcome=="defeat":
     jump(row[2],[603,604])
     g.ix+=1
    elif g.events.outcome=="escape":
     jump(row[2],[602,604])
     g.ix+=1
   602,603:jump(row[2],[604])
   119:g.ix=int(v[0])
   116:
    if not s.has("erased2"):s.erased2={}
    s.erased2[key]=true
   121:
    for i in range(int(v[0]),int(v[1])+1):s.flags[str(i)]=1-int(v[2])
    if meal_event(key) and v[0]==27:g.passages.refresh(g)
   122:
    var id=int(v[0])
    var old=int(s.variables.get(str(id),0))
    var value=meal_rng.randi_range(int(v[4]),int(v[5])) if v[3]==2 else int(v[4])
    g.vm.write_variable(s,id,value if v[2]==0 else old+value)
   123:s.self_switches[key.rsplit("/",true,1)[0]+"/"+v[0]]=1-int(v[1])
   125:
    g.event_sound(125,g.combat.gain_gold(int(v[2])*(1 if v[0]==0 else -1)),skip)
    if meal_event(key) and v[1]==0 and v[2]==3500:
     if not s.has("booked_restaurants"):s.booked_restaurants={}
     s.booked_restaurants["43"]=true
   126,127,128:
    var label=db.loot["%d/%d"%[row[0],v[0]]]
    var n=int(v[3])*(1 if v[1]==0 else -1)
    g.event_item(row[0],v[0],label,n,skip)
    if n<0:
     g.notice="%s  %+d"%[label,n]
     g.until=g.clock+3.
   129:roster(int(v[0]),v[1]==1,v[2]==1)
   201:
    if meal_event(key) or (key=="065/2/2" and v[1]==g.map_id):
     g.actions.poses.erase("-1")
     g.cell=int(v[2]+v[3]*g.m.w)
     g.player.position=g.at(g.cell)
     g.player.get_child(1).frame=(int(v[4])/2-1)*4
     g.train.reset(g)
     g.camera(true)
    elif key in ["045/31/1","032/2/2","036/1/4","032/1/1","002/34/1"]:
     g.town.place(int(v[1]),v[2],v[3],int(v[4]))
    else:
     if not skip and key in ["030/3/2","029/16/1","076/1/1","029/7/1","031/1/1","033/2/1"]:g.effect("se_028-Door05",1.,.8)
     destination=v.slice(1,5)
   208:
    if not skip:g.player.visible=v[0]!=0
   207:
    if not skip:
     if v[0]>0:
      var role=str(int(v[0]))
      var pose=g.actions.pose(role)
      if not pose.is_empty():g.actions.draw_pose(role,pose,g.actions.location(pose))
     g.actions.expression(v)
   224:
    if not skip:g.cinema.room_flash(v[0]/20.)
   249,250:
    if not skip:g.effect(v[0],v[2]/100.,v[1]/100.,row[0]==249)
   202,209:
    # All 52 castle traps use 250, 209, 210, 224, 311, 209.
    var trap=g.seq.size()==3 and not g.seq[1][0] is String and g.seq[1][0]==311
    if trap and g.ix==1 and not skip:g.effect("ruin_trap")
    var transfers=g.actions.reactions.transfers.get(key,{}).get(str(g.ix-1),[])
    if not skip:
     # Two simultaneous blasts on the same frame share one SE channel.
     if (key=="059/23/1" and row[2]==55) or (key=="059/23/2" and row[2]==78):
      g.effect("rescue_blast",1.,.8)
     for role in transfers:g.actions.transfer_at(role)
     g.actions.command(int(row[0]),v)
     if not transfers.is_empty():
      g.actions.tick(0.)
      g.actions.barrier=maxf(g.actions.barrier,20.)
      g.mode="trap"
      return
    # 210 follows the sound-bearing switch and rescue routes in the MOD.
    var wait_sound=row[0]==209 and v[1].any(func(m):return m[0]==44) and g.actions.clips.any(func(c):return c[0]=="sound")
    if (trap or wait_sound or key=="037/37/1") and not skip:
     g.actions.command(210,[])
     g.mode="trap"
     return
   241:
    if v[0].name=="":g.audio(-1)
    elif songs.has(v[0].name):g.audio(songs[v[0].name],0.,v[0].volume/100.)
   242:
    if skip:g.audio(-1)
    else:g.fade_audio(g.music,v[0])
   311:
    var trap=int(v[0])==0
    if trap and not skip:g.cinema.room_flash(.5,Color8(255,0,0,155))
    for i in g.combat.members().size():
     if not trap and g.combat.members()[i]!=int(v[0]):continue
     var a=g.kit.actor(i)
     if a.hp<=0:continue
     a.hp=maxi(0 if v[4] else 1,a.hp-int(v[3]))
     g.combat.remember_unit(a)
    if trap:
     g.notice="机关陷阱　全队 HP −%d"%v[3]
     g.until=g.clock+2.
   314:g.combat.recover(int(v[0]))
   316:
    var id=int(v[0])
    g.combat.set_level(id,g.combat.level(g.combat.members().find(id))+int(v[3]))
   318:
    if not s.has("skill_changes"):s.skill_changes={}
    var id=str(int(v[0]))
    if not s.skill_changes.has(id):s.skill_changes[id]={}
    s.skill_changes[id][str(int(v[2]))]=v[1]==0
   106,225,231,232,235:
    if not skip:
     var c=g.cinema
     c.g=g
     c.queue.append([row[2],row[0],v,[]])
     if row[0] in [106,225]:
      c.active=true
      g.mode="crossing"
      return
   353:
    if not skip and not g.cinema.queue.is_empty():
     g.ix-=1
     g.cinema.queue.append([0,106,[12],[]])
     g.cinema.active=true
     g.mode="crossing"
     return
    g.cinema.reset()
    g.track.clear()
    g.actions.reset()
    g.world.hide()
    g.audio(-1)
    g.ambient(-1)
    g.mode="title"
    g.title.start=true
    g.title.ticks=88
    g.title.choice=int(g.slots.scan(g))
    return
   355:
    if v[0] in ["$scene = Scene_Shop_Va.new(5)","soul_barter"]:
     g.kit.reset()
     g.town.seller="souls" if v[0]=="soul_barter" else "network"
     g.town.cursor=0
     g.town.buyer=0
     g.town.message=""
     g.town.service="network"
     g.mode="shop"
     return
    if v[0]=="grade":
     if not skip:g.cinema.queue.append([763,355,[42,68,185,4,30,"cine_string_numS.png","cine_string_negative_sign.png"],[]])
    elif v[0]=="$scene = Scene_Task.new":
     g.mode="task_intro"
     g.sel=0
     return
    else:script(v[0],skip)
 if not skip and previous+1==g.ix:
  for cue in sounds.get(str(g.ix),[]):
   if cue[1] in [249,250]:g.effect(cue[2][0],cue[2][2]/100.,cue[2][1]/100.,cue[1]==249)
 sound_commands(key,g.ix,skip)
 finish(key)

func restore_computer():
 if g.route[g.stage][5] not in [COMPUTER,COMPUTER_LATE]:return
 g.cinema.g=g
 var image=""
 for i in g.ix:
  var r=g.seq[i]
  if r[0] is String:continue
  if r[0]==235:image=""
  if r[0]==231 and (r[2]==4 or g.answers.get("10",-1)==(0 if r[2]==16 else 1)):image=r[1][1]
 if image!="":
  g.cinema.pics[1]=[g.tex(image),Vector3(0,0,255),Color.WHITE]
  g.cinema.queue_redraw()

func finish(key):
 g.street.release_listener()
 g.cinema.reset()
 g.actions.finish()
 g.track.clear()
 g.actions.reset()
 g.mode="field"
 if key in [COMPUTER,COMPUTER_LATE] and g.cell==12+11*g.m.w:
  g.cell+=int(g.m.w)
  g.train.reset(g)
 g.world.visible=true
 var s=g.combat.state
 if key in ["037/24/1","037/35/1"] and s.has("local_return"):
  g.enter(g.route.find_custom(func(r):return r[5]==s.local_return),true)
  s.erase("local_return")
  g.ix=g.seq.size()
 # V25=24 uses the completed tutorial as its free-roam save anchor.
 if (key in VISITS or key in RETURN_PAGES) and progress()==24:
  g.enter(34,true)
  g.ix=g.seq.size()
 if not destination.is_empty():
  var v=destination
  destination=[]
  if v[0]!=g.map_id:
   for gone in s.get("erased2",{}):
    if stages.has(gone):s.cleared.erase(str(stages[gone]))
   s.erase("erased2")
  var change=g.town.place.bind(int(v[0]),int(v[1]),int(v[2]),int(v[3]))
  if not g.cut.map_change(g,int(v[0]),change):change.call()
  return
 if key in ["045/25/1","066/3/1"]:
  var pos=g.at(g.cell)
  g.town.place(g.map_id,int(pos.x),int(pos.z),2)
 else:
  g.passages.refresh(g)
  g.train.reset(g)
  g.town.prepare()
 if key=="049/3/1" and s.variables.get("62",0)==1:
  g.notice="买鱼可从传送之间左起第一面镜子前往室江镇"
  g.until=g.clock+7.
 if key=="029/9/3":
  g.notice="按 T 前往传送之间，可从第二面镜子回访荒漠"
  g.until=g.clock+6.
 if progress()==38 and key=="030/8/1":
  g.notice="第二章结束　间章　按 T 出门"
  g.until=g.clock+6.

# Select the next visible event, preserving the actual transfer pages.
func prepare():
 target=""
 var n=progress()
 var m=g.map_id
 var tenshi=g.combat.state.flags.get("54",0)
 if n>=38:
  if m==32:
   g.goal=int(10+13*g.m.w)
  elif g.town.next_gate<0:g.goal=g.cell
  return
 var back=n==30 or n==37
 var next={35:13 if back else 24,51:1 if back else 8,52:6 if n==33 else 1,53:6,54:9,55:1,56:3,57:1,58:2,59:2,60:2,61:2,62:4,63:1,64:2,66:1,67:2,68:6,71:7}
 if m==45 and n==30:next[45]=25
 if m==36:next[36]=1 if n==37 else (39 if n!=30 else -1)
 if m==43 and n==33 and not tenshi:next[43]=4
 if m==60 and n==35:
  next[60]=47 if g.combat.state.self_switches.get("060/46/A",0) else 46
 if next.get(m,-1)>0:
  var prefix="%03d/%d/"%[m,next[m]]
  for k in stages:
   if not k.begins_with(prefix):continue
   var pos=db.places[k]
   g.goal=int(pos[1]+pos[2]*g.m.w)
   target=k
   g.town.next_gate=-1
   return

func guide():
 if target=="":return false
 # A stop at a moving enemy is temporary. Always plan again to the story target.
 var place=db.places[target]
 g.goal=int(place[1]+place[2]*g.m.w)
 if g.map_id in [59,60,61,62,64]:
  if not navigate():g.path()
 else:g.path()
 g.town.auto=not g.walk.is_empty() or g.cell==g.guide_stop
 g.face_guide_stop()
 return true

func tick():
 if target=="":return false
 g.town.auto=false
 return interact(g.goal,true)


func battle_page(tid,index):
 var b=g.combat
 var s=b.state
 if tid==49:
  if index==1:g.logtext="双鬼变得更加团结。。。"
  if index in [2,3]:
   var slot=s.team.size()+index-2
   s.forced.append({"slot":slot,"skill":1385,"enemy":-1,"script":true})
  return
 match index:
  0,2:
   b.ai.add_state(s.foes[0],38)
   b.ai.recalc(s.foes[0])
   if index==0:
    s.flags["24"]=1
    s.variables["30"]=20
    s.flags["711"]=1-int(s.flags.get("711",0))
    s.flags["721"]=s.flags["711"]
  1:
   if not s.flags.get("711",0):g.logtext="鬼神似乎变得冷静。。"
  3:
   s.variables["30"]=maxi(0,int(s.variables["30"])-1)
   s.flags["25"]=1
  4:
   s.flags["34"]=1
   s.flags["24"]=0
   s.abort_page=true
  5:
   if not s.flags.get("711",0):g.event_item(126,372,db.loot["126/372"],2)


# Search over actual passage edges, treating an encounter or a warp as
# a stopping point. Never move the player across a blocked tile.
func navigate():
 var blockers={}
 var warps={}
 var occupied=g.passages.occupancy(g)
 var w=int(g.m.w)
 for unit in g.street.patrols:
  if unit.route.get("encounter",false):
   var pos=int(unit.actor[0])
   occupied[1].erase(pos)
   blockers[pos]=unit.actor[1]
 for cell in g.passages.maps[str(g.map_id)].cells:
  var k=int(cell)
  var p=page_at(k)
  if p==null:continue
  var rows=g.route[stages[p.id]][4]
  if rows.any(func(x):return x[0] is String and x[0]=="fight") and int(p.trigger) in [1,2]:
   blockers[k]=p.id
   occupied[0]["Map"+p.id.rsplit("/",true,1)[0]]=true
  if p.trigger!=1:continue
  var links=rows.filter(func(x):return not x[0] is String and x[0]==201)
  if not links.is_empty():warps[k]=[links,rows]
 var start=g.cell
 var prev={start:-1}
 var stop={}
 var q=[start]
 for k in q:
  if k==g.goal:break
  for a in [k+w,k-1,k+1,k-w]:
   if not g.passages.can_walk(g,k,a,occupied):continue
   var dest=a
   if a!=g.goal and warps.has(a):
    var links=warps[a][0]
    var index=0
    if links.size()>1:
     var dir=[w,-1,1,-w].find(a-k)*2+2
     if dir!=warps[a][1][0][1][2]:index=1
    var v=links[index][1]
    if v[1]!=g.map_id:continue
    dest=int(v[2]+v[3]*w)
   if prev.has(dest):continue
   prev[dest]=k
   if stop.has(k):stop[dest]=stop[k]
   elif blockers.has(a) or a!=dest:stop[dest]=a
   q.append(dest)
 if not prev.has(g.goal):
  return false
 if stop.has(g.goal):g.goal=stop[g.goal]
 g.path()
 return true

