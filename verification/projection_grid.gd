extends SceneTree
func _initialize():
 var folder="res://verification/reports/projection/"
 var ids=Array(DirAccess.get_files_at(folder)).filter(func(n):return n.is_valid_int() or n.get_basename().is_valid_int())
 var maps=[]
 for name in ids:maps.append(int(name.get_basename()))
 maps.sort()
 for i in range(0,maps.size(),16):
  var board=Image.create(1280,720,false,Image.FORMAT_RGB8)
  var batch=maps.slice(i,i+16)
  for j in batch.size():
   var src=Image.load_from_file(folder+str(batch[j])+".webp")
   src.convert(Image.FORMAT_RGB8)
   src.resize(320,180,Image.INTERPOLATE_LANCZOS)
   board.blit_rect(src,Rect2i(0,0,320,180),Vector2i(j%4*320,int(j/4)*180))
  print(batch)
  board.save_webp(folder+"grid-"+str(i)+".webp",true,.96)
 quit()
