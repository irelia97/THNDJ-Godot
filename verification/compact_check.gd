extends SceneTree
const HD=preload("res://scripts/hd_image.gd")
func _initialize():
 var args=OS.get_cmdline_user_args()
 var old=args[0]+"/"
 var folder=args[1]+"/"
 var original=JSON.parse_string(FileAccess.get_file_as_string(old+"index.json"))
 var rows=JSON.parse_string(FileAccess.get_file_as_string(folder+"index.json"))
 var errors=[]
 var count=0
 var elapsed=0
 for name in rows:
  var row=rows[name]
  if not original.has(name):continue
  if row[4]=="video":
   if FileAccess.get_sha256(folder+row[0])!=FileAccess.get_sha256(old+original[name][0]):errors.append(name)
   continue
  if row[4]=="svg":
   var svg=Image.new()
   var path="res://art/ink/"+name.get_basename()+".svg"
   if svg.load_svg_from_string(FileAccess.get_file_as_string(path),0.75)!=OK:errors.append(name)
   elif svg.get_data()!=HD.read(folder,rows,name).get_data():errors.append(name)
   continue
  var a=Image.load_from_file(old+original[name][0])
  var start=Time.get_ticks_usec()
  var b=HD.read(folder,rows,name)
  if row[-1] is Dictionary:
   count+=1
   elapsed+=Time.get_ticks_usec()-start
  if a==null or b==null or a.get_size()!=b.get_size():
   errors.append(name)
   continue
  a.convert(Image.FORMAT_RGBA8)
  b.convert(Image.FORMAT_RGBA8)
  if a.get_data()!=b.get_data():errors.append(name)
 print("HD comparison ",rows.size()," portraits ",count," total us ",elapsed," errors ",errors)
 quit(0 if errors.is_empty() and rows.has_all(original.keys()) else 1)
