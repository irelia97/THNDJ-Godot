extends RefCounted
# Layout always uses the complete text, so revealing it never changes line breaks.
var step:float
var fade:float
var atlas=ImageTexture.create_from_image(Image.load_from_file("res://dialogue_font/zhenkai.png"))
var atlas_factor=1
func enable_hd():
 var path="res://hd_ch1/zhenkai.png"
 if not FileAccess.file_exists(path):return
 var image=Image.load_from_file(path)
 if image and image.get_size()==Vector2i(4096,4096):
  atlas=ImageTexture.create_from_image(image)
  atlas_factor=2
var glyphs=JSON.parse_string(FileAccess.get_file_as_string("res://dialogue_font/glyphs.json"))
var token=""
var elapsed=0.
var full=false
var body=""
var times=[]
var styles=JSON.parse_string(FileAccess.get_file_as_string("res://assets/line_colors.json"))
var inks={}
var color_code=RegEx.create_from_string(r"\\[cC]\[([0-7])\]")
var stray_slash=RegEx.create_from_string(r"\\(?![cC]\[[0-7]\])")
var old_color=RegEx.create_from_string(r"[cC]\[[0-7]\]")
func format_line(key,text,palette):
 inks.clear()
 var row=styles.get(key)
 var marks=[]
 if row!=null and row[0]==text:marks=row[1]
 else:
  var removed=0
  for hit in color_code.search_all(text):
   marks.append([hit.get_start()-removed,int(hit.get_string(1))])
   removed+=hit.get_string().length()
  text=color_code.sub(text,"",true)
 for i in marks.size():
  var code=int(marks[i][1])
  if code==0 or code>=palette.size():continue
  var end=int(marks[i+1][0]) if i+1<marks.size() else text.length()
  for j in range(int(marks[i][0]),end):inks[j]=Color(palette[code])
 return text
var raw_text=""
func sync(g):
 var id=""
 var text=""
 var key=""
 var points=[]
 match g.mode:
  "talk","read":
   var r=g.reading[g.line_no] if g.mode=="read" else g.item[1]
   id=str([g.mode,g.stage,g.ix,g.line_no,g.bed_branch])
   if g.mode=="talk":key=g.texts.line_id(g.route[g.stage][5],g.seq,g.ix-1)
   elif g.source=="book" and g.back=="field":key=g.kit.review_key(g.reading_event,g.line_no)
   else:key=g.texts.book_id(g.reading_event,g.line_no)
   id+=key
   text=stray_slash.sub(r[1],"",true).trim_suffix("t")
  "battle","win","lost":
   if g.events.scene!="":
    var row=g.events.db.dialogue[g.events.scene][g.events.line]
    if row[0]=="line":
     id=str([g.events.scene,g.events.line])
     key="battle/"+g.events.scene+"/"+str(g.events.line)
     text=stray_slash.sub(row[2],"",true)
  "bag":
   var f=g.combat.state.get("book_flow",{})
   if f.has("prompt"):
    id="book"+str(f.prompt.at)
    key="book/"+str(int(f.prompt.at))
    text="".join(f.prompt.lines.slice(1))
  "chapter_card":
   if not g.chapter.verse.is_empty():
    id="voice"+g.chapter.flow.key+"/"+str(g.chapter.flow.voice)
    text=g.chapter.verse
    points=g.chapter.cue.points
  "intro":
   var intro=g.intro
   if intro.page>=0:
    id="voice"+str(intro.page)
    key="intro/"+str(intro.page)
    text=intro.script_data[1][intro.page]
    points=intro.cue.points
 if key!="":text=g.texts.text(key,text)
 if g.mode=="read" and g.town.service=="seated" and g.town.table_line==27:
  text="品尝了全部料理，学会了 %d 份新配方！"%g.sys.meal_learned if g.sys.meal_learned else "品尝了全部料理，恢复了体力与灵力。"
 if token!=id or raw_text!=text:
  if g.mode=="talk":g.kit.remember(g.route[g.stage][5],key)
  elif g.mode=="read" and g.source=="field":g.kit.remember(g.reading_event,key)
  raw_text=text
  text=format_line(key,text,g.media.visual.hud_theme.line_palette)
  g.content.speak(key if g.mode!="read" else "")
  token=id
  body=text
  if not text.is_empty():g.backlog.record(g,key,text)
  elapsed=0.
  full=false
  times=[]
  for i in text.length():
   times.append(i*step if points.is_empty() else points[mini(points.size()-1,int(i*points.size()/float(text.length())))]/float(g.intro.script_data[2].fps))
 if not points.is_empty():elapsed=g.chapter.verse_time if g.mode=="chapter_card" else g.intro.timer
func tick(g,dt):
 sync(g)
 if not token.begins_with("voice"):elapsed+=dt
func pending():
 return not full and not times.is_empty() and elapsed<times.back()+fade
func reveal(g):
 sync(g)
 if not pending():return false
 full=true
 return true
func opacity(i):
 if full or i>=times.size():return 1.
 return smoothstep(0.,fade,elapsed-times[i])
func width(c,size):
 return glyphs[c][6]*size/84. if glyphs.has(c) else float(size)
func draw(canvas,s,x,y,w,size,color,fade=true,center=false):
 var lines=[[]]
 var lengths=[0.]
 for i in s.length():
  var c=s[i]
  var dx=width(c,size)
  if c=="\n" or (lengths[-1]+dx>w and not lines[-1].is_empty()):
   lines.append([])
   lengths.append(0.)
  if c=="\n":continue
  lines[-1].append(i)
  lengths[-1]+=dx
 var scale=size/84.
 for n in lines.size():
  var pen=x+((w-lengths[n])*.5 if center else 0.)
  for i in lines[n]:
   var c=s[i]
   var base=inks.get(i,color) if fade and s==body else color
   var ink=Color(base,base.a*(opacity(i) if fade else 1.))
   if ink.a>0:
    if glyphs.has(c):
     var a=glyphs[c]
     if a[2]>0:
      var pos=Vector2(pen+a[4]*scale,y+(a[5]-78)*scale).round()
      var dim=Vector2(a[2],a[3])
      canvas.draw_texture_rect_region(atlas,Rect2(pos,dim*3.*scale),Rect2(Vector2(a[0],a[1])*atlas_factor,dim*atlas_factor),ink)
    else:canvas.draw_string(canvas.font,Vector2(pen,y),c,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ink)
   pen+=width(c,size)
  y+=roundi(size*1.36)
