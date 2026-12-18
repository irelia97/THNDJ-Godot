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
 var h=Host.new()
 root.add_child(h)
 var b=load("res://scripts/battle.gd").new()
 b.g=h
 var actor=not "--enemy" in OS.get_cmdline_user_args()
 var log=FileAccess.open("res://verification/traces/port-064"+("" if actor else "-enemy")+".log",FileAccess.WRITE)
 b.cue_started.connect(func(id,j,file,v,p,ok):log.store_line(JSON.stringify(["audio",id,j,file,v,p,ok])))
 var start=0
 for key in b.db.fx:
  var id=int(key)
  b.tracks.clear()
  start=0
  var f=h.media.battle_fx[str(id)]
  b.queue_track(id,start,b.fx_anchor(id,Vector2(320,240),actor,Vector2(640,480)),true,true,{"actor":actor})
  for j in f.frames.size():
   b.elapsed=(start+2*j)/40.
   b.update_fx(h)
   var rows=[]
   for s in b.slots:
    if s.visible:
     rows.append([s.position.x,s.position.y,s.region_rect.position.x,s.region_rect.position.y,s.scale.x,-rad_to_deg(s.rotation),s.flip_h,roundi(s.modulate.a*255),s.material.get_meta("blend")])
   log.store_line(JSON.stringify(["cells",id,j,rows]))
  for ch in h.get_children():
   if ch is AudioStreamPlayer and ch!=h.content.player:
    ch.stop()
    ch.queue_free()
  await process_frame
 log.close()
 h.queue_free()
 await create_timer(.7).timeout
 print("Exported complete animation traces")
 quit()
