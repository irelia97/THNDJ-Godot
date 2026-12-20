extends SceneTree
# Bake the same SVGs used by Game.illustrated_image into the HD fallback.
func _initialize():
 var folder=OS.get_cmdline_user_args()[0]+"/"
 var rows=JSON.parse_string(FileAccess.get_file_as_string(folder+"index.json"))
 var count=0
 for key in rows:
  if not key.begins_with("i") or not key.ends_with(".png"):continue
  var svg="res://art/ink/"+key.get_basename()+".svg"
  if not FileAccess.file_exists(svg):continue
  var row=rows[key]
  var im=Image.new()
  if im.load_svg_from_string(FileAccess.get_file_as_string(svg),0.75)!=OK or im.get_size()!=Vector2i(int(row[1])*8,int(row[2])*8):
   push_error(key)
   quit(1)
   return
  if im.save_png(folder+row[0])!=OK:
   quit(1)
   return
  row[3]=8
  row[4]="svg"
  count+=1
 for row in rows.values():
  for i in [1,2,3]:row[i]=int(row[i])
 var f=FileAccess.open(folder+"index.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(rows," ",false))
 f.close()
 print("Baked icons ",count)
 quit()
