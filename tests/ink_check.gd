extends SceneTree
func _initialize():
 run.call_deferred()

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://ink_check_"+str(Time.get_ticks_usec())
 root.add_child(g)
 g.set_process(false)
 var sheet=Image.create(11*68,17*68,false,Image.FORMAT_RGBA8)
 var hashes={}
 var i=0
 for n in JSON.parse_string(FileAccess.get_file_as_string("res://tools/icon_names.json")):
  var texture=g.artwork(n)
  var im=texture.get_image()
  assert(im.get_size()==Vector2i(256,256),n)
  assert(texture.get_size()==Vector2(24,24),n)
  im.clear_mipmaps()
  var k=hash(im.get_data())
  if hashes.has(k):print("duplicate ",n," ",hashes[k])
  hashes[k]=n
  im.resize(64,64,Image.INTERPOLATE_LANCZOS)
  sheet.blit_rect(im,Rect2i(0,0,64,64),Vector2i(i%11,i/11)*68)
  i+=1
 assert(sheet.save_png("res://verification/reports/ink-icons.png")==OK)
 print("Icons: ",i," distinct: ",hashes.size())
 assert(hashes.size()==187)
 # Exercise the replacement sheets and still verify every original in classic mode.
 for name in g.field_art.detail.EVENTS:
  var sheet_hd=g.tex(name)
  var pixels=sheet_hd.get_image()
  assert(Vector2(pixels.get_size())==sheet_hd.get_size()*4,name)
  var cell_size=Vector2i(pixels.get_size()/4)
  for col in 4:
   var states={}
   for row in 4:
    var part=pixels.get_region(Rect2i(Vector2i(col,row)*cell_size,cell_size))
    assert(part.get_used_rect().has_area(),name)
    states[hash(part.get_data())]=true
   if name in g.field_art.detail.EVENTS.slice(0,6):assert(states.size()==4,name)
 print("HD event sheets OK")
 g.field_art.detail.map_id=0
 var checked=0
 for catalog in ["foe_names","sheet_names"]:
  for n in JSON.parse_string(FileAccess.get_file_as_string("res://tools/"+catalog+".json")):
   var texture=g.artwork(n)
   if catalog=="foe_names":
    assert(texture==g.combat.poses.enemy(n))
    assert(g.combat.mask_for(texture).get_size()==texture.get_size())
    texture=g.tex(n) # Also validate the untouched fallback.
   var im=texture.get_image()
   if n=="c恢复装置.png":
    assert(im.get_size()==Vector2i(1024,1024) and texture.get_size()==Vector2(128,128))
    var colors=[]
    for row in 4:
     for col in 4:
      var frame=im.get_region(Rect2i(col*256,row*256,256,256))
      assert(frame.get_used_rect().size.x>=220 and frame.get_pixel(0,0).a==0)
      if col==0:colors.append(frame.get_pixel(128,128))
    assert(colors[1].g>colors[2].g and colors[3].r>colors[2].r and colors[0].v<colors[1].v)
    print("Recovery atlas OK")
    continue
   if n=="c八云紫.png":
    assert(texture==g.field_art.people.sheet(n) and im.get_used_rect().has_area())
    # Validate the original in classic mode separately from the walking override.
    var hd=g.hd
    g.hd={}
    im=g.tex(n).get_image()
    g.hd=hd
   var ref=Image.load_from_file("res://assets/"+n) if n=="c八云紫.png" else g.source_image(n)
   assert(im.get_size()==ref.get_size(),n)
   assert(hash(im.get_data())==hash(ref.get_data()),n)
   if catalog=="foe_names":assert(g.combat.mask_for(texture).get_image().get_size()==im.get_size())
   checked+=1
 print("Original HD sprites: ",checked)
 assert(checked==95)
 # Let the audio thread consume play requests issued in the same frame.
 await create_timer(.18,true,false,true).timeout
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
 await create_timer(.25,true,false,true).timeout
 g.queue_free()
 await create_timer(.65,true,false,true).timeout
 quit()
