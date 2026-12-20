extends RefCounted

const MIRROR="032/2/1"
const TITLE="034/1/1"
const NORTH="037/34/1"
const CONTEST="045/7/1"
const CAR="037/6/1"
const SUITE="044/1/1"
const TOWN="037/1/1"
const DESERT="036/1/1"
const INTRO="032/11/1"
const DONE="032/11/A"
const DESTINATIONS={"032/1/1":"郊外树林","032/2/1":"荒漠（第二章）","032/2/2":"荒漠","032/12/1":"紫部屋"}
var pending_mirror=""

func ask_mirror(g,key):
 g.stop_repeat()
 g.walk.clear()
 g.town.auto=false
 pending_mirror=key
 g.sel=0
 g.mode="mirror_confirm"
 g.hud.queue_redraw()
 return true

func answer_mirror(g,yes):
 var key=pending_mirror
 pending_mirror=""
 g.stop_repeat()
 g.sel=0
 g.mode="field"
 g.effect("decision_se" if yes else "cancel_se")
 if not yes:return
 if key==MIRROR:
  g.combat.state.flags["3"]=0
  g.read_event(MIRROR)
 else:g.second.start(key,true)
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/interlude.json"))

var detail=JSON.parse_string(FileAccess.get_file_as_string("res://assets/nao_detail.json"))
var rooms=JSON.parse_string(FileAccess.get_file_as_string("res://assets/nao_rooms.json"))

func install_rooms(g):
 g.data.maps.merge(rooms.maps)
 g.passages.maps.merge(rooms.floor)
 g.passages.images.merge(rooms.images)
 g.data.book.merge(rooms.book)
 db.locals37.merge(rooms.book)
 if not g.hd.is_empty():g.hd.merge(rooms.hd)
 for mid in rooms.maps:
  var m=rooms.maps[mid]
  var kinds=detail.rooms[mid].kinds
  var floor_map=rooms.floor[mid]
  for k in kinds.size():
   if int(kinds[k]) in [1,3]:continue
   floor_map.masks[k]=15
   for other in m.edges[k]:m.edges[int(other)].erase(float(k))
   m.edges[k]=[]
  m.zone=m.zone.filter(func(k):return int(kinds[int(k)]) in [1,3])
  g.media.audio.maps[mid]=360
  # Indoor maps explicitly stop 004-Wind04 on entry.
  g.media.audio.map_bgs.erase(mid)
  g.town.db.links[mid]=[]
 for mid in rooms.links:g.town.db.links[mid].append_array(rooms.links[mid])
 g.town.db.vendors.merge(rooms.vendors)
 for mid in rooms.stores:
  for row in rooms.stores[mid]:row.merge(g.kit.product(row.name))

func install(g):
 # Map 036 uses the same three recovery pages as the forest on map 002.
 g.events.db.eyes["36"]=[35,27,"036/32",g.events.db.eyes["2"][3]]
 for n in range(1,4):g.cut.data["036/32/%d"%n]=g.cut.data["002/32/%d"%n]
 db.land.npcs.append([35,27,"c恢复装置.png","036/32/1"])
 db.land.npcs.append([13,37,"c198-Support06.png","036/2/1"])
 g.passages.images["198-Support06"]="c198-Support06.png"
 g.media.audio.maps["32"]=20
 g.media.audio.maps["36"]=360
 g.media.audio.map_bgs["36"]=361
 g.media.audio.tracks["360"]={"file":"ch2-desert.mp3","pitch":.9,"loop":true,"volume_db":-15}
 g.media.audio.tracks["361"]={"file":"ch2-wind.ogg","pitch":1.,"loop":true,"volume_db":-15}
 g.media.audio.tracks["367"]={"file":"27.ogg","pitch":1.2,"loop":true,"volume_db":-15}
 g.media.audio.tracks["368"]={"file":"28.ogg","pitch":1.,"loop":true,"volume_db":-15}
 g.media.audio.effects["ch2_mirror"]={"file":"ch2-mirror.wav","pitch":1.,"loop":false,"volume_db":-5}
 g.data.maps["36"]=db.land
 g.passages.maps["36"]=db.dpages
 g.data.maps["37"]=db.city
 g.passages.maps["37"]=db.tpages
 g.media.audio.maps["37"]=360
 g.media.audio.map_bgs["37"]=361
 g.media.audio.tracks["362"]={"file":"ch2-battle.mp3","pitch":1.,"loop":true,"volume_db":-15}
 for id in range(29,34):
  g.media.audio.battle[str(id)]=362
  g.media.audio.battle_gain[str(id)]=.9
 g.media.audio.battle["34"]=-1
 g.media.audio.battle_bgs["34"]=8
 for table in db.combat:g.combat.db[table].merge(db.combat[table])
 for id in db.combat.fx:
  var fx=db.combat.fx[id]
  g.media.battle_fx[id]={"texture":fx[0],"frames":fx[1],"position":fx[2],"sounds":fx[3],"flashes":db.combat.flashes[id],"hue":db.combat.hues[id],"cell_size":192,"columns":5,"scale":1.,"opacity":1.,"offset":[0,0],"pitch":1.,"volume":1.}
 g.events.db.mobs["36"]=db.mobs
 g.town.db.links["36"]=[[64,0,37,28,44],[63,0,37,28,44],[63,0,37,27,44]]
 g.town.db.links["37"]=[[28,44,36,64,0],[27,44,36,63,0]]
 g.first_tasks["11"]=db.quest11
 # Map045/13's two optional conversations depend on V25 and S54.
 db.locals37["045/13/2"]=[
  ["天子","好好，赶快去吧，我不能再浪费时间和你们多说话了，还要进一步进行勇者宣传呢！","htenshiangry.png"],
  ["辉夜","去镇外找找那个什么究极魔兽吧，或者在镇里先逛逛。","hK2.png"],
  ["辉夜","我倒想看看佩戴了这个粗制滥造的勇者徽章之后会受到怎样的崇拜。","hK2happy2.png"],
  ["妹红","啊哈哈……那个玩意儿看起来还是不要太过期待比较好呢……","hM2baga2.png"]]
 db.locals37["045/13/3"]=[["天子","唔……这次要带什么呢，不知道什么酒会比较合那两个家伙的胃口呢……","htenshiem.png"]]
 for page in ["045/13/2","045/13/3"]:
  g.texts.commands[page]=[3,8,12,16] if page=="045/13/2" else [3]
  for i in db.locals37[page].size():
   g.hud.skin.targets[g.texts.book_id(page,i)]=["13","-2","-2","-1"][i]
 g.data.book.merge(db.locals37)
 g.data.book[MIRROR]=db.mirror
 g.vm.pages[TITLE]=db.title
 g.first_tasks["10"]=db.quest
 g.route.append(db.route)
 g.track.db.append(db.track)
 for id in ["43","44"]:
  g.media.audio.maps[id]=360
  g.data.maps[id]=db.dining if id=="43" else db.room
  g.passages.maps[id]=db.dp if id=="43" else db.rp
 g.town.db.links["37"].append([31,19,43,5,20])
 g.town.db.links["43"]=[[5,20,37,31,20],[6,4,44,4,16],[15,4,44,13,16]]
 g.town.db.links["44"]=[[4,16,43,6,4],[13,16,43,15,4]]
 g.route.append(db.town_route)
 g.track.db.append(db.town_track)
 g.media.audio.tracks["363"]={"file":"ch2-secret.mp3","pitch":1.,"loop":true,"volume_db":-15}
 # Event 2 was made visible at 037/1/1 #40. Loading the field afresh
 # discards that transient pose before the next cutscene.
 db.car_track[2]["2"][5]=255
 g.cinema.db[CAR]=db.car_reveal
 g.route.append(db.car_route)
 g.track.db.append(db.car_track)
 g.route.append(db.suite_route)
 g.track.db.append(db.suite_track)
 g.data.maps["45"]=db.square
 g.passages.maps["45"]=db.sp
 g.passages.images["天子"]="c天子.png"
 db.square.npcs.append([15,7,"c天子.png","045/13/2"])
 g.media.audio.maps["45"]=360
 g.media.audio.map_bgs["45"]=361
 g.media.audio.tracks["364"]={"file":"ch2-contest.mp3","pitch":1.,"loop":true,"volume_db":-15}
 g.media.audio.effects["se_059-Applause01"]={"file":"ch2-cheer.ogg","pitch":1.,"loop":false,"volume_db":-8}
 g.media.audio.effects["me_008-Fanfare02"]={"file":"ch2-fanfare.wav","pitch":1.,"loop":false,"volume_db":-6}
 g.cinema.db[CONTEST]=db.contest_reveal
 g.first_tasks["12"]=db.quest12
 g.town.db.links["45"]=[]
 for x in 3:
  g.town.db.links["37"].append([29+x,0,45,10+x,33])
  g.town.db.links["45"].append([10+x,33,37,29+x,0])
 g.route.append(db.north_route)
 g.track.db.append(db.north_track)
 g.route.append(db.contest_route)
 g.track.db.append(db.contest_track)
 install_rooms(g)
 g.data.maps["32"]=db.scene
 g.passages.maps["32"]=db.pages
 g.passages.images.merge(db.images)
 g.data.book[INTRO]=db.lines
 if not g.hd.is_empty():g.hd.merge(db.hd)
 g.sys.db.recipes.append_array(db.recipes)
 g.town.db.links["29"].append_array([[42,60,30,14,32],[48,12,32,15,33]])
 g.town.db.links["30"].append([14,32,29,42,61])
 g.town.db.links["32"]=[[15,33,29,48,13]]

func unlocked(g):
 return g.stage==34 and g.combat.state.variables.get("25",0)==24

func arrival(g):
 var s=g.combat.state
 if not unlocked(g) or g.map_id!=32 or s.self_switches.get(DONE,0):return false
 s.flags["3"]=0
 g.actions.reset()
 g.actions.command(209,[-1,[[4,[]],[4,[]],[4,[]],[4,[]]],true])
 g.actions.command(210,[])
 g.mode="crossing"
 return true

func finish_motion(g):
 if g.map_id!=32 or g.combat.state.self_switches.get(DONE,0):return false
 g.actions.finish()
 g.actions.reset()
 g.mode="field"
 if g.combat.state.flags.get("3",0)==0 and g.track.cast.has("11"):
  g.track.clear()
  g.combat.state.self_switches[DONE]=1
  g.combat.state.flags["3"]=1
  g.passages.refresh(g)
  return true
 g.read_event(INTRO)
 return true

func dialogue(g):
 if g.mode=="read" and g.line_no<3:
  if g.line_no==2:g.effect("me_011-Item02",1.,1.,true)
  return
 if g.mode!="read" or g.line_no==3:
  for r in db.recipes:g.sys.learn_recipe(g.sys.db.recipes.find(r))
 if g.mode=="read":return
 # 032/11/1 #100–106. Turn, wait five ticks, step north and disappear.
 g.actions.poses["11"]=[15,28,"c八云紫.png",2,0,255,4,false,false]
 g.actions.command(209,[11,[[18,[]],[15,[5]],[4,[]],[15,[5]],[42,[0]]],true])
 g.actions.command(210,[])
 g.mode="crossing"

func start_mirror(g):
 if g.map_id!=32 or not unlocked(g) or not g.combat.state.self_switches.get(DONE,0):return false
 if g.cell!=10+14*g.m.w or int(g.player.get_child(1).frame/4)!=3:return false
 return ask_mirror(g,MIRROR)

func depart(g):
 var s=g.combat.state
 if not s.flags.get("256",0):g.town.change_stock(s,["shop_change",5,0,194,1])
 g.effect("ch2_mirror")
 g.chapter.begin(TITLE)

func desert(g,dest):
 g.enter(g.route.find_custom(func(r):return r[5]==DESERT),true)
 g.town.place(int(dest[0]),dest[1],dest[2],int(dest[3]))
 start_cast(g,db.track)

func start_cast(g,track):
 for id in track[2]:
  var p=g.actions.pose(id)
  g.actions.draw_pose(id,p,g.actions.location(p))
 g.advance()

func travel(g,row):
 if g.map_id==45 or row[2]==45:
  g.town.place(int(row[2]),row[3],row[4],8 if row[2]==45 else 2)
  return
 if g.map_id in [43,44] or row[2]==43:
  var north=row[2]==37 and g.combat.state.variables.get("25",0)==27
  if north:g.enter(g.route.find_custom(func(r):return r[5]==NORTH),true)
  var upward=g.map_id==37 or row[2]==44
  if g.map_id==37 or row[2]==37:g.effect("se_028-Door05",1.,.8)
  g.town.place(int(row[2]),row[3],row[4],8 if upward else 2)
  if north:start_cast(g,db.north_track)
  return
 var first=row[2]==37 and g.combat.state.variables.get("25",0)==25
 if first:g.enter(g.route.find_custom(func(r):return r[5]==TOWN),true)
 g.town.place(int(row[2]),row[3],row[4],8 if row[2]==37 else 2)
 if first:start_cast(g,db.town_track)

func investigate_car(g):
 if g.map_id!=37 or g.combat.state.variables.get("25",0)!=26 or g.cell!=38+21*45:return false
 g.walk=[]
 g.town.auto=false
 g.actions.reset()
 g.enter(g.route.find_custom(func(r):return r[5]==CAR),true)
 start_cast(g,db.car_track)
 return true

func complete_scene(g):
 g.track.clear()
 g.actions.reset()
 g.train.reset(g)
 g.mode="field"
 if g.route[g.stage][5]==NORTH:
  g.enter(g.route.find_custom(func(r):return r[5]==CONTEST),true)
  g.town.place(45,15,17,8)
  start_cast(g,db.contest_track)
  return
 if g.route[g.stage][5]==CAR:
  g.enter(g.route.find_custom(func(r):return r[5]==SUITE),true)
  g.town.place(44,10,12,4)
  start_cast(g,db.suite_track)
  return
 var pos=g.at(g.cell)
 g.town.place(g.map_id,int(pos.x),int(pos.z),4 if g.map_id==44 else 2)
 if g.map_id==45:
  g.notice="任务 12　究极魔兽击倒"
  g.until=g.clock+6
  return
 if g.map_id==44:
  g.notice="返回直江津镇"
  g.until=g.clock+4
  return
 g.notice="任务 10　寻找城镇" if g.map_id==36 else "任务 11　调查小镇"
 g.until=g.clock+6

func counter(g,front):
 if g.map_id==45 and front==28+14*35 and g.second.progress()<38:
  return local_chat(g,"045/18/1")
 if rooms.vendors.has(str(g.map_id)) and front==int(g.town.vendor) and front<g.cell:
  g.town.visit(str(g.map_id))
  return true
 if g.map_id==37 and front==38+20*45:return investigate_car(g)
 if g.map_id!=43:return false
 # The manager stands one tile behind the counter.
 if front==15+18*23 and g.cell==14+18*23:return g.second.interact(front+1,true)
 var s=g.combat.state
 if front==19+18*23 and not s.self_switches.get("043/8/A",0):
  g.event_item(126,120,db.food,1)
  s.self_switches["043/8/A"]=1
  g.passages.refresh(g)
  g.notice=db.food+" ×1"
  g.until=g.clock+2.
  return true
 return false

func local_chat(g,key):
 if not db.locals37.has(key):return false
 if rooms.vendors.has(str(g.map_id)) and key.get_slice("/",1)=="1":
  g.town.visit(str(g.map_id))
  return true
 g.combat.state.flags["3"]=0
 if key=="037/3/1":
  # Scene_Shop_Va(3) is the existing fish inventory, including prior sales.
  g.kit.reset()
  g.town.seller="13"
  g.town.cursor=0
  g.town.message=""
  g.town.shop_at=7
  g.town.service="welcome"
 g.read_event(key)
 return true

func end_chat(g):
 var s=g.combat.state
 s.flags["3"]=1
 if g.reading_event=="048/2/1":g.vm.write_variable(s,24,1)
 if g.reading_event=="037/39/1" and not s.variables.get("56",0):
  g.event_item(126,125,db.poster,1)
  g.vm.write_variable(s,42,s.variables.get("42",0)+1)
  g.vm.write_variable(s,56,1)
  g.passages.refresh(g)
