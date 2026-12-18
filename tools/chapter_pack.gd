extends SceneTree
var pack=PCKPacker.new()
var count=0
func add_folder(path):
 for f in DirAccess.get_files_at(path):
  if f.begins_with(".") or f=="source.json":continue
  var filename=path.path_join(f)
  assert(pack.add_file(filename,filename)==OK)
  count+=1
 for dir in DirAccess.get_directories_at(path):
  if not dir.begins_with("."):add_folder(path.path_join(dir))

func _initialize():
 var target=OS.get_cmdline_user_args()[0]
 assert(pack.pck_start(target.path_join("Chapter1.pck"))==OK)
 for folder in ["art","assets","config","dialogue_font","hd_ch1","scripts","shaders","text"]:
  add_folder("res://"+folder)
 for f in ["main.tscn","default_bus_layout.tres"]:
  assert(pack.add_file("res://"+f,"res://"+f)==OK)
 var project=FileAccess.get_file_as_string("res://project.godot")
 project=project.replace("[application]","[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name=\"TH813HD-Chapter1-Test\"")
 var tmp=FileAccess.open("user://ch1_package.cfg",FileAccess.WRITE)
 tmp.store_string(project)
 tmp.close()
 assert(pack.add_file("res://project.godot","user://ch1_package.cfg")==OK)
 assert(pack.flush()==OK)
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
