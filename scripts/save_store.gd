extends RefCounted
const VERSION=2
const BATTLE_SCHEMA=1
var old_maps=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/save_maps_v1.json"))
var relocated=false
func layout(m):
 return [m.w,m.h,JSON.stringify(m.edges).sha256_text()]
func relocate(m,old,cell):
 if not old is Array or old.size()!=3:return -1
 for i in [0,1]:
  if typeof(old[i]) not in [TYPE_FLOAT,TYPE_INT] or int(old[i])<=0:return -1
 if cell<0 or cell>=old[0]*old[1]:return -1
 if old==layout(m):return int(cell)
 relocated=true
 var x=int(cell)%int(old[0])
 var y=int(cell)/int(old[0])
 var best=-1
 var dist=INF
 for k in m.zone:
  var delta=abs(int(k)%int(m.w)-x)+abs(int(k)/int(m.w)-y)
  if delta<dist or (delta==dist and k<best):
   best=int(k)
   dist=delta
 return best
func migrate_battle(g,s,revision):
 if revision!=BATTLE_SCHEMA or s==null:return false
 if typeof(s.get("troop")) not in [TYPE_INT,TYPE_FLOAT]:return false
 var group=g.combat.db.groups.get(str(int(s.troop)),[])
 if s.team.is_empty() or s.foes.is_empty() or group.size()!=s.foes.size():return false
 if not s.has_all(["who","round_no","bag"]):return false
 if typeof(s.who) not in [TYPE_FLOAT,TYPE_INT] or s.who<0 or s.who>=s.team.size():return false
 for i in group.size():
  if group[i].id!=s.foes[i].id:return false
 for unit in s.team+s.foes:
  if not unit.has_all(["hp","sp","at","effects","agi","name"]):return false
  if not unit.has("limits"):unit.limits=[unit.maxhp,unit.maxsp]
 for key in ["forced","page_marks","abort_page","page_reward"]:
  if not s.has(key):s[key]={"forced":[],"page_marks":{},"abort_page":false,"page_reward":""}[key]
 return true
const KEYS=["stage","cell","mode","cursor","answers","selection","hp","sp","enemy","cap","turn","log","state","map","events","event_id","frame"]
var error=""
var fallback=false
var baseline={}
var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/save_catalog.json"))
var ids={}
func _init():
 for id in catalog:
  var label=catalog[id]
  ids[label]="" if ids.has(label) else id
func item_ids(state):
 var result={}
 for key in ["loot","shops"]:
  for label in state.get(key,{}):
   if ids.get(label,"")!="":result[label]=ids[label]
 for slots in state.get("equip",[]):
  for label in slots.values():
   if ids.get(label,"")!="":result[label]=ids[label]
 return result
func remap_items(state,names):
 var rename={}
 for label in names:
  if not catalog.has(names[label]):return false
  rename[label]=catalog[names[label]]
 for key in ["loot","shops"]:
  if not state.has(key):continue
  var updated={}
  for label in state[key]:
   var target=rename.get(label,label)
   if updated.has(target):return false
   updated[target]=state[key][label]
  state[key]=updated
 for slots in state.get("equip",[]):
  for slot in slots:slots[slot]=rename.get(slots[slot],slots[slot])
 return true
func anchors(rows):
 var result=[]
 for row in rows:result.append(JSON.stringify(row).sha256_text().left(24))
 return result
func encode(g,a):
 var data={}
 for i in KEYS.size():data[KEYS[i]]=a[i]
 data.layout=layout(g.m)
 data.battle_schema=BATTLE_SCHEMA
 data.item_ids=item_ids(a[12])
 data.anchor=anchors(g.seq)[int(a[3])-1] if a[3]>0 and a[3]<=g.seq.size() else ""
 return {"format":"TH813HD","version":VERSION,"game_version":ProjectSettings.get_setting("application/config/version"),"data":data}
func fail(message):
 error=message
 return []
func parse(raw):
 var parser=JSON.new()
 if parser.parse(raw)!=OK:return null
 return parser.data
func decode(g,obj):
 fallback=false
 relocated=false
 error=""
 var a=[]
 var anchor=""
 var legacy=obj is Array
 if legacy:
  if obj.size()<12 or obj.size()>KEYS.size():return fail("旧存档结构不完整")
  a=obj.duplicate(true)
 else:
  if not obj is Dictionary or obj.get("format")!="TH813HD":return fail("无法识别存档")
  if obj.get("version")!=1 and obj.get("version")!=VERSION:return fail("存档版本不支持，请使用对应版本")
  var d=obj.get("data")
  if not d is Dictionary or not d.get("anchor") is String:return fail("存档数据不完整")
  for k in KEYS:
   if not d.has(k):return fail("缺少存档字段 "+k)
   a.append(d[k].duplicate(true) if d[k] is Dictionary or d[k] is Array else d[k])
  anchor=d.anchor
  if not a[12] is Dictionary:return fail("缺少队伍状态")
 for i in [0,1,3,5,6,7,8,9,10,13,16]:
  if i<a.size() and typeof(a[i]) not in [TYPE_INT,TYPE_FLOAT]:return fail("存档数值异常")
 if not a[4] is Dictionary or not a[2] is String or int(a[3])<0:return fail("存档进度异常")
 if a[2] not in ["field","talk","pick","battle","win","lost","bag","checkpoint","systems","shop","gallery","panel","tour","read","end","reveal","task_intro","chapter_card","book","atlas","rewards","chapters","intro"]:return fail("无法识别存档场景")
 if a.size()>12:
  var s=a[12]
  if not s is Dictionary or not s.get("team") is Array or not s.get("foes") is Array or not s.get("loot") is Dictionary:return fail("队伍数据异常")
  for key in ["flags","variables","history","shops","cleared"]:
   if not s.get(key,{}) is Dictionary:return fail("进度数据异常")
  if not s.get("equip",[]) is Array:return fail("装备数据异常")
  for slots in s.get("equip",[]):
   if not slots is Dictionary:return fail("装备栏异常")
  if not legacy:
   var names=obj.data.get("item_ids",{})
   if not names is Dictionary or not remap_items(s,names):return fail("物品编号已变化，已保留原档")
  for u in s.team+s.foes:
   if not u is Dictionary or not u.has_all(["id","maxhp","maxsp"]):return fail("角色数据异常")
  for u in s.team:
   if not g.combat.db.heroes.has(str(int(u.id))):return fail("无法识别存档角色")
 if a.size()>14:
  var e=a[14]
  if not e is Array or e.size()!=8:return fail("事件数据异常")
  if typeof(e[2]) not in [TYPE_INT,TYPE_FLOAT]:return fail("事件行号异常")
  if e[1]!="":
   var lines=g.events.db.dialogue.get(e[1],[])
   if int(e[2])<0 or int(e[2])>=lines.size():return fail("战斗对白已变更")
 var pos=int(a[0])
 var cursor=int(a[3])
 if legacy:
  if baseline.is_empty():baseline=parse(FileAccess.get_file_as_string("res://scripts/save_v0.json"))
  if pos<0 or pos>=baseline.order.size():return fail("旧档章节异常")
  var id=a[15] if a.size()>15 else baseline.order[pos]
  if a.size()<=15:
   while a.size()<15:a.append(null)
   a.append(id)
  var old=baseline.rows.get(id,[])
  if cursor>0:anchor=old[cursor-1] if cursor<=old.size() else ""
  if obj.size()<16 and pos in [7,8,9,23,26,27]:fallback=true
 # Earlier routes targeted the town before the sewer return event was exported.
 if a[15]=="003/34/1" and a[2]=="field" and cursor==0 and a[13]!=null and int(a[13]) in [11,12,15,16] and a[12]!=null and a[12].get("variables",{}).get("25",0)==9:
  a[15]="011/23/1"
 if a[12]!=null:
  var progress=a[12].get("variables",{}).get("25",0)
  if a[15]=="003/28/1" and progress==3 and cursor==0 and a[2]=="field" and not a[12].get("flags",{}).get("29",0):
   a[15]="007/4/1"
  if a[15]=="010/11/1" and progress==5 and cursor==0 and a[2]=="field":
   a[15]="010/11/3"
 var stage=g.route.find_custom(func(r):return r[5]==a[15])
 if stage<0:return fail("本版本缺少存档所在事件")
 a[0]=stage
 var rows=g.route[stage][4]
 if cursor>0:
  var ids=anchors(rows)
  if cursor>ids.size() or ids[cursor-1]!=anchor:
   if ids.count(anchor)==1:a[3]=ids.find(anchor)+1
   else:fallback=true
 elif a[2] in ["talk","pick"]:fallback=true
 if not fallback and a[2] in ["talk","pick"]:
  var row=rows[int(a[3])-1]
  if a[2]=="pick" and (row[0]!="pick" or a[5]<0 or a[5]>=row[1].size()):fallback=true
  if a[2]=="talk" and row[0]!="say":fallback=true
 var map=g.data.maps.get(str(int(a[13]))) if a[13]!=null else g.data.maps[str(int(g.route[stage][0]))]
 var current=not legacy and obj.version==VERSION
 if map==null:fallback=true
 else:
  var key=str(int(a[13] if a[13]!=null else g.route[stage][0]))
  var old=obj.data.get("layout") if current else old_maps.get(key)
  var cell=relocate(map,old,a[1])
  if cell<0:fallback=true
  else:a[1]=cell
 if a[2] in ["battle","win","lost"]:
  if not migrate_battle(g,a[12],obj.data.get("battle_schema") if current else 1):
   return fail("战斗状态与当前版本不兼容，原档已保留")
  if a[14]==null or a[14][0]=="":
   if not a[3] or fallback or rows[int(a[3])-1][0]!="fight" or rows[int(a[3])-1][3]!=a[12].troop:
    return fail("战斗事件已变化，已保留原档")
  else:
   var found=false
   for mob in g.events.db.mobs.get(str(int(a[13])),[]):
    if mob.key==a[14][0] and mob.fight[3]==a[12].troop:found=true
   if not found:return fail("地图敌人已变更，已保留原档")
 if fallback:
  if a[2] in ["battle","win","lost","checkpoint"]:return fail("战斗或自动存档位置已变更，已保留原档")
  a[1]=0
  a[3]=0
  a[13]=null
 return a
func write(g,path,a):
 error=""
 if FileAccess.file_exists(path):
  var raw=FileAccess.get_file_as_string(path)
  var old=parse(raw)
  if decode(g,old).is_empty():
   error+="，未覆盖"
   return false
  if old is Array or old.version!=VERSION:
   var backup=path+".v%d-"%int(0 if old is Array else old.version)+raw.sha256_text().left(16)+".bak"
   if not FileAccess.file_exists(backup):
    if DirAccess.copy_absolute(path,backup)!=OK:return false
   if FileAccess.get_sha256(path)!=FileAccess.get_sha256(backup):return false
 var tmp=path+".tmp"
 var f=FileAccess.open(tmp,FileAccess.WRITE)
 if not f:return false
 var text=JSON.stringify(encode(g,a))
 f.store_string(text)
 f.close()
 if FileAccess.get_file_as_string(tmp)!=text:return false
 return DirAccess.rename_absolute(tmp,path)==OK
