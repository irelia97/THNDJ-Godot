extends RefCounted
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/town.json"))
var g
var exits=[]
var seller=""
var vendor=-1
var cursor=0
var buyer=0
var auto=false
var next_gate=-1
var message=""
# MOD script 149 shop_change. Use per-store database IDs to avoid name collisions.
func change_stock(s,v):
 var shop=str(int(v[1]))
 var id="%d/%d"%[int(v[2]),int(v[3])]
 if not s.has("goods"):s.goods={}
 if not s.goods.has(shop):s.goods[shop]={}
 var goods=s.goods[shop]
 var delta=int(v[4])
 if not goods.has(id):
  goods[id]=-delta
  return
 goods[id]=mini(int(goods[id])-delta,99+int(s.variables.get("11",0)))
 if goods[id]<=0:goods.erase(id)

func init_state():
 var s=g.combat.state
 if not s.has("flags"):
  s.flags={}
  s.variables={}
  s.history={}
 if not s.has("shops"):
  s.shops={}
  s.equip=[{},{},{}]
  for id in db.stores:
   for r in db.stores[id]:s.shops[r.name]=int(r.stock)
func open_link(origin,row):
 if g.interlude.rooms.maps.has(str(int(origin))) or g.interlude.rooms.maps.has(str(int(row[2]))):
  var n=g.second.progress()
  if int(origin)==45 and row[2]==48:return n>=38 and not g.combat.state.flags.get("186",0)
  if int(origin)==45:return n in [29,30,33,37,38,39]
  return n in [26,29,30,33,37,38,39]
 if g.second.progress() in [38,39] and int(origin) in [36,37,43,44,45]:
  if int(origin)==36:return row[0]==64 or row[3]==27
  return int(row[2]) in [36,37,43,44,45]
 # 020/5/7 is a later scripted cutaway (V25 >= 197), never a field exit.
 if g.second.progress() in [30,33,37] and int(origin) in [36,37,43,44,45]:
  if row[2]==44:return false
  return int(origin)!=36 or row[0]==64 or row[3]==27
 if int(origin)==45 or row[2]==45:return g.combat.state.variables.get("25",0)==29
 if int(origin) in [43,44]:
  var progress=int(g.combat.state.variables.get("25",0))
  if row[2]==44:return progress in [27,29]
  return progress in [26,27,29]
 if int(origin) in [36,37]:
  var progress=int(g.combat.state.variables.get("25",0))
  if int(origin)==37:return progress in [26,29] or (progress==27 and row[2]==43)
  if progress not in [25,26,29]:return false
  return row[0]==64 or row[3]==(28 if progress==25 else 27)
 if int(origin)==29 and row[2]==30 and g.combat.state.variables.get("185",0)==11:return false
 if int(origin) in [29,30,32]:return g.interlude.unlocked(g) or g.second.progress() in [38,39]
 if int(origin)==20 and int(row[2])==28:return false
 if int(origin)!=2 or int(row[2])!=166:return true
 var cell=str(int(row[1]*g.data.maps["2"].w+row[0]))
 for event in g.passages.maps["2"].cells.get(cell,[]):
  var page=g.passages.page(event,g.combat.state)
  if page!=null and page.has("transfer") and page.transfer.slice(0,3)==row.slice(2,5):return true
 return false

func route(start,finish):
 var seen={start:-1}
 var q=[start]
 var j=0
 while j<q.size():
  var id=q[j]
  j+=1
  if id==finish:
   while seen[id]!=start and seen[id]!=-1:id=seen[id]
   return id
  for link in db.links[str(id)]:
   if not open_link(id,link):continue
   var dest=int(link[2])
   if not seen.has(dest):
    seen[dest]=id
    q.append(dest)
 return -1
func prepare():
 init_state()
 service=""
 vendor=-1
 next_gate=-1
 exits=[]
 auto=false
 var id=str(g.map_id)
 var target=32 if g.interlude.unlocked(g) else int(g.route[g.stage][0])
 if g.map_id==36:target=37
 if g.map_id in [37,43,44,45]:
  target=36 if g.combat.state.variables.get("25",0)==29 else 37
 if g.map_id==36 and g.combat.state.variables.get("25",0)==29:target=36
 if g.second.active():
  target=43 if g.second.progress()==33 and g.combat.state.flags.get("53",0) else 45
  if g.second.progress()==29 or (g.second.progress()==33 and target==45):target=36
  if g.second.db.maps.has(id):target=g.map_id
 if g.second.progress()>=38:
  target={30:32,29:32,32:32,36:37,37:45}.get(g.map_id,g.map_id)
 if g.interlude.rooms.maps.has(id):
  target=37 if g.map_id in [38,39,40,41,42,50] else 45
 var dest=route(g.map_id,target)
 for row in db.links[id]:
  if not open_link(id,row):continue
  if id=="15" and row[2]==16 and not g.events.gate_open():continue
  var k=g.nearest(row[0],row[1])
  if g.map_id==37 and row[2]==43:k=31+20*45
  if g.map_id in [37,45] and g.interlude.rooms.maps.has(str(int(row[2]))):
   k=int(row[0]+(row[1]+1)*g.m.w)
  if dest==int(row[2]) and next_gate<0:
   next_gate=exits.size()
   g.goal=k
  exits.append([k,row])
 if g.map_id==37 and g.combat.state.variables.get("25",0)==26:g.goal=38+21*45
 if g.second.active():g.second.prepare()
 if g.map_id in [31,33] and g.second.progress() in [24,39]:g.goal=int(9+17*g.m.w)
 if db.vendors.has(id):
  var v=db.vendors[id]
  vendor=g.nearest(v[0],v[1]+1)
  var spot=int(v[0]+g.m.w*v[1])
  if not g.npcs.any(func(n):return n[0]==spot):g.actor(v[2],spot)
# Stage -> MOD arrival map, x, y, facing row. Page trigger 3 owns
# movement from the landing, even when the event itself is far away.
const ARRIVALS={
 12:[16,9,13,3],14:[19,15,32,3],15:[23,15,18,3],16:[19,15,18,3],
 17:[5,20,8,0],23:[3,63,33,0],24:[24,1,14,2],25:[25,20,48,3],28:[28,15,28,3]
}
func arrival(id):
 var entry=ARRIVALS.get(g.stage)
 if entry==null or entry[0]!=id or g.ix!=0 or g.mode!="field":return false
 auto=false
 g.walk=[]
 g.cell=int(entry[1]+entry[2]*g.m.w)
 g.player.get_child(1).frame=entry[3]*4
 g.train.reset(g)
 g.camera(true)
 g.advance()
 return true

func place(id,x,y,direction=0,keep=null):
 var r=g.route[g.stage]
 g.load_map(id,r[2],r[3])
 # A goal change is not a map transfer. Keep the actual feet and facing,
 # even on event-only tiles excluded from the field navigation mesh.
 g.cell=int(x+y*g.m.w) if keep!=null or direction!=0 else g.nearest(x,y)
 if direction!=0:g.player.get_child(1).frame=(int(direction)/2-1)*4
 if keep!=null:
  var rows=keep.slice(0,g.party.size())
  if rows.size()>0:rows[0][1]=int(g.player.get_child(1).frame/4)
  while not rows.is_empty() and rows.size()<g.party.size():rows.append(rows.back().duplicate())
  g.train.restore(g,rows)
 else:g.train.reset(g)
 g.camera(true)
 if keep!=null or g.restoring_map or g.second.arrival() or arrival(id) or g.interlude.arrival(g):return
 # 022/2/1 autoruns at the transfer destination. Its eight steps happen
 # before the first line, so the speaker must start at the south entrance.
 if id==22 and g.stage==22 and g.ix==0 and g.mode=="field":
  auto=false
  g.walk=[]
  g.player.get_child(1).frame=12
  g.train.trail[0][1]=3
  g.advance()
  return
 if id==16 and g.stage==10 and g.ix==0 and g.mode=="field" and g.combat.state.variables.get("25",0)==8:
  g.player.get_child(1).frame=12
  g.walk=[]
  g.advance()
  return
 if id==19 and g.mode=="field" and g.stage==22:
  var s=g.combat.state
  if s.flags.get("51",0) and s.variables.get("25",0)==10 and not s.self_switches.get("019/5/A",0):
   g.begin_side("019/5/1")
   return
 if g.mode=="field" and ((id==7 and g.stage==41 and g.combat.state.variables.get("25",0)==3) or (id==10 and g.stage==42 and g.combat.state.variables.get("25",0)==5)):
  g.walk=[]
  g.advance()
  return
 if id==3 and g.stage==1 and g.mode=="field" and g.combat.state.variables.get("25",0)==1:
  g.walk=[]
  g.advance()
func through(index,facing=-1):
 var resume=auto
 var row=exits[index][1]
 if not open_link(g.map_id,row):return
 var s=g.combat.state
 if g.map_id==3 and row[2]==4 and s.loot.get(g.events.db.honey,0)>0 and not s.get("self_switches",{}).get("003/7/A",0):
  g.begin_side("003/7/1")
  return
 if g.map_id==15 and row[2]==16:
  if not g.events.gate_open():
   auto=false
   return
  if s.variables.get("25",0)<9:
   s.flags["20"]=1
   s.flags["3"]=0
 if g.map_id==2 and row[2]==3 and g.stage==1 and g.combat.state.variables.get("25",0)==1:
  g.chapter.begin()
  return
 var rooms=g.interlude.rooms.maps.has(str(g.map_id)) or g.interlude.rooms.maps.has(str(int(row[2])))
 if not rooms and g.map_id==30 and g.second.progress()==38:
  g.second.start("030/3/2")
  return
 var hub=g.map_id in [29,30,32] and (g.interlude.unlocked(g) or g.second.progress()==39)
 var desert=g.map_id in [36,37,43,44,45]
 if not (rooms or hub or desert) and g.cut.begin_door(g,row,resume):return
 var change=exit_map.bind(row,rooms,hub,desert,facing)
 if g.cut.map_change(g,int(row[2]),change,resume):return
 change.call()
 if resume and g.stage==43:s.resume_guide=true

func exit_map(row,rooms,hub,desert,facing):
 travel(row,rooms,hub,desert)
 if facing>=0 and g.map_id==row[2] and g.mode=="field":
  g.player.get_child(1).frame=facing*4
  g.train.trail[0][1]=facing

func travel(row,rooms,hub,desert):
 var s=g.combat.state
 if rooms:
  if g.map_id==48 and row[2]==49:
   var branch=int(s.variables.get("24",0))
   if branch in [1,2]:s.flags[str(34+branch)]=1
  if not (g.map_id in [48,49] and int(row[2]) in [48,49]):g.effect("se_028-Door05",1.,.8)
  place(int(row[2]),row[3],row[4],int(row[5]))
  return
 if desert:
  g.interlude.travel(g,row)
  return
 if hub:
  if g.map_id==29 or row[2]==29:g.effect("se_028-Door05",1.,.8)
  place(int(row[2]),row[3],row[4],2 if row[2]==29 else 8)
  return
 place(int(row[2]),row[3],row[4])
func guide():
 if g.map_id in [31,33] and g.second.progress() in [24,39]:
  g.path()
  auto=not g.walk.is_empty() or g.cell==g.goal
  return
 if g.second.active() and g.second.guide():return
 g.path()
 auto=(next_gate>=0 or (g.map_id==37 and g.combat.state.variables.get("25",0)==26)) and (not g.walk.is_empty() or g.cell==g.guide_stop)
 g.face_guide_stop()
func tick():
 if auto and g.walk.is_empty() and (g.cell==g.goal or (g.cell==g.guide_stop and g.guide_enemy<0 and g.at(g.cell).distance_to(g.at(g.goal))==1)) and g.delay<=0:
  if next_gate<0:
   if g.map_id in [31,33] and g.cell==g.goal and g.second.interact(g.cell):return
   if g.second.active() and g.second.tick():return
   auto=false
   g.interlude.investigate_car(g)
   return
  through(next_gate)
  if g.mode=="field":guide()
func interact():
 if vendor>=0 and g.at(vendor).distance_to(g.at(g.cell))<1.6:
  visit(str(g.map_id))
  return true
 for j in exits.size():
  if g.at(exits[j][0]).distance_to(g.at(g.cell))<1.6:
   through(j)
   return true
 return false
var service=""
# MOD event pages. Each number is the line count before the shop command.
const SHOPS={
 "6":["006/1",[3]],"7":["007/1",[1,1]],"8":["008/1",[8,1]],
 "13":["003/13",[6,6,2,2,2,3]],"14":["003/14",[3,3]]
}
var shop_at=0
var shop_end=0
var hat_branch=false
func visit(id):
 g.kit.reset()
 seller=id
 cursor=0
 buyer=0
 message=""
 var s=g.combat.state
 var local=g.interlude.rooms.stores.has(id)
 var prefix="0"+id+"/1" if local else SHOPS[id][0]
 var page=2 if id!="6" and s.self_switches.get(prefix+"/A",0) else 1
 if id=="13":
  var progress=s.variables.get("25",0)
  if progress>=197:page=6
  elif progress>=109:page=5
  elif s.variables.get("58",0)>=5:page=4
  elif progress>=82 and s.flags.get("66",0):page=3
 shop_at=g.interlude.rooms.greeting[id][page-1] if local else SHOPS[id][1][page-1]
 service="welcome"
 g.read_event(prefix+"/"+str(page))

func checkout():
 service="farewell"
 g.mode="read"
 g.line_no=shop_at
 shop_end=g.reading.size()
 hat_branch=g.reading_event=="003/13/3" and g.kit.count("镶嵌龙星的帽子 -s")>0
 if hat_branch:shop_end=20
 if g.line_no>=shop_end:finish_visit()

func finish_visit():
 var s=g.combat.state
 if hat_branch:s.variables["58"]=s.variables.get("58",0)+1
 if g.reading_event=="037/3/1":g.interlude.end_chat(g)
 elif g.interlude.rooms.stores.has(seller):
  s.self_switches["0"+seller+"/1/A"]=1
  g.passages.refresh(g)
 elif seller!="6" and g.reading_event.ends_with("/1"):s.self_switches[SHOPS[seller][0]+"/A"]=1
 service=""
 g.mode="field"

func restaurant():
 var repeat=g.combat.state.tasted or g.combat.state.self_switches.get("010/2/A",0)
 service="menu" if repeat else "first"
 g.read_event("010/2/2" if repeat else "010/2/1")
var dining=preload("res://scripts/dining.gd").new()
var table_line=25
func serve(all,first):
 var key="010/2/1" if first else "010/2/2"
 if not g.cut.paired(g,key,2 if all else 0,seat.bind(all,first)):return false
 return true

func seat(all,first):
 var s=g.combat.state
 if first:g.sys.meal(false)
 g.effect("me_011-Item02")
 s.flags["27"]=1
 place(10,17,12)
 dining.begin(g,17,12,g.party[1])
 g.player.get_child(1).frame=8
 g.mode="field"
 g.read_event("010/2/1" if first else "010/2/2")
 table_line=25 if first else (27 if all else 17)
 g.line_no=26 if all else (14 if first else 6)+int(s.variables["29"])
 service="seated"

func leave_table():
 var s=g.combat.state
 s.flags["27"]=0
 s.self_switches["010/2/A"]=1
 g.mode="field"
 place(10,8,10)
 g.player.get_child(1).frame=0

func service_key(k,ok):
 var s=g.combat.state
 if k==KEY_ESCAPE and service not in ["result","table","seated"]:
  if g.reading_event=="037/3/1":g.interlude.end_chat(g)
  service=""
  g.mode="field"
  return true
 if not ok:return true
 match service:
  "welcome":
   if g.line_no+1<shop_at:g.line_no+=1
   else:
    service="shopping"
    g.mode="shop"
  "farewell":
   g.line_no+=1
   if g.reading_event=="003/13/3" and not hat_branch and g.line_no==3:g.line_no=20
   if g.line_no>=shop_end:finish_visit()
  "menu":
   if g.line_no==0 and g.sys.restaurant_booked():g.line_no=3
   elif g.line_no<3:g.line_no+=1
   else:
    service=""
    g.sys.open("室江餐馆")
  "first":
   if g.line_no<13:g.line_no+=1
   else:
    if serve(false,true):return true
    g.sys.meal(false)
    g.line_no=14+int(s.variables["29"])
    service="result"
  "seated":
   g.line_no=table_line
   service="table"
  "result":
   table_line=25
   s.flags["27"]=1
   place(10,17,12)
   dining.begin(g,17,12,g.party[1])
   g.player.get_child(1).frame=8
   g.line_no=25
   service="table"
  "table":
   if g.line_no<table_line+4:g.line_no+=1
   elif not g.cut.paired(g,g.reading_event,3 if table_line==27 else 1,leave_table):leave_table()
 return true
func goods():
 if seller in ["network","souls"]:
  var stock=g.combat.state.get("goods",{}).get("27" if seller=="souls" else "5",{})
  var rows=[]
  for r in g.kit.rules.goods.values():
   if stock.get("%d/%d"%[r.kind,r.id],0)>0:rows.append(r)
  rows.sort_custom(func(a,b):return a.kind*10000+a.id<b.kind*10000+b.id)
  return rows
 if g.interlude.rooms.stores.has(seller):
  return g.interlude.rooms.stores[seller].filter(func(r):return r.stock!=0 or g.kit.remaining(r)>0)
 return db.stores[seller]
func input(k,step,ok):
 if k==KEY_ESCAPE:
  if g.kit.confirming:
   g.kit.confirming=false
   return
  if service=="network":
   service=""
   seller=""
   g.advance()
   return
  if service=="shopping":
   checkout()
   return
  g.mode="field"
  return
 g.kit.shop_input(k,step,ok)
func panel(h):
 g.kit.shop_draw(h)
