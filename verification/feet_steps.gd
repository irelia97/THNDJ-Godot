extends SceneTree
func _initialize():
 var walk=preload("res://scripts/party_walk.gd").new()
 var sheet=Image.create(1600,1440,false,Image.FORMAT_RGBA8)
 var i=0
 for name in ["c妹红.png","c妹红-幻想乡.png"]:
  walk.build(name)
  for d in [1,0,3]:
   for tick in 10:
    var im=walk.sheets[name][tick%5].get_image()
    sheet.blit_rect(im,Rect2i(tick/5*160,240*d,160,240),Vector2i(tick*160,i*240))
   i+=1
 sheet.save_png("res://verification/reports/feet-steps.png")
 quit()
