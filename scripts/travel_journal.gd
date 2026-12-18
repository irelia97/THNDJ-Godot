extends RefCounted
# Shared by the story hand-off and the archive. Coordinates use the HUD's 1280x720 canvas.
const INK=Color("203960")
const REPORT=Color("84345f")
const GOLD=Color("f6d99a")
const SPINE=391
const LEFT=484
const WIDTH=678
const STEP=40
const TOP=157
var h

func polygon(points,colors):
 h.draw_polygon(PackedVector2Array(points),PackedColorArray(colors))

func edge(points,color,width):
 var path=PackedVector2Array(points)
 path.append(path[0])
 h.draw_polyline(path,color,width,true)

func binding(y):
 var center=Vector2(SPINE,y)
 for r in [36,32,29,24]:
  var color={36:"11213e",32:"c7eafa",29:"395774",24:"087ab0"}[r]
  h.jewel(SPINE,y,r,Color(color))
 var corners=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
 for i in 4:
  polygon([center,corners[i]*23+center,corners[(i+1)%4]*23+center],
   [Color("45edfc"),Color(["caffff","06b9df","2373c9","73ffff"][i]),Color("167fbb")])
 h.skin.star(SPINE-6,y-8,5,Color.WHITE)

func leaf():
 var page=[Vector2(465,99),Vector2(1208,99),Vector2(1208,621),Vector2(465,621),Vector2(SPINE,494),Vector2(SPINE,226)]
 for shift in [10,5]:
  var shadow=[]
  for p in page:shadow.append(p+Vector2(shift,shift))
  polygon(shadow,[Color("38698b") if shift==10 else Color("8ac1d2")])
  edge(shadow,Color("162849"),2)
 polygon(page,[Color("ecf8cd"),Color("e0f6ee"),Color("cedbf8"),Color("ffefc7"),Color("d8f6ff"),Color("b8f3ef")])
 edge(page,Color("38658a"),9)
 edge(page,Color("baf7fe"),3)
 for i in 12:
  var y=TOP+STEP*i+10
  var x=SPINE+2+maxf(0.,absf(y-360.)-134.)*.585
  h.draw_line(Vector2(x,y),Vector2(1206,y),Color("4e9fa580"),2,true)
  h.draw_line(Vector2(x,y+2),Vector2(1206,y+2),Color("ffffffa0"),1,true)
 h.draw_line(Vector2(464,106),Vector2(464,614),Color("bf647b50"),1.5,true)
 for y in [121,598]:
  h.skin.star(1183,y,7,Color("5889ac"))

func tab(name,y,on,done):
 var x=55+absf(y-360.)*.21
 var w=SPINE-x
 var r=34 if on else 28
 var shape=[Vector2(x,y-r+9),Vector2(x+32,y-r),Vector2(487,y-r),Vector2(487,y+r),Vector2(x+32,y+r),Vector2(x,y+r-9)]
 var a=Color("7bf0f3") if on else Color("b7e3f8")
 var b=Color("2ea4ce") if on else Color("effaff")
 if on:h.skin.glow(x+40,y,91,Color("00edff"))
 polygon(shape,[a,b,a,b,a,b])
 edge(shape,Color("33577c"),6)
 edge(shape,GOLD if on else Color("8fcbf3"),2)
 if on:
  h.jewel(x+16,y,7,Color("173852"))
  h.jewel(x+16,y,4,GOLD)
 var font=h.g.combat.ring.bold_font(h) if on else h.font
 var size=22
 var length=font.get_string_size(name,0,-1,size).x
 while length>w-44 and size>15:
  size-=1
  length=font.get_string_size(name,0,-1,size).x
 var start=x+30
 var color=Color("525e69") if done else Color("103551") if on else INK
 h.draw_string(font,Vector2(start,y+8),name,0,-1,size,color)
 if done:h.draw_line(Vector2(start-3,y),Vector2(start+length+3,y),color,2,true)

func write_lines(text,row,color):
 var line=""
 for ch in text:
  if ch=="\n" or h.font.get_string_size(line+ch,0,-1,21).x>WIDTH:
   h.txt(LEFT,TOP+STEP*row,line,21,color)
   row+=1
   line=""
  if ch!="\n":line+=ch
 if line!="":h.txt(LEFT,TOP+STEP*row,line,21,color)
 return row+1

func subtitle(text,row,color):
 h.draw_string(h.g.combat.ring.bold_font(h),Vector2(LEFT,TOP+STEP*row),text,0,WIDTH,22,color)

func draw(menu,intro):
 h=menu.h
 var g=menu.g
 var keys=g.combat.state.get("tasks",[]).filter(func(key):return g.first_tasks.has(str(key)))
 if not intro:keys.push_front("")
 var index=clampi(g.sel if intro else g.sys.index,0,maxi(0,keys.size()-1))
 var first=clampi(index-3,0,maxi(0,keys.size()-7))
 h.box(0,0,1280,720,Color("08142bfa"))
 h.skin.glow(352,352,491,Color("166193"))
 h.skin.drift(10,0,1260,720,67)
 h.skin.moon(100,53,24)
 h.txt(148,68,"旅行手札",36,h.PAPER,h.serif)
 var location=menu.travel_area(g.map_id)
 h.draw_string(h.font,Vector2(510,62),location,2,692,20,GOLD)
 for j in mini(7,keys.size()):
  var i=first+j
  var key=keys[i]
  var name=g.texts.chapter(g.route[g.stage]) if key=="" else g.sys.task_entry(key)[0]
  tab(name,360+(j-(mini(7,keys.size())-1)*.5)*74,i==index,key!="" and g.sys.task_done(key))
 leaf()
 binding(284)
 binding(436)
 if keys.is_empty():subtitle("暂无任务",0,INK)
 elif keys[index]=="":
  var details=menu.travel_details()
  subtitle("当前行程",0,INK)
  var row=write_lines(details[0],1,INK)+1
  for pair in details[1]:
   subtitle(g.texts.text("journal/"+pair[0]),row,REPORT)
   menu.fit(pair[1],LEFT+164,TOP+STEP*row,501,20,INK)
   row+=1
 else:
  var entry=g.sys.task_entry(keys[index])
  var row=0
  var color=INK
  for raw in entry[1].split("\n"):
   var line=raw.strip_edges()
   if line=="":continue
   if line in ["任务目标：","任务报告："]:
    row=maxi(6,row+1)
    color=REPORT
   if line.ends_with("："):
    subtitle(line,row,color)
    row+=1
   else:row=write_lines(line,row,color)
 h.rule(76,652,1126)
 h.skin.star(68,652,5,GOLD)
 h.skin.star(1210,652,5,GOLD)
 h.txt(81,692,"↑ ↓  选择条目        ESC  返回",18,h.DIM)
 if not keys.is_empty():h.draw_string(h.font,Vector2(932,692),"%02d   /   %02d"%[index+1,keys.size()],2,270,19,GOLD)
