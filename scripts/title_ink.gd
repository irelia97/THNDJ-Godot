extends RefCounted
# Coordinates follow the source picture commands (640 x 480). The lettering is
# hand-set in paths because regular type replaces the long, narrow seal strokes.
const TITLES={
 "cine_pictures_第一章开始.jpg":[1,603,448,205,174,1.55,1.59,338,392,1.42],
 "p第一章-字幕.jpg":[1,32,32,68,41,1.,1.,68,3,1.],
 "p第二章开幕.jpg":[2,32,32,68,41,1.,1.,68,3,1.],
 "p第二章结束.jpg":[2,603,448,202,175,1.06,1.09,338,392,1.42]
}
const SHOP=["电脑.jpg","电脑选项1.jpg","电脑选项2.jpg"]
const SEAL={
 "逝":"M1 1L6 4 M0 9H6V35Q6 42 0 47 M5 40Q9 47 19 47H32 M9 5H16 M12 1V33Q12 39 9 41 M9 14L16 11 M31 1L21 3V23Q21 36 17 42 M21 10H32 M28 10V43",
 "者":"M4 4H20 M15 1V11 M1 11H30 M29 1Q13 13 10 27T0 47 M28 17V38Q28 47 21 47Q13 47 13 38V21Q13 17 17 17H28 M13 24H28",
 "的":"M5 0L2 4 M1 4H10V39Q10 47 6 47Q1 47 1 39Z M1 11H10 M19 0Q19 8 14 13 M19 4H28V27Q28 40 22 46 M17 12L23 18",
 "利":"M3 3L16 0 M0 8H19 M10 2V47 M10 12Q5 15 5 25T0 45 M10 12Q15 15 15 25T20 45 M22 4V34 M29 0V32Q29 43 25 47",
 "刃":"M2 2H30V27Q30 42 23 47 M15 2Q14 35 1 47 M6 10L20 17",
 "秘":"M2 2L11 0 M0 8H13 M7 2V46 M7 12Q2 13 2 23V45 M7 12Q12 13 12 23V45 M17 3V16 M22 1V11 M31 2V9 M27 3Q27 15 16 39 M17 9C17 28 29 25 30 47",
 "封":"M2 4H13 M1 11H14 M8 0V11 M2 20H13 M8 15V44 M1 47L16 42 M17 7H31 M20 14L24 20 M27 0V30Q27 42 20 47",
 "鬼":"M14 0L10 3 M5 2H26V7Q26 17 15 17Q5 17 5 7Z M5 8H26 M16 2V17 M12 17C7 25 16 39 0 47 M19 17C15 33 25 38 33 47 M28 18L23 28Q31 30 32 27L29 23",
 "隐":"M1 47V1H9L5 9Q13 26 2 37 M14 3L19 1H29L25 5 M16 5H30 M14 9H29V15H13 M14 12H29 M11 19H31 M16 19Q16 28 11 31 M20 21Q20 29 31 31 M25 21V26 M30 21V25 M17 31Q16 36 32 47",
 "之":"M3 3H29 M13 0L17 3 M26 3Q1 18 0 46 M3 34Q9 46 19 46H31",
 "城":"M0 6H8 M4 1V44 M0 46L9 43 M9 47Q13 42 13 28V5H29 M14 12H18V32Q18 40 15 43 M22 1V47 M28 0L30 3 M29 9Q16 20 19 47 M26 13Q27 40 32 47"
}
const SCRIPT="M14 11Q23 -2 13 0C-6 4 -6 29 35 26 M24 0L25 23 M40 0V24 M26 14C10 12 29 7 33 11Q39 14 45 11 M65 24L56 0Q52 26 45 24C38 23 55 7 64 15 M74 28L72 0 M73 4Q88 -7 85 16Q76 7 73 11 M94 6C82 6 96 -3 110 2Q122 6 131 2 M105 3L106 24 M99 2Q101 8 94 6 M133 2Q112 -4 114 9Q115 13 129 10 M120 0V24 M131 15C115 8 106 25 126 23Q140 20 149 24 M137 0V28 M138 3Q154 -8 148 15L138 11Q147 24 156 27 M162 0H165L164 24L163 0H164V14"

static func glow(path,width,color="#fffef2",halo="#fffbbd"):
 var s=""
 for layer in [[6.,.065],[4.,.12],[2.,.23],[.8,.35],[0.,1.]]:
  s+='<path d="%s" stroke="%s" stroke-width="%s" stroke-opacity="%s"/>'%[path,color if layer[0]==0. else halo,width+layer[0],layer[1]]
 return s

static func title(row):
 var s='<rect width="640" height="480" fill="#040305"/><path d="M0 %dH640 M%d 0V480" stroke="#ff901e" stroke-width="2.8"/>'%[row[2],row[1]]
 var phrase="逝者的利刃" if row[0]==1 else "秘封的鬼隐之城"
 for i in phrase.length():
  s+='<g transform="translate(%s %s) scale(%s %s)">%s</g>'%[row[3]+53*i*row[5],row[4],row[5],row[6],glow(SEAL[phrase[i]],1.95)]
 var path=SCRIPT+(" M169 0H172L171 24L170 0H171V14" if row[0]==2 else "")
 return s+'<g transform="translate(%s %s) scale(%s)">%s</g>'%[row[7],row[8],row[9],glow(path,1.15)]
const LABELS={
 "网":"M2 34V3H33V34H28 M7 9L15 26 M15 9L7 26 M20 9L28 26 M28 9L20 26",
 "络":"M10 1L3 13H10 M14 9L3 24L13 22 M2 32L13 29 M22 1L16 11 M21 5H32Q29 14 16 20 M20 8Q24 16 35 19 M18 23H32V33H18Z",
 "商":"M16 1L19 5 M1 6H35 M10 7L13 13 M26 7L23 13 M4 34V13H32V34H28 M14 15L9 20 M22 15L27 20 M12 22H24V31H12Z",
 "店":"M18 1L21 5 M34 6H6V18Q6 28 2 33 M21 10V22 M21 15H33 M12 23H31V33H12Z",
 "温":"M2 3L8 8 M2 14L8 18 M8 23L3 33 M14 3H31V16H14Z M14 9H31 M12 32V21H32V32 M19 21V32 M25 21V32 M9 33H35",
 "馨":"M1 4H17 M9 1V9 M3 8H16 M2 20L4 12H16V16H4 M10 12V16 M19 9L22 3H29V8H34 M20 11H32Q30 17 19 19 M22 12Q24 17 34 19 M2 20H34 M10 20L12 24 M25 20L23 24 M1 24H35 M7 25V34H29V25 M8 29H28 M17 18V20",
 "提":"M2 9H13 M8 2V34H4 M2 23L12 18 M17 3H31V15H17Z M17 9H31 M14 20H35 M24 20V32 M24 26H33 M18 24L13 34 M17 28Q20 34 34 33",
 "示":"M6 4H30 M2 13H34 M18 14V33H12 M9 20L2 31 M27 20L34 31"
}
const BRAND="M0 0L11 24L22 0 M29 0V1 M29 8V24 M49 8H37V24H49 M56 24V8H63 M70 8H83V24H70Z M104 8H91V16H104V24H91 M112 8H125V24H112Z M133 24V0H140 M130 8H139 M147 2V24H153 M145 8H153 M168 24V0L179 17L190 0V24 M198 0V1 M198 8V24 M206 24V8H219V24 M240 0V24H227V8H240 M248 8H261V24H248Z M268 8L274 24L280 12L286 24L292 8 M312 8H300V16H312V24H300"
static func computer(choice):
 var s='<defs><radialGradient id="blue" r="76%"><stop stop-color="#010020"/><stop offset=".5" stop-color="#020d5a"/><stop offset="1" stop-color="#006dea"/></radialGradient></defs><rect width="640" height="480" fill="url(#blue)"/>'
 var rng=RandomNumberGenerator.new()
 rng.seed=8013
 for j in 4:
  var path=""
  for i in 170:
   var x=rng.randi_range(-85,635)
   var y=rng.randi_range(-70,475)
   var w=rng.randi_range(20,135)
   var h=rng.randi_range(19,110)
   if abs(x+w/2-320)<135 and abs(y+h/2-240)<145 and j>0:continue
   path+="M%d %dh%dv%dh-%dZ"%[x,y,w,h,w]
  s+='<path d="%s" stroke="%s" stroke-opacity=".28" stroke-width=".62"/>'%[path,["#143bf2","#3398ff","#84dfff","#43baff"][j]]
 for i in 2:
  var phrase=["网络商店","温馨提示"][i]
  var color="#0a18dc" if choice==i+1 else "#ffffff"
  for j in 4:
   s+='<g transform="translate(%d %d)">%s</g>'%[234+j*41,143+136*i,glow(LABELS[phrase[j]],2.05 if phrase[j]=="馨" else 3.45,color,"#fffce4")]
 return s+'<g transform="translate(274 421) scale(1.064 1)">%s</g>'%glow(BRAND,5.,"#ffffff","#b9f4ff")+glow("M264 455H622",2.2,"#ffffff","#b9f4ff")

static func key(n):
 if TITLES.has(n):return n
 if n.ends_with(".jpg") and "电脑" in n:
  var name=n.trim_prefix("cine_pictures_").trim_prefix("p")
  if name in SHOP:return name
 return ""

static func render(name):
 var paths=title(TITLES[name]) if TITLES.has(name) else computer(SHOP.find(name))
 var svg='<svg xmlns="http://www.w3.org/2000/svg" width="640" height="480" fill="none" stroke-linecap="round" stroke-linejoin="round">'+paths+'</svg>'
 var img=Image.new()
 if img.load_svg_from_string(svg,4.)!=OK:return null
 img.generate_mipmaps()
 var tex=ImageTexture.create_from_image(img)
 tex.set_size_override(Vector2i(640,480))
 return tex
