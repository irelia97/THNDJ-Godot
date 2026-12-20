extends SceneTree
var pack=PCKPacker.new()
var count=0
# HD-only release. Keep assets read directly at their original cell dimensions.
var hd_files={"zhenkai.png":true}
var originals={"a核爆.jpg":true}
const RETIRED={
 "res://art":["master","standing"],
 "res://art/battle":["action_3","action_4","action_5","aerial_3","bridges","combo_3",
  "director_bridges","director_guard","director_moves","dojo_10","dojo_11","dojo_22","dojo_bridges",
  "emotion_3","emotion_4","emotion_5","hurt_blade","hurt_pair","knockup","merchant_cower",
  "party_trial","phoenix_swing","trio_3","trio_4","trio_5","trio_cast","xufu_seal","sword_ready"],
 "res://art/field":["director_stance","emotions","fighters","flames","glide","heroines","journey",
  "mokou","other","pass78","prologue","return_step","reunion","waking"]
}
func include_file(path,f):
 if path=="res://assets":
  if f.get_extension() in ["png","jpg","ogv","webp"]:return originals.has(f)
  return not f in ["choices.json","lines_zh.json","25.wav","26.ogg","27.ogg","28.ogg","mirror_break.wav"]
 if path=="res://hd_ch1":return hd_files.has(f)
 if path=="res://scripts" and f=="sword_ready.gd":return false
 if path=="res://shaders" and f=="title_logo.gdshader":return false
 return not (f.get_extension() in ["png","webp"] and f.get_basename() in RETIRED.get(path,[]))

func add_folder(path):
 for f in DirAccess.get_files_at(path):
  if f.begins_with(".") or f in ["source.json","down-prompt.txt"] or f.get_extension() in ["import","uid","bak"]:continue
  if not include_file(path,f):continue
  var filename=path.path_join(f)
  assert(pack.add_file(filename,filename)==OK)
  count+=1
 for dir in DirAccess.get_directories_at(path):
  if not dir.begins_with("."):add_folder(path.path_join(dir))

func check_art(path,lossless):
 for f in DirAccess.get_files_at(path):
  if not f.ends_with(".png"):continue
  var src=path.path_join(f)
  if FileAccess.open(src,FileAccess.READ).get_length()<48000:continue
  if lossless.get(src.trim_prefix("res://"),"")!=FileAccess.get_sha256(src):
   push_error("Run tools/runtime_images.py prepare before packing: "+src)
   return false
 for dir in DirAccess.get_directories_at(path):
  if not dir.begins_with(".") and not check_art(path.path_join(dir),lossless):return false
 return true

func _initialize():
 var lossless=JSON.parse_string(FileAccess.get_file_as_string("res://tools/lossless.json"))
 if not check_art("res://art",lossless):
  quit(1)
  return
 if OS.get_cmdline_user_args()==PackedStringArray(["--check-images"]):
  print("Art preflight OK")
  quit()
  return
 var target=OS.get_cmdline_user_args()[0]
 assert(pack.pck_start(target.path_join("Chapter1.pck"))==OK)
 assert(OS.get_cmdline_user_args().size()==1,"Use the project textures directly")
 var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat.json"))
 originals[db.fx["68"][0]]=true
 var hd=JSON.parse_string(FileAccess.get_file_as_string("res://hd_ch1/index.json"))
 for key in hd.keys():
  if key.begins_with("ui_") or key=="p妖梦独白背景.jpg" or key=="menu1.jpg":
   hd.erase(key)
   continue
  var row=hd[key]
  hd_files[row[0]]=true
  assert(FileAccess.file_exists("res://hd_ch1/"+row[0]),row[0])
 for row in hd.values():
  if row[-1] is Dictionary and row[-1].has("xor"):assert(hd.has(row[-1].xor))
 var index=FileAccess.open(target.path_join("index.tmp"),FileAccess.WRITE)
 index.store_string(JSON.stringify(hd))
 index.close()
 assert(pack.add_file("res://hd_ch1/index.json",target.path_join("index.tmp"))==OK)
 var cache=FileAccess.open(target.path_join("classes.tmp"),FileAccess.WRITE)
 cache.store_line("list=[]")
 cache.close()
 for folder in ["art","assets","config","dialogue_font","hd_ch1","scripts","shaders","text"]:
  add_folder("res://"+folder)
 for f in ["main.tscn","default_bus_layout.tres"]:
  assert(pack.add_file("res://"+f,"res://"+f)==OK)
 var project=FileAccess.get_file_as_string("res://project.godot")
 for setting in project.split("\n"):
  if setting.begins_with("config/custom_user_dir_name="):
   project=project.replace(setting,'config/custom_user_dir_name="TH813HD-Chapter1-Test"')
 assert(project.count("config/custom_user_dir_name=")==1)
 var tmp=FileAccess.open("user://ch1_package.cfg",FileAccess.WRITE)
 tmp.store_string(project.replace("[application]","[application]\nconfig/hd_demo=true"))
 tmp.close()
 assert(pack.add_file("res://project.godot","user://ch1_package.cfg")==OK)
 assert(pack.add_file("res://.godot/global_script_class_cache.cfg",target.path_join("classes.tmp"))==OK)
 assert(pack.flush()==OK)
 for file in ["index.tmp","classes.tmp"]:DirAccess.remove_absolute(target.path_join(file))
 DirAccess.remove_absolute("user://ch1_package.cfg")
 var licenses=FileAccess.open(target.path_join("Godot-LICENSE.txt"),FileAccess.WRITE)
 licenses.store_line(Engine.get_license_text())
 for info in Engine.get_copyright_info():
  licenses.store_line(JSON.stringify(info))
 for key in Engine.get_license_info():
  licenses.store_line(key)
  licenses.store_line(Engine.get_license_info()[key])
 licenses.close()
 print("Pack OK ",count," resources")
 quit()
