extends RefCounted
# Custom slanted numerals. Points are in a 16 by 26 design grid.
const STROKES=[
 [[8,0,14,3,16,10,15,20,9,26,3,24,0,17,1,6,8,0]],
 [[1,6,10,0,10,25],[3,25,16,25]],
 [[0,6,5,1,11,1,16,5,15,11,0,25,15,25,16,21]],
 [[0,4,5,1,12,1,16,5,14,10,7,13,14,14,16,20,12,25,5,26,0,22]],
 [[12,26,12,0,0,17,17,17]],
 [[16,1,2,1,1,12,10,10,15,13,16,19,12,25,5,26,0,22]],
 [[15,2,10,0,4,4,0,13,1,22,7,26,13,24,16,17,12,12,6,12,1,16]],
 [[0,6,1,1,16,1,7,17,5,26],[5,12,14,12]],
 [[8,13,1,8,2,3,8,0,14,3,15,8,8,13,1,17,1,22,8,26,15,22,15,17,8,13]],
 [[1,24,6,26,12,22,16,13,15,4,9,0,3,2,0,9,4,14,10,14,15,10]]
]
static func draw(h,n):
 var ink=Color("ff7157") if n<=3 else Color("ffda87")
 var plate=PackedVector2Array([Vector2(503,31),Vector2(529,10),Vector2(751,10),Vector2(777,31),Vector2(751,54),Vector2(529,54),Vector2(503,31)])
 h.draw_colored_polygon(plate,Color("20162eea"))
 h.draw_polyline(plate,Color("e5ba78"),1.6,true)
 for sign_x in [-1,1]:
  h.jewel(640+sign_x*119,32,5,ink)
  h.draw_line(Vector2(640+sign_x*135,32),Vector2(640+sign_x*156,32),ink,1.3,true)
 h.draw_string(h.serif,Vector2(536,39),"剩余",1,60,21,h.PAPER)
 h.draw_string(h.serif,Vector2(684,39),"回合",1,60,21,h.PAPER)
 var digits=str(n)
 for j in digits.length():
  var origin=Vector2(640.-digits.length()*14.+j*28.+4.,16.)
  for stroke in STROKES[int(digits[j])]:
   var path=PackedVector2Array()
   for i in range(0,stroke.size(),2):
    path.append(origin+Vector2(stroke[i]+1.5-stroke[i+1]*.12,stroke[i+1])*1.2)
   h.draw_polyline(path,Color("5a2433"),7.,true)
   h.draw_polyline(path,ink,4.4,true)
   h.draw_polyline(path,Color("fff3cb"),1.2,true)
