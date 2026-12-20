extends RefCounted

# Each footprint only clears its original background tiles. Doors, shop
# emblems and actors are separate events with their own animation frames.
# The same interior ID selects the exterior artwork and the return sound.
# Atlas rows contain fabric first and wooden doors second.
enum Style { PLUM, GINKGO, FEATHER, OAK, LATTICE, SUN }
const ENTRANCES={8:Style.GINKGO,7:Style.FEATHER,10:Style.OAK,6:Style.PLUM,
 4:Style.FEATHER,17:Style.LATTICE,18:Style.GINKGO,19:Style.SUN}

func entrance_sound(origin,destination,fallback):
 var inside=destination if origin in [3,5,24] else origin if destination in [3,5,24] else -1
 return "curtain_lift" if ENTRANCES.get(int(inside),-1) in [Style.PLUM,Style.GINKGO,Style.FEATHER] else fallback

func vendors(g):
 if not river:return
 for row in [[31,17,"c日系-路人乙.png","003/901/1"],[63,36,"c日系-御姐.png","003/902/1"],[49,26,"c日系-妹抖.png","003/903/1"]]:
  var cell=int(row[0]+row[1]*g.m.w)
  var node=g.actor(row[2],cell)
  node.set_meta("stall_counter",cell+int(g.m.w))
  g.npcs.append([cell,row[3],node])
  node.name="StallVendor"+str(row[0])
  node.get_child(0).hide()
  var sprite=node.get_child(1)
  # Recede along the view ray so goods cover the lower body.
  sprite.position-=Vector3(0,1,.6)*.46
  node.position.z+=.57
  if row[0]!=49:node.position.x-=.36

const MAIN=[
 ["houses",0,43,7,9,7,8],["houses",2,54,7,9,7,7],
 ["houses",1,65,8,6,6,10],
 ["houses",1,40,16,4,6],["houses",3,43,16,14,7],
 ["houses",2,59,17,9,6,6],["houses",0,56,26,14,7,4],
 ["market",0,30,15,3,4],["market",0,62,34,3,4],
 ["market",1,48,25,3,3],["market",3,25,8,2,2]
]
const EAST=[
 ["dojo",0,13,0,13,11,19],["market",2,15,15,9,6],
 ["market",3,27,16,2,2],["houses",0,3,-2,7,6,17],
 ["houses",1,10,-2,3,6],["houses",2,28,9,6,6,18]
]

# Roofs that continue beyond the map boundary use the same construction
# as the main street. Their geometry is cropped at the camera limits.
const MAIN_EDGE=[
 [71,7,8,8],[71,14,8,6],[71,22,8,7],[71,28,8,8],[70,35,9,7],
 [13,41,5,6],[21,39,7,7],[28,41,5,6],[35,37,6,7],
 [41,40,12,7],[58,40,5,6],[66,40,7,6]]
const EAST_EDGE=[
 [-4,-2,8,7],[-4,4,8,5],[-4,8,8,5],[-4,15,8,9],
 [33,14,8,9],[-4,23,11,7],[7,21,7,7],[14,23,3,7],
 [17,22,6,7],[23,23,4,7],[27,22,9,7]]

const GOODS={726:0,727:1,718:2,454:3,444:4}
var river=false
const RIVER_TILES=[441,442,443,449,450,451,456,457,458,464,465,466,472,473,474,672,673,674,680,681,682,688,689,690,696,697,698,734,735,742,743]
var stock=[]
var cleared={}
var doors
var bounds=Vector2.ZERO

func door_texture():
 if doors==null:
  var src=preload("res://scripts/hd_image.gd").art("res://art/field/doors.png")
  var frames=Image.create(768,768,false,Image.FORMAT_RGBA8)
  src.convert(Image.FORMAT_RGBA8)
  src.resize(384,384,Image.INTERPOLATE_LANCZOS)
  for y in 4:
   for x in 4:
    frames.blit_rect(src,Rect2i(y%2*192,int(y/2)*192,192,192),Vector2i(x,y)*192)
  frames.generate_mipmaps()
  doors=ImageTexture.create_from_image(frames)
  doors.set_size_override(Vector2i(256,256))
 return doors

var placements=[]

func prepare(id,width,cells):
 cleared.clear()
 stock.clear()
 river=id==3
 placements=[]
 if cells.is_empty():return
 if id not in [3,5,24]:return
 bounds=Vector2(width,int(cells.size()/width))
 placements=(MAIN if id==3 else EAST).duplicate()
 for rect in (MAIN_EDGE if id==3 else EAST_EDGE):
  placements.append(["houses",1]+rect)
 for k in cells.size():
  # Original fence caps and pavement shade are already part of the HD props.
  # Preserve the underlying road/grass transition on autotile edges.
  var base=int(cells[k][0])
  if int(cells[k][1])==390 or (int(cells[k][1])==392 and not cells[k][2]):
   if base>=288 and base<336:cleared[k]=13 if base==288 else 3
   elif base>=192 and base<240:cleared[k]=2
   elif base in [384,387]:cleared[k]=1
  # Plain pavement beside the baked wall shadow must not sample its green tint.
  if base==288 and not cells[k][1] and not cells[k][2] and k%width>0 and cells[k-1][1]==392:
   cleared[k]=13
  if id!=3:continue
  var x=k%width
  var y=int(k/width)
  if x>=31 and x<=36 and y>=28 and y<=30 and 718. in cells[k]:
   stock.append([2,Vector2(x+.5,y+1.)])
  if x>=41 and x<=54 and y>=22 and y<=27:
   var a=int(max(cells[k][1],cells[k][2]))
   if GOODS.has(a):
    cleared[k]=13
    stock.append([GOODS[a],Vector2(x+.5,y+1.08)])
   if a in [683,684,685,691,692,693]:
    cleared[k]=13
    if a==692:stock.append([5,Vector2(49.5,24.14)])
 for rec in placements:
  for y in range(maxi(0,rec[3]),mini(int(bounds.y),rec[3]+rec[5])):
   for x in range(maxi(0,rec[2]),mini(int(bounds.x),rec[2]+rec[4])):
    var k=x+y*width
    var row=cells[k]
    if rec[0]=="houses":
     var house=false
     for a in row:
      if a==470 or (a>=480 and a<=522):house=true
     if not house:continue
    # Tile 308 has a grassy north edge. The baked roof obscures its mask.
    var base=int(row[0])
    cleared[k]=1 if base in [384,387] else (71 if base==308 else 13)

func draw(art,id):
 if river:
  art.quad("river",3,Vector2(37.5,2.35),1.65,2.5,1.,.86,0.)
  art.quad("shadow",0,Vector2(43.5,34.3),8.5,1.9,.61)
  art.quad("river",0,Vector2(43.5,33.92),7.2,2.71)
  art.quad("shadow",0,Vector2(34.7,32.3),3.7,1.48,.55)
  art.quad("river",1,Vector2(34.5,31.9),3.7,4.15)
  for p in [Vector2(43,6),Vector2(50,33),Vector2(42,37)]:
   art.quad("shadow",0,p+Vector2(.1,.18),2.7,.64,.53)
   art.quad("river",2,p,2.22,2.13)
 for item in stock:
  var idx=item[0]
  var p=item[1]
  var w=2.7 if idx==5 else 1.22
  var h=1.34 if idx==5 else (1.49 if idx>=3 else 1.13)
  art.quad("shadow",0,p+Vector2(.1,.12),w*1.15,.61,.72)
  art.quad("goods",idx,p,w,h)
 for rec in placements:
  var w=float(rec[4])
  var h=float(rec[5])
  var foot=Vector2(rec[2]+w*.5,rec[3]+h)
  var key=rec[0]
  var idx=rec[1]
  if key=="houses":
   w+=.44
   h+=.12
   if id==3 and rec[3]==16:h-=.94
   if id==3 and rec[2]==65:foot.x-=.4
   if id!=3 and rec[2]==28:foot.x-=.45
   if id==3 and rec[2]==56:foot.x+=.34
  elif key=="market":
   if idx==0:
    w=4.35
    h=5.15
   if idx==1:
    w=3.92
    h=4.28
   if idx==3:w=2.65
  art.quad("shadow",0,foot+Vector2(.14,.42),w*1.2,1.85,.64)
  var interior=rec[6] if rec.size()>6 else -1
  art.quad(key,idx,foot,w,h,.55 if id==24 else 1.,.86,-1.,interior)

