extends RefCounted

# Keep the original four pattern indices for event commands and saves.
# Subframes between those indices carry the planted and swinging legs.
const ROWS={
 "c妹红.png":0,"c妖梦.png":1,"c妹红-幻想乡.png":2,
 "c辉夜.png":3,"c辉夜-幻想乡（2）.png":4,"c幽幽子.png":5
}
const RATE=[.96,1.04,.96,1.,1.,.88]
const PHASES=5
const HEIGHT=[216,207,216,213,213,220]
const CELL=Vector2i(160,240)
# Adjust proportions once at atlas creation, never while advancing a step.
# The crown and the sole line remain fixed across all stride atlases.
var head_scale=0.92
func fit_head(tile:Image,neck:float,axis:float=.5,ratio:float=head_scale)->Image:
 if ratio==1.:return tile
 var w=tile.get_width()
 var h=tile.get_height()
 var split=roundi(h*neck)
 var top=roundi(split*ratio)
 var narrow=roundi(w*ratio)
 var out=Image.create(w,h,false,Image.FORMAT_RGBA8)
 var head=tile.get_region(Rect2i(0,0,w,split))
 head.resize(narrow,top,Image.INTERPOLATE_LANCZOS)
 out.blit_rect(head,Rect2i(Vector2i.ZERO,head.get_size()),Vector2i(roundi((w-narrow)*axis),0))
 var body=tile.get_region(Rect2i(0,split,w,h-split))
 body.resize(w,h-top,Image.INTERPOLATE_LANCZOS)
 out.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),Vector2i(0,top))
 # Ease back to the unmodified shoulder width just below the jaw.
 var band=roundi(h*.09)
 out.fill_rect(Rect2i(0,top,w,band),Color.TRANSPARENT)
 for y in band:
  var line=body.get_region(Rect2i(0,y,w,1))
  var span=roundi(lerpf(narrow,w,smoothstep(0.,band,y)))
  line.resize(span,1,Image.INTERPOLATE_BILINEAR)
  out.blit_rect(line,Rect2i(0,0,span,1),Vector2i(roundi((w-span)*axis),top+y))
 return out

var images={}
var sheets={}

func clean(part):
 var pixels=part.get_data()
 for i in range(3,pixels.size(),4):
  pixels[i]=clampi((int(pixels[i])-34)*255/204,0,255)
 part.set_data(part.get_width(),part.get_height(),false,Image.FORMAT_RGBA8,pixels)
 part=part.get_region(part.get_used_rect())
 part.fix_alpha_edges()
 return part

# Knees move under the skirt while the hands, face and highlights stay
# registered to the spine. Project the fabric from waist to hem, leaving
# the soles planted. Only bake the moving portion, once per costume.
func gown(rest:Image,dir:int,tick:int)->Image:
 if tick==0:return rest
 var out=rest.duplicate()
 var side=dir==1
 var angle=TAU*tick/(PHASES*4.)
 var reach=sin(angle)
 var stride=reach*reach
 var knee=.5+.19*reach
 var waist=157
 for y in range(waist,226):
  var t=float(y-waist)/(225-waist)
  var drape=t*t*(3.-2.*t)
  var spread=(.105 if side else .032)*stride*drape
  var sweep=(-3.5*stride if side else 2.8*reach)*drape
  for x in range(10,154):
   var dx=(x-80.-sweep)/(1.+spread)
   var sx=clampf(80.+dx,0.,158.)
   var across=.5+dx/110.
   var arch=1.-smoothstep(.0,.43,absf(across-knee))
   var lift=stride*arch*4.2*sin(PI*t)
   var sy=y+lift
   var i=floori(sx)
   var j=floori(sy)
   var a=rest.get_pixel(i,j).lerp(rest.get_pixel(i+1,j),sx-i)
   var b=rest.get_pixel(i,j+1).lerp(rest.get_pixel(i+1,j+1),sx-i)
   out.set_pixel(x,y,a.lerp(b,sy-j))
 return out

# Keep one planted foot at y=226. The other shoe passes under the pleats.
# The side view layers a second, shaded shoe behind the nearer foot.
func director_step(rest,dir,angle):
 if angle==0.:return rest
 var out=Image.create(160,240,false,Image.FORMAT_RGBA8)
 var side=dir==1
 var stride=sin(angle)
 var pass_height=cos(angle)
 var center=[74,70,0,83][dir]
 var cut=212 if side else 211
 for sign in [-1,1]:
  var start=52 if side else center+mini(0,sign*20)
  var shoe=rest.get_region(Rect2i(start,cut,36 if side else 20,226-cut))
  if side and sign<0:
   for x in shoe.get_width():
    for y in shoe.get_height():
     var c=shoe.get_pixel(x,y)
     shoe.set_pixel(x,y,Color(c.darkened(.28),c.a))
  var dx=roundi(sign*stride*11.) if side else 0
  var lift=roundi(maxf(0.,pass_height*sign)*absf(stride)*9.)
  out.blend_rect(shoe,Rect2i(Vector2i.ZERO,shoe.get_size()),Vector2i(start+dx,cut-lift))
 # A slight dip at contact. The sword follows the hand as one rigid piece.
 var dip=roundi(2.*stride*stride)
 var lean=0 if side else roundi(1.6*stride)
 var lag=sin(angle-.35)+.343
 for y in 226:
  var t=smoothstep(135.,213.,float(y))
  var shift=roundi(lean*(1.-t)+t*(-3.*stride*stride if side else 3.*lag))
  var drop=roundi(dip*(1.-t))
  if y>=cut:
   if dir==3:out.blit_rect(rest,Rect2i(107,y,53,1),Vector2i(107+lean,y))
   else:out.blit_rect(rest,Rect2i(0,y,51,1),Vector2i(lean,y))
   continue
  var line=clampi(y-drop,0,225)
  if dir!=3 and y>160:
   out.blit_rect(rest,Rect2i(0,line,51,1),Vector2i(lean,y))
   out.blend_rect(rest,Rect2i(51,line,109,1),Vector2i(51+shift,y))
  else:out.blend_rect(rest,Rect2i(0,line,160,1),Vector2i(shift,y))
 return out

func director_pose(dir):
 if not images.has("director"):
  images.director=preload("res://scripts/hd_image.gd").art("res://art/field/director.png")
  images.director.convert(Image.FORMAT_RGBA8)
 var piece=clean(images.director.get_region(Rect2i([0,2,2,4][dir]*362+16,22,335,635)))
 var w=mini(156,roundi(231.*piece.get_width()/piece.get_height()))
 piece.resize(w,220,Image.INTERPOLATE_LANCZOS)
 var frame=Image.create(160,240,false,Image.FORMAT_RGBA8)
 frame.blit_rect(piece,Rect2i(0,0,w,220),Vector2i((160-w)/2,6))
 return frame

func standing(row,dir,pose=0):
 if row==5:return director_pose(dir)
 var lead=row in [0,2]
 var name=("red78" if row==2 else "orange78") if lead else ("team" if row==1 else "princess")
 if not images.has(name):
  images[name]=preload("res://scripts/hd_image.gd").art("res://art/field/"+name+".png")
  images[name].convert(Image.FORMAT_RGBA8)
 var d=[0,1,1,2][dir]
 var xs=[0,281] if row==2 else [0,340]
 var ys=[0,366,711,1094] if row==2 else [0,408,806,1254]
 var band=d
 var col=pose
 if lead and d!=1:
  xs=[0,281,557,823,1086] if row==2 else [0,330,628,956,1254]
 if not lead:
  col=d*2
  xs=[45,296,542,775,1025,1252,1515] if row==1 else [0,254,511,760,1010,1271,1536]
  ys=[0,318,633,993] if row==1 else [10,490,1008]
  band=row if row==1 else row-3
 var piece=clean(images[name].get_region(Rect2i(xs[col],ys[band],xs[col+1]-xs[col],ys[band+1]-ys[band])))
 var width=mini(CELL.x-4,roundi(float(HEIGHT[row])*piece.get_width()/piece.get_height()))
 if lead and d==1:width=138 if row==2 else 132
 piece.resize(width,HEIGHT[row],Image.INTERPOLATE_LANCZOS)
 if row==2:piece=fit_head(piece,.46,[.42,.39,.5][d])
 elif row==1:piece=fit_head(piece,.44,.42 if d==1 else .5)
 var shift=0
 if d==1:shift=10 if row>=2 else 12
 elif lead and d==0:shift=([10,10,10,10] if row==2 else [10,9,10,10])[pose]
 elif lead and d==2:shift=[0,2,1,1][pose]
 var w=piece.get_width()
 var at=Vector2i(clampi((CELL.x-w)/2+shift,1,CELL.x-w-1),226-piece.get_height())
 var frame=Image.create(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
 frame.blit_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),at)
 if row==4:
  # Match the white outfit's 80px crown-to-chin span. Use the cell margins for the bangs.
  var strip=Rect2i(0,at.y,CELL.x,HEIGHT[row])
  var fitted=fit_head(frame.get_region(strip),.38,.5,80./75.)
  frame.blit_rect(fitted,Rect2i(Vector2i.ZERO,fitted.get_size()),strip.position)
 return frame

# Offset each leg from the hip through knee to heel. The trailing heel
# rises before the knee passes the planted leg, then settles at contact.
func profile(rest:Image,row:int,angle:float)->Image:
 var red=row==2
 var hip=138 if red else 169
 var arm_x=82 if red else 84
 var cuff=165 if red else 162
 var base=rest.duplicate()
 var arm=Image.create(40,72,false,Image.FORMAT_RGBA8)
 # Keep the ponytail and belt behind the swinging sleeve.
 for y in range(103,cuff):
  var radius=11 if y<124 or y>143 else 9
  var center=arm_x+(2 if y>=138 else 0)
  var left=center-radius
  arm.blit_rect(rest,Rect2i(left,y,2*radius,1),Vector2i(20-radius,y-103))
  if y<121:continue
  for x in range(left,center+radius):
   var color=rest.get_pixel(61+(x%2),y)
   if red and y>134:color=rest.get_pixel(77+(x-left)/2,y+32)
   if red and y<131:color=Color("f1deda").lerp(Color("ac8591"),(x-left)/24.)
   if not red and y<136:color=Color("f8d2b2")
   if x>89 and y<140:color=Color.TRANSPARENT
   base.set_pixel(x,y,color)
 var torso=base.duplicate()
 torso.fill_rect(Rect2i(38,hip,63,226-hip),Color.TRANSPARENT)
 var leg=base.get_region(Rect2i(40,hip,60,226-hip))
 var far=leg.duplicate()
 var pixels=far.get_data()
 for j in range(0,pixels.size(),4):
  for c in 3:pixels[j+c]=pixels[j+c]*4/5
 far.set_data(60,226-hip,false,Image.FORMAT_RGBA8,pixels)
 var out=Image.create(160,240,false,Image.FORMAT_RGBA8)
 for sign_dir in [-1,1]:
  var reach=sin(angle)*sign_dir
  var swing=maxf(0.,cos(angle)*sign_dir)
  var lift=roundi(swing*(12.-3.*reach))
  var knee=-11.*swing-9.*reach
  var heel=-25.*reach+4.*swing
  var source=far if sign_dir<0 else leg
  var high=226-hip-lift
  for y in high:
   var t=float(y)/high
   var dx=lerpf(0.,knee,t*2.) if t<.5 else lerpf(knee,heel,smoothstep(.5,.88,t))
   var sy=y+roundi(lift*smoothstep(.14,.68,t))
   out.blend_rect(source,Rect2i(0,sy,60,1),Vector2i(40+roundi(dx),hip+y))
 out.blend_rect(torso,Rect2i(0,0,160,240),Vector2i.ZERO)
 # Swing the near arm opposite the foot, bending the elbow on the way forward.
 var swing=sin(angle)
 for y in range(103,cuff):
  var t=float(y-103)/(cuff-103)
  var dx=swing*19.*t+minf(0.,swing)*6.*t*t
  var dy=roundi(6.*swing*swing*t)
  out.blend_rect(arm,Rect2i(0,y-103,40,1),Vector2i(arm_x-20+roundi(dx),y-dy))
 return out

func facing(rest:Image,row:int,dir:int,angle:float)->Image:
 var out=rest.duplicate()
 var hip=176 if row==0 else 159
 var split=80
 var reach=sin(angle)
 var weight=cos(angle)
 out.fill_rect(Rect2i(47,hip,66,226-hip),Color.TRANSPARENT)
 for side in [-1,1]:
  var x=split-33 if side<0 else split
  var forward=side*reach*(1 if dir==0 else -1)
  var lift=roundi(maxf(0.,-10.*forward+12.*side*weight))
  var high=226-hip-lift
  for y in high:
   var t=float(y)/high
   var sy=hip+y+roundi(lift*smoothstep(.08,.75,t))
   var dx=roundi((-3.*weight+side*forward*2.)*smoothstep(0.,.85,t))
   out.blend_rect(rest,Rect2i(x,sy,33,1),Vector2i(x+dx,hip+y))
 return out

func build(name):
 var row=ROWS[name]
 var pair=[]
 var phases=PHASES
 var rests={}
 for d in [0,1,3]:rests[d]=standing(row,d)
 # Use the drawn counter-swing, including cuffs and hands, on both vertical views.
 var steps={}
 if row in [0,2]:
  for d in [0,3]:steps[d]=[rests[d],standing(row,d,1),rests[d],standing(row,d,3)]
 for half in phases:
  var atlas=Image.create(640,960,false,Image.FORMAT_RGBA8)
  for dir in [0,1,3]:
   for phase in 4:
    var tick=phase*phases+half
    var frame:Image
    var angle=TAU*tick/(phases*4.)
    if row==5:frame=director_step(rests[dir],dir,angle)
    elif row in [1,3,4]:
     frame=gown(rests[dir],dir,tick)
    elif dir==1:frame=profile(rests[dir],row,angle)
    else:
     var pose=posmod(roundi(float(tick)/phases),4)
     frame=facing(steps[dir][pose],row,dir,angle)
    var rect=Rect2i(Vector2i.ZERO,CELL)
    atlas.blit_rect(frame,rect,Vector2i(phase,dir)*CELL)
    if dir==1:
     frame=frame.duplicate()
     frame.flip_x()
     atlas.blit_rect(frame,rect,Vector2i(phase,2)*CELL)
  atlas.fix_alpha_edges()
  atlas.generate_mipmaps()
  var texture=ImageTexture.create_from_image(atlas)
  texture.set_size_override(Vector2i(128,192))
  texture.set_meta("stride_rate",RATE[row])
  texture.set_meta("walk_name",name)
  pair.append(texture)
 sheets[name]=pair
 # A true standing pose has both feet down, unlike the passing pose at phase zero.
 var idle=pair[0].get_image()
 idle.clear_mipmaps()
 for dir in 4:
  var rest=rests[1 if dir==2 else dir].duplicate()
  if dir==2:rest.flip_x()
  idle.blit_rect(rest,Rect2i(Vector2i.ZERO,CELL),Vector2i(0,240*dir))
 idle.generate_mipmaps()
 var still=ImageTexture.create_from_image(idle)
 still.set_size_override(Vector2i(128,192))
 still.set_meta("stride_rate",RATE[row])
 still.set_meta("walk_name",name)
 idle_sheets[name]=still
 return still

var idle_sheets={}

func apply(sprite,dir,progress):
 var name=sprite.texture.get_meta("walk_name","")
 if sheets.has(name):
  var variants=sheets[name].size()
  var tick=posmod(floori(progress*variants),variants)
  sprite.texture=idle_sheets[name] if progress<0. else sheets[name][tick]
 sprite.frame=dir*4+posmod(floori(maxf(0.,progress)),4)

