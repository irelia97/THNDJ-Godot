extends SceneTree
# Art is kept outside the shipping pack. Preserve 4 directions x 4 event
# patterns, with four physical pixels per original sprite pixel.
const GROUPS=[
 ["小蜜蜂","蜂后","蝙蝠"],
 ["影牙巨龙","冰霜巨龙","坚甲兽"],
 ["史莱姆","蘑菇","小幽灵"],
 ["毛玉","鱼",""],
 ["拟态魔","",""],
 ["暗影之眼","魔剑","拟态门徒"]]
const LIMITS=[
 [[28,26,36],[29,25,28],[29,29,38]],
 [[86,70,84],[86,70,84],[51,36,38]],
 [[39,36,45],[28,38,45],[28,36,41]],
 [[27,30,44],[22,22,28],[]],
 [[28,32,43],[],[]],
 [[58,45,51],[29,35,41],[28,43,46]]]
func cel(im,group,row,col):
 var n=GROUPS[group][row]
 var cut:Image
 if col==1 or n=="魔剑":
  var key="b"+("鲤鱼王" if n=="鱼" else n)+".png"
  cut=combat.enemy(key).get_image().duplicate()
  cut.clear_mipmaps()
  cut.convert(Image.FORMAT_RGBA8)
  if col==1:cut.flip_x()
  elif n=="魔剑":cut.rotate_90(CLOCKWISE if col==0 else COUNTERCLOCKWISE)
 elif group>=4 and n!="暗影之眼":
  var xs=[0,418,836,1254] if group==4 else [0,428,815,1254]
  var ys=[0,376,804,1254] if group==4 else [0,298,655,1254]
  cut=im.get_region(Rect2i(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]))
 else:
  var slot=group if group!=3 else row
  var band=row if group!=3 else 3
  if n=="暗影之眼":
   slot=2
   band=3
  var source=sources[slot]
  var width=source.get_width()/2
  var height=source.get_height()/4
  var ys=[0,height,height*2,height*3,height*4]
  if slot==1:ys=[0,384,768,1110,1536]
  if slot==2:ys=[0,395,780,1180,1536]
  cut=source.get_region(Rect2i(width*(col/2),ys[band],width,ys[band+1]-ys[band]))
 var data=cut.get_data()
 for i in range(3,data.size(),4):
  data[i]=clampi((int(data[i])-36)*255/210,0,255)
 cut.set_data(cut.get_width(),cut.get_height(),false,Image.FORMAT_RGBA8,data)
 var rect=cut.get_used_rect()
 print(group," ",row," ",col," ",rect)
 cut=cut.get_region(rect)
 cut.fix_alpha_edges()
 var bounds=LIMITS[group][row]
 var scale=4.*minf(float(bounds[0])/rect.size.x,float(bounds[1])/rect.size.y)
 cut.resize(roundi(rect.size.x*scale),roundi(rect.size.y*scale),Image.INTERPOLATE_LANCZOS)
 return cut

func animate(src,n,col,k,cell,base):
 var side=col==1
 var out=Image.create(cell.x,cell.y,false,Image.FORMAT_RGBA8)
 var w=src.get_width()
 var h=src.get_height()
 var beat=sin(k*PI*.5)
 var up=cos(k*PI*.5)
 var flying=n in ["小蜜蜂","蜂后","蝙蝠","影牙巨龙","冰霜巨龙","暗影之眼"]
 var walker=n in ["拟态门徒","蘑菇","坚甲兽"]
 for y in cell.y:
  var v=1.+float(y-base)/h
  for x in cell.x:
   var u=.5+float(x-cell.x/2)/w
   var a=u
   var b=v
   if flying:
    var span=smoothstep(.4,.95,u) if side else smoothstep(.11,.49,absf(u-.5))
    if side:span*=1.-smoothstep(.22,.75,v)
    b+=.043*beat+.12*up*span
    a+=.034*up*span*(1. if u>.5 else -1.)
   elif walker:
    var foot=smoothstep(.67,.98,v)
    var sign_x=1 if u>.5 else -1
    b+=.065*foot*maxf(0.,beat*sign_x)-.022*absf(beat)*(1.-foot)
    a+=beat*(.075 if side else .036)*foot-.018*beat*(1.-foot)
   elif n=="史莱姆" or n=="毛玉":
    a+=.10*beat*(u-.5)
    b+=.10*beat*(1.-v)+.06*maxf(0.,-up)
   elif n=="小幽灵":
    a+=.05*beat*smoothstep(.36,1.,v)
    b+=.055*up
   elif n=="鱼":
    if side:b+=.13*beat*u*u+.03*up
    else:a+=.08*beat*pow(clampf(1.-v if col==0 else v,0.,1.),2.)+.02*up
   else:
    var angle=beat*(.08 if n=="魔剑" else .05)
    a+=angle*(v-.5)
    b+=.055*(1.-up)-angle*(u-.5)
   var ix=roundi(a*w)
   var iy=roundi(b*h)
   if ix>=0 and ix<w and iy>=0 and iy<h:out.set_pixel(x,y,src.get_pixel(ix,iy))
 return out

var combat=preload("res://scripts/battle_poses.gd").new()
var sources=[]
func _initialize():
 for i in 3:
  var src=Image.load_from_file("res://tools/field32/match%d.png"%i)
  src.convert(Image.FORMAT_RGBA8)
  sources.append(src)
 var preview=Image.create(1350,1250,false,Image.FORMAT_RGBA8)
 preview.fill(Color("273040"))
 for group in GROUPS.size():
  var im=null
  if group>=4:
   im=Image.load_from_file("res://tools/field32/%d.png"%group)
   im.convert(Image.FORMAT_RGBA8)
  for row in 3:
   var n=GROUPS[group][row]
   if n=="":continue
   var file="c"+n+".png"
   var cell=Image.load_from_file("res://assets/"+file).get_size()
   var sheet=Image.create(cell.x*4,cell.y*4,false,Image.FORMAT_RGBA8)
   for col in 3:
    var src=cel(im,group,row,col)
    for k in 4:
     var part=animate(src,n,col,k,cell,4*LIMITS[group][row][2])
     sheet.blit_rect(part,Rect2i(Vector2i.ZERO,cell),Vector2i(k,3 if col==2 else col)*cell)
     if k==0:
      var tile=part.get_region(part.get_used_rect())
      var f=minf(132./tile.get_width(),206./tile.get_height())
      var size=Vector2i(roundi(f*tile.get_width()),roundi(f*tile.get_height()))
      tile.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
      var index=[0,3,6,9,11,12][group]+row
      preview.blend_rect(tile,Rect2i(Vector2i.ZERO,size),Vector2i(450*(index%3)+150*col+75,250*(index/3)+125)-size/2)
     if col==1:
      part.flip_x()
      sheet.blit_rect(part,Rect2i(Vector2i.ZERO,cell),Vector2i(k,2)*cell)
   assert(sheet.save_png("res://art/field/foes/"+file)==OK)
 preview.save_png("res://verification/reports/foes32.png")
 quit()

