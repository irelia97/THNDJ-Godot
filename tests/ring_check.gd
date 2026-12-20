extends SceneTree
var g
var b
func _initialize():
 run.call_deferred()

func setup(stage,progress):
 b.reset()
 g.town.init_state()
 b.state.variables={"25":progress,"41":0}
 b.state.flags["3"]=1
 g.enter(stage)
 g.update_mask()
 g.until=0

var original="--original-art" in OS.get_cmdline_user_args()
func photo(label):
 if DisplayServer.get_name()=="headless":return
 if original:label="base-"+label
 for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
  root.content_scale_size=Vector2i(800,600) if label=="scroll" else Vector2i(1280,720)
  root.size=size
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  print(label," ",im.get_size())
  assert(im.get_size()==(Vector2i(size.y*4/3,size.y) if label=="scroll" else size))
  assert(im.save_png("res://verification/reports/"+label+"-"+str(size.y)+".png")==OK)
func settle_ui():
 b.elapsed=100.
 b.ring.tick(100.)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://hd_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 assert(b.hit_label([0,0,123.0,0,123],false,false)=="123")
 assert(b.hit_label([0,0,"MISS",99,99],false,false)=="MISS")
 assert(b.hit_label([0,0,-80.0,99.0,89.0],true,false)=="+10")
 assert(b.hit_label([0,0,-80.0,99.0,99.0],true,true)=="+80")
 print("Integer battle labels OK")
 g.muted=true

 g.set_process(false)
 g.set_process_unhandled_input(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.title.hide()
 setup(15,12)
 for id in b.members():b.set_level(id,6)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.sel=0
 assert(g.kit.pointer(Vector2.ZERO) and b.ring.selected==0)
 assert(b.grid_step(1,KEY_DOWN,1,8)==5 and b.grid_step(5,KEY_UP,-1,8)==1)
 b.ring.tick(12.)
 assert(b.ring.steps.is_empty())
 print("Selection before ",b.ring.selected)
 for group in b.db.groups.values():
  for foe in group:
   if foe.img in b.poses.CH2 or foe.img in ["b小蛇.png","b蝎子.png","bS娘.png"]:
    assert(g.artwork(foe.img).get_image().get_used_rect().has_area(),foe.img)
   else:assert(b.ring.cfg.enemy_faces.has(foe.img) or b.ring.cfg.monster_crops.has(foe.img),foe.img)
 await photo("p1-battle")

 var original_item=g.item
 g.item=g.item.duplicate(true)
 g.item[4]="b剑道馆.jpg"
 await photo("ring-dojo")
 if not original:
  for bg in b.ring.cfg.backgrounds:
   if b.ring.cfg.backgrounds[bg].stage=="dojo":continue
   g.item[4]=bg
   await photo("ink-"+b.ring.cfg.backgrounds[bg].path.get_file().get_basename())
  g.item[4]="b剑道馆.jpg"
 g.item=original_item
 var current=b.state.who
 for i in b.state.team.size():
  b.state.who=i
  await photo("ring-actor"+str(i))
 b.state.who=current
 var saved=b.state.team[0].effects
 b.state.team[0].effects={"10":3,"3":2,"17":4,"9":2,"12":1}
 var top=b.ring.node(0)
 for idx in [1,2,3,4,0,4,0,1]:
  b.ring.selected=idx
  b.ring.tick(.09)
  assert(b.ring.node(idx).distance_to(top)>1.)
  b.ring.tick(.2)
  assert(b.ring.node(idx).distance_to(top)<.01)
 var foe=b.state.foes[b.state.target]
 var stored=foe.effects
 foe.effects={"5":2,"8":2,"13":4,"18":3,"22":1}
 await photo("ring-effects")
 foe.effects=stored
 b.ring.selected=0
 b.ring.tick(.3)
 b.state.team[0].effects=saved
 print("Selection after ",b.ring.selected)
 g.player_key(KEY_V)
 assert(b.ring.tab=="status")
 var before=b.ring.inspected
 g.player_key(KEY_DOWN)
 assert(b.ring.inspected==before)
 g.player_key(KEY_TAB)
 assert(b.ring.inspected!=before)
 await photo("ring-status")
 var slot_before=b.ring.inspected
 var sample_actor=b.state.team[0]
 var kept_effects=sample_actor.effects
 sample_actor.effects={"10":3,"12":6,"17":4,"99":2,"90":3,"3":2,"11":3}
 assert(g.kit.effect_text("12",6)=="魔法增强（6回合）")
 assert(g.kit.effect_text("99",2).ends_with("（2层）"))
 assert(not "回合" in g.kit.effect_text("90",3))
 b.ring.inspected=0
 await photo("ring-buffs")
 b.ring.inspected=1
 await photo("ring-princess")
 b.ring.inspected=0
 g.player_key(KEY_RIGHT)
 assert(b.ring.effect_index==1)
 await photo("ring-more")
 g.player_key(KEY_D)
 assert(b.ring.effect_index==2)
 g.player_key(KEY_S)
 assert(b.ring.effect_index==5)
 g.player_key(KEY_W)
 assert(b.ring.effect_index==2)
 g.player_key(KEY_A)
 assert(b.ring.effect_index==1)
 b.ring.effect_index=0
 sample_actor.effects=kept_effects
 b.ring.inspected=b.state.team.size()
 await photo("ring-enemy-sheet")
 b.ring.inspected=slot_before
 g.player_key(KEY_V)
 g.player_key(KEY_DOWN)
 g.player_key(KEY_ENTER)
 assert(b.ring.tab=="spell")
 b.ring.tick(.3)
 await photo("ring-spells")
 var saved_who=b.state.who
 var saved_sel=g.sel
 var learned=b.state.team[0].skills
 b.state.who=0
 b.state.team[0].skills=[1,2,3,4,5]
 g.sel=1
 for id in b.db.skills.keys():
  var icon=g.kit.rules.skill_icons[id]
  assert(icon!="" and FileAccess.file_exists("res://assets/"+icon))
 assert(g.kit.rules.skill_icons["34"]=="i物理-火.png")
 await photo("ring-mokou-icons")
 b.state.team[0].skills=learned
 b.state.who=saved_who
 g.sel=saved_sel
 assert(g.platform.skill_details==0)
 g.platform.change(g,10,1)
 var check=load("res://scripts/platform_settings.gd").new()
 check.open(g.platform.path)
 assert(check.skill_details==1)
 var old_who=b.state.who
 b.state.who=1
 var princess=b.state.team[1]
 var old_skills=princess.skills
 princess.skills=[17,22,23,25]
 g.sel=1
 var skill=b.db.skills["17"]
 var rows=b.ring.detail_rows(princess,skill)
 print("Details ",rows)
 assert(rows[1][1].contains("400") and rows[1][1].contains("4"))
 assert(rows.has(["附加状态","黑暗"]) and rows.has(["攻击属性","月"]))
 var dex=princess.dex
 princess.dex=139
 assert(b.ring.detail_rows(princess,skill).has(["命中值（基 / 总）","83 / 86"]))
 await photo("ring-detail")
 princess.dex=dex
 for j in 12:b.record_spell(princess,skill,[100+j,0,0,0])
 var record=b.state.spell_history["%d/17"%princess.id]
 assert(record.count==12 and record.recent.size()==10 and record.recent.back()[0]==102)
 b.state.erase("spell_history")
 princess.skills=old_skills
 b.state.who=old_who
 g.platform.change(g,10,1)
 DirAccess.remove_absolute(g.platform.path)
 g.player_key(KEY_ESCAPE)
 b.gain(b.db.items[0].name,5,1)
 g.player_key(KEY_I)
 assert(b.pouch and b.ring.tab=="bag")
 b.ring.tick(.3)
 await photo("ring-bag")
 var team=b.state.team
 var marks=b.ring.layout([[0.,false,true],[.5,false,true],[1.,false,true]],304.,661.)
 assert(marks[0].x==304. and marks[1].x>marks[0].x and marks[2].x==965.)
 g.player_key(KEY_ENTER)
 assert(b.ring.tab=="recipient")
 var who=b.recipient
 g.player_key(KEY_DOWN)
 assert(b.recipient==(who+1)%team.size())
 await photo("ring-target")
 g.player_key(KEY_ESCAPE)
 assert(b.ring.tab=="bag" and b.pouch)
 g.player_key(KEY_ESCAPE)
 assert(not b.pouch)
 b.ring.steps.clear()
 var unit=b.state.team[1]
 unit.casting={"rate":10}
 unit.rt=10
 unit.rtp=100
 b.advance_clock(b.state.team,4)
 assert(not b.ring.steps.is_empty())
 var step=b.ring.steps.front()
 b.ring.tick(step[2]*.5)
 var enemy_idx=b.state.team.size()
 assert(is_equal_approx(b.ring.progress(enemy_idx),float(step[0][enemy_idx][0]+step[1][enemy_idx][0])*.5))
 b.events=[[0,.0,1234,1000,2234,7]]
 b.elapsed=.18
 await photo("ring-cast")
 settle_ui()
 unit.erase("casting")
 b.events.clear()
 g.player_key(KEY_DOWN)
 assert(b.ring.selected==4)
 g.player_key(KEY_DOWN)
 assert(b.ring.selected==1)
 g.player_key(KEY_UP)
 assert(b.ring.selected==4)
 g.player_key(KEY_ENTER)
 assert(g.mode=="battle")
 g.player_key(KEY_ESCAPE)
 setup(7,6)
 await photo("ink-field")
 var encounter=g.events.field[0]
 g.cell=encounter[0]
 g.key(KEY_ENTER)
 assert(g.mode=="battle" and g.events.can_escape())
 settle_ui()
 b.ring.click(b.ring.node(4))
 assert(g.mode=="battle" and b.ring.tab=="escape")
 var escape_turn=g.turn
 await photo("escape-dialog")
 b.ring.click(b.ring.node(4))
 g.player_key(KEY_I)
 assert(b.ring.tab=="escape" and not b.pouch)
 g.player_key(KEY_RIGHT)
 assert(b.ring.escape_choice==1)
 g.player_key(KEY_ENTER)
 assert(b.ring.tab=="wheel" and b.ring.selected==4)
 g.player_key(KEY_ENTER)
 g.player_key(KEY_ESCAPE)
 assert(b.ring.tab=="wheel")
 g.player_key(KEY_ENTER)
 g.kit.pointer(b.ring.escape_button(1).get_center())
 assert(b.ring.tab=="wheel" and g.turn==escape_turn and not b.escaping)
 g.player_key(KEY_ENTER)
 assert(b.ring.escape_choice==0)
 g.kit.pointer(b.ring.escape_button(0).get_center())
 settle_ui()
 b.sync_escape()
 assert(g.mode=="field")
 print("Escape OK")
 g.player_key(KEY_ESCAPE)
 assert(g.mode=="pause")
 var saved_time=g.clock
 g._process(.5)
 assert(g.clock==saved_time)
 await photo("field-pause")
 for index in [3,4]:
  g.field_menu.cursor=index
  g.player_key(KEY_ENTER)
  assert(g.field_menu.page in ["options","about"])
  await photo("field-"+g.field_menu.page)
  g.player_key(KEY_ESCAPE)
 g.player_key(KEY_ESCAPE)
 assert(g.mode=="field")
 var saved_cell=g.cell
 for index in [2,1]:
  g.player_key(KEY_ESCAPE)
  g.field_menu.cursor=index
  g.player_key(KEY_ENTER)
  assert(g.mode=="files" and g.slots.writing==(index==2))
  g.player_key(KEY_ENTER)
  assert(g.mode=="field" and FileAccess.file_exists(g.SAVE))
  if index==2:g.cell+=1
 assert(g.cell==saved_cell)
 DirAccess.remove_absolute(g.SAVE)
 var bone="看似无用的魔兽骨头"
 b.state.loot[bone]=1
 g.player_key(KEY_C)
 assert(not g.kit.can_target(g.kit.product(bone)))
 g.player_key(KEY_A)
 assert(g.field_menu.tab(g)==4)
 g.player_key(KEY_D)
 assert(g.mode=="panel")
 g.player_key(KEY_RIGHT)
 g.player_key(KEY_DOWN)
 g.player_key(KEY_A)
 assert(g.kit.category==3)
 g.player_key(KEY_D)
 g.player_key(KEY_S)
 g.player_key(KEY_ENTER)
 assert(not g.kit.bag_target)
 g.player_key(KEY_ESCAPE)
 assert(g.field_menu.focus==g.field_menu.GROUPS)
 g.player_key(KEY_W)
 g.player_key(KEY_LEFT)
 for index in [1,0,2,3,4]:
  assert(g.field_menu.tab(g)==index and g.field_menu.focus==g.field_menu.TABS)
  await photo(["field-tabs","field-profile","field-spells","field-growth","field-make"][index])
  g.player_key(KEY_S)
  if index==1:
   var member=str(b.members()[0])
   var snapshot=b.state.get("vitals",{}).duplicate(true)
   b.state.vitals={member:[200,120,{"10":3,"12":6,"17":4,"3":2}]}
   g.player_key(KEY_DOWN)
   assert(g.kit.profile_effect==3)
   g.player_key(KEY_UP)
   assert(g.kit.profile_effect==0)
   b.state.vitals=snapshot
   g.player_key(KEY_TAB)
   assert(b.sheet==1)
   g.player_key(KEY_TAB)
   assert(b.sheet==0)
   g.player_key(KEY_ENTER)
   await photo("field-gear")
   g.player_key(KEY_ESCAPE)
  g.player_key(KEY_ESCAPE)
  g.player_key(KEY_D if index%2==0 else KEY_RIGHT)
 assert(g.mode=="panel")
 g.player_key(KEY_ESCAPE)
 b.state.loot.erase(bone)
 assert(g.mode=="field")
 g.player_key(KEY_F)
 assert(g.mode=="pause" and g.field_menu.rows(g).size()==6 and g.field_menu.rows(g)[5]=="角色图鉴")
 await photo("field-archive")
 g.player_key(KEY_I)
 assert(g.mode=="pause")
 g.field_menu.cursor=2
 g.player_key(KEY_ENTER)
 assert(g.mode=="systems" and g.sys.tab=="图鉴收集")
 g.player_key(KEY_ESCAPE)
 assert(g.mode=="pause" and g.field_menu.cursor==2)
 g.player_key(KEY_F)
 assert(g.mode=="field")
 for old in [KEY_G,KEY_H,KEY_J,KEY_K,KEY_Y,KEY_U,KEY_I,KEY_O,KEY_P]:
  g.player_key(old)
  assert(g.mode=="field")
 b.state.teach_pending=true
 g._process(.01)
 assert(g.backlog.visible and g.backlog.teaching)
 await photo("field-teach")
 g.player_key(KEY_ENTER)
 g._process(.01)
 assert(not g.backlog.visible)
 g.mode="read"
 g.source="field"
 g.reading=[["妹红","这里是哪里？",""]]
 g.line_no=0
 g.dialogue.sync(g)
 var elapsed=g.dialogue.elapsed
 g.player_key(KEY_L)
 assert(g.backlog.visible and not g.backlog.rows.is_empty())
 g._process(.5)
 assert(g.dialogue.elapsed==elapsed)
 var saved_log=b.state.dialogue_log.duplicate()
 for n in 26:b.state.dialogue_log.append(["辉夜","","这里是哪里？"])
 g.backlog.open(g)
 g.player_key(KEY_PAGEUP)
 assert(g.backlog.scroll==13 and g.backlog.rows[13][2]=="14")
 g.player_key(KEY_PAGEDOWN)
 assert(g.backlog.scroll==0)
 b.state.dialogue_log=saved_log
 g.backlog.open(g)
 await photo("field-log")
 g.player_key(KEY_ESCAPE)
 assert(g.mode=="read" and not g.backlog.visible and g.line_no==0)
 g.mode="field"
 g.player_key(KEY_L)
 assert(g.backlog.visible)
 g.player_key(KEY_L)
 b.set_level(b.members()[0],2)
 assert(g.sys.unspent(0)==5)
 b.state.tp={str(b.members()[0]):1}
 b.state.flags["75"]=1
 assert(g.sys.point_notices().size()>=2)
 await photo("field-points")
 b.state.flags["75"]=0
 b.state.spent[str(b.members()[0])]=5
 assert(g.sys.unspent(0)==0)
 print("Backlog OK")
 g.player_key(KEY_F12)
 assert(g.mode=="title")
 print("Pause and tabs OK")
 if not original:
  setup(2,3)
  g.mode="field"
  g.town.place(2,36,18)
  g._process(.04)
  g.update_mask()
  assert(g.tex("c恢复装置.png").get_image().get_width()==1024)
  assert(g.tex("c恢复装置.png").get_width()==128)
  assert(g.npcs.any(func(npc):return npc[1]=="002/32/1" and npc[2].visible))
  await photo("field-recovery")
 setup(20,17)
 for id in b.members():b.set_level(id,20)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 b.ring.tick(12.)
 await photo("ring-swarm")
 for key in b.db.groups:
  var n=b.db.groups[key].size()
  if n<2:continue
  var spots=b.ring.cfg.formations.get(key,[])
  if spots.is_empty():
   assert(int(key)>=29,key)
   var troop=b.state.troop
   var foes=b.state.foes
   b.state.troop=int(key)
   b.state.foes=b.db.groups[key]
   for i in n:spots.append(b.point(i))
   b.state.troop=troop
   b.state.foes=foes
  assert(spots.size()==n)
  for i in n:
   for j in i:
    assert(abs(spots[i][0]-spots[j][0])>=145 or abs(spots[i][1]-spots[j][1])>=(133 if n>4 else 181))
 setup(20,17)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0].duplicate(true)
 g.item[3]=3
 g.fight()
 b.ring.tick(12.)
 await photo("ring-bees")
 if not original:
  var field_bg=g.item[4]
  g.item[4]="b室江镇.jpg"
  for k in b.state.foes.size():assert(b.point(k).y>=322)
  await photo("ink-town-group")
  g.item[4]=field_bg
 var stable=b.point(2)
 b.state.foes[1].hp=0
 assert(b.point(2)==stable)
 print("Wheel OK")
 if not original:
  setup(0,0)
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
  g.fight()
  g.events.scene=""
  settle_ui()
  for fighter in b.state.team:
   for pose in 5:
    var region=b.trial_region(fighter,pose)
    assert(region.has_area() and Rect2(Vector2.ZERO,b.early_sheet.get_size()).encloses(region))
   assert(b.costume_sheet(fighter)==b.early_sheet)
  var dragon=b.state.foes[0]
  assert(dragon.maxsp==400)
  dragon.sp=100
  await photo("early-party")
  b.ring.tab="status"
  b.ring.inspected=1
  await photo("early-profile")
  b.ring.tab="wheel"
  dragon.sp=0
  dragon.maxsp=0
  await photo("early-no-sp")
  print("Early costumes OK")
  setup(7,6)
  g.item=g.events.field[0][1].fight.duplicate(true)
  g.item[3]=1
  g.item[4]="b室江镇树林.jpg"
  g.fight()
  settle_ui()
  var scene=g.events.scene
  g.events.scene=""
  assert(b.trial_region(b.state.team[0]).has_area() and b.costume_sheet(b.state.team[0])!=b.early_sheet)
  await photo("trial-dragon")
  g.events.scene=scene
  setup(7,6)
  b.set_level(3,2)
  g.item=g.events.field[0][1].fight.duplicate(true)
  g.item[3]=6
  g.item[4]="b室江镇树林.jpg"
  g.fight()
  settle_ui()
  g.events.scene=""
  b.state.who=0
  var hero=b.state.team[0]
  assert(b.foe_height(b.state.foes[0])<b.party_rect(0).size.y)
  await photo("trial-mushroom")
  hero.casting={}
  hero.rt=10
  hero.rtp=20
  b.state.team[1].guard=true
  assert(b.stance(hero,hero.hp)==1 and b.stance(b.state.team[1],300)==2)
  await photo("trial-poses")
  hero.erase("casting")
  b.state.team[1].guard=false
  hero.hp=10
  assert(b.stance(hero,hero.hp)==3)
  await photo("trial-hurt")
  hero.hp=hero.maxhp
  b.state.foes[0].hp=0
  b.state.target=1
  g.player_key(KEY_V)
  g.player_key(KEY_TAB)
  g.player_key(KEY_TAB)
  assert(b.ring.inspected==2 and b.ring.status_units().size()==3 and is_same(b.ring.status_units()[2],b.state.foes[1]))
  await photo("trial-status")
  g.player_key(KEY_TAB)
  assert(b.ring.inspected==0)
  g.player_key(KEY_V)
  var detail=g.platform.skill_details
  g.platform.skill_details=1
  b.ring.tab="spell"
  g.sel=hero.skills.size()+4
  assert(g.sel in b.ring.spell_ids())
  await photo("trial-spark")
  g.platform.skill_details=detail
  b.ring.tab="wheel"
  hero.effects["28"]=2
  b.state.target=1
  b.sequence(hero,[b.state.foes[1]],b.db.skills["2"],true)
  var track=b.tracks.filter(func(t):return t.id=="2")[0]
  assert(track.get("performer")==0)
  b.elapsed=(track.at+40.)/40.
  b.update_fx(g.hud)
  var poses={}
  var parts=b.tracks.filter(func(t):return t.has("original_combo"))
  assert(parts.size()==2)
  for tick in range(track.combo_start,track.end_tick):
   b.elapsed=(tick+.25)/40.
   b.update_fx(g.hud)
   assert(b.pose_playing(0))
   var actors=b.slots.filter(func(s):return s.visible)
   if tick>=track.get("finish_at",track.end_tick):
    var folded=b.drawings.Q.spell(15,b.body_height(hero),false)
    assert(actors.size()==1 and actors[0].texture==folded[0])
    assert((actors[0].position-Vector2(.5-folded[2],-.5)*folded[1]).is_equal_approx(b.body_foot(hero)))
    continue
   var index=0
   for part in parts:
    if tick<part.at or tick>=part.end_tick:continue
    var fx=g.media.battle_fx[part.id]
    for cell in fx.frames[int((tick-part.at)/2)]:
     var actor=actors[index]
     index+=1
     var code=int(cell[0])
     var x=part.pos.x+cell[1]*part.actor_zoom
     if code<38 and int(hero.id)==3:
      var idx=b.poses.CELLS[code]
      assert(actor.texture==b.poses.pose(b.poses.SHEETS[int(idx/8)],8+idx%8))
      assert(actor.region_rect.size==actor.texture.get_size())
     assert(is_equal_approx(actor.position.x,x))
     if code<38:
      assert(actor.texture!=g.artwork(fx.texture))
      poses[code]=[actor.texture,actor.region_rect]
     else:assert(actor.texture==g.artwork(fx.texture))
   assert(actors.size()==index)
  assert(poses.size()==38 and poses.has(33))
  var distinct={}
  for tex in poses.values():distinct[tex]=true
  assert(distinct.size()==38)
  print("Combo sequence OK")
  b.elapsed=(track.at+32.)/40.
  b.update_fx(g.hud)
  await photo("trial-combo")
  b.elapsed=b.next_tick()/40.+1.
  b.update_fx(g.hud)
 setup(7,6)
 g.item=g.events.field[0][1].fight.duplicate(true)
 g.item[3]=3
 g.fight()
 if not b.state.has("actor_xp"):b.state.actor_xp={}
 for i in b.state.team.size():
  var a=b.state.team[i]
  b.state.actor_xp[str(int(a.id))]=b.curve(int(a.id))[int(a.level)+1]-1
 for i in b.state.foes.size():
  b.state.foes[i].hp=0
  b.state.foes[i].drop_chance=100 if i==0 else 0
 b.victory()
 assert(b.state.result_sheet.xp==15 and b.state.result_sheet.gold==60)
 assert(b.state.result_sheet.rows.all(func(row):return row[3]>row[1]))
 b.ring.tick(20.)
 b.elapsed=b.result_start+.34
 await photo("ring-level")
 b.elapsed=b.result_start+2.5
 await photo("ring-result")
 assert(g.texts.ui("result_xp")=="经验值")
 for group in b.db.groups.values():
  for monster in group:
   for drop in monster.drops:
    var icon=g.kit.product(drop[0]).icon
    assert(icon!="" and g.artwork(icon)!=null,drop[0])
 b.state.result_sheet.drops={"看似无用的魔兽骨头":1,"原始黑曜石":2,"五彩石":1,"以太凝霜":1,"宝石铃兰":1,"冰结晶":1}
 await photo("ring-materials")
 print("Results OK")
 for magic in [false,true]:
  setup(7,6)
  g.item=g.events.field[0][1].fight.duplicate(true)
  g.item[3]=3
  g.fight()
  settle_ui()
  var attacker=b.state.team[b.state.who]
  attacker.skills=[2]
  attacker.sp=attacker.maxsp
  attacker.atk=9999
  attacker.dex=9999
  attacker.effects["28"]=2 # Guaranteed hit for this targeting test.
  var foes=b.state.foes
  foes[1].hp=0
  b.state.target=0
  var hp=foes[0].hp
  if magic:
   b.ring.selected=2
   g.player_key(KEY_ENTER)
  g.player_key(KEY_ENTER)
  assert(b.ring.tab=="enemy")
  g.player_key(KEY_D)
  assert(b.state.target==2 and attacker.sp==attacker.maxsp and foes[0].hp==hp)
  g.player_key(KEY_ESCAPE)
  assert(b.state.target==0 and b.ring.tab==("spell" if magic else "wheel"))
  g.player_key(KEY_ENTER)
  g.player_key(KEY_LEFT)
  assert(b.state.target==2)
  if magic:
   b.ring.click(b.point(2)-Vector2(0,25))
  else:
   await photo("ring-enemy-select")
   g.player_key(KEY_ENTER)
  assert(foes[2].hp==0 and foes[0].hp==hp and b.ring.tab=="wheel")
 print("Target confirmation OK")
 setup(7,6)
 g.item=g.events.field[0][1].fight.duplicate(true)
 g.item[3]=6
 g.fight()
 settle_ui()
 b.state.who=0
 for fighter in b.state.foes+b.state.team:fighter.at=0
 for mob in b.state.foes:mob.hp=1
 var caster=b.state.team[0]
 caster.skills=[1]
 caster.effects["28"]=2
 caster.agi=500
 caster.atk=99999
 caster.int=99999
 caster.at=b.state.maxat
 b.state.foes[1].hp=0
 g.sel=1
 g.muted=false
 var old_music=g.fanfare
 g.act()
 assert(g.mode=="win" and b.victory_pending and b.ring.steps.any(func(step):return step[1][0][1]))
 assert(b.stance(caster,caster.hp,0)==1)
 assert(b.result_start>=b.next_tick()/40.)
 var fatal=b.events.filter(func(e):return e[0]==0 and e[3]==0 and e[4]>0)[0]
 assert(0 in b.collapse_queue)
 b.elapsed=fatal[1]-.001
 b.update_fx(g.hud)
 assert(0 in b.collapse_queue and b.shown_hp(0)>0)
 var tokens=b.ring.snapshot()
 var foe_index=b.state.team.size()
 assert(not tokens[foe_index][2])
 for snapshot in [tokens,b.ring.steps[0][1]]:
  assert(b.ring.layout(b.ring.display_row(snapshot),304.,661.).has(foe_index))
 assert(not tokens[foe_index][2])
 b.elapsed=fatal[1]
 b.update_fx(g.hud)
 assert(b.shown_hp(0)==0 and 0 not in b.collapse_queue)
 assert(not b.ring.layout(b.ring.display_row(b.ring.steps[0][1]),304.,661.).has(foe_index))
 assert(b.foe_visible(0)==(b.elapsed<b.next_tick()/40.))
 b.elapsed=b.next_tick()/40.
 b.update_fx(g.hud)
 assert(not 0 in b.collapse_queue and not b.foe_visible(0))
 print("Collapse sync OK")
 b.elapsed=b.result_start-.01
 b.sync_victory()
 assert(g.fanfare==old_music)
 b.elapsed=b.result_start
 b.sync_victory()
 var once=g.fanfare
 b.sync_victory()
 assert(not b.victory_pending and g.fanfare==once)
 if "--test-sound" in OS.get_cmdline_user_args():assert(once!=old_music and once.get_meta("cue")=="victory")
 print("Cast victory OK ",b.result_start)
 setup(15,12)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 assert(b.ring.busy())
 var prior_turn=g.turn
 g.player_key(KEY_ENTER)
 assert(g.turn==prior_turn)
 var cues=[]
 b.cue_started.connect(func(id,frame,file,volume,pitch,playing):cues.append([id,file,playing]))
 g.muted=false
 settle_ui()
 if DisplayServer.get_name()!="headless" or "--test-sound" in OS.get_cmdline_user_args():
  assert(g.effect_players.any(func(c):return is_instance_valid(c) and c.get_meta("cue")=="at_ready"))
 g.sel=0
 b.act()
 assert(b.tracks.size()>=2 and b.tracks[0].get("actor_zoom",0)>1.)
 for tick in range(81):
  b.elapsed=tick/40.
  b.update_fx(g.hud)
  if tick==28:await photo("ring-attack")
 assert(cues.any(func(c):return c[2]))
 print("Attack OK ",cues)
 g.muted=true
 setup(15,12)
 b.gain(b.db.items[0].name,3,1)
 b.state.vitals={"3":[1,1,{}],"4":[1,1,{}]}
 g.player_key(KEY_C)
 g.player_key(KEY_RIGHT)
 g.player_key(KEY_ENTER)
 g.player_key(KEY_DOWN)
 g.kit.bag_index=g.kit.stock().find_custom(func(item):return item.id==1 and item.kind==0)
 g.player_key(KEY_ENTER)
 assert(g.kit.bag_target)
 g.player_key(KEY_DOWN)
 assert(g.kit.recipient==1)
 await photo("field-target")
 g.player_key(KEY_ENTER)
 assert(b.state.vitals["4"][0]>1 and b.state.vitals["3"][0]==1 and b.state.bag[0]==2)
 g.player_key(KEY_ESCAPE)
 b.state.erase("vitals")
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 settle_ui()
 for u in b.state.team:u.hp=1
 for e in b.state.foes:e.at=0.
 g.player_key(KEY_I)
 b.cursor=b.remedies().find_custom(func(pair):return pair[0].id==1)
 g.player_key(KEY_ENTER)
 g.player_key(KEY_DOWN)
 var target=b.recipient
 var user=b.state.who
 assert(target!=user)
 g.player_key(KEY_ENTER)
 assert(b.state.bag[0]==1 and b.state.team[target].hp>1 and b.state.team[user].hp==1)
 print("Item targets OK")
 var spec=g.media.battle_fx["106"]
 var track={"id":"106","pos":Vector2.ZERO,"sound":false,"last":-1}
 var positions=[]
 for sub in 4:
  b.draw_track(g.hud,track,4,0,sub/3.)
  positions.append(b.slots[0].position.x)
 assert(positions[0]>positions[1] and positions[1]>positions[2] and positions[2]>positions[3])
 assert(cues.size()>0)
 settle_ui()
 var runner=b.state.team[0]
 runner.agi=37
 b.state.maxat=7400
 for guard in [false,true]:
  runner.at=0.
  runner.guard=guard
  var seconds=2.5 if guard else 5.
  b.advance_clock([runner],b.delay(runner))
  assert(b.ring.arrival_tick()==int(seconds*40))
  b.ring.tick(seconds*.5)
  assert(is_equal_approx(b.ring.progress(0),.5))
  b.ring.tick(seconds*.5)
  assert(not b.ring.busy())
 print("Subframes OK ",positions)
 g.muted=true
 for win in [true,false]:
  setup(28,20)
  for id in b.members():b.set_level(id,45)
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
  g.fight()
  for a in b.state.team:
   if win:
    a.atk=10000000
    a.raw.atk=a.atk
    a.dex=100000
    a.raw.dex=a.dex
   else:a.hp=1
  if not win:
   for mob in b.state.foes:
    mob.agi=5000
    mob.raw.agi=5000
    mob.dex=100000
    mob.raw.dex=100000
    mob.atk=100000
    mob.raw.atk=100000
  var commands=0
  for n in 40:
   if g.mode!="battle":break
   assert(g.events.scene=="")
   settle_ui()
   b.ring.selected=0 if win else 1
   g.player_key(KEY_ENTER)
   if win and b.ring.tab=="enemy":g.player_key(KEY_ENTER)
   commands+=1
  print("Outcome ",g.mode," ",g.events.outcome," inputs ",commands," remaining ",b.state.foes[0].hp)
  assert(g.events.outcome==("victory" if win else "defeat"))
  if win:assert(commands==1)
  else:assert(b.alive(b.state.team).is_empty())
  print("Quick victory OK" if win else "Quick defeat OK")
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
  channel.stream=null
 g.queue_free()
 await create_timer(.65,true,false,true).timeout
 print("Ring checks OK")
 quit()
