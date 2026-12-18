extends RefCounted
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/lessons.json"))
var actor=0
var cursor=0

var from_menu=false
func open(g,scene,menu=false):
 from_menu=menu
 actor=0
 cursor=0
 g.mode=scene
 g.stop_repeat()

func choices(g):
 var rows=[]
 if g.mode=="assists":
  for i in db.assists.size():
   if g.combat.state.unlocked_assists.get(str(i),false):rows.append(i)
 else:
  for i in g.sys.db.talents.size():
   var t=g.sys.db.talents[i]
   # Only tier one is reachable with the initial three points (script 243).
   if t[2]==1 and db.trees[t[0]]==actor+1:rows.append(i)
 return rows

func input(g,k,step,ok):
 if k==KEY_ESCAPE:
  if from_menu:
   g.mode="systems"
   from_menu=false
  else:g.advance()
  return
 if k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
  actor=posmod(actor+step,g.combat.members().size())
  cursor=0
  return
 var rows=choices(g)
 if rows.is_empty():return
 cursor=posmod(cursor+step,rows.size())
 if not ok:return
 var s=g.combat.state
 var id=str(g.combat.members()[actor])
 var index=rows[cursor]
 if g.mode=="talents":
  var t=g.sys.db.talents[index]
  g.kit.teach(index,actor)
 else:
  if not s.has("assists"):s.assists=[-1,-1,-1,-1]
  var previous=s.assists.find_custom(func(v):return int(v)==index)
  if previous>=0:s.assists[previous]=-1
  if previous!=actor:s.assists[actor]=index

func draw(g,h):
 var s=g.combat.state
 var id=str(g.combat.members()[actor])
 var rows=choices(g)
 var ui=h.moon
 var sub=g.texts.unit(g.combat.stats(actor))
 if g.mode=="talents":sub+="      TP    %d"%s.tp[id]
 ui.title(g.texts.ui(g.mode),sub,ui.label("talent_help" if g.mode=="talents" else "aid_help"),590)
 if rows.is_empty():h.txt(102,190,ui.label("locked"),22,h.DIM)
 for i in rows.size():
  var n=rows[i]
  var label=""
  var desc=""
  if g.mode=="talents":
   var t=g.sys.db.talents[n]
   var rank=s.get("talents",{}).get(id,{}).get(t[1],0)
   label=g.texts.text("talent/%d/type"%n,t[0])+"    "+g.texts.text("talent/%d/name"%n,t[1])+"    %d / %d"%[rank,t[3]]
   desc=g.texts.text("talent/%d/description"%n,t[4])
  else:
   label=g.texts.text("assist/%d/name"%n,db.assists[n].name)
   desc=g.texts.text("assist/%d/desc"%n,db.assists[n].desc)
   var slot=s.get("assists",[]).find_custom(func(v):return int(v)==n)
   if slot>=0 and slot<g.combat.members().size():label+="    "+g.texts.unit(g.combat.stats(slot))
  ui.row(77,150+i*67,478,label,i==cursor,"","",54)
  if i==cursor:
   ui.fit(label,648,178,518,22,h.GOLD)
   h.rule(648,210,510)
   ui.body(desc,648,257,509,20,9)
   h.skin.drift(680,381,422,127,15)
