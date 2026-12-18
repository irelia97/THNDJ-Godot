extends RefCounted
# Curves are drawn in HUD coordinates so the filigree stays sharp at any scale.
var ink=Color("12132e")
var brass=Color("cd9857")
var light=Color("fff0bc")
var rose=Color("ffabc2")
var red=Color("c74b63")
var lilac=Color("bdacec")
var sea=Color("8de0e9")
var paper=Color("fff7e5")

func line(h,p,q,c,w=1.):
 h.draw_line(p,q,c,w,true)

func arc(h,p,r,c,w=1.,a=0.,b=TAU):
 h.draw_arc(p,r,a,b,64,c,w,true)

func bloom(h,p,r,c,angle=0.):
 for i in 5:
  var v=Vector2.from_angle(i*TAU/5+angle)
  var wing=v.orthogonal()
  var pts=PackedVector2Array()
  for j in 15:
   var a=j*TAU/15.
   var f=1.-.23*pow(maxf(0.,cos(a)),36)
   pts.append(p+r*(v*(.59+.47*cos(a))*f+wing*.32*sin(a)))
  h.draw_colored_polygon(pts,c)
  line(h,p,p+v*r*.64,Color(light,c.a*.85),.8)
 h.draw_circle(p,r*.19,light,true,-1,true)

func cloud(h,p,s,flip=1.):
 var tint=Color(light,.5)
 for i in 3:
  var q=p+Vector2((i-1)*s*1.44*flip,0)
  for j in 3:
   arc(h,q,s*(1.-j*.23),Color(light,.15+j*.06),.8,PI,TAU)
 line(h,p-Vector2(s*3.3,0),p+Vector2(s*2.85,0),tint)
 line(h,p+Vector2(-s*2.2,3),p+Vector2(s*3.5,3),Color(light,.22))

func knot(h,p,size):
 for i in [-1,1]:
  for j in 2:
   var q=p+Vector2(i*(5+j*2),0)
   arc(h,q,6+j*1.5,red,2.5)
   arc(h,q,5+j*1.5,rose,.8)
  var end=p+Vector2(i*6,size*(.6+i*.08))
  line(h,p,end,red,3)
  line(h,p,end,rose,.85)
  var tail=PackedVector2Array([end+Vector2(-2,0),end+Vector2(2,0),end+Vector2(5,18),end+Vector2(-5,18)])
  h.draw_colored_polygon(tail,red)
  for j in [-1,0,1]:line(h,end,end+Vector2(j*3,17),rose,.8)
  h.draw_circle(end,3.7,brass,true,-1,true)
  h.draw_circle(end-Vector2.ONE,1.6,light)
 h.jewel(p.x,p.y,5,light)

func panel(h,x,y,w,d,lit=false):
 var shape=PackedVector2Array()
 var colors=PackedColorArray()
 var a=Color("395158fa") if lit else Color("61352bfa")
 var b=Color("101f26fa") if lit else Color("281e1bfa")
 var cut=minf(18,d*.26)
 for p in [Vector2(cut,0),Vector2(w-cut,0),Vector2(w-cut*.68,cut*.53),Vector2(w,cut),Vector2(w,d-cut),Vector2(w-cut*.64,d-cut*.64),Vector2(w-cut,d),Vector2(cut,d),Vector2(cut*.68,d-cut*.53),Vector2(0,d-cut),Vector2(0,cut),Vector2(cut*.64,cut*.64)]:
  shape.append(Vector2(x,y)+p)
  colors.append(a.lerp(b,p.y/d))
 var shadow=PackedVector2Array()
 for p in shape:shadow.append(p+Vector2(0,4))
 h.draw_colored_polygon(shadow,Color("100b2099"))
 h.draw_polygon(shape,colors)
 shape.append(shape[0])
 h.draw_polyline(shape,brass,1.6,true)
 var inner=PackedVector2Array()
 var center=Vector2(x+w*.5,y+d*.5)
 for p in shape:inner.append(p+(center-p)*Vector2(7./w,7./d))
 h.draw_polyline(inner,Color(light,.42),.9,true)
 for dir in [-1,1]:
  var u=x+cut if dir<0 else x+w-cut
  line(h,Vector2(u,y),Vector2(u-dir*w*.16,y),light,1.1)
  h.skin.star(u,y,4,light)
  h.skin.star(u,y+d,3,brass)
  for j in 3:
   var rad=cut*(.58+j*.26)
   var origin=Vector2(x if dir<0 else x+w,y+d)
   arc(h,origin,rad,Color(light,.36),.8,PI*1.51 if dir<0 else PI*1.02,PI*1.98 if dir<0 else PI*1.49)

func medallion(h,p,r,active):
 var gold=light if active else brass
 arc(h,p,r+3,ink,5)
 arc(h,p,r+3,gold,1.65)
 for i in 4:
  var a=i*PI*.5
  arc(h,p,r+6,gold,1.2,a+.12,a+1.45)
  var q=p+Vector2.from_angle(a)*(r+5)
  h.skin.star(q.x,q.y,4,light)

func bar(h,x,y,width,value,cap,c):
 var ratio=clampf(float(value)/maxf(1,cap),0.,1.)
 var a=Vector2(x,y)
 var b=Vector2(x+width,y)
 line(h,a,b,brass,8)
 line(h,a,b,ink,6)
 if ratio>0:
  var q=a.lerp(b,ratio)
  line(h,a,q,c,5)
  line(h,a+Vector2.UP,q+Vector2.UP,Color(paper,.65),1.25)
  h.skin.star(q.x,q.y,4,light)
 for v in [a,b]:h.jewel(v.x,v.y,3.5,light)

func symbol(h,p,i,c):
 match i:
  0:
   # Four knuckles, folded thumb and cuff.
   for k in 4:
    var x=-8+k*5.5
    var y=[-7,-10,-9,-6][k]
    line(h,p+Vector2(x,y),p+Vector2(x,-1),c,4.6)
    h.draw_circle(p+Vector2(x,y),2.3,c)
   var palm=PackedVector2Array()
   for v in [Vector2(-10,0),Vector2(-9,7),Vector2(-6,10),Vector2(7,10),Vector2(11,4),Vector2(11,0)]:palm.append(p+v)
   h.draw_colored_polygon(palm,c)
   line(h,p+Vector2(-10,-1),p+Vector2(1,1),ink,7)
   line(h,p+Vector2(-11,-1),p+Vector2(1,1),c,4.5)
   line(h,p+Vector2(-7,12),p+Vector2(8,12),c,2)
  1:
   var rim=PackedVector2Array()
   for v in [Vector2(0,-14),Vector2(6,-11),Vector2(12,-10),Vector2(11,1),Vector2(8,8),Vector2(0,15),Vector2(-8,8),Vector2(-11,1),Vector2(-12,-10),Vector2(-6,-11)]:
    rim.append(p+v)
   h.draw_colored_polygon(rim,c)
   for side in [-1,1]:
    var core=PackedVector2Array()
    for v in [Vector2(0,-11),Vector2(9,-8),Vector2(8,1),Vector2(6,6),Vector2(0,11)]:
     core.append(p+v*Vector2(side,1))
    h.draw_colored_polygon(core,Color("326b83") if side<0 else Color("15344a"))
   line(h,p+Vector2(0,-11),p+Vector2(0,11),c,1)
   h.jewel(p.x,p.y-1,5,light)
   h.jewel(p.x,p.y-1,2,Color("238796"))
  2:
   for k in [-1,1]:
    var shape=PackedVector2Array()
    for v in [Vector2(-6,-12),Vector2(6,-12),Vector2(6,11),Vector2(-6,11),Vector2(-6,-12)]:shape.append(p+Vector2(5*k,0)+v.rotated(.3*k))
    h.draw_colored_polygon(shape,ink)
    h.draw_polyline(shape,c,1.6,true)
    h.skin.star(p.x+5*k,p.y,4,c)
  3:
   arc(h,p+Vector2(0,3),9,c,2,-1.15,4.3)
   for k in [-1,1]:line(h,p+Vector2(4*k,-5),p+Vector2(4*k,-11),c,2)
   line(h,p+Vector2(-6,-11),p+Vector2(6,-11),c,2)
   line(h,p+Vector2(-7,3),p+Vector2(7,3),c,2)
   h.skin.star(p.x+9,p.y-7,4,c)
  4:
   h.draw_circle(p+Vector2(6,-11),3.3,c)
   for chain in [[-11,-3,-5,-8,3,-5,8,0,13,-4],[-13,6,-6,7,-1,0,6,5,4,13]]:
    for k in range(0,chain.size()-2,2):
     var a=p+Vector2(chain[k],chain[k+1])
     var b=p+Vector2(chain[k+2],chain[k+3])
     line(h,a,b,c,3)
     h.draw_circle(b,1.5,c)
   line(h,p+Vector2(3,-6),p+Vector2(-2,2),c,5)

func clock_face(h,p,r,time):
 var rim=r*1.25
 h.draw_circle(p,rim,Color("131734d9"))
 arc(h,p,rim,brass,2.5)
 arc(h,p,rim-4,light,1.)
 for i in 60:
  var v=Vector2.from_angle(i*TAU/60.)
  var major=i%5==0
  line(h,p+v*(rim-7),p+v*(rim-(16 if major else 10)),light if major else brass,2. if major else 1.)
 var hours=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]
 for i in 12:
  var at=p+Vector2.from_angle(i*TAU/12.-PI*.5)*(rim-25)
  h.draw_string(h.font,at+Vector2(-17,5),hours[i],HORIZONTAL_ALIGNMENT_CENTER,34,14,light)
 var star=PackedVector2Array()
 for i in 6:
  var v=Vector2.from_angle(-PI/2+i*TAU*2/5.)
  var point=p+v*(rim-37)
  star.append(point)
  if i<5:h.skin.star(point.x,point.y,4,light)
 h.draw_polyline(star,Color("e7b06eba"),2,true)
 arc(h,p,rim-37,Color(brass,.75))
 var hand=Vector2.from_angle(time*TAU/4.-PI/2)
 var side=hand.orthogonal()*4
 var end=p+hand*(rim-36)
 h.draw_colored_polygon(PackedVector2Array([end,p+side,p-hand*17,p-side]),light)
 line(h,p,end,brass,1.25)
 h.skin.star(end.x,end.y,5,light)
 h.draw_circle(p,7,brass)
 h.draw_circle(p,4,red)

func dial(h,center,r,angle,selected,order,locked,labels,avatar,silk,bold_font):
 var unit=r/108.
 # The outer circle passes through each button. The seal masks the chords.
 var orbit=r+29*unit
 arc(h,center,orbit,Color("332016cc"),4)
 arc(h,center,orbit,Color(silk[2]),2)
 for i in 5:
  var a=angle-PI/2+i*TAU/5
  var start=center+Vector2.from_angle(a)*orbit
  var end=center+Vector2.from_angle(a+2*TAU/5)*orbit
  line(h,start,end,Color("332016cc"),4)
  line(h,start,end,Color(silk[2]),2)
 h.draw_circle(center,50*unit,ink)
 for i in 5:
  var theta=angle-PI/2+order.find(i)*TAU/5
  var p=center+Vector2.from_angle(theta)*r
  var hot=selected==i
  var muted=i==4 and locked
  var tint=Color("a89eb1") if muted else light if hot else paper
  if hot:h.skin.glow(p.x,p.y,44,rose)
  var shape=PackedVector2Array()
  var colors=PackedColorArray()
  for j in 60:
   var v=Vector2.from_angle(j*TAU/60.)
   var radius=(48 if hot else 40)*unit
   shape.append(p+v*radius)
   colors.append((Color(silk[0]).lightened(.17) if hot else Color(silk[1]).lightened(.12)).lerp(Color(silk[0]).darkened(.35) if hot else Color("101923"),.5+.5*v.y))
  h.draw_polygon(shape,colors)
  shape.append(shape[0])
  h.draw_polyline(shape,light if hot else brass,2,true)
  arc(h,p,(44 if hot else 36)*unit,Color(light,.48),1.)
  var at=p-Vector2(0,9 if hot else 0)
  var scale=Vector2.ONE*(.94 if hot else 1.24)
  h.draw_set_transform(at+Vector2(0,2),0,scale)
  symbol(h,Vector2.ZERO,i,Color("241432"))
  h.draw_set_transform(at,0,scale)
  symbol(h,Vector2.ZERO,i,tint if hot or muted else [Color("ffb39c"),Color("9de7ef"),Color("efbcff"),Color("aaeacc"),light][i])
  h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
  if hot:h.txt(p.x-17,p.y+21,labels[i],17,tint,bold_font)
 avatar.call()
 medallion(h,center,47*unit,true)

func sigil(h,p,active,casting,clock,footprint=1.):
 var tint=lilac if casting else light
 var pts=PackedVector2Array()
 for j in 49:pts.append(p+Vector2.from_angle(j*TAU/48)*Vector2(37,10)*footprint)
 h.draw_colored_polygon(pts.slice(0,48),Color("16112785"))
 if not active and not casting:return
 for r in [1.,1.25]:
  var ring=PackedVector2Array()
  for v in pts:ring.append(p+(v-p)*r)
  h.draw_polyline(ring,Color(tint,.8),1.2,true)
 for i in 8:
  var v=Vector2.from_angle(clock*.6+i*TAU/8.)*Vector2(42,11)
  h.skin.star(p.x+v.x,p.y+v.y,3,tint)
 if casting:
  for j in 6:
   var u=fposmod(clock*.82+j/6.,1.)
   h.skin.star(p.x+36*cos(j*2.1+u),p.y-u*91,4,Color(lilac,sin(PI*u)))

func sash(h,x,y,d,silk,active):
 var p=Vector2(x,y)
 var w=1222-x
 var a=Color(silk[0])
 var b=Color(silk[1])
 var gold=Color(silk[2])
 var poly=PackedVector2Array()
 var shades=PackedColorArray()
 for v in [Vector2(-6,0),Vector2(w,0),Vector2(w+12,d-7),Vector2(w-18,d),Vector2(-4,d),Vector2(4,d-16),Vector2(0,22),Vector2(6,16)]:
  poly.append(p+v)
  shades.append(Color("fff9e7").lerp(Color("ebd7b5"),v.y/d))
 h.draw_polygon(poly,shades)
 line(h,p+Vector2(-4,d),p+Vector2(w-18,d),b,2)
 h.draw_polygon(PackedVector2Array([p+Vector2(-9,0),p+Vector2(w,0),p+Vector2(w,23),p+Vector2(0,23),p+Vector2(5,15)]),PackedColorArray([a,b,b,a,a]))
 if active:
  h.jewel(x-9,y+11,7,light)
  h.jewel(x-9,y+11,4,a)
 var q=Vector2(1222,y+34)
 h.draw_circle(q,35,b)
 arc(h,q,33,gold,1.4 if active else .8)

func scroll(h,expanded):
 var p=Vector2(54,53)
 var bot=51 if expanded else 29
 var pts=PackedVector2Array()
 for v in [Vector2(-20,-29),Vector2(381,-29),Vector2(400,-15),Vector2(400,bot-14),Vector2(381,bot),Vector2(-20,bot)]:
  pts.append(p+v)
 h.draw_colored_polygon(pts,Color("162731f5"))
 for y in [-29,bot]:
  line(h,p+Vector2(0,y),p+Vector2(382,y),brass,1.6)
  line(h,p+Vector2(25,y-sign(y)*4),p+Vector2(374,y-sign(y)*4),Color(light,.38))
 var q=Vector2(449,53+(bot-29)*.5)
 for side in [-1,1]:
  var tip=q+Vector2(-14,side*(bot+29)*.5)
  line(h,tip,q+Vector2(7,0),brass,2)
  line(h,tip-Vector2(6,0),q+Vector2(1,0),light)
  h.jewel(tip.x,tip.y,3,light)
 h.draw_circle(q,14,ink)
 arc(h,q,14,brass,1.6)
 arc(h,q,11,light,.8)
 var red=Color("b8293f")
 var ivory=Color("fff5dc")
 h.draw_circle(q,10,ivory,true,-1.,true)
 var half=PackedVector2Array()
 for j in 33:half.append(q+Vector2.from_angle(PI*.5+j*PI/32.)*10)
 h.draw_colored_polygon(half,red)
 for side in [-1,1]:
  var center=q+Vector2(0,5*side)
  h.draw_circle(center,5,red if side<0 else ivory,true,-1.,true)
  h.draw_circle(center,1.75,ivory if side<0 else red,true,-1.,true)
 h.draw_circle(p,35,ink)
 arc(h,p,35,light,1.4)

func fan(h):
 var pivot=Vector2(138,705)
 var edge=PackedVector2Array()
 var wood=Color("55232a")
 var lacquer=Color("9c3632")
 for i in 21:
  var angle=-PI*.5+(i-10)*.1
  var u=Vector2.from_angle(angle)
  var tip=pivot+u*151
  edge.append(tip)
  line(h,pivot,pivot+u*51,wood,4)
  line(h,pivot,pivot+u*51,brass,1.4)
  if i==20:break
  var v=Vector2.from_angle(angle+.1)
  var inner=Color("e5bd80") if i%2 else Color("f1d29d")
  var outer=Color("fff8dc") if i%2 else Color("f8e7c4")
  h.draw_polygon(PackedVector2Array([tip,pivot+v*151,pivot+v*51,pivot+u*51]),PackedColorArray([outer,outer,inner,inner]))
 # Layered wave pattern above the bamboo ribs.
 for i in 13:
  var a=-PI*.5+(i-6)*.148
  var q=pivot+Vector2.from_angle(a)*53
  for r in [4,7,10]:arc(h,q,r,Color("97513185"),1,a-1.22,a+1.22)
 for r in [51,143,147]:
  arc(h,pivot,r,lacquer if r==51 else brass,2,-PI*.5-1,-PI*.5+1)
 h.draw_polyline(edge,wood,6,true)
 h.draw_polyline(edge,light,1.5,true)
 for side in [-1,1]:
  var end=edge[0 if side<0 else 20]
  line(h,pivot,end,wood,6)
  line(h,pivot,end,brass,1.5)
  cloud(h,Vector2(138+side*54,584),5)
 h.draw_circle(pivot,8,wood)
 h.draw_circle(pivot,5,brass)
 h.draw_circle(pivot,2,light)
