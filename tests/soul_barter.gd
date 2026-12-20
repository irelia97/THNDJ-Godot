extends "res://tests/chapter_two.gd"

func through_dialogue(target,fast=false):
 for tick in 900:
  if g.mode==target:return
  if g.mode=="talk":
   g.dialogue.sync(g)
   g.key(KEY_X if fast else KEY_ENTER)
  elif g.mode!="crossing":break
  g._process(.2)
 assert(false,str([g.mode,g.ix,target]))

func connect_shop(option):
 walk_to(12,10)
 g.key(KEY_ENTER)
 through_dialogue("pick")
 assert(g.route[g.stage][5]=="030/4/3")
 g.sel=1 if option<0 else 0
 g.key(KEY_ENTER)
 if option<0:
  through_dialogue("field")
  assert(g.combat.state.flags["85"]==1)
  return
 through_dialogue("pick")
 assert(g.save_game())
 g.restore()
 assert(g.mode=="pick" and g.item[1][1]=="←谜之魂体的交换" and g.cinema.pics.has(1))
 g.sel=option
 g.key(KEY_ENTER)
 through_dialogue("shop")
 assert(g.town.seller==("network" if option==0 else "souls"))

func revisit():
 assert(g.map_id==30 and g.second.progress()==38)
 var stock=g.combat.state.goods["27"]
 assert(stock["0/99"]==99 and stock["2/119"]==3 and stock["2/120"]==3)
 var tips=["比那名居天子似乎","一般而言","虽然不太清楚","如果每次冒险","在一些表面上","新的世界的旅行","直江津镇的热气球","谁都有出门的时候"]
 var seen={}
 g.second.meal_rng.seed=105
 for trial in 100:
  var offset=g.combat.state.get("dialogue_log",[]).size()
  connect_shop(-1)
  var lines=g.combat.state.dialogue_log.slice(offset)
  var selected=int(g.combat.state.variables["128"])
  assert(lines.any(func(line):return line[2].begins_with("呃……已经来了么"))==(trial==0))
  for i in tips.size():
   assert(lines.any(func(line):return line[2].begins_with(tips[i]))==(i==selected))
  seen[selected]=true
  if seen.size()==8:break
 assert(seen.size()==8)
 print("All eight computer tips OK ",seen.keys())
 connect_shop(1)
 var gold=g.combat.state.gold
 var rows=g.kit.wares()
 assert(rows.size()==3 and rows[0].price==1 and rows[1].price==3 and rows[2].price==3)
 g.key(KEY_TAB)
 assert(not g.kit.shop_sale)
 var souls=g.kit.funds()
 print("Souls from route ",souls)
 g.combat.gain("谜之魂体",-souls,132)
 g.key(KEY_ENTER)
 assert(not g.kit.confirming and g.town.message=="谜之魂体不足")
 g.combat.gain("谜之魂体",8,132)
 for i in 3:
  var before=g.kit.count(rows[i].name)
  g.town.cursor=i
  if i==0:g.key(KEY_RIGHT)
  g.key(KEY_ENTER)
  assert(g.kit.confirming)
  g.key(KEY_ESCAPE)
  assert(not g.kit.confirming and g.kit.count(rows[i].name)==before)
  g.key(KEY_ENTER)
  g.key(KEY_ENTER)
  assert(g.kit.count(rows[i].name)==before+(2 if i==0 else 1))
 assert(g.kit.funds()==0 and g.combat.state.gold==gold)
 g.key(KEY_ESCAPE)
 through_dialogue("field")
 assert(g.save_game())
 g.restore()
 stock=g.combat.state.goods["27"]
 assert(stock["0/99"]==97 and stock["2/119"]==2 and stock["2/120"]==2)
 print("Barter OK ",stock)
 connect_shop(0)
 g.town.cursor=g.kit.wares().find_custom(func(r):return r.id==197)
 assert(g.town.cursor>=0 and g.kit.wares()[g.town.cursor].price==9000)
 var old=g.kit.count("特别的存储卡 -b")
 var flag=g.combat.state.flags.get("53",0)
 g.combat.state.flags["256"]=flag
 if g.combat.state.gold<9000:g.combat.gain_gold(9000)
 g.key(KEY_ENTER)
 g.key(KEY_ENTER)
 assert(g.kit.count("无限容量移动硬盘")==1)
 g.key(KEY_ESCAPE)
 through_dialogue("field",bool(flag))
 assert(g.combat.state.flags["256"] and g.combat.state.flags["276"] and g.combat.state.flags["3"])
 assert(g.kit.count("无限容量移动硬盘")==0 and g.kit.count("特别的存储卡 -b")==old+1)
 print("Disk exchange OK, previous S256 ",flag)
 super.revisit()
