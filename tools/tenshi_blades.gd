extends SceneTree
# Bake from the archived short-sword PNG and the two horizontal blade masters.
# The source sprite never comes from the lossy runtime WebP.
const CELL=Vector2i(640,544)
const PIVOT=Vector2i(412,514)
# Guard, original tip, blade length, horizontal anchor and ground line.
const POSES=[
 [160,265,50,313,202,228,398],
 [570,164,507,37,224,638,398],
 [982,210,964,77,216,1065,399],
 [178,735,75,800,204,242,808],
 [550,638,420,646,214,579,808],
 [981,594,854,567,212,1046,768],
 [130,1172,19,1173,198,220,1198],
 [657,925,730,845,209,608,1208],
 [940,1037,797,1037,244,1082,1206]
]

func _initialize():
 var paths=OS.get_cmdline_user_args()
 var src=Image.load_from_file(paths[0])
 var blades=Image.load_from_file(paths[1])
 assert(src.get_size()==Vector2i(1254,1254) and blades.get_size()==Vector2i(2172,724))
 var atlas=Image.create(CELL.x*3,CELL.y*3,false,Image.FORMAT_RGBA8)
 for i in 9:
  var row=i/3
  var col=i%3
  var xs=[0,440,785,1254] if row==2 else [0,407,845,1254]
  var ys=[0,430,830,1254]
  var p=POSES[i]
  var base=Vector2(p[0],p[1])
  var original=Vector2(p[2],p[3])-base
  var axis=original.normalized()
  var offset=PIVOT-Vector2i(p[5],p[6])
  var frame=Image.create(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
  frame.blit_rect(src,Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]),offset+Vector2i(xs[col],ys[row]))
  # Retain the guard and the few pixels of blade seated inside it.
  var center=base+Vector2(offset)
  for y in range(maxi(0,center.y-165),mini(CELL.y,center.y+165)):
   for x in range(maxi(0,center.x-165),mini(CELL.x,center.x+165)):
    var d=Vector2(x,y)-center
    var t=d.dot(axis)
    var w=absf(d.cross(axis))
    if t>5 and t<original.length()+8 and w<minf(12+t*.5,42 if i>=7 else 16):
     frame.set_pixel(x,y,Color(0,0,0,0))
  if i==3:axis=Vector2(-1,.34).normalized()
  var length=p[4]
  var end=center+axis*length
  for y in range(maxi(0,minf(center.y,end.y)-50),mini(CELL.y,maxf(center.y,end.y)+50)):
   for x in range(maxi(0,minf(center.x,end.x)-50),mini(CELL.x,maxf(center.x,end.x)+50)):
    var d=Vector2(x,y)-center
    var t=d.dot(axis)
    var w=d.cross(axis)*(-1 if i==7 else 1)
    if t<2 or t>length or absf(w)>42:continue
    var c=Color(0,0,0,0)
    for a in 4:
     for b in 4:
      var u=roundi(2122.-2084.*(t+(a-1.5)*.25)/length)
      var v=roundi((551 if i>=7 else 194)+(w+(b-1.5)*.25)*2.9)
      var ink=blades.get_pixel(u,v)
      c+=Color(ink.r*ink.a,ink.g*ink.a,ink.b*ink.a,ink.a)
    if c.a>1.:
     frame.set_pixel(x,y,frame.get_pixel(x,y).blend(Color(c.r/c.a,c.g/c.a,c.b/c.a,c.a/16.)))
  var pixels=frame.get_data()
  for j in range(3,pixels.size(),4):
   if pixels[j]<=48:
    pixels.encode_u32(j-3,0)
  frame.set_data(CELL.x,CELL.y,false,Image.FORMAT_RGBA8,pixels)
  var bounds=frame.get_used_rect()
  assert(bounds.grow(6).intersection(Rect2i(Vector2i.ZERO,CELL))==bounds.grow(6))
  print(i," ",bounds," tip ",end)
  atlas.blit_rect(frame,Rect2i(Vector2i.ZERO,CELL),Vector2i(col,row)*CELL)
 assert(atlas.save_png("res://art/battle/tenshi.png")==OK)
 quit()
