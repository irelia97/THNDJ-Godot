extends RefCounted
# Isolate before mipmapping, so no neighbouring sleeve or sword bleeds in.
static var sources={}
static var cache={}
static func tile(name,rect):
 if not sources.has(name):
  var source=preload("res://scripts/hd_image.gd").art("res://art/battle/"+name+".png")
  source.convert(Image.FORMAT_RGBA8)
  sources[name]=source
 var key=[name,rect]
 if not cache.has(key):
  var im=sources[name].get_region(rect)
  if name=="youmu_pair":
   var data=im.get_data()
   for i in range(3,data.size(),4):data[i]=clampi((int(data[i])-42)*255/196,0,255)
   im.set_data(im.get_width(),im.get_height(),false,Image.FORMAT_RGBA8,data)
  im.fix_alpha_edges()
  im.generate_mipmaps()
  cache[key]=ImageTexture.create_from_image(im)
 return cache[key]

static func sample(tex,scale,pin,flip):
 return [tex,tex.get_size()*scale,1.-pin if flip else pin,flip,Rect2(Vector2.ZERO,tex.get_size())]

static func draw(h,s,foot):
 var box=Rect2(foot-s[1]*Vector2(s[2],1.),s[1])
 if s[3]:box.size.x*=-1.
 h.draw_texture_rect(s[0],box,false)
 return box

const BLADE=[
 [72,0,188,313],[355,5,220,308],[653,23,268,292],[975,18,253,295],
 [43,315,234,312],[367,317,225,320],[628,348,310,281],[952,315,290,313],
 [24,632,246,292],[287,642,332,273],[631,654,320,253],[952,632,259,294],
 [62,929,204,325],[370,930,201,324],[651,930,238,324],[995,930,202,324]]
const SPELL=[
 [40,18,233,289],[336,0,264,308],[617,27,302,281],[919,23,328,282],
 [52,317,225,303],[355,316,253,303],[650,320,270,300],[983,306,258,314],
 [23,631,288,303],[370,622,239,300],[624,631,318,267],[1000,626,242,313],
 [25,942,284,303],[325,953,302,278],[642,971,290,268],[997,940,219,303]]
static func blade(key,height,flip):
 var c=BLADE[key]
 var pin=[.5,.54,.59,.56,.5,.5,.6,.57,.48,.68,.63,.6,.52,.52,.5,.51][key]
 return sample(tile("qblade",Rect2i(c[0],c[1],c[2],c[3])),height/310.,pin,flip)

static func spell(key,height,flip):
 var c=SPELL[key]
 var pin=[.45,.49,.5,.56,.45,.46,.46,.42,.56,.46,.59,.5,.61,.55,.47,.43][key]
 return sample(tile("qspell",Rect2i(c[0],c[1],c[2],c[3])),height/(272. if key<8 else 290.),pin,flip)

# Different body language for every costume. Columns are stagger, settle, flight.
const REACT=[
 [[85,0,242,258],[431,0,255,260],[833,0,365,262]],
 [[98,262,226,245],[461,262,225,245],[838,264,315,243]],
 [[73,507,255,255],[440,507,260,255],[806,507,402,244]],
 [[84,762,251,250],[449,762,265,250],[781,751,427,256]],
 [[94,1012,219,242],[454,1012,243,242],[807,1007,389,247]]]
static func hit(id,phase,height,flip):
 var c=REACT[id-1][phase]
 var tex=tile("qreact",Rect2i(c[0],c[1],c[2],c[3]))
 var reference=[278.,262.,280.,266.,274.][id-1]
 if phase==2:reference=tex.get_width()/1.15
 return sample(tex,height/reference,.5 if phase==2 else [.46,.43,.46,.43,.5][id-1],flip)
