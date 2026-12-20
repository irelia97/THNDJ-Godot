extends RefCounted
# Each illustration is composed in the same 60 x 112 silk window.
const INK="493d38"
const VERMILION="b84736"
static func path(d,c=INK,a=1.):
 return '<path fill="#%s" opacity="%s" d="%s"/>'%[c,a,d]
static func spot(x,y,r,c,a=1.):
 return '<circle cx="%s" cy="%s" r="%s" fill="#%s" opacity="%s"/>'%[x,y,r,c,a]

static func motif(n):
 var s=""
 var rng=RandomNumberGenerator.new()
 rng.seed=172+n
 # Spring plum, falling wisteria, autumn maple and winter berries.
 if n in [0,4,8,11]:
  var pigment=["a42b34","835288","bf542b","963724"][[0,4,8,11].find(n)]
  s+=path("M1 103 Q12 88 10 68 L24 56 30 32 56 11 33 35 27 58 16 70 13 90Z M15 68 L42 59 56 40 44 62Z M31 37 L13 24 26 30 24 6 29 31Z")
  for p in [[14,24],[26,14],[38,27],[49,17],[29,42],[50,50],[40,62],[18,71]]:
   for i in 11:
    var x=clampi(p[0]+rng.randi_range(-7,7),4,56)
    var y=p[1]+rng.randi_range(-5,6)
    if n==4:y=p[1]+2*i
    if n==8:s+=path("M%d %d l-5 -4 4 1 1 -6 2 6 4 -2 -4 6Z"%[x,y],pigment,rng.randf_range(.4,.94))
    else:s+=spot(x,y,rng.randf_range(.9,3.6 if n==0 else 2.3),pigment if i%4 else "f7dec3",.8)
  if n==11:s='<g transform="translate(60 0) scale(-1 1)">'+s+'</g>'
 elif n in [1,5,7,10]:
  # Mist, distant ridges, a shrine gate, a sailing boat or pine.
  s+=spot(17 if n%3 else 42,22,11 if n!=7 else 16,"ffedc5" if n==5 else VERMILION,.87)
  for i in 3:
   var top=rng.randi_range(10,48)
   var y=26+i*16
   s+=path("M0 %d L%d %d l6 7 6 -2 L60 %d V%d H0Z"%[y+23,top,y,y+26,y+31],"445b60",.2+.13*i)
  for i in 12:
   s+=path("M%d %d l%d -1 -4 2Z"%[rng.randi_range(0,31),rng.randi_range(89,109),rng.randi_range(6,29)],"405864",.58)
  if n==1:s+=path("M5 51 Q30 57 55 51 L52 57 H45 L49 96 H44 L40 68 H20 L16 96 H11 L15 57 H8Z M10 64 H50 V68 H10Z","833321")
  if n==5:s+=path("M4 91 Q30 94 49 88 L42 96 H13Z M26 90 V56 L10 88Z M29 61 L44 85 H29Z")
  if n==7:s+=path("M24 107 L30 76 24 65 41 47 28 66 35 76 32 107Z M9 72 Q21 51 41 68Z M19 56 Q36 28 56 51Z M4 107 L20 96 53 108Z")
  if n==10:
   for i in 4:s+=path("M%d %d q6 -1 7 4 q4 -7 11 -6 q-7 2 -11 9Z"%[rng.randi_range(1,39),10+i*8])
 else:
  # Iris, lotus, reeds and chrysanthemum.
  var colors={2:"695187",3:"c16565",6:"946137",9:"ca792b"}
  for i in 11:
   var x=rng.randi_range(4,55)
   s+=path("M29 112 Q%d 80 %d %d Q%d 77 35 112Z"%[x,x,rng.randi_range(29,77),x+7],"364f48",rng.randf_range(.44,.95))
  for p in [[19,31],[43,50],[22,69]]:
   if n==6:s+=path("M%d %d q0 -15 10 -23 l-7 24 -2 48Z"%p,colors[n])
   else:
    var count=17 if n==9 else 6
    for i in count:
     s+='<ellipse transform="translate(%d %d) rotate(%d)" cy="-7" rx="%d" ry="9" fill="#%s" opacity=".74"/>'%[p[0],p[1],360*i/count,2 if n==9 else 5,colors[n]]
    s+=spot(p[0],p[1],3,"ffcd70")
  if n==3:s+=path("M1 84 Q12 70 37 83 L25 85 38 86 Q25 94 1 84 M20 99 Q40 86 59 98 Q38 105 20 99","476653")
 return s

static func atlas():
 var svg='<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="1280" viewBox="0 0 640 640"><defs><linearGradient id="silk"><stop stop-color="#ac7443"/><stop offset=".13" stop-color="#f5d9aa"/><stop offset=".8" stop-color="#eac699"/><stop offset="1" stop-color="#b88050"/></linearGradient></defs>'
 for n in 12:
  svg+='<g transform="translate(%d %d)">'%[160*(n%4),160*(n/4)]
  svg+='<path fill="none" stroke="#bd8a42" d="M46 18 L80 5 114 18"/>'
  svg+='<rect x="44" y="17" width="72" height="134" fill="#915e39"/><rect x="47" y="19" width="66" height="130" fill="url(#silk)"/>'
  svg+=path("M48 20 H112 V28 H48Z M48 139 H112 V148 H48Z","926037",.6)
  svg+='<g transform="translate(50 28)">'+motif(n)+path("M49 100h6v7h-6Z",VERMILION)+'</g>'
  for y in [16,148]:
   svg+='<rect x="38" y="%d" width="84" height="6" rx="2" fill="#4b2517"/><rect x="44" y="%d" width="72" height="3" fill="#d29b60"/>'%[y,y+1]
  svg+='</g>'
 var im=Image.new()
 var err=im.load_svg_from_string(svg+'</svg>')
 assert(err==OK)
 return im
