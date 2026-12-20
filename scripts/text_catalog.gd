extends RefCounted
var root="user://packs/"
var locale="zh_CN"
var strings={}
var menu_art=JSON.parse_string(FileAccess.get_file_as_string("res://config/menu_art.json"))
var goods={}
var placeholders=RegEx.new()
func _init():
 commands.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/chapter_line_ids.json")))
 placeholders.compile("[{][a-zA-Z_0-9]+[}]")
 var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/save_catalog.json"))
 for key in catalog:
  var label=catalog[key]
  goods[label]="" if goods.has(label) else key
func slots(value):
 var keys=placeholders.search_all(value).map(func(m):return m.get_string())
 keys.sort()
 return keys
func message(id,values={}):
 var pattern=text(id,"["+id+"]")
 return pattern.format(values) if not values.is_empty() else pattern
func unit(a):
 return text(("hero/" if a.actor else "enemy/")+str(int(a.id)),a.name)
func skill(id,label):
 return text("skill/%d/name"%int(id),label)
func item(label):
 var key=goods.get(label,"")
 return text("goods/"+key+"/name",label) if key!="" else label
func product(row,field="name"):
 var kind=["Items","Weapons","Armors"][int(row.get("kind",0))]
 return text("goods/%s/%d/%s"%[kind,int(row.id),field],row.get(field,""))
func menu(group,i):
 var id="menu/%s/%d"%[group,i]
 return text(id,menu_art.get(id,""))
func replaced(group,i):
 return menu(group,i)!=menu_art.get("menu/%s/%d"%[group,i],"")

var lookups={}
var commands=JSON.parse_string(FileAccess.get_file_as_string("res://assets/line_ids.json"))

func files(folder):
 var names=[]
 if DirAccess.dir_exists_absolute(folder):
  for file in DirAccess.get_files_at(folder):
   if file.ends_with(".json"):names.append(file)
 names.sort()
 return names

func languages():
 var list=["zh_CN"]
 for base in ["res://text/",root]:
  if not DirAccess.dir_exists_absolute(base):continue
  for language in DirAccess.get_directories_at(base):
   if language in list or not language.is_valid_filename() or language in ["hd","settings"]:continue
   var path=base+language+"/"
   if FileAccess.file_exists(path+"lines.json") or not files(path+("text/" if base==root else "")).is_empty():
    list.append(language)
 return list

func merge_file(path):
 if not FileAccess.file_exists(path):return
 var json=JSON.new()
 if json.parse(FileAccess.get_file_as_string(path).trim_prefix("\ufeff"))!=OK or not json.data is Dictionary:return
 for id in json.data:
  var v=json.data[id]
  if not v is String or v.strip_edges().is_empty():continue
  if strings.has(id) and (id.begins_with("ui/") or id.begins_with("log/") or id.begins_with("shop/")) and slots(v)!=slots(strings[id]):continue
  strings[id]=v
  if id.begins_with("recipe/") and id.ends_with("/name"):
   strings["goods/Items/"+id.get_slice("/",1)+"/name"]=v
  if id.begins_with("goods/Items/") and id.ends_with("/name"):
   strings["recipe/"+id.get_slice("/",2)+"/name"]=v
func select(language):
 locale=language if language in languages() else "zh_CN"
 strings.clear()
 lookups.clear()
 for lang in (["zh_CN"] if locale=="zh_CN" else ["zh_CN",locale]):
  var dir="res://text/"+lang+"/"
  for file in files(dir):merge_file(dir+file)
 var folder=root+locale+"/"
 merge_file(folder+"lines.json")
 for file in files(folder+"text/"):merge_file(folder+"text/"+file)
func text(id,original=""):
 var line=strings.get(id,original)
 if locale=="zh_CN" and ("HP" in line or "SP" in line):
  return line.replace("HP","体力").replace("SP","灵力") if "PSP" not in line else line
 return line
func ui(id,values={}):
 var value=text("ui/"+id,"["+id+"]")
 return value.format(values) if not values.is_empty() else value
func chapter(r):
 return text("chapter/"+r[5],r[1])
func location(id,original):
 return text("map/"+str(int(id)),original)
func book_id(event,index):
 var ids=commands.get(event,[])
 return "story/"+event+"/"+str(int(ids[index])) if index>=0 and index<ids.size() else ""
func line_id(event,seq,index):
 if index<0 or index>=seq.size():return ""
 # A revisit may use a different instruction stream for the same original event.
 var cache_key=event+"/"+str(seq.size())
 if not lookups.has(cache_key):
  var keys=[]
  var n=0
  for row in seq:
   var key=""
   if row[0] is String and row[0]=="say":
    key=book_id(event,n)
    n+=1
   elif row[0] is String and row[0]=="pick":key="story/"+event+"/"+str(int(row[2]))
   keys.append(key)
  lookups[cache_key]=keys
 return lookups[cache_key][index] if index<lookups[cache_key].size() else ""

func label(canvas,font,value,box,size,ink,outline=Color.TRANSPARENT):
 while size>10 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>box.size.x:size-=1
 var at=box.position+Vector2(0,(box.size.y+font.get_ascent(size)-font.get_descent(size))*.5)
 if outline.a>0:canvas.draw_string_outline(font,at,value,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,size,3,outline)
 canvas.draw_string(font,at,value,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,size,ink)
