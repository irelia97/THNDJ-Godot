extends SceneTree

func save_part(im,output,limit):
 im.convert(Image.FORMAT_RGBA8)
 var data=im.get_data()
 for i in range(3,data.size(),4):
  data[i]=clampi((int(data[i])-40)*255/200,0,255)
 im.set_data(im.get_width(),im.get_height(),false,Image.FORMAT_RGBA8,data)
 im=im.get_region(im.get_used_rect())
 im.fix_alpha_edges()
 var scale_factor=float(limit)/maxi(im.get_width(),im.get_height())
 im.resize(roundi(im.get_width()*scale_factor),roundi(im.get_height()*scale_factor),Image.INTERPOLATE_LANCZOS)
 assert(im.save_png(output)==OK)

func _initialize():
 save_part(Image.load_from_file("res://tools/dining34/stance.png"),"res://art/field/director_stance.png",512)
 for key in ["diners","food","ingredients","well"]:
  var sheet=Image.load_from_file("res://tools/dining34/"+key+".png")
  if key=="well":
   save_part(sheet,"res://art/field/well.png",512)
   continue
  var rows=[0,441,875,1254] if key=="diners" else [0,362,712,1086]
  var cols=[0,418,836,1254] if key=="diners" else [0,362,724,1086,1448]
  for y in 3:
   for x in range(cols.size()-1):
    var index=y*(cols.size()-1)+x
    var rect=Rect2i(cols[x],rows[y],cols[x+1]-cols[x],rows[y+1]-rows[y])
    save_part(sheet.get_region(rect),"res://art/dining/%s%d.png"%[key,index],256 if key=="diners" else 160)
 quit()
