extends SceneTree
func _initialize():
 var walk=preload("res://scripts/party_walk.gd").new()
 var sheet=Image.create(800,960,false,Image.FORMAT_RGBA8)
 var i=0
 for name in walk.ROWS:
  var im=walk.build(name).get_image()
  for d in 4:
   sheet.blit_rect(im,Rect2i(160 if d==2 else 0,240*(1 if d==2 else d),160,240),Vector2i(i*160,d*240))
  i+=1
 sheet.save_png("res://verification/reports/feet-base.png")
 quit()
