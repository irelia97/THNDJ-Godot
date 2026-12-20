extends SceneTree

func _initialize():
 var people=preload("res://scripts/field_people.gd").new()
 var names=[]
 for key in people.PEOPLE:
  if people.PEOPLE[key][0].begins_with("nao_"):names.append(key)
 names.append_array(["c小蛇.png","c蝎子.png"])
 var page=Image.create(160*8,240*11,false,Image.FORMAT_RGBA8)
 for j in names.size():
  var file=names[j]
  var tex=people.sheet(file) if j<9 else people.foe_sheet(file)
  var sheet=tex.get_image()
  var cell=sheet.get_size()/4
  for d in 4:
   var poses=[]
   for p in 4:
    var frame=sheet.get_region(Rect2i(Vector2i(p,d)*cell,cell))
    var box=frame.get_used_rect()
    assert(box.has_area() and box.position.x>0 and box.end.x<cell.x,str(file))
    if j<9:assert(abs(box.end.y-226)<=2,str(file))
    poses.append(frame.get_data())
    var index=[0,1,3,12,13,15,4,5].find(4*d+p)
    if index>=0:
     if j>=9:frame.resize(156,156,Image.INTERPOLATE_LANCZOS)
     page.blit_rect(frame,Rect2i(Vector2i.ZERO,frame.get_size()),Vector2i(index*160,j*240+240-frame.get_height()))
   assert(poses[0]!=poses[1] and poses[1]!=poses[2],str(file))
   if j<9 and d in [0,3]:assert(poses[1]!=poses[3],str(file))
  print("Checked ",str(file))
  assert(sheet.save_png("res://verification/reports/stride-%d.png"%j)==OK)
 page.resize(768,1584,Image.INTERPOLATE_LANCZOS)
 assert(page.save_png("res://verification/reports/stride-check.png")==OK)
 print("Walk sheets OK")
 quit()
