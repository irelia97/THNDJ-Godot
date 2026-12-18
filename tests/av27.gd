extends SceneTree
const OUT="res://verification/av27/"
class Host extends Node2D:
 var mode="battle"
 var muted=false
 var cache={}
 var content=preload("res://scripts/content_library.gd").new()
 var media=preload("res://scripts/presentation.gd").new()
 func _ready():
  content.select("zh_CN")
  media.load_pack(content.root)
  add_child(content.player)
 func artwork(n):return tex(n)
 func tex(n):
  if not cache.has(n):cache[n]=ImageTexture.create_from_image(Image.load_from_file("res://assets/"+n))
  return cache[n]
func _initialize():
 run.call_deferred()
func run():
 root.content_scale_size=Vector2i(640,480)
 root.always_on_top=true
 RenderingServer.set_default_clear_color(Color8(32,40,56))
 var h=Host.new()
 root.add_child(h)
 var b=load("res://scripts/battle.gd").new()
 b.g=h
 var log=FileAccess.open(OUT+"port.log",FileAccess.WRITE)
 b.cue_started.connect(func(id,j,file,v,p,ok):log.store_line(JSON.stringify(["audio",id,j,file,v,p,ok])))
 var start=0
 for id in [1,2,7,107,113,108,119,120,123,126,166,160,201,198,202,199]:
  var f=h.media.battle_fx[str(id)]
  b.queue_track(id,start,b.fx_anchor(id,Vector2(320,240),id!=202,Vector2(640,480)),true)
  for j in f.frames.size():
   b.elapsed=(start+2*j)/40.
   b.update_fx(h)
   var rows=[]
   for s in b.slots:
    if s.visible:
     rows.append([s.position.x,s.position.y,s.region_rect.position.x,s.region_rect.position.y,s.scale.x,-rad_to_deg(s.rotation),s.flip_h,roundi(s.modulate.a*255),s.material.get_meta("blend")])
   log.store_line(JSON.stringify(["cells",id,j,rows]))
   await RenderingServer.frame_post_draw
   await process_frame
   b.elapsed=(start+2*j+1)/40.
   b.update_fx(h)
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(OUT+"port-%d-%d.png"%[id,j])
   await process_frame
  start+=2*f.frames.size()
 for i in 80:await process_frame
 log.close()
 quit()
