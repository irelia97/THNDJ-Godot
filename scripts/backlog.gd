extends RefCounted

var visible=false
var teaching=false
var scroll=0
var rows=[]
const PAGE=13
const LIMIT=300

func trim(state):
 if state.has("dialogue_log") and state.dialogue_log.size()>LIMIT:
  state.dialogue_log=state.dialogue_log.slice(-LIMIT)

func append(g,entry):
 var state=g.combat.state
 if not state.has("dialogue_log"):state.dialogue_log=[]
 state.dialogue_log.append(entry)
 if state.dialogue_log.size()>LIMIT:state.dialogue_log.pop_front()

func choice(g,items,index,key):
 append(g,["选项",key,"",items.duplicate(),index])

func story(g):
 var r=g.item[1]
 if r[1].strip_edges()=="":return
 var key=g.texts.line_id(g.route[g.stage][5],g.seq,g.ix-1)
 var text=g.dialogue.color_code.sub(r[1],"",true)
 append(g,[r[0],key,text.replace("\\","").trim_suffix("t")])

func battle_line(g,row):
 if row[2].strip_edges()!="":
  append(g,[row[1],"battle/"+g.events.scene+"/"+str(g.events.line),row[2].replace("\\","")])

func record(g,key,text):
 var speaker=""
 if g.mode=="intro":speaker="独白"
 elif g.mode=="talk":speaker=g.item[1][0]
 elif g.mode=="read" and g.source!="book":speaker=g.reading[g.line_no][0]
 elif g.mode in ["battle","win","lost"] and g.events.scene!="":
  speaker=g.events.db.dialogue[g.events.scene][g.events.line][1]
 else:return
 append(g,[speaker,key,text])

func open(g,lesson=false):
 g.controls.clear()
 visible=true
 teaching=lesson
 scroll=0
 rows.clear()
 if not lesson:
  var font=g.hud.font
  var count=0
  var history=g.combat.state.get("dialogue_log",[]).duplicate()
  if g.mode=="pick":
   history.append(["选项",g.texts.line_id(g.route[g.stage][5],g.seq,g.ix-1),"",g.item[1],-1])
  elif g.mode in ["battle","win","lost"] and g.events.scene!="":
   var current=g.events.db.dialogue[g.events.scene][g.events.line]
   if current[0]=="pick":history.append(["选项","battle/"+g.events.scene+"/"+str(g.events.line),"",current[1],-1])
  for entry in history.slice(-LIMIT):
   count+=1
   var number=str(count)
   var name=g.texts.text("speaker/"+entry[0],entry[0]) if entry[0]!="" else ""
   if entry.size()>=5:
    for i in entry[3].size():
     var label=g.texts.text(entry[1]+"/"+str(i),entry[3][i])
     var chosen=i==int(entry[4])
     rows.append(["已选择" if chosen else "选项",str(i+1)+"   "+label,number,chosen])
     number=""
    continue
   var text=g.texts.text(entry[1],entry[2]) if entry[1]!="" else entry[2]
   text=g.dialogue.color_code.sub(text,"",true)
   text=g.dialogue.old_color.sub(text,"",true)
   var line=""
   var width=0.
   for ch in text:
    var advance=font.get_string_size(ch,0,-1,19).x
    if ch=="\n" or width+advance>695:
     rows.append([name,line,number])
     number=""
     name=""
     line=""
     width=0.
     if ch=="\n":continue
    width+=advance
    line+=ch
   rows.append([name,line,number])
 g.hud.queue_redraw()

func input(g,k):
 if not visible:
  if k!=KEY_L or g.cut.active or g.cinema.active:return false
  if g.mode not in ["field","talk","read","pick"] and g.dialogue_scene()=="" and g.events.scene=="":return false
  if g.mode!="field" and not g.actions.waiting():g.dialogue.sync(g)
  open(g)
  return true
 if k in [KEY_L,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_Z]:
  visible=false
  g.controls.clear()
 elif not teaching:
  var step={KEY_UP:1,KEY_W:1,KEY_DOWN:-1,KEY_S:-1,KEY_PAGEUP:PAGE,KEY_PAGEDOWN:-PAGE,KEY_HOME:rows.size(),KEY_END:-rows.size()}.get(k,0)
  scroll=clampi(scroll+step,0,maxi(0,rows.size()-PAGE))
 g.hud.queue_redraw()
 return true

func draw(h,g):
 h.box(0,0,1280,720,Color("090d1d88"))
 if teaching:
  h.skin.frame(240,420,800,208,h.skin.ink,36,true)
  h.skin.ribbon(265,396,198,48,h.skin.red,true)
  h.draw_string(h.font,Vector2(265,428),g.texts.ui("teach_header"),1,198,22,h.PAPER)
  h.moon.body(g.texts.ui("teach_keys"),290,490,700,21,5)
  h.skin.star(988,592,6,h.GOLD)
  return
 g.combat.ring.decor.panel(h,146,59,988,602,true)
 h.skin.moon(210,112,19)
 h.txt(251,121,g.texts.ui("history"),27,h.GOLD,h.serif)
 h.rule(190,144,900)
 var end=rows.size()-scroll
 var first=maxi(0,end-PAGE)
 if rows.is_empty():h.txt(530,360,g.texts.ui("history_empty"),22,h.DIM)
 for i in range(first,end):
  var y=180+(i-first)*34
  if rows[i].size()==4:
   var chosen=rows[i][3]
   h.box(184,y-25,908,33,Color("913d56") if chosen else Color("534838"))
   h.box(184,y-25,4,33,h.GOLD)
   h.moon.fit(rows[i][2],192,y,52,16,h.GOLD)
   h.moon.fit(rows[i][0],247,y,112,18,h.GOLD)
   h.moon.fit(rows[i][1],365,y,710,19,h.PAPER if chosen else h.GOLD)
   continue
  h.moon.fit(rows[i][2],188,y,52,16,h.DIM)
  h.moon.fit(rows[i][0],247,y,113,18,h.GOLD)
  h.txt(365,y,rows[i][1],19,h.PAPER)
 h.rule(190,612,900)
 h.txt(190,640,g.texts.ui("history_page"),16,h.PAPER)
 h.txt(961,640,"%d / %d"%[end,rows.size()],16,h.GOLD)
