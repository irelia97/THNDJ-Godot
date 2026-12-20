extends SceneTree

func _initialize():
 var people=preload("res://scripts/field_people.gd").new()
 var names=["天子","衣玖","美铃","勇仪","萃香","小萃香","莲子","梅莉"]
 var page=Image.create(8*200,240*names.size(),false,Image.FORMAT_RGBA8)
 for j in names.size():
  var file="c"+names[j]+".png"
  var sheet=people.sheet(file).get_image()
  var cell=sheet.get_size()/4
  for d in 4:
   var poses=[]
   for p in 4:
    var frame=sheet.get_region(Rect2i(Vector2i(p,d)*cell,cell))
    var box=frame.get_used_rect()
    assert(box.position.x>0 and box.end.x<cell.x and abs(box.end.y-cell.y+14)<=2,str(file))
    poses.append(frame.get_data())
    var index=[0,1,3,12,13,15,4,5].find(d*4+p)
    if index>=0:page.blit_rect(frame,Rect2i(Vector2i.ZERO,cell),Vector2i(index*200+(200-cell.x)/2,j*240+240-cell.y))
   if j<6 or d in [1,2]:assert(poses[0]!=poses[1],str(file))
   if j==0 or (j<6 and d in [0,3]):assert(poses[1]!=poses[3],str(file))
   if j==0:
    var upper=Rect2i(Vector2i.ZERO,Vector2i(cell.x,cell.y*3/4))
    var first=sheet.get_region(Rect2i(Vector2i(1,d)*cell,cell))
    var other=sheet.get_region(Rect2i(Vector2i(3,d)*cell,cell))
    assert(first.get_region(upper).get_data()!=other.get_region(upper).get_data())
  assert(sheet.save_png("res://verification/reports/cast-%d.png"%j)==OK)
 page.resize(800,960,Image.INTERPOLATE_LANCZOS)
 assert(page.save_png("res://verification/reports/chapter-step-check.png")==OK)
 print("Cast walk OK")
 quit()
