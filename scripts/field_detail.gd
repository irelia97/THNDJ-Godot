extends RefCounted

# Keyed by the anchor tile of each furnishing in the MOD's Edo interior set.
# Values are sheet, frame, x/y offset from tile origin, width and height.
const ROOM={
 455:["rooms",0,.5,2.,1.36,2.22],454:["rooms",0,.5,2.,1.36,2.22],
 470:["rooms",1,.5,1.25,1.39,1.32],488:["rooms",12,1.,2.,2.,1.91],
 504:["rooms",13,.5,2.,1.18,1.65],507:["rooms",7,.5,2.,1.16,2.1],
 508:["wares",5,.5,2.,1.45,2.],509:["rooms",9,.5,.96,1.23,1.06],
 511:["rooms",5,.5,2.,1.46,2.28],521:["rooms",8,1.,2.,2.26,2.18],
 526:["rooms",6,1.,2.,2.26,2.09],542:["rooms",11,.5,2.,1.66,2.],
 543:["rooms",5,.5,3.,1.48,3.02],552:["rooms",4,1.,3.,2.52,3.12],
 554:["rooms",2,1.,3.,2.3,2.85],556:["rooms",3,1.,3.,2.72,3.11],
 566:["rooms",2,1.,2.,2.26,2.1],576:["wares",1,.5,3.,1.54,2.82],
 577:["wares",0,.5,3.,1.56,2.84],578:["wares",0,.5,3.,1.56,2.84],
 579:["wares",2,.5,3.,1.42,2.86],591:["wares",3,.5,2.,1.2,1.7],
 600:["furnish",12,1.5,2.2,3.46,2.71],605:["rooms",14,.5,2.,1.63,1.91],
 603:["rooms",11,.5,2.,1.52,2.],604:["rooms",11,.5,2.,1.52,2.],
 541:["wares",4,.5,2.,1.95,2.]
}
const STREET={
 3:[[4,44.6,14.16,1.28,1.1],[4,45.7,14.18,1.04,.86],[7,51.,14.1,1.78,2.36],
 [5,64.52,13.89,1.25,1.33],[5,69.96,14.15,1.5,1.6],[0,69.,12.73,1.3,1.58],
 [6,55.,14.1,1.12,1.39],[7,61.9,14.1,1.69,2.36],[1,60.3,12.65,1.1,1.47],
 [7,67.1,23.,1.63,2.3],[0,65.7,21.79,1.17,1.65],
 [1,55.7,21.9,1.16,1.55],[1,44.1,21.9,1.16,1.55],
 ],
 5:[[10,13.1,11.68,1.55,2.1],[10,25.9,11.68,1.55,2.1],
 [14,10.3,10.,3.75,3.78],[14,28.76,8.34,3.24,3.32],
 [6,15.2,10.76,1.17,1.18],[6,23.79,10.76,1.17,1.18],
 [0,14.2,7.07,1.12,1.76],[0,24.8,7.07,1.12,1.76],
 [7,28.4,15.07,1.64,2.06],[5,32.2,15.,1.38,1.63]]
}

var cleaned={}
var props=[]
var map_id=0
var width=0
var cells=[]
var cold=false

func prepare(id,w,rows):
 map_id=id
 width=w
 cells=rows
 cleaned.clear()
 props.clear()
 cold=id in [23,24,25,26,27]
 if cells.is_empty():return
 for k in rows.size():
  var x=k%width
  var y=int(k/width)
  var row=rows[k]
  if id in [2,3,5,24]:outside(x,y,row,k)
  elif id in [11,12,13,14,15,16]:canal(x,y,row,k)
  elif id>=166 and id<=169:mine(x,y,row,k)
  elif id==29:island(x,y,row,k)
  elif id==30:loft(x,y,row,k)
  else:room(x,y,row,k)
 if id in [20,21]:
  put("scrolls",6 if id==20 else 8,5.5,7.,1.45,2.,true)
  put("scrolls",7 if id==20 else 9,14.5,7.,1.45,2.,true)
 if id==3:
  # Join the two north-shore returns from rail to rail.
  for joint in [[52.,4.11],[53.,6.11],[64.,6.11],[65.,9.11]]:
   put("edo",8,joint[0],joint[1],1.17,1.16)
  for segment in [[52,3,5],[64,5,8]]:
   var x=segment[0]+.5
   for y in range(segment[1],segment[2]+1):
    put("edo",9,x,y+1.12,1.18,1.57)
    if y<segment[2]:put("edo",9,x,y+1.62,1.18,1.57)
 for item in STREET.get(id,[]):
  put("edo",item[0],item[1],item[2],item[3],item[4])
 if id==5:put("edo",13,32.17,8.64,6.08,7.28)
 if id==24:put("edo",12,32.17,8.64,6.08,7.28)

const BED_STYLE={4:3,17:5,20:2,21:2,22:5,173:4}
func put(sheet,frame,x,y,w,h,flat=false):
 # The waking pose includes Youmu's cream quilt. Keep it when she stands up.
 var waking_bed=map_id==21 and x==10.5 and y==7.
 if sheet=="rooms" and frame==5 and not waking_bed and (map_id==30 or BED_STYLE.has(map_id)):
  sheet="beds"
  frame=(0 if x<15 else 1) if map_id==30 else BED_STYLE[map_id]
 if sheet=="edo" and frame==9:w=.17
 props.append([sheet,frame,Vector2(x,y),w,h,flat])

func draw(art):
 for obj in props:
  if obj[0]=="sanctuary":
   art.quad("sanctuary",0,obj[2],obj[3],obj[4],.1)
   continue
  if not obj[5] and not (obj[0]=="edo" and obj[1]<4):
   art.quad("shadow",0,obj[2]+Vector2(.04,.02),obj[3]*1.07,minf(.91,obj[4]*.42),.51)
  if obj[0]=="edo" and obj[1]==15:
   art.quad("shadow",0,obj[2]+Vector2(.05,-.37),2.91,1.34,.75)
   art.quad("well",0,obj[2],obj[3],obj[4])
  else:art.quad(obj[0],obj[1],obj[2],obj[3],obj[4],.18 if obj[5] else 1.)

func outside(x,y,row,k):
 if map_id==24 and x>=4 and x<=8 and y>=9 and y<=13:
  cleaned[k]=64
 if map_id==24 and row.any(func(v):return int(v) in [403,404,405,411,412,413,419,420,421,427,428,429]):
  cleaned[k]=64 if x>=4 and x<=8 and y>=9 and y<=13 else (1 if row[0]==384 else 13)
  if 428. in row:put("trees",2,x-.22,y+.69,3.53,4.22)
 if map_id in [5,24] and x>=29 and y<=8 and row[2]>=872:
  cleaned[k]=13 if y<=3 else 1
 for value in row:
  var a=int(value)
  if map_id==24 and a in [407,438,446]:cleaned[k]=13
  if map_id==3 and x in [52,64] and y<=8 and a in [423,431,399,438,446]:continue
  if map_id==3 and x>=70 and y in [21,22] and a in [398,430,431,399,407,422,423]:continue
  if a==406:
   if map_id==3 and y in [4,7] and x>=53:put("edo",8,x+.5,y+2.11,1.14,1.16)
   else:put("edo",8,x+.5,y+2.11,1.14,1.69)
   if map_id==24:cleaned[k]=13
  if a==414 and map_id==24:cleaned[k]=13
  if a in [398,430,431,399,407,422,423]:
   if a in [398,430,431]:put("edo",8,x+.5,y+1.11,1.14,1.16)
   else:put("edo",9,x+.5,y+1.14,1.24,1.36)
   if map_id==24:cleaned[k]=13 if row[0]==288 else 1
  if a==444 and not (map_id==3 and x>=41 and y in [22,31]):put("goods",4,x+.5,y+1.,1.19,1.33)
  if a==445 and y!=31:
   if map_id==3 and Vector2i(x,y) in [Vector2i(9,29),Vector2i(7,30)]:put("goods",3,x+.5,y+1.,1.31,1.29)
   else:put("wares",9,x+.5,y+1.,1.23,1.21)
  if a==454 and map_id!=3:put("goods",3,x+.5,y+1.,1.26,1.22)
  if a==438:put("edo",9,x+.5,y+2.18,1.31,2.22)
  if a==700:put("rooms",15,x+.5,y+2.,1.3,1.84)
  if a==687:put("wares",2,x+.5,y+2.,1.43,2.08)
  if a==436:put("wares",9,x+.5,y+1.,1.23,1.32)
  # Keep the story approach tile beside the western well clear.
  if a==437 and not (map_id==3 and x==9 and y==28):put("goods",3,x+.5,y+1.,1.31,1.29)
  if a==425:put("edo",12,x+.5,y+1.15,3.39,4.17)
  if a==769:put("edo",11,x+.5,y+2.,1.55,2.11)
  # Keep event 003/19 on the pavement in front of the shrine.
  if a==752:put("edo",15,x+1.5,y+1.,2.52,3.75)
  if a==397:put("flora",10,x+.5,y+1.,1.25,1.17)
  if a in [388,389,395,396] and map_id!=24:put("flora",int(a)%4,x+.5,y+1.,.84,.77)

func replace_tile(a):
 if map_id==3 and a in [390,747]:return true
 return map_id in [2,3,5] and a in [388,389,395,396,397,398,399,400,401,402,406,407,408,409,410,414,416,417,418,422,423,424,425,426,430,431,436,437,438,444,445,446,454,687,695,700,708,744,745,746,752,753,754,760,761,762,769,777]

func room(x,y,row,k):
 var a=int(row[0])
 var kind=0
 if a in [400,401,402,405,406,408,409,410,413,414]:kind=20 if a<408 else 21
 elif a in [416,417,418,421,424,425,426,429]:kind=22 if a<424 else 23
 elif a in [384,385,386,392]:kind=24 if a in [384,392] else 25
 elif a==390:kind=26
 elif a==388:kind=27
 elif a in [478,479]:kind=28
 elif a>96 and a<144:kind=29
 if a in [384,385,386,388,390,392] and row[1] in [384.,385.,386.,392.]:kind=24 if row[1] in [384.,392.] else 25
 if not kind:return
 for value in row:
  var v=int(value)
  if ROOM.has(v):
   var rec=ROOM[v]
   # Keep the wall scroll off the armor display.
   if map_id==4 and v==542 and k+width<cells.size() and cells[k+width].has(577.):continue
   if map_id==17 and v==543 and x==14:continue
   # 511 overlays the middle of 543. Draw one complete bed at the head tile.
   if map_id!=17 and v==511 and k>=width and cells[k-width].has(543.):continue
   if map_id==10 and v==600:continue
   elif v in [542,603,604]:
    var design={17:3,19:1 if x<15 else 2,22:{4:5,8:0,10:4}.get(x,0),23:10 if x<15 else 11}.get(map_id,(map_id+x+3*y)%12)
    put("scrolls",design,x+.5,y+2.,1.45,2.,true)
   elif map_id==22 and v==600:
    put("furnish",12,9.5,y+2.2,3.46,2.71)
   elif map_id==22 and v==552:
    put("rooms",2,x+1.,y+3.,2.26,2.55)
   elif map_id==22 and v==526 and x>=11:
    # Three folding screens share the five tiles before the right wall.
    put("rooms",6,11.+(x-10)*5./6.,y+2.,1.72,2.09)
   elif map_id==4 and v==577:
    put("wares",0,x+.5,y+1.07,1.34,2.04,true)
   else:
    put(rec[0],rec[1],x+rec[2],y+rec[3],rec[4],rec[5],v in [454,455,470,509,511,543,542,603,604])
  if v==491 and (x==0 or not cells[k-1].has(491.)):
   var span=1
   while x+span<width and (cells[k+span].has(491.) or cells[k+span].has(492.)):span+=1
   if map_id==10 and x==7 and y==8:put("wares",7,7.48,9.27,2.97,1.83)
   else:put("wares",7,x+span*.5,y+1.61,span+.03,1.86)
  if v==520:put("wares",6,x+.5,y+3.,1.62,3.03)
  if v==582:put("wares",10,x+1.,y+1.,2.1,1.2)
  if v==614:put("rooms",14,x+.5,y+1.1,1.26,1.28,true)
  if v in [452,453]:put("wares",4,x+.5,y+2.,1.97,2.05,true)
  if v in [495,503,524,525,532,533]:return
 cleaned[k]=kind

func canal(x,y,row,k):
 var a=int(row[0])
 var b=int(row[1])
 if b in [460,461,468,469]:return
 if b in [512,513,514,520,521,522]:
  cleaned[k]=32
  return
 if b==471:put("depths",3,x+.5,y+4.,1.54,4.05,true)
 if b==391:put("depths",2,x+.5,y+2.06,1.12,1.24,true)
 if b==399:
  cleaned[k]=60
  return
 if a==439 and not b:
  cleaned[k]=66
  return
 if b==480 or b==483:put("depths",0 if b==480 else 1,x+1.5,y+2.05,2.94,2.29,true)
 if a in [496,499]:put("depths",1 if a==496 else 0,x+1.5,y+2.,3.,2.16,true)
 if a>=496 and a<=509:cleaned[k]=31
 elif a in [424,425,426,427,428,429,432,433,434,435,436,437,438,439,440,441,442]:cleaned[k]=30 if a<432 else 31
 elif a in [448,449,450]:cleaned[k]=5
 elif a in [536,537,538,552,553,554,560,561,562]:cleaned[k]=33
 elif a in [384,385,386,387,393,394,395] and b==0:cleaned[k]=6
 elif a>=400 and a<=423 and not b:cleaned[k]=60
 elif a==441 and not b:cleaned[k]=31
 if b in [471,479,487]:cleaned[k]=30

func mine(x,y,row,k):
 var a=int(row[0])
 var b=int(row[1])
 var top=int(row[2] if row[2] else (row[1] if row[1] else a))
 if map_id==166:
  if x>=18 and x<23 and y>=16 and y<=25:
   if x==18 and y==16:put("depths",12,20.5,26.,5.61,9.75)
   cleaned[k]=34 if y<21 else 1
  elif top in [400,408]:
   cleaned[k]=49 if row[1]>=240 and row[1]<288 else 1
   put("goods",3,x+.5,y+1.,1.27,1.33)
  elif top in [425,426,427,429]:
   cleaned[k]=49 if row[1]>=240 and row[1]<288 else 34
   put("depths",8,x+.5,y+1.04,1.06,1.21)
  elif top in [410,403,411,419]:
   cleaned[k]=1 if a==548 else 34
   put("edo",8 if top==410 else 9,x+.5,y+1.11,1.15,1.33)
  elif top in [420,421]:
   cleaned[k]=34
   put("wares",9,x+.5,y+1.,1.17,1.3)
  elif top in [448,456] and a==384:
   cleaned[k]=34
   if top==456:put("depths",11,x+.5,y+1.,1.22,1.49)
  elif top in [489,490,491,497,498,499,505,506,507,513,514,515] and x<20:
   cleaned[k]=34
   if top==489:put("depths",7,x+1.5,y+4.,3.18,4.01,true)
  elif top in [473,474,475,481,482,483]:
   cleaned[k]=35
   if top==473:put("depths",6,x+1.5,y+2.,2.9,2.36,true)
  elif top in [536,545]:cleaned[k]=40 if top==536 else 41
  elif top in [464,472,480,488,496,504] and a==384:
   cleaned[k]=41 if b==545 else 34
   if top==464:put("depths",7,x+.5,y+6.,1.32,6.04,true)
  elif top>=448 and top<=471:cleaned[k]=35
  elif top==384:cleaned[k]=34
  elif top==548:cleaned[k]=1
  elif top>=192 and top<240:cleaned[k]=4
  elif top>=240 and top<288:cleaned[k]=49
  elif top>=96 and top<192:cleaned[k]=53
  elif top in [538,544,528]:cleaned[k]=54 if top==538 else 55
  return
 if a==500 or a==492 or a==499:
  cleaned[k]=5 if top==500 else 51
 elif a in [493,494,495] or top in [501,502,503,509,510,511]:
  cleaned[k]=34
  if a==493:put("depths",4,x+1.5,y+3.,3.,3.,true)
 elif top in [522,531]:cleaned[k]=40 if top==531 else 41
 elif top in [521,523,537,539]:cleaned[k]={521:56,523:54,537:55,539:57}[top]
 elif top==388 and k+width<cells.size() and 396. in cells[k+width]:
  cleaned[k]=37 if a>=400 else 34
 elif top==396:
  cleaned[k]=34
  put("depths",9,x+.5,y+1.04,1.52,2.24)
 elif top in [386,387,392,393,394,395] and a==384:
  cleaned[k]=34
  var span={386:.76,387:1.12,392:.86,393:.98,394:1.09,395:1.12}[top]
  put("depths",9 if top in [386,387] else 8,x+.5,y+.93,span,span*(1.12 if top in [386,387] else .78))
 elif top in [555,556,557,558,559,563,564,565,566,567,571,572,573,574,575]:
  cleaned[k]=36
  if top==557:put("depths",8,x+1.5,y+3.,3.18,3.1)
  if top==555:put("depths",8,x+.5,y+1.,1.29,1.15)
 elif top in [600,602,603,604,608,610,611,612,616] and a==384:
  cleaned[k]=67 if top in [602,603,604] else 68
 elif top==384:cleaned[k]=34
 elif top>=400 and top<480 and top!=409:cleaned[k]=37
 elif top>=480 and top<=495:cleaned[k]=38
 elif top in [500,508]:cleaned[k]=5
 elif top>=512 and top<545:cleaned[k]=39

# Environment-2: the sixth autotile can be on either upper layer.
# A separate channel preserves the terrain under cascades, bridges and trees.
func island_flow(row):
 for layer in [2,1,0]:
  var t=int(row[layer])
  if t>=288 and t<336:
   var lane=2 if t in [304,322,328] else (3 if t in [312,324,326] else 1)
   if t in [330,322,324]:return lane+(8 if row.has(492.) else 4)
   if t in [326,328,332]:return lane+16
   return lane
 return 0

func island_pixel(k,kind):
 if k==preload("res://scripts/passages.gd").SOUTH_LANDING:return Color8(1,0,0)
 var row=cells[k]
 var base=int(row[0])
 var flow=island_flow(row)
 # Reserve distinct region values for climbable overlays, including
 # ladder sections over the void where there is no cliff underneath.
 for tile in row:
  var rung=[389,397,405].find(int(tile))
  if rung>=0:flow=60+rung
 if base in [445,453,461]:flow=63
 elif base in [446,454,462]:flow=64
 if flow==0 and k+width<cells.size():
  var below=island_flow(cells[k+width])
  if below>=5 and below<=7:flow=below+28
 if row.has(478.) or row.has(486.):kind=65
 elif base>=48 and base<96:kind=63
 elif base in [439,447,445,446] or (base>=448 and base<=490):
  kind=43 if base in [450,480,484] else 44
 elif base>=416 and base<=444:kind=43
 elif base==0 or base==388 or base==863:
  kind=73
  for upper in row.slice(1):
   if upper>=448 and upper<=490:
    base=int(upper)
    kind=44
    break
   if upper>=416 and upper<=444:
    base=int(upper)
    kind=43
    break
 elif base>=638 and base<=702:kind=1
 elif base>=144 and base<192:kind=44 if row.has(482.) else 58
 elif base==384:
  if kind in [0,45,73]:kind=1
 if flow>=5 and flow<=7 or (flow>32 and flow<60):kind=44
 return Color8(kind,flow,clampi(base-384,0,255))

func island(x,y,row,k):
 var a=int(row[0])
 if a==388 or row==[0.,0.,0.]:cleaned[k]=73
 elif a>=448 and a<=495:cleaned[k]=44
 elif a>=416 and a<=447:cleaned[k]=43
 elif a==384:cleaned[k]=1
 var top=int(row[2] if row[2] else (row[1] if row[1] else a))
 if row.has(478.) or row.has(486.):
  cleaned[k]=65
  return
 if island_flow(row):cleaned[k]=45
 if a>=48 and a<96:
  if top in [478,486]:cleaned[k]=65
  else:cleaned[k]=63
  return
 if a>=448 and a<=484 and top in [393,394,402,410,415]:
  cleaned[k]=44
  if top==402 and a in [450,480,484]:put("flora",5,x+.52,y+.96,1.05,1.17)
  return
 if top in [398,399,406,407,415,770,400,401,408,409] and (a in [384,387] or a>=416 and a<448 or a>=638 and a<=702):
  cleaned[k]=1
  if top==415:put("depths",8,x+.5,y+.92,.76,.7)
  if top==400:put("flora",6,x+1.,y+1.81,1.85,1.62)
  if top==770:put("flora",3,x+.5,y+.98,1.,.89)
  return
 if 595. in row and not 592. in row:
  put("depths",14,x+1.5,y+4.92,3.65,4.96,true)
 # Both wide facades have the original threshold (tile 625) four cells east.
 if 560. in row:put("depths",14,x+4.5,y+4.98,6.94,5.05,true)
 if 509. in row:
  put("goods",3,x+.5,y+1.,1.05,1.38)
  cleaned[k]=1
 elif top>=848 and top<=926 and x>=45 and x<=51 and y>=5 and y<=14:
  if top==848:put("sanctuary",0,48.5,14.72,7.3,8.57,true)
  cleaned[k]=42 if y<12 else 1
 elif top in [736,737,738,744,745,746,752,753,754,760,761,762]:
  if top==761:put("trees",posmod(x+y,4),x+.5,y+.97,3.1,4.)
  if a==384:cleaned[k]=1
  elif a==388:cleaned[k]=73
  else:cleaned[k]=1
 elif top>=638 and top<=702:
  if top in [683,665,666,670,678,681,687]:put("trees",posmod(x+y,4),x+.5,y+2.,3.93,4.79)
  cleaned[k]=1
 elif top>=384 and top<=387:cleaned[k]=1
 elif top>=448 and top<=484:cleaned[k]=44
 elif top>=416 and top<=447:cleaned[k]=43
 elif top>=144 and top<288:
  cleaned[k]=58 if a>=144 and a<192 else 1
  if a>=416 and a<448:cleaned[k]=43
  if top>=240 and posmod(x*11+y,3)==0:put("flora",posmod(x+y,4),x+.5,y+.92,.9,.81)
 elif top in [392,748] and a==384:
  cleaned[k]=1
  if top in [392,748]:put("flora",12,x+.5,y+.83,.68,.61)
 elif top>=288 and top<=335:cleaned[k]=45
 elif top>=96 and top<=143:cleaned[k]=5
 elif top>=560 and top<=631:cleaned[k]=1 if a!=388 else 42
 elif top in [537,538,545,546]:
  if top==537:put("market",3,x+1.,y+2.,2.55,1.95)
  cleaned[k]=1
 elif top in [512,514,520,521,522]:
  put("edo",9 if top in [512,514] else 8,x+.5,y+1.,1.18,1.16)
  cleaned[k]=1
 elif top in [394,393]:
  if a==384 or a in [440,441,442]:cleaned[k]=1
  put("flora",int(x+y)%4,x+.5,y+1.,1.05,.98)
 elif top in [773,774,775,781,782,783,789,790,791,797,798,799]:
  if top==773:put("edo",14,x+1.5,y+4.,3.35,4.)
  cleaned[k]=42 if a==388 else 1

# Map 030 uses a separate tileset. Restore the supporting surface first,
# even where a multi-cell prop, a wall cap or a doorway occupies layer two.
const LOFT_ITEMS={
 704:[0,1.5,2.98,3.45,3.15],846:[1,1.,2.12,2.89,2.43],
 843:[2,1.,2.13,2.36,2.35],497:[3,.5,1.05,1.36,1.22],
 591:[4,.5,2.04,1.44,1.93],590:[5,.5,2.04,1.32,1.95],
 564:[6,.5,2.03,1.58,1.93],390:[7,.5,2.03,1.69,2.03],
 754:[8,1.,3.02,2.77,3.05],752:[9,1.,3.02,2.46,3.07],
 475:[10,.5,1.96,1.88,1.87],778:[11,.5,1.39,1.31,1.52],
 792:[13,1.5,3.03,3.47,3.36],777:[14,.5,2.45,1.47,2.24],
 438:[15,1.,2.13,2.19,2.25]}
func loft(x,y,row,k):
 var a=int(row[0])
 var b=int(row[1])
 if a in [690,691,778] or (a==717 and y==18):cleaned[k]=20
 elif a in [698,699,786] or (a==725 and y==19):cleaned[k]=21
 elif a in [672,681]:cleaned[k]=47
 elif a in [707,708,709,715,716,717,723,724,725]:cleaned[k]=48
 if b in [795,796,797,803,804,805,811,812,813]:cleaned[k]=59
 if b==436:put("rooms",6,x+1.,y+2.,2.26,2.14)
 if b==530:put("rooms",2,x+1.,y+2.,2.34,2.14)
 if b==678:put("rooms",0,x+.5,y+2.,1.49,2.24,true)
 if b==776:put("rooms",4,x+.5,y+2.,1.27,2.15)
 if b==743:put("rooms",5,x+.5,y+3.,1.46,3.11)
 if b==728:put("rooms",12,x+1.,y+2.24,2.,2.37)
 if b==463:put("rooms",14,x+.5,y+2.,1.44,1.65)
 if b==418:put("rooms",9,x+.5,y+1.,1.12,1.1)
 var anchor=a if a==778 else b
 if LOFT_ITEMS.has(anchor):
  var rec=LOFT_ITEMS[anchor]
  put("furnish",rec[0],x+rec[1],y+rec[2],rec[3],rec[4],anchor in [778,475])

# Keep the event's frame as the source of the shop category.
var sign_sheet
func attach_sign(sprite,font):
 if sign_sheet==null:
  var src=preload("res://scripts/hd_image.gd").art("res://art/field/edo.png")
  var board=src.get_region(Rect2i(952,4,301,302))
  board.convert(Image.FORMAT_RGBA8)
  board.resize(160,160,Image.INTERPOLATE_LANCZOS)
  var sheet=Image.create(640,640,false,Image.FORMAT_RGBA8)
  for i in 16:sheet.blit_rect(board,Rect2i(0,0,160,160),Vector2i(i%4,int(i/4))*160)
  sheet.generate_mipmaps()
  sign_sheet=ImageTexture.create_from_image(sheet)
  sign_sheet.set_size_override(Vector2i(128,128))
 sprite.texture=sign_sheet
 sprite.pixel_size=.047
 sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var label=Label3D.new()
 label.name="ShopType"
 label.font=font
 label.font_size=64
 label.pixel_size=.0073
 label.outline_size=1
 label.outline_modulate=Color("57260d")
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.position=Vector3(0,-.34,.5)
 sprite.add_child(label)
 sprite.frame_changed.connect(update_shop.bind(sprite,label))
 update_shop(sprite,label)

func update_shop(sprite,label):
 var i=clampi(int(sprite.frame/4),0,3)
 label.text=["酒","武","药","杂"][i]
 label.modulate=[Color("822818"),Color("193449"),Color("19472b"),Color("47213a")][i]

func lamp_map(w,h):
 var light=Image.create(w,h,false,Image.FORMAT_L8)
 for rec in props:
  var lit=(rec[0]=="rooms" and rec[1] in [0,1,7,14]) or (rec[0]=="edo" and rec[1] in [0,1,10]) or (rec[0]=="depths" and rec[1]==13)
  if not lit:continue
  var center=rec[2]-Vector2(0,rec[4]*.49)
  for y in range(maxi(0,int(center.y)-3),mini(h,int(center.y)+4)):
   for x in range(maxi(0,int(center.x)-3),mini(w,int(center.x)+4)):
    var power=exp(-.37*center.distance_squared_to(Vector2(x+.5,y+.5)))
    light.set_pixel(x,y,Color(maxf(power,light.get_pixel(x,y).r),0,0))
 return ImageTexture.create_from_image(light)

const ROAD_NAMES=["妹红\n辉夜","白玉楼","吉原\n旧都","有顶天","守矢\n神社","地灵殿","文文\n新闻","寺子屋","永远亭","花映塚","星莲船"]
func road_label(sprite,font):
 var label=Label3D.new()
 label.name="Destination"
 label.font=font
 label.font_size=48
 label.pixel_size=.0077
 label.line_spacing=-11
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.outline_size=1
 label.outline_modulate=Color("46280d")
 label.modulate=Color("361a0b")
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 sprite.add_child(label)
 sprite.frame_changed.connect(refresh_road.bind(sprite,label))
 refresh_road(sprite,label)

func refresh_road(sprite,label):
 label.text=ROAD_NAMES[sprite.frame] if sprite.frame<ROAD_NAMES.size() else ""
 label.position=Vector3(0,-.10,.55) if sprite.billboard==BaseMaterial3D.BILLBOARD_DISABLED else Vector3(0,.69,.28)

const EVENTS=["c174-Chest01.png","c175-Chest02.png","c176-Chest03.png","c179-Switch02.png","c274-Door05.png","c隙间门.png","c牌子.png","c食物1-小.png"]
var ruin_events=preload("res://scripts/ruin_events.gd").new()
var sheets={}
var event_sources={}
func event_texture(name):
 if sheets.has(name):return sheets[name]
 var idx=EVENTS.find(name)
 var file="mechanisms" if idx<=3 else "extras"
 if not event_sources.has(file):
  var src=preload("res://scripts/hd_image.gd").art("res://art/field/"+file+".png")
  src.convert(Image.FORMAT_RGBA8)
  event_sources[file]=src
 var source=event_sources[file]
 var size=[Vector2i(32,48),Vector2i(32,48),Vector2i(32,48),Vector2i(32,32),Vector2i(32,64),Vector2i(32,64),Vector2i(45,67),Vector2i(32,32)][idx]
 var frame=size*4
 var atlas=Image.create(frame.x*4,frame.y*4,false,Image.FORMAT_RGBA8)
 var regions=[Rect2i(12,53,388,297),Rect2i(420,48,380,306),Rect2i(818,56,393,290)]
 for i in 16:
  var x=i%4
  var y=int(i/4)
  var rect=Rect2i()
  var offset=Vector2i.ZERO
  var fit=frame
  if idx<=3:
   var row=3 if idx==3 else (2 if x==2 else (0 if idx==0 else 1))
   rect=Rect2i(y*315+3,[0,311,629,950][row],309,[304,314,304,284][row])
   if idx!=3:
    fit.y=147
    offset.y=40
  elif idx<=5:
   rect=Rect2i(469,377,289,411) if y==0 else Rect2i(850,377,333,412)
  elif idx==6:
   rect=Rect2i(20,405,367,374)
   fit.y=227
   offset.y=31
  else:
   rect=regions[0 if i==10 else (1 if i==11 else 2)]
   fit.y=101
   offset.y=20
  var part=source.get_region(rect)
  if idx==2:part.flip_x()
  part.resize(fit.x,fit.y,Image.INTERPOLATE_LANCZOS)
  if idx in [4,5] and y in [1,2]:
   var panel=atlas.get_region(Rect2i(x*frame.x,0,frame.x,frame.y))
   var span=int(frame.x*(3-y)/3.)
   panel.resize(span,frame.y,Image.INTERPOLATE_LANCZOS)
   part.blend_rect(panel,Rect2i(0,0,span,frame.y),Vector2i.ZERO)
  atlas.blit_rect(part,Rect2i(Vector2i.ZERO,fit),Vector2i(x,y)*frame+offset)
 atlas.generate_mipmaps()
 var texture=ImageTexture.create_from_image(atlas)
 texture.set_size_override(size*4)
 sheets[name]=texture
 return texture
# Static events and cutscene replacements share the same visual anchor.
func stage_actor(g,node,id,file):
 if ruin_events.handles(map_id,file):
  ruin_events.stage(node,file)
  return
 var sprite=node.get_child(1)
 if map_id==52 and id.begins_with("052/2/"):
  # Keep the tip of the hat inside the screen until the costume change.
  sprite.position.z=.22 if file=="c衣玖-哥斯拉.png" else 0.
 if map_id==45 and file=="c天子.png" and id.get_slice("/",1) in ["7","13"]:
  # The stage is centred on the seam between the two middle cells.
  sprite.position.x=-.5
  node.get_child(0).position.x=-.5
 if map_id==45 and file in g.field_art.people.PLAZA_SPRITES:
  g.field_art.frontier.spectators(g,node,id,file)
  return
 # All HD town entrances are drawn directly in the facade. Keep the
 # event sprite for timing and interaction, including alternate event pages.
 if map_id in [3,5,24] and file in ["c古代素材事件图 (3).png","c古代素材事件图.png"]:
  sprite.hide()
  node.get_child(0).hide()
 elif id.begins_with("017/2/") and file=="c通用-正太.png":
  node.get_child(0).hide()
  sprite.texture=g.field_art.picture("sickbed")
  sprite.frame=0
  sprite.hframes=2
  sprite.vframes=1
  sprite.frame=0 if id=="017/2/1" else 1
  sprite.modulate=Color(.79,.79,.76)
  sprite.pixel_size=.00262
  sprite.billboard=BaseMaterial3D.BILLBOARD_DISABLED
  sprite.rotation.x=-PI/2
  sprite.position=Vector3(-.05,.12,.12)
  sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 elif id.begins_with("010/2/") and file=="c日系-御姐.png":
  node.get_child(0).hide()
  sprite.position=Vector3(.38,sprite.texture.get_height()*.0051,.55)-Vector3(0,1,.6)*.45
 elif id.begins_with("003/31/"):
  sprite.position.x=.32
  node.get_child(0).position.x=.32
 elif file=="c185-Light02.png":
  sprite.set_meta("torch_phase",node.position.x*.3+node.position.z*.57)
 elif file=="c火焰效果.png":
  var col=int(node.position.x)
  sprite.pixel_size=.0148 if col in [12,16] else .017
  sprite.position=Vector3(0,0,-1.66)+Vector3(0,1,.6)*5.1
  sprite.flip_h=col in [12,24]
  sprite.set_meta("fire_phase",posmod(col+int(node.position.z),4))
  sprite.modulate=Color(1.,.89,.78,.91)

const EFFECTS=["c四种光.png","c185-Light02.png","c火焰效果.png","c鱼.png","c脚印.png"]
func effect_sheet(name):
 if sheets.has(name):return sheets[name]
 var idx=EFFECTS.find(name)
 var sizes=[Vector2i(384,384),Vector2i(128,256),Vector2i(1760,1760),Vector2i(128,128),Vector2i(64,52)]
 var frame=[Vector2i(192,192),Vector2i(128,256),Vector2i(440,440),Vector2i(128,128),Vector2i(96,78)][idx]
 var atlas=Image.create(frame.x*4,frame.y*4,false,Image.FORMAT_RGBA8)
 if not event_sources.has("fx70"):
  var src=preload("res://scripts/hd_image.gd").art("res://art/field/fx70.png")
  src.convert(Image.FORMAT_RGBA8)
  event_sources.fx70=src
 var source=event_sources.fx70
 for i in 4:
  var x=int(round(i*313.5))
  if idx==0:
   # Soft radial lights. Only column zero is used by the static lamp events.
   var light=Image.create(192,192,false,Image.FORMAT_RGBA8)
   var shade=[Color("b9cbff"),Color("fff1bf"),Color("759eff"),Color("ff9141")][i]
   for v in 192:
    for u in 192:
     var p=Vector2(u-95.5,v-95.5)/96.
     var r=p.length_squared()
     var core=exp(-r*34.)
     var c=shade.lerp(Color.WHITE,core)
     c.a=(.56*exp(-r*4.8)+.63*core)*(1.-smoothstep(.6,1.,r))
     light.set_pixel(u,v,c)
   for col in 4:atlas.blit_rect(light,light.get_used_rect(),Vector2i(192*col,192*i)+light.get_used_rect().position)
  elif idx==1:
   var torch=source.get_region(Rect2i(x,0,312,302))
   torch.resize(128,150,Image.INTERPOLATE_LANCZOS)
   # The brass mount is shared by every flame pose.
   if i:
    var dx=[0,2,3,5][i]
    var aligned=Image.create(128,150,false,Image.FORMAT_RGBA8)
    aligned.blit_rect(torch,Rect2i(0,0,128-dx,96),Vector2i(dx,0))
    torch=aligned
    for y in range(77,150):
     for u in 128:
      var keep=smoothstep(89.,98.,y) if abs(u-67)<24 else 1.
      torch.set_pixel(u,y,torch.get_pixel(u,y).lerp(atlas.get_pixel(u,328+y),keep))
   for row in [1,2]:atlas.blit_rect(torch,Rect2i(0,0,128,150),Vector2i(i*128,row*256+72))
   var flame=source.get_region(Rect2i(x,381,312,215))
   flame.resize(123,102,Image.INTERPOLATE_LANCZOS)
   atlas.blit_rect(flame,Rect2i(0,0,123,102),Vector2i(i*128+2,920))
  elif idx==2:
   var fire=source.get_region(Rect2i(x,306,312,349))
   fire.resize(440,425,Image.INTERPOLATE_LANCZOS)
   for v in fire.get_height():
    for u in fire.get_width():
     if u>39 and u<400 and v>35 and v<379:continue
     var c=fire.get_pixel(u,v)
     c.a*=smoothstep(0.,39.,minf(u,439-u))*smoothstep(0.,34.,v)*smoothstep(0.,45.,424-v)
     fire.set_pixel(u,v,c)
   atlas.blit_rect(fire,Rect2i(0,0,440,425),Vector2i(i*440,6))
  elif idx==3:
   var fish=source.get_region(Rect2i(x,701,312,170))
   fish.resize(97,54,Image.INTERPOLATE_LANCZOS)
   for row in 4:
    var part=fish.duplicate()
    if row==1:part.flip_x()
    if row==0:part.rotate_90(CLOCKWISE)
    if row==3:part.rotate_90(COUNTERCLOCKWISE)
    atlas.blit_rect(part,Rect2i(Vector2i.ZERO,part.get_size()),Vector2i(i,row)*frame+(frame-part.get_size())/2)
  else:
   var print_pair=source.get_region(Rect2i(x,947,312,305))
   print_pair.resize(91,76,Image.INTERPOLATE_LANCZOS)
   for v in 76:
    for u in 91:
     var ink=1.-print_pair.get_pixel(u,v).v
     print_pair.set_pixel(u,v,Color(.53,.43,.32,ink*.87))
   atlas.blit_rect(print_pair,Rect2i(0,0,91,76),Vector2i(i*96+2,1))
 atlas.generate_mipmaps()
 var texture=ImageTexture.create_from_image(atlas)
 texture.set_size_override(sizes[idx])
 sheets[name]=texture
 return texture

