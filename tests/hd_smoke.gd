extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://hd_smoke_"+str(Time.get_ticks_usec())+".json"
 g.muted=true
 root.add_child(g)
 g.set_process(false)
 var t=g.title
 t.set_process(false)
 var original="--original-art" in OS.get_cmdline_user_args()
 assert(g.hd.is_empty()==original)
 assert(not t.layers.has("8"))
 assert(t.layers["6"].get_child(0).material.shader.resource_path.ends_with("mirror.gdshader"))
 for k in ["2","4"]:
  var path=t.layers[k].get_child(0).stream.file
  assert(path.begins_with("res://assets/" if original else "res://hd_ch1/") and FileAccess.file_exists(path))
 for tick in [0,29,44,88]:
  t.start=true
  t.ticks=tick
  t._process(0.)
 for key in ["hMangry.png","hK2.png","i饰品-妖蝶之羽.png","i饰品-摇钱宝树.png","aFire166RPG.png"]:
  var im=g.source_image(key)
  assert(im!=null and not im.is_empty())
  assert(g.tex(key).get_size()==Vector2(Image.load_from_file("res://assets/"+key).get_size()))
 t.choose(0,true)
 assert(g.mode=="difficulty")
 g.player_key(KEY_ENTER)
 assert(g.mode=="intro")
 t._process(.01)
 assert(not t.visible)
 print("HD smoke OK original=",original)
 g.music.stop()
 g.bg.stop()
 t.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()
