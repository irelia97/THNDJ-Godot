extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://quantity_probe_"+str(Time.get_ticks_usec())
 root.add_child(g)
 root.mode=Window.MODE_WINDOWED
 g.set_process(false)
 g.muted=true
 b=g.combat
 g.title.hide()
 setup(3,4)
 g.mode="field"
 g.open_section(1)
 g.field_menu.focus=g.field_menu.CONTENT
 var name=b.stats(0).weapon
 var old=g.kit.count(name)
 g.player_key(KEY_ENTER)
 g.player_key(KEY_ENTER)
 assert(g.kit.picking and g.kit.choices(0,0)[0].name=="")
 await photo("gear-remove")
 g.player_key(KEY_ENTER)
 assert(b.stats(0).weapon_id==0 and b.stats(0).atk==0 and g.kit.count(name)==old+1)
 g.mode="field"
 assert(g.save_game())
 g.restore()
 assert(b.stats(0).weapon_id==0 and g.kit.count(name)==old+1)
 assert(g.kit.swap(0,0,g.kit.product(name)) and g.kit.count(name)==old)
 var s=b.state
 s.gold=10000
 g.town.seller="6"
 g.town.cursor=0
 g.kit.reset()
 g.mode="shop"
 var cap=g.kit.limit(g.kit.wares()[0])
 assert(cap>1)
 g.kit.pointer(g.kit.arrow_rect(g.kit.SHOP_PICKER,0).get_center())
 assert(g.kit.amount==cap)
 await photo("quantity-buy")
 g.kit.pointer(g.kit.arrow_rect(g.kit.SHOP_PICKER,1).get_center())
 assert(g.kit.amount==1)
 s.recipes=range(11)
 g.open_section(4)
 g.field_menu.focus=g.field_menu.CONTENT
 var recipe=g.sys.db.recipes[g.sys.craft_ids()[0]]
 for need in recipe.needs:s.loot[need[0]]=need[1]*5
 s.loot[recipe.name]=1
 var actor=g.sys.actor
 for key in [KEY_C,KEY_Q,KEY_R]:
  g.player_key(key)
  assert(g.sys.actor==actor and s.loot[recipe.name]==1)
 g.kit.pointer(g.kit.arrow_rect(g.kit.CRAFT_PICKER,0).get_center())
 assert(g.sys.quantity==5)
 await photo("quantity-craft")
 g.player_key(KEY_RIGHT)
 assert(g.sys.quantity==1)
 g.player_key(KEY_LEFT)
 assert(g.sys.quantity==5)
 var crafted=0
 for n in g.sys.db.recipes.size():
  var r=g.sys.db.recipes[n]
  if g.sys.recipe_kind(r)==0:continue
  var item=g.kit.product(r.name)
  var data=g.kit.equipment_data(item)
  assert(not data.is_empty(),r.name)
  var stats=g.kit.equipment_stats(data)
  var effects=g.kit.equipment_effects(data)
  var offset=30*(ceili(stats.size()/4.)+int(effects!=""))
  assert(287+offset+53*((r.needs.size()-1)/2)+46<511,r.name)
  if item.kind!=1:continue
  g.sys.learn_recipe(n)
  for need in r.needs:s.loot[need[0]]=int(need[1])
  g.sys.craft(n,1,true)
  var who=0 if item.id<30 else 1
  assert(g.kit.eligible(who,0,item) and not g.kit.eligible(1-who,0,item),r.name)
  if item.id==6:assert(data.agi_plus==15 and data.str_plus==60)
  if item.id==33:assert("灵属性" in effects and "忽视躲闪" in effects)
  g.kit.reset()
  g.kit.recipient=who
  g.kit.bag_index=g.kit.stock().find_custom(func(entry):return entry.name==r.name)
  assert(g.kit.bag_index>=0)
  g.kit.bag_input(KEY_ENTER,0,true)
  assert(g.mode=="panel" and g.kit.picking)
  g.kit.panel_input(KEY_ENTER,0,true)
  assert(b.stats(who).weapon_id==item.id and b.stats(who).atk==130,r.name)
  crafted+=1
 assert(crafted==6)
 assert("免疫麻痹" in g.kit.equipment_effects(g.kit.product("明镜止水").gear))
 g.mode="field"
 assert(g.save_game())
 g.restore()
 assert(b.stats(0).weapon_id==6 and b.stats(1).weapon_id==35)
 s=b.state
 var shield=g.kit.product("鲁米拉斯盾")
 s.loot[shield.name]=1
 assert(g.kit.swap(0,4,shield))
 var u=g.kit.actor(0)
 var defense=u.pdef
 var old_team=s.team
 s.team=[u]
 u.erase("gear_events")
 b.restore_data()
 assert(u.gear_events==[86])
 s.team=old_team
 var gear_events=preload("res://scripts/gear_events.gd")
 s.round_no=1
 gear_events.after_action(b,u)
 assert(u.effects.get("13")==7 and u.pdef==roundi(defense*1.25))
 b.ai.remove_state(u,"13")
 for turn in [1,2,7]:
  s.round_no=turn
  gear_events.after_action(b,u)
  assert(not u.effects.has("13"))
 s.round_no=8
 gear_events.after_action(b,u)
 assert(u.effects.get("13")==7)
 assert(g.kit.swap(0,4,g.kit.product("")))
 assert("仅" not in gear_events.hint(80))
 var mokou=g.kit.actor(0)
 mokou.id=3
 mokou.gear_events=[80]
 s.round_no=1
 gear_events.after_action(b,mokou)
 assert(mokou.effects.has("28") and mokou.effects.has("221"))
 for armor_id in gear_events.PERIODIC:
  var spec=gear_events.PERIODIC[armor_id]
  var actor_unit=g.kit.actor(0)
  actor_unit.gear_events=[armor_id]
  actor_unit.id={80:5,85:8,120:7}.get(armor_id,3)
  actor_unit.hp-=10
  actor_unit.sp-=10
  if armor_id==84:actor_unit.effects["173"]=3
  s.maxat=1000
  s.round_no=spec[2]
  gear_events.after_action(b,actor_unit)
  assert(actor_unit.gear_triggered[str(armor_id)]==1)
  match armor_id:
   80:assert(actor_unit.effects.has("28") and actor_unit.effects.has("221"))
   84:assert(actor_unit.effects["173"]==8)
   85:assert(actor_unit.at==500)
   99:assert(actor_unit.effects.has(str(28+s.variables["150"])))
   103:assert(actor_unit.hp==actor_unit.maxhp and actor_unit.sp==actor_unit.maxsp)
   120:assert(actor_unit.effects.has("15") and actor_unit.effects.has("54"))
   121:assert(actor_unit.at==1000)
   _:assert(actor_unit.effects.has({86:"13",92:"29",100:"17",119:"120",123:"12",138:"29"}[armor_id]))
 print("Equipment triggers OK ",gear_events.PERIODIC.size())
 for id in range(1,11):
  s.ch2_party=[id]
  s.gear[0]=0
  var gear=g.kit.gear(0,0)
  var count=g.kit.count(gear)
  assert(g.kit.swap(0,0,g.kit.product("")),str(id))
  assert(g.kit.gear(0,0)=="" and g.kit.count(gear)==count+1)
  assert(g.kit.swap(0,0,g.kit.product(gear)),str([id,gear]))
  assert(g.kit.count(gear)==count and g.kit.gear(0,0)==gear)
 setup(0,0)
 assert(g.kit.swap(0,0,g.kit.product("")))
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 assert(b.state.team[0].weapon_id==0)
 b.sequence(b.state.team[0],[b.state.foes[0]],null,true)
 print("Quantity and weapons OK")
 quit()
