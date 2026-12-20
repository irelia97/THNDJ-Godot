extends "res://tests/ring_check.gd"
# Isolated battle sandbox. Always rebuild the action before replay/seeking.
var template
var groups={}
var menus=[]
var pick
var actors
var speed
var scrub
var readout
var toggle
var current=0
var wall=0.
var length=1.
var playing=true
var wait_left=0.
var by_actor={}
var foes={}
var panel
var stage_time=0.
var last_id=0
var audit=false
var audio_btn

func add_skill(label,hero,n,enemy):
 if not groups.has(label):groups[label]=[]
 groups[label].append([hero,n,enemy])

func inventory():
 for key in b.db.skills:
  var n=int(key)
  var id=5 if n in [37,38,39,40,41,42] else (4 if n in [15,16,17,22,23,25,27,29,31,33] else 3)
  if g.second.db.combat.skills.has(key):
   id=8 if n==82 else 0
   for k in range(6,11):
    if b.db.heroes[str(k)].learn.any(func(row):return row[1]==n):id=k
  var who={3:"妹红",4:"辉夜",5:"妖梦",6:"天子",7:"衣玖",8:"莲子",9:"梅莉 · 救护车",10:"梅莉"}[id]
  add_skill("我方  "+who,id,n,false)
 var assigned={}
 for team in b.db.groups.values():
  for mob in team:
   var id=int(mob.id)
   if foes.has(id):continue
   foes[id]=mob
   var boss=id in b.BOSSES or id in [28,30,31,32,33,34,35,36,37,38,176]
   var label=("首领  " if boss else "敌方  ")+mob.img.get_basename().trim_prefix("b")+"  ·  "+str(id)
   var used={}
   for a in mob.actions:
    var n=int(a.skill_id)
    if a.kind!=1 or used.has(n) or not b.db.enemy_skills.has(str(n)):continue
    used[n]=true
    assigned[n]=true
    add_skill(label,id,n,true)
 for key in b.db.enemy_skills:
  if not assigned.has(int(key)):add_skill("未绑定 · 借位试演",13,int(key),true)
 for prefix in ["我方","首领","敌方","未绑定"]:
  for label in groups:
   if label.begins_with(prefix):menus.append(label)

func build(entry,attempt=0):
 var id=entry[0]
 var n=entry[1]
 seed(813+n+attempt)
 last_id=n
 b.state=template.duplicate(true)
 b.restart_numbers()
 b.tracks.clear()
 b.ring.reset(g)
 b.damage_totals.clear()
 b.retire_at.clear()
 b.riposte_fx.clear()
 b.stationary.clear()
 b.collapse_queue.clear()
 b.party_hits.clear()
 b.elapsed=0.
 var team=b.state.team
 if entry[2]:
  # Keep the review target alive through launch, last strike and landing.
  for dude in team:
   dude.maxhp=9999
   dude.hp=9999
  var caster=foes[id].duplicate(true)
  b.ai.init_unit(caster)
  caster.hp=caster.maxhp
  caster.at=0
  caster.guard=false
  b.state.foes=[caster]
  caster.casting={"kind":1,"skill_id":n,"target_slot":0}
  b.ai.run(b,caster)
 else:
  for mob in b.state.foes:
   mob.maxhp=999999
   mob.hp=999999
  var spell=b.db.skills[str(n)]
  var index=mini(id-3,2)
  if id>=6:
   b.state.ch2_party=[3,4,id]
   b.state.gear[index]=0
   b.state.equip[index]={}
   b.set_level(id,70)
   team[index]=b.stats(index)
   b.ai.init_unit(team[index])
  b.state.who=index
  if spell.scope==5:
   team[1].hp=0
   team[1].effects["1"]=0
   b.state.ally=1
  if n==35:team[index].sp=0
  var targets=b.skill_targets(team[index],spell,b.state.foes[0])
  b.sequence(team[index],targets,spell,true)
 var title=b.tracks[0].title
 if n in [1,8,39,58,63,345,432,75,301,85] and attempt<22:
  var c=b.tracks[0].light.contacts
  if c.any(func(group):return group.is_empty()) or (n==432 and c[0].size()!=3):
   build(entry,attempt+1)
   return
 if attempt<8 and b.tracks[0].has("light") and b.tracks[0].light.contacts.all(func(c):return c.is_empty()) and not b.tracks[0].light.friendly:
  build(entry,attempt+1)
  return
 if n in [39,311,348,358,354] and attempt<32:
  var contacts=b.tracks[0].light.contacts
  if contacts[0].is_empty() or contacts[-1].is_empty() or (n in [348,358] and contacts[1].is_empty()):
   build(entry,attempt+1)
   return
 if audit and n in [39,311]:print("LAND ",n," ",b.tracks[0].light.contacts)
 length=(b.next_tick()+b.wall_ticks(b.tracks[0],title[1]-title[0])-(title[1]-title[0]))/40.
 wall=0.
 wait_left=0.
 stage_time=0.
 g.mode="battle"
 g.events.scene=""
 g.clock=0.
 g.idle_seconds=0.
 b.elapsed=0.

func show_time():
 g.clock=wall
 g.idle_seconds=wall
 b.update_fx(g.hud)
 g.hud.queue_redraw()
 if scrub!=null:
  scrub.set_value_no_signal(wall)
  readout.text="%.2f / %.2f 秒"%[wall,length]

func jump(at):
 if at<wall:build(groups[menus[actors.selected]][pick.selected])
 var before=g.muted
 g.muted=true
 b.advance_presentation(maxf(0.,at-wall))
 wall=at
 wait_left=0.
 show_time()
 g.muted=before

func widget(type,x,y,w,caption=""):
 var node=type.new()
 panel.add_child(node)
 node.position=Vector2(x,y)
 node.size=Vector2(w,38)
 node.add_theme_font_override("font",g.hud.font)
 node.add_theme_font_size_override("font_size",17)
 if node is Button:
  node.text=caption
  node.focus_mode=Control.FOCUS_NONE
 return node

func choose_actor(index,selected=0):
 actors.select(index)
 pick.clear()
 for row in groups[menus[index]]:
  var spell=(b.db.enemy_skills if row[2] else b.db.skills)[str(row[1])]
  pick.add_item("%03d   %s"%[row[1],spell.name.get_slice("\\u[",0)])
 choose_skill(selected)

func choose_skill(index):
 pick.select(index)
 build(groups[menus[actors.selected]][index])
 root.title="东方年代记 · 技能审阅   /   "+menus[actors.selected]+"   "+pick.text
 scrub.max_value=length
 playing=true
 toggle.text="暂停"
 show_time()

func step_skill(direction):
 var k=pick.selected+direction
 if k<0:
  var group=posmod(actors.selected-1,menus.size())
  choose_actor(group,groups[menus[group]].size()-1)
 elif k>=pick.item_count:choose_actor(posmod(actors.selected+1,menus.size()))
 else:choose_skill(k)

func pause_play():
 playing=not playing
 toggle.text="暂停" if playing else "播放"

func frame(dir):
 if playing:pause_play()
 jump(clampf(wall+dir*.025,0.,length))

func controls():
 var layer=CanvasLayer.new()
 layer.layer=120
 root.add_child(layer)
 panel=ColorRect.new()
 panel.color=Color("101929")
 layer.add_child(panel)
 panel.position=Vector2(0,720)
 panel.size=Vector2(1280,106)
 actors=widget(OptionButton,14,9,226)
 pick=widget(OptionButton,249,9,388)
 for label in menus:actors.add_item(label)
 for selector in [actors,pick]:
  selector.fit_to_longest_item=false
  selector.get_popup().add_theme_font_override("font",g.hud.font)
  selector.get_popup().max_size=Vector2i(640,450)
 actors.item_selected.connect(choose_actor)
 pick.item_selected.connect(choose_skill)
 widget(Button,648,9,86,"上一招").pressed.connect(step_skill.bind(-1))
 widget(Button,741,9,86,"下一招").pressed.connect(step_skill.bind(1))
 toggle=widget(Button,836,9,80,"暂停")
 toggle.pressed.connect(pause_play)
 widget(Button,924,9,84,"重播").pressed.connect(func():choose_skill(pick.selected))
 speed=widget(OptionButton,1017,9,144)
 for label in ["1 倍 · 新节奏","0.5 倍","0.25 倍","1.5 倍"]:speed.add_item(label)
 audio_btn=widget(Button,1171,9,94,"静音")
 audio_btn.pressed.connect(func():g.muted=not g.muted;audio_btn.text="静音" if g.muted else "有声")
 widget(Button,14,57,81,"前一帧").pressed.connect(frame.bind(-1))
 widget(Button,102,57,81,"后一帧").pressed.connect(frame.bind(1))
 scrub=widget(HSlider,202,57,892)
 scrub.step=.001
 scrub.value_changed.connect(func(v):playing=false;toggle.text="播放";jump(v))
 readout=widget(Label,1110,57,167)
 var y=menus.find_custom(func(label):return label.contains("勇仪"))
 choose_actor(y,groups[menus[y]].find_custom(func(row):return row[1]==348))

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://isolated_preview"+str(OS.get_process_id())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 setup(15,13)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 g.events.scene=""
 template=b.state.duplicate(true)
 inventory()
 audit="--audit" in OS.get_cmdline_user_args()
 root.content_scale_size=Vector2i(1280,826)
 var scale=minf(1.,(DisplayServer.screen_get_usable_rect().size.y-65.)/826.)
 if audit:scale=1.
 root.size=Vector2i(Vector2(1280,826)*maxf(.62,scale))
 if not audit:root.move_to_center()
 controls()
 if audit:
  await audit_all()
  quit()
  return
 while is_instance_valid(g):
  await process_frame
  if not playing:continue
  var dt=minf(.0667,root.get_process_delta_time())*[1.,.5,.25,1.5][speed.selected]
  if wall>=length-.00001:
   wait_left+=dt
   if wait_left>=.44:choose_skill(pick.selected)
   continue
  dt=minf(dt,length-wall)
  b.advance_presentation(dt)
  wall+=dt
  show_time()


var sound_events=[]
var current_frame=0
func record_cue(_id,_index,file,volume,pitch,on):
 if volume>0.:sound_events.append([current_frame,file,volume,pitch])
func audit_all():
 var dir=OS.get_environment("TH_CLIP")
 var queue=OS.get_environment("TH_IDS").split(",",false)
 var link=b.layers
 b.cue_started.connect(record_cue)
 var quick=OS.get_environment("FAST")=="1"
 var smoke=OS.get_environment("FAST")=="2"
 for key in queue:
  var n=int(key)
  var found=false
  for group in menus.size():
   var idx=groups[menus[group]].find_custom(func(row):return row[1]==n)
   if idx<0:continue
   build(groups[menus[group]][idx])
   found=true
   break
  if not found:
   print("NOT FOUND ",key)
   continue
  var f=b.tracks[0].light
  if n in [58,63,70,76]:print("STATURE ",b.state.team.map(func(u):return [u.id,b.party_rect(b.state.team.find(u)).size.y,b.body_height(u),b.body_foot(u)]))
  var folder=dir.path_join(key)
  DirAccess.make_dir_recursive_absolute(folder)
  sound_events=[]
  var frames=ceili(length*30.-.0001)
  var info={"n":n,"label":f.actor.name,"frames":frames,"duration":length,"beats":f.beats,"offset":f.start/40.,"contacts":f.contacts}
  print("BEGIN ",n," ",frames," ",f.start," ",f.beats[0]," ",f.beats[-1]," ",f.victims.size())
  assert(wall==0. and b.elapsed==0.)
  g.muted=false
  for i in frames:
   current_frame=i
   if smoke and i%15!=0 and i<frames-1:continue
   if quick and i%9!=0 and i<frames-1:continue
   b.advance_presentation(i/30.-wall)
   wall=i/30.

   show_time()
   if quick:print("TRACE ",n," ",i," ",b.elapsed," ",b.ring.warning_left," ",g.mode," ",b.tracks.size()," ",f.id," ",f.end)
   await RenderingServer.frame_post_draw
   if smoke:continue
   var shot=root.get_texture().get_image().get_region(Rect2i(0,0,1280,720))
   if shot.save_jpg(folder.path_join("%04d.jpg"%i),.945)!=OK:
    quit(3)
    return
  g.muted=true
  if n in [39,311] and not smoke and not quick:
   assert(sound_events.size()==8)
   for j in 8:
    var cue=sound_events[j]
    var file="fx_rising_kick.wav" if j==0 else ("fx_a攻击-剑法-重-002.wav" if j==7 else "fx_a攻击-刀-重-002.wav")
    assert(cue[1]==file and is_equal_approx(cue[3],100.))
    assert(absf(cue[0]/30.+(.1 if j==0 else 0.)-f.beats[j])<.034)
  if not smoke and not quick:
   if n in [72,99]:
    assert(sound_events.size()==f.beats.size())
    for j in f.beats.size():
     var clip="fx_a攻击-刀-中-004.wav" if n==99 else ("fx_a攻击-剑法-重-002.wav" if j in [1,5,8] else "fx_a攻击-剑法-中-005.wav")
     assert(sound_events[j][1]==clip and absf(sound_events[j][0]/30.-f.beats[j])<.034)
   if n in link.CHARGES:
    assert(sound_events[0][1] in [link.POWER,link.FOCUS,link.ACCUMULATE])
   if n in link.GUNS:assert(sound_events.any(func(row):return row[1] in [link.SHOT,link.RIFLE]))
   if n==84:
    assert(sound_events.size()==2 and sound_events[1][1]==link.BEAM)
    assert(absf(sound_events[1][0]/30.-(f.beats[0]-.32))<.034)
  info["final"]=link.secs
  info["audio"]=sound_events
  info["used"]=link.used.keys()
  var file=FileAccess.open(folder.path_join("meta.json"),FileAccess.WRITE)
  file.store_string(JSON.stringify(info))
  file.close()
  print("DONE ",n," ",sound_events.size()," ",info.used)
