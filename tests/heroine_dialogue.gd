extends "res://tests/chapter_staging.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://heroine-dialogue-"+str(OS.get_process_id())+".json"
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 g.muted=true
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 g.set_process(false)
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1920,1080)
 g.title.hide()
 var skin=g.hud.skin
 skin.bind(g.hud)
 var count=0
 for file in DirAccess.get_files_at("res://assets"):
  if not file.ends_with(".png") or not file.left(3) in ["hM2","hK2"]:continue
  assert(file in g.portraits.heads,file)
  var tex=g.artwork(file)
  assert(tex==g.tex(file),file)
  var size=Image.load_from_file("res://assets/"+file).get_size()
  if not original:
   size=Vector2i(648,648) if file.begins_with("hM2") else Vector2i(432,432)
   if file=="hK2black4.png":size=Vector2i(1512,1127)
   assert(tex.get_image().has_mipmaps(),file)
  assert(tex.get_size()==Vector2(size),file)
  var rect=skin.portrait_rect(file,600.,400.,212.)
  assert(absf(rect.position.y+rect.size.y*skin.portrait_bounds[file]-400.)<.01,file)
  assert(is_equal_approx(rect.size.aspect(),size.aspect()),file)
  count+=1
 assert(count==49)
 assert(not g.portraits.heads.has("hM.png") and not g.portraits.heads.has("hK.png"))
 print("Heroine dialogue OK ",count," original=",original)
 if DisplayServer.get_name()!="headless" and not original:
  var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
  f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
  f.close()
  g.restore()
  g.until=0
  g.town.place(45,15,17,8)
  g.mode="read"
  g.source="test"
  g.line_no=0
  for row in [g.data.book["045/13/2"][1],g.data.book["045/13/2"][3],["妹红","啊哈哈……那说点别的。","hM2baga.png"]]:
   g.reading=[row]
   g.dialogue.reveal(g)
   await shot("dialogue-"+row[2].get_basename())
  DirAccess.remove_absolute(g.SAVE)
 g.queue_free()
 await process_frame
 quit()
