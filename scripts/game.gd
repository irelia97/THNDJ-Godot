extends Node
var title=preload("res://scripts/title.gd").new()
var kit=preload("res://scripts/loadout.gd").new()
var rewards=JSON.parse_string(FileAccess.get_file_as_string("res://assets/titles.json"))
var data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/game.json"))
var route=data.route
var second=preload("res://scripts/chapter_two.gd").new()
var interlude=preload("res://scripts/interlude.gd").new()
var controls=preload("res://scripts/controls.gd").new()
var platform=preload("res://scripts/platform_settings.gd").new()
var content=preload("res://scripts/content_library.gd").new()
var texts=content.texts
var media=preload("res://scripts/presentation.gd").new()
var passages=preload("res://scripts/passages.gd").new(data.maps)
var stage=0
var mode="title":
 set(value):
  if mode=="read" and value!="read":street.release_listener()
  if mode!=value:
   stop_repeat()
   if value=="lost":
    defeat_pending=true
   elif mode in ["lost","win"] and value!="win":
    stop_defeat()
  mode=value
  if is_node_ready():
   apply_speed()
   train.sync_leader(self)
var world=Node3D.new()
var cam=Camera3D.new()
var hud=preload("res://scripts/hud.gd").new()
var forest_mask=Sprite2D.new()
var forest_wipe=JSON.parse_string(FileAccess.get_file_as_string("res://assets/forest_wipe.json"))
var chapter=preload("res://scripts/chapter_card.gd").new()
var track=preload("res://scripts/scene_track.gd").new()
var backlog=preload("res://scripts/backlog.gd").new()
var field_menu=preload("res://scripts/field_menu.gd").new()
var sys=preload('res://scripts/systems.gd').new()
var events=preload("res://scripts/events.gd").new()
var town=preload("res://scripts/town.gd").new()
var combat=preload("res://scripts/battle.gd").new()
var vm=preload("res://scripts/interpreter.gd").new()
var dialogue=preload("res://scripts/dialogue.gd").new()
var intro=preload("res://scripts/intro.gd").new()
var bg=AudioStreamPlayer.new()
var fades={}
var music=AudioStreamPlayer.new()
var song=-1
var ambience=-1
var muted=false
var fx=ShaderMaterial.new()
var cache={}
var large_art=[]
var hd={}
var field_art=preload("res://scripts/field_art.gd").new()
const HD_ROOT="res://hd_ch1/"
func pack_path(n):
 if hd.has(n) and FileAccess.file_exists(HD_ROOT+hd[n][0]):return HD_ROOT+hd[n][0]
 return "res://assets/"+n
func source_image(n):
 var im=preload("res://scripts/hd_image.gd").read(HD_ROOT,hd,n) if hd.has(n) else Image.load_from_file(pack_path(n))
 if hd.has(n):
  var row=hd[n]
  if im==null or im.get_size()!=Vector2i(row[1]*row[3],row[2]*row[3]):
   return Image.load_from_file("res://assets/"+n)
 return im
var map_id=0
var m
var player
var party=[]
var cell=0
var goal=0
var story_goal=-1
var walk=[]
var npcs=[]
var street=preload("res://scripts/street_life.gd").new()
var chests=[]
var chime=AudioStreamPlayer.new()
var score_sound=preload("res://scripts/choice_sound.gd").new()
var clock=0.0
var idle_seconds=0.0
var delay=0.0
var seq=[]
var ix=0
var answers={}
var item
var sel=0
var page=0
var back=""
var source=""
var reading=[]
var reading_event=""
var line_no=0
var hp=100
var sp=4
var enemy=0
var cap=0
var turn=0
var canopy
var flash=0.0
var logtext=""
var SAVE="user://chapter1_mod_formula.json"

# Preferences are independent of story saves. Index 0 is outside battle.
var speeds=[1,1]
var ctrl_speed=false
func hold_speed(held):
 if ctrl_speed==held:return
 ctrl_speed=held
 speed_label.hide()
 apply_speed()
var speed_label=Label.new()
var speed_until=0
func speed_slot():
 return int(mode in ["battle","win","lost"])
var chronicle=preload("res://scripts/chronicle.gd").new()
func on_title():
 return mode in ["title","chronicle","difficulty"] or (mode in ["book","chapters","rewards"] and back=="title")
func apply_speed():
 if on_title():
  speed_label.hide()
  Engine.time_scale=1.
  return
 Engine.time_scale=float(mini(4,speeds[speed_slot()]+int(ctrl_speed)))
func load_speeds():
 var cfg=ConfigFile.new()
 if cfg.load(SAVE+".speed")!=OK:cfg.clear()
 for i in 2:
  var n=cfg.get_value("speed",["field","battle"][i],1)
  speeds[i]=clampi(n,1,4) if n is int else 1
 apply_speed()
func change_speed(slot,step):
 if on_title():return
 var next=clampi(speeds[slot]+step,1,4)
 var saved=true
 if next!=speeds[slot]:
  speeds[slot]=next
  var cfg=ConfigFile.new()
  cfg.set_value("speed","field",speeds[0])
  cfg.set_value("speed","battle",speeds[1])
  saved=cfg.save(SAVE+".speed")==OK
 apply_speed()
 speed_label.text="  %s速度   ×%d%s  "%["战斗" if slot else "非战斗",next,"" if saved else "  未保存"]
 speed_label.show()
 speed_until=Time.get_ticks_msec()+1400
func on_score_gain(points):
 if not muted:score_sound.reward(points)
# RGSS event and battler hues are independent of the shared sprite name.
func hue_variant(texture,degrees):
 if not degrees:return texture
 var key="hue_"+str(degrees)
 if texture.has_meta(key):return texture.get_meta(key)
 var image=texture.get_image()
 image.clear_mipmaps()
 for y in image.get_height():
  for x in image.get_width():
   var color=image.get_pixel(x,y)
   if color.a>0.:image.set_pixel(x,y,Color.from_hsv(fposmod(color.h+degrees/360.,1.),color.s,color.v,color.a))
 image.fix_alpha_edges()
 image.generate_mipmaps()
 var result=ImageTexture.create_from_image(image)
 result.set_size_override(texture.get_size())
 texture.set_meta(key,result)
 return result

var visitors=preload("res://scripts/visitors.gd").new()
var portraits=preload("res://scripts/chapter_portraits.gd").new()
const TitleInk=preload("res://scripts/title_ink.gd")
func artwork(n):
 if not hd.is_empty() and n is String and TitleInk.key(n)!="":return tex(n)
 if not hd.is_empty() and (n in portraits.PANELS or n in portraits.heads):return tex(n)
 if not hd.is_empty() and n in visitors.FILES:return visitors.get_art(n)
 if not hd.is_empty() and combat.poses.CH2.has(n):return combat.poses.enemy(n)
 if not hd.is_empty() and n in ["b小蛇.png","b蝎子.png"]:return field_art.people.desert_beast(n)
 if n is String and n.begins_with("res://art/dining/"):
  if not cache.has(n):
   var plate=preload("res://scripts/hd_image.gd").art(n)
   plate.fix_alpha_edges()
   plate.generate_mipmaps()
   cache[n]=ImageTexture.create_from_image(plate)
  return cache[n]
 var path=content.art(n)
 if path=="":
  if not hd.is_empty() and combat.poses.atlas.enemies.has(n):return combat.poses.enemy(n)
  return tex(n)
 if not cache.has(path):
  var image=Image.new()
  if image.load(path)!=OK:return tex(n)
  cache[path]=ImageTexture.create_from_image(image)
 return cache[path]
func illustrated_image(n):
 if n=="p八云紫立体绘.png" and hd.has(n):
  var figure=Image.load_from_file("res://art/yukari/portrait.png")
  figure.convert(Image.FORMAT_RGBA8)
  var panel=Image.create(2048,1536,false,Image.FORMAT_RGBA8)
  panel.blit_rect(figure,Rect2i(Vector2i.ZERO,figure.get_size()),Vector2i(512,0))
  panel.fix_alpha_edges()
  panel.generate_mipmaps()
  return panel
 if (not hd.is_empty() or n.begins_with("i掉落-") or n.begins_with("i界面-")) and n.ends_with(".png") and (n.begins_with("i") or n=="c恢复装置.png"):
  var path="res://art/ink/"+n.get_basename()+".svg"
  if FileAccess.file_exists(path):
   var im=Image.new()
   if im.load_svg_from_string(FileAccess.get_file_as_string(path))==OK:
    if n.begins_with("i"):im.set_meta("ink_icon",true)
    im.generate_mipmaps()
    return im
 return source_image(n)
var title_inks={}
func tex(n):
 if not hd.is_empty() and n is String and (n.begins_with("p") or n.begins_with("cine_pictures_")):
  var key=TitleInk.key(n)
  if key!="":
   if not title_inks.has(key):
    if title_inks.size()>=3:title_inks.erase(title_inks.keys()[0])
    title_inks[key]=TitleInk.render(key)
   if title_inks[key]!=null:return title_inks[key]
 if n=="c八云紫.png" and hd.has(n):return field_art.people.sheet(n)
 if field_art.detail.map_id and (n in field_art.people.PEOPLE or n in field_art.people.walk.ROWS):return field_art.people.sheet(n)
 if field_art.detail.map_id and n in field_art.detail.EFFECTS:return field_art.detail.effect_sheet(n)
 if field_art.detail.map_id and n in field_art.detail.EVENTS:return field_art.detail.event_texture(n)
 if n=="c酒武药杂.png" and field_art.detail.map_id==3 and field_art.detail.sign_sheet:return field_art.detail.sign_sheet
 if n in ["c古代素材事件图 (3).png","c古代素材事件图.png"] and not field_art.town_art.placements.is_empty():
  return field_art.town_art.door_texture()
 if not cache.has(n):
  if not hd.is_empty() and (n in portraits.PANELS or n in portraits.heads):
   cache[n]=portraits.texture(n)
   return cache[n]
  var im=illustrated_image(n)
  var texture=ImageTexture.create_from_image(im)
  if hd.has(n):texture.set_size_override(Vector2i(hd[n][1],hd[n][2]))
  elif im.has_meta("ink_icon"):texture.set_size_override(Vector2i(24,24))
  if hd.has(n) and (n.begins_with("p") or n.begins_with("award_card")):
   large_art.append(n)
   if large_art.size()>7:cache.erase(large_art.pop_front())
  cache[n]=texture
 return cache[n]

func fade_audio(channel,seconds):
 if channel==music and held_music>=0.:held_music=-1.
 if fades.has(channel):fades[channel].kill()
 var tw=create_tween()
 if mode in ["intro","chapter_card"] and (mode=="chapter_card" or intro.monologue.is_empty()):tw.set_ignore_time_scale(true)
 fades[channel]=tw
 tw.tween_property(channel,"volume_db",media.audio.fade_db,float(seconds))
 tw.tween_callback(channel.stop)
 if channel==music:song=-1
func reset_channel(ch):
 if fades.has(ch):
  fades[ch].kill()
  fades.erase(ch)
 ch.stop()
 ch.pitch_scale=1
 ch.volume_db=-80 if muted else 0
var ambient_gain=1.
func ambient(i,gain=1.):
 ambience=i
 ambient_gain=gain
 if stage==14 and map_id==19 and i==15:actions.chatter=0.
 elif actions.chatter>=0.:actions.chatter_pose(0.)
 reset_channel(bg)
 if i<0:return
 media.setup(bg,content,media.audio.tracks[str(int(i))],1.,gain,muted)
 if bg.stream:bg.play()
func cues(n,instant=false):
 # Map 029 saves and restores both channels within the same grade sequence.
 # Skip/reload bypasses the entire sequence, including its temporary fades.
 if instant and stage==30 and n==166:return
 if not instant and actions.clips.any(func(c):return c[0]=="forest_audio" and c[3]==n):return
 if stage==30 and n in [166,236] and cinema.stamp==str(stage)+"/"+str(n) and not cinema.active:return
 for cue in route[stage][6].get(str(n),[]):
  var v=int(cue[1])
  match int(cue[0]):
   241:
    audio(v)
    if v>=0:
     var slowed=(stage==28 and v==14) or (route[stage][5]=="010/11/3" and v==9)
     music.pitch_scale=.9 if slowed else media.audio.tracks[str(v)].pitch
   242:
    if instant:audio(-1)
    else:fade_audio(music,v)
   245:
    if float(v) in media.audio.stop_music_ambient:audio(-1)
    if route[stage][5]=="019/10/2" and v==15:
     ambient(v,.8)
     bg.pitch_scale=1.1
    else:ambient(v)
   246:
    if instant:ambient(-1)
    else:fade_audio(bg,v)
var held_music=-1.

func music_position():
 return held_music if held_music>=0. else music.get_playback_position()

func release_music(channel):
 if fanfare!=channel:return
 fanfare=null
 if held_music>=0. and song>=0 and music.stream:
  music.play(held_music)
 held_music=-1.
 music.stream_paused=false

var music_gain=1.
func audio(i,offset=0.,gain=1.):
 battle_music_pending=false
 if song==i and music_gain==gain and (music.playing or held_music>=0.) and not fades.has(music):return
 music_gain=gain
 held_music=-1.
 music.stream_paused=false
 reset_channel(music)
 song=i
 if i<0:return
 media.setup(music,content,media.audio.tracks[str(int(i))],1.,gain,muted)
 if not music.stream:return
 if is_instance_valid(fanfare) and fanfare.playing:
  held_music=offset
 else:music.play(offset)

func _ready():
 controls.g=self
 get_window().focus_exited.connect(controls.clear)
 get_window().focus_exited.connect(stop_repeat)
 get_window().focus_exited.connect(hold_speed.bind(false))
 Input.joy_connection_changed.connect(controls.connection)
 actions.g=self
 add_child(actions.sound)
 track.g=self
 sys.g=self
 events.g=self
 add_child(events.sound)
 town.g=self
 combat.g=self
 kit.setup(self)
 combat.reset()
 add_child(world)
 add_child(cam)
 add_child(music)
 add_child(bg)
 platform.open(SAVE+".device")
 platform.apply(get_window(),Vector2i(1280,720))
 content.select(platform.locale)
 street.register_dialogue(self)
 media.load_pack(content.root)
 if ProjectSettings.get_setting("application/config/hd_demo",false) or (media.visual.get("chapter_hd",1)>0 and not "--original-art" in OS.get_cmdline_user_args()):
  hd=media.table(HD_ROOT+"index.json")
  dialogue.enable_hd()
 interlude.install(self)
 second.install(self)
 passages.seal_background(data.maps,not hd.is_empty() and not "--scenery-baseline" in OS.get_cmdline_user_args())
 passages.normalize_boxes()
 actions.fps=maxf(1,media.motion.map_fps)
 train.speed=actions.fps/8.
 title.track=media.timeline("title_timeline",title.track)
 track.db=media.timeline("scene_timeline",track.db)
 combat.se_volume=media.audio.battle_se_percent
 dialogue.step=media.motion.text_step
 dialogue.fade=media.motion.text_fade
 platform.locale=content.locale
 if AudioServer.get_bus_index("Voice")==-1:
  AudioServer.add_bus()
  AudioServer.set_bus_name(AudioServer.bus_count-1,"Voice")
 content.player.bus="Voice"
 add_child(content.player)
 content.volume(0 if muted else platform.voice)
 add_child(score_sound)
 score_sound.configure(media.score,content)
 vm.score_gained.connect(on_score_gain)
 add_child(chime)
 media.setup(chime,content,media.audio.effects.chest)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 var layer=CanvasLayer.new()
 add_child(layer)
 var post=ColorRect.new()
 post.size=Vector2(1280,720)
 fx.shader=preload("res://shaders/light.gdshader")
 for k in media.visual.light:fx.set_shader_parameter(k,media.visual.light[k])
 post.material=fx
 layer.add_child(post)
 layer.add_child(fog)
 layer.add_child(forest_mask)
 forest_mask.material=ShaderMaterial.new()
 forest_mask.material.shader=preload("res://shaders/forest_wipe.gdshader")
 forest_mask.hide()
 hud.g=self
 hud.moon.bind(hud)
 title.g=self
 layer.add_child(title)
 intro.g=self
 layer.add_child(intro)
 layer.add_child(cinema)
 layer.add_child(hud)
 layer.add_child(curtain)
 layer.add_child(cut)
 curtain.hide()
 curtain.centered=false
 chapter.g=self
 layer.add_child(chapter)
 var badge=StyleBoxFlat.new()
 badge.bg_color=Color("101a29ed")
 badge.set_corner_radius_all(6)
 badge.content_margin_top=5
 badge.content_margin_bottom=5
 speed_label.add_theme_stylebox_override("normal",badge)
 speed_label.add_theme_font_override("font",hud.font)
 speed_label.add_theme_font_size_override("font_size",20)
 speed_label.add_theme_color_override("font_color",hud.GOLD)
 speed_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer.add_child(controls)
 controls.touch=OS.has_feature("mobile")
 layer.add_child(speed_label)
 layer.add_child(mirror)
 speed_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
 speed_label.grow_horizontal=Control.GROW_DIRECTION_BOTH
 speed_label.position.y=12
 speed_label.hide()
 load_speeds()
 var im=Image.create(64,32,false,Image.FORMAT_RGBA8)
 for y in 32:
  for x in 64:
   im.set_pixel(x,y,Color(.04,.03,.08,.66*max(0,1-Vector2((x-32)/32.0,(y-16)/16.0).length_squared())))
 cache.shadow=ImageTexture.create_from_image(im)
 enter(0)
 mode="title"
 audio(int(media.audio.title))

func at(k):
 return Vector3(int(k)%int(m.w)+.5,0,floor(k/m.w)+.5)

func nearest(x,y):
 var best=INF
 var key=0
 for k in m.zone:
  if passages.rim(self,k):continue
  var d=at(k).distance_squared_to(Vector3(x+.5,0,y+.5))
  if d<best:
   key=int(k)
   best=d
 return key

const OPENING_DRAGON="c影牙巨龙.png"
func opening_flight(file):
 return stage==0 and map_id==2 and file==OPENING_DRAGON and not hd.is_empty()

func ground_pose(sprite,file):
 var height=sprite.texture.get_height()
 var pair=stage==28 and file=="c辉夜动作1.png" and sprite.frame in [5,6,7,8] and field_art.detail.map_id==28
 if file=="c辉夜动作1.png":sprite.pixel_size=.047 if pair else .036
 var contact=media.animation.ground_contacts.get(file,{}).get(str(sprite.frame))
 if pair:contact=45.
 # Billboard pixels are screen-aligned.
 sprite.position.y=height*.0051 if contact==null else .024+(contact-height*.125)*sprite.pixel_size*sqrt(1.36)
 var shadow=sprite.get_parent().get_child(0) if sprite.get_parent() else null
 if shadow is Sprite3D and shadow.texture==cache.shadow:
  var person=file in field_art.people.walk.ROWS or file in field_art.people.PEOPLE or file in field_art.people.SCENES
  shadow.position.z=0.
  shadow.pixel_size=.018
  if opening_flight(file):
   # Only the billboard flies. The route, ground shadow and camera anchor stay on the map.
   var cycle=fposmod(clock,1.05)/1.05
   sprite.frame=int(sprite.frame/4)*4+[0,1,2,3,2,1][int(cycle*6.)]
   sprite.position.y+=.92+.14*sin(TAU*cycle-PI*.7)
   shadow.pixel_size=.023
   shadow.modulate.a=.54
  elif person:
   # Project the shoe line through the same 14:8.4 camera as the billboard.
   var shoe=float(contact) if contact!=null else (44. if file in field_art.people.SCENES else height*.25-2.8)
   shadow.position.z=(shoe-height*.125)*sprite.pixel_size*sqrt(1.36)-.6*(sprite.position.y-shadow.position.y)
   shadow.pixel_size=.013
   shadow.modulate.a=.69
  else:shadow.modulate.a=1.

# Keep the original texture and gameplay coordinates intact. Only map
# billboards need a filtered copy with edge colours under transparent pixels.
var field_sheets={}
func field_sheet(file,custom=false,event_id=""):
 if not hd.is_empty() and file in visitors.FILES:return visitors.get_art(file)
 if map_id==36 and file=="c163-Small05.png" and not hd.is_empty():return field_art.people.foe_sheet("c蝙蝠.png")
 if field_art.detail.ruin_events.handles(field_art.detail.map_id,file):return field_art.detail.ruin_events.sheet(file)
 if field_art.detail.map_id==45 and file in field_art.people.PLAZA_SPRITES:
  return field_art.people.plaza_sheet(file,event_id)
 # The trial's original event pages share a sheet. Match troop 16 during
 # staging, movement and restored poses without changing other pupils.
 if stage==14 and event_id in ["019/9/1","019/9/2"] and file=="c剑道馆弟子1.png":
  file="c剑道馆弟子2.png"
 if stage==1 and file=="c香霖子.png" and not hd.is_empty():
  return field_art.people.sheet(file,true)
 # The ambient swimmers and dock encounter share an RPG graphic.
 if file=="c鱼.png" and event_id!="011/28/1":return tex(file)
 if file=="c史莱姆.png":
  var base=tex(file) if hd.is_empty() else field_art.people.foe_sheet(file)
  return hue_variant(base,field_art.people.SLIME_HUES.get(event_id,0))
 if not hd.is_empty() and file in field_art.people.FOES and not opening_flight(file):
  return field_art.people.foe_sheet(file)
 if field_art.detail.map_id and file in field_art.people.SCENES:
  return field_art.people.scene_sheet(file,tex(file),map_id)
 var source=artwork(file) if custom else tex(file)
 if hd.is_empty() or source==field_art.town_art.doors or not source is ImageTexture or source.has_mipmaps():return source
 var key=source.get_instance_id()
 if not field_sheets.has(key):
  var img=source.get_image().duplicate()
  if img.has_mipmaps() or img.get_format()!=Image.FORMAT_RGBA8:return source
  img.fix_alpha_edges()
  # Smooth coverage separately from the face, costume and fine linework.
  var size=img.get_size()
  if size.x>=384 and size.y>=384 and file.begins_with("c"):
   var coverage=img.duplicate()
   coverage.resize(size.x/3,size.y/3,Image.INTERPOLATE_LANCZOS)
   coverage.resize(size.x,size.y,Image.INTERPOLATE_CUBIC)
   var rgba=img.get_data()
   var filtered=coverage.get_data()
   for i in range(3,rgba.size(),4):
    rgba[i]=clampi((int(filtered[i])-21)*255/213,0,255)
   img.set_data(size.x,size.y,false,Image.FORMAT_RGBA8,rgba)
  img.generate_mipmaps()
  var sheet=ImageTexture.create_from_image(img)
  sheet.set_size_override(source.get_size())
  field_sheets[key]=sheet
 return field_sheets[key]

func actor(f,k,event_id=""):
 var anchor=Node3D.new()
 world.add_child(anchor)
 anchor.position=at(k)
 var shadow=Sprite3D.new()
 shadow.texture=cache.shadow
 shadow.rotation.x=-PI/2
 shadow.pixel_size=.018
 shadow.position.y=.024
 anchor.add_child(shadow)
 var a=Sprite3D.new()
 a.texture=field_sheet(f,false,event_id)
 a.hframes=4
 a.vframes=4
 a.pixel_size=.036
 a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if (f=="c恢复装置.png" and hd.has(f)) or a.texture==field_art.town_art.doors or field_art.detail.sheets.has(f) or field_art.people.textures.has(f) else (BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if not hd.is_empty() else BaseMaterial3D.TEXTURE_FILTER_NEAREST)
 a.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 anchor.add_child(a)
 ground_pose(a,f)
 a.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD if hd.is_empty() else SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
 return anchor

var actions=preload("res://scripts/map_actions.gd").new()
var fog=preload("res://scripts/map_fog.gd").new()
var dojo_fire=preload("res://scripts/dojo_fire.gd").new()
var train=preload("res://scripts/train.gd").new()
var restoring_map=false
var cinema=preload("res://scripts/cinematics.gd").new()
var cut=preload("res://scripts/scene_cut.gd").new()
var mirror=preload("res://scripts/battle_mirror.gd").new()
var curtain=Sprite2D.new()
var fading:Tween
# A dissolve or a shattered mirror can retain the last exploration HUD
# even after the story has taken control. Capture the scene without it.
func transition_frame():
 if not hud.drew_minimap or not hud.visible:return get_viewport().get_texture().get_image()
 hud.hide()
 RenderingServer.force_draw(false)
 var image=get_viewport().get_texture().get_image()
 hud.show()
 return image

func dissolve():
 if cut.active or cinema.active or cinema.cover.a>0.:return
 if not is_processing() or DisplayServer.get_name()=="headless" or not is_node_ready():return
 var viewport=get_viewport()
 if viewport.get_visible_rect().size!=Vector2(1280,720):return
 var image=transition_frame()
 if image==null or image.is_empty():return
 if fading and fading.is_valid():fading.kill()
 curtain.texture=ImageTexture.create_from_image(image)
 curtain.scale=Vector2(1280,720)/Vector2(image.get_size())
 curtain.modulate.a=1.
 curtain.show()
 fading=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 var duration=media.motion.scene_fade_seconds
 if mode=="reveal":
  fading.set_ignore_time_scale(true)
  duration=media.motion.reveal_fade_seconds
 fading.tween_property(curtain,"modulate:a",0.,duration)
 fading.tween_callback(clear_curtain)

func clear_curtain():
 curtain.hide()
 curtain.texture=null

func load_map(id,x,y):
 combat.hide_fx()
 if map_id!=id and mode not in ["title","intro","chapter_card"]:dissolve()
 if not restoring_map and map_id!=id:events.leave_map(map_id)
 passages.clear()
 street.patrols.clear()
 actions.reset()
 track.clear()
 for child in world.get_children():child.free()
 if map_id!=id:
  cache.erase(str(map_id)+".png")
  cache.erase("front_"+str(map_id)+".png")
 map_id=id
 field_art.solids.clear()
 m=data.maps[str(id)]
 if id==12:
  # The exported flood fill starts south of the gap. Both banks have exits.
  m=m.duplicate()
  m.zone=m.zone.filter(func(k):return not passages.rim(self,k))
  for k in range(80,160):
   if not m.edges[k].is_empty() and not m.zone.has(float(k)):m.zone.append(k)
  if combat.state.variables.get("25",0)>=8:m.zone.append_array([169,189])
 walk=[]
 guide_stop=-1
 guide_enemy=-1
 party=[]
 npcs=[]
 var ground=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2(m.w,m.h)
 ground.mesh=plane
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_texture=tex(str(id)+".png")
 if id==12 and combat.state.variables.get("25",0)>=8:
  var deck=mat.albedo_texture.get_image()
  var atlas=tex("t048-Sewer01.png").get_image()
  atlas.convert(deck.get_format())
  # Map012 events 6 and 5 use XP tiles 515 and 523.
  var factor=int(deck.get_width()/640)
  var boards=atlas.get_region(Rect2i(96,512,32,64))
  boards.resize(32*factor,64*factor,Image.INTERPOLATE_NEAREST)
  deck.blit_rect(boards,Rect2i(Vector2i.ZERO,boards.get_size()),Vector2i(288,256)*factor)
  if deck.has_mipmaps():deck.generate_mipmaps()
  mat.albedo_texture=ImageTexture.create_from_image(deck)
  mat.albedo_texture.set_size_override(Vector2i(640,640))
 field_art.prepare(self)
 canopy=null
 var front=mat.albedo_texture
 if m.has("tiles"):
  var layers=split_trees(front.get_image())
  mat.albedo_texture=layers[0]
  front=layers[1]
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 ground.material_override=mat
 var kinds=PackedByteArray(passages.maps[str(id)].terrain)
 if kinds.count(0)<kinds.size():
  var terrain=ShaderMaterial.new()
  terrain.shader=preload("res://shaders/terrain.gdshader")
  terrain.set_shader_parameter("atlas",mat.albedo_texture)
  terrain.set_shader_parameter("dims",Vector2(m.w,m.h))
  terrain.set_shader_parameter("kinds",ImageTexture.create_from_image(Image.create_from_data(int(m.w),int(m.h),false,Image.FORMAT_L8,kinds)))
  for key in media.visual.terrain:terrain.set_shader_parameter(key,media.visual.terrain[key])
  ground.material_override=terrain
 field_art.build(self,ground,mat.albedo_texture)
 ground.position=Vector3(m.w/2,0,m.h/2)
 world.add_child(ground)
 # Bring priority tiles forward along the viewing ray, retaining the map's UV alignment.
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var seller=town.db.vendors.get(str(id))
 var eaves={}
 if m.get("atlas","")=="tmap01.png":
  for rec in m.tiles:
   if int(rec[1][-1][0]) in [480,481,482]:eaves[int(rec[0])]=true
 for t in m.tops:
  if field_art.town_art.cleared.has(int(t[0])) or field_art.detail.cleaned.has(int(t[0])):continue
  var pos=at(t[0])
  var counter=seller!=null and t[0]==seller[0]+seller[1]*m.w
  for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
   # The countertop begins 12 pixels down the original 32-pixel tile.
   var low=lerpf(.375,1.,uv.y) if counter else uv.y
   var pt=pos+Vector3(uv.x-.5,0,low-.5)
   mesh.set_uv(Vector2(pt.x/m.w,pt.z/m.h))
   if eaves.has(int(t[0])):pt.z-=.76*(1.-uv.y)
   # A priority tile sorts at its base row. Cancel the depth slope across
   # its quad while keeping the projection fixed along the camera ray.
   var depth=.72 if counter else (192.*.0051+.6*(t[1]-low))/1.36
   mesh.add_vertex(pt+Vector3(0,1,.6)*depth)
 if m.tops.any(func(t):return not field_art.town_art.cleared.has(int(t[0])) and not field_art.detail.cleaned.has(int(t[0]))):
  var tree=MeshInstance3D.new()
  tree.mesh=mesh.commit()
  var leaf=mat.duplicate()
  leaf.cull_mode=BaseMaterial3D.CULL_DISABLED
  if m.has("tiles"):
   canopy=ShaderMaterial.new()
   canopy.shader=preload("res://shaders/canopy.gdshader")
   for k in media.visual.canopy:canopy.set_shader_parameter(k,media.visual.canopy[k])
   canopy.set_shader_parameter("atlas",front)
   canopy.set_shader_parameter("foliage",wind_texture)
   canopy.set_shader_parameter("dims",Vector2(m.w,m.h))
   tree.material_override=canopy
  else:
   if m.has("foreground"):
    leaf.albedo_texture=tex(m.foreground)
    leaf.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
    leaf.alpha_scissor_threshold=.76 if id in [32,36,37] else .22
   tree.material_override=leaf
  world.add_child(tree)
 goal=nearest(x,y)
 story_goal=goal
 cell=nearest(x+4,y+5)
 if stage==0 and id==2:
  var start=vm.pages["009/1/1"][32][2]
  cell=int(start[2]+start[3]*m.w)
  if cell in passages.maps[str(id)].boxes:cell=nearest(start[2],start[3])
  goal=cell
 elif cell==goal:cell=nearest(x-4,y-4)
 train.outfits=["c妹红-幻想乡.png","c辉夜-幻想乡（2）.png","c妖梦.png"] if stage<2 else ["c妹红.png","c辉夜.png","c妖梦.png"]
 if combat.state.has("ch2_party"):
  train.outfits=combat.members().map(func(id):return second.db.outfits[str(id)])
 train.shown=0
 player=actor(train.outfits[0],cell)
 party.append(player)
 if track.cutaway():player.hide()
 party.append(actor(train.outfits[1],nearest(at(cell).x-2,at(cell).z)))
 if stage==0:
  for j in party.size():
   party[j].visible=combat.state.get("actor_graphics",{}).get(str(j+1),["default"])[0]!=""
 for j in range(2,combat.members().size()):party.append(actor(train.outfits[j],nearest(at(cell).x-j-1,at(cell).z)))
 chests=[]
 for chest in m.chests:
  # Outside the room. Its rewards are branches on V256, never a free loot list.
  if chest[3]=="030/16/1":continue
  var spot=int(chest[0]+chest[1]*m.w)
  var chest_key=chest[3].rsplit("/",true,1)[0]+"/A"
  if not combat.state.has("self_switches"):combat.state.self_switches={}
  if combat.state.opened.has(chest[3]):combat.state.self_switches[chest_key]=1
  if combat.state.self_switches.get(chest_key,0):combat.state.opened[chest[3]]=true
  var event_id=chest[3].rsplit("/",true,1)[0]
  var pages=passages.maps[str(id)].cells.get(str(spot),[])
  if pages.any(func(e):return e.key==event_id and passages.page(e,combat.state)==null):continue
  var chest_sprite=actor(chest[2],spot).get_child(1)
  # Move the lid forward along the view ray so it occludes feet one row behind.
  chest_sprite.position+=Vector3(0,1,.6)*.35
  chest_sprite.frame=int(chest[5])+(12 if combat.state.opened.has(chest[3]) else 0)
  chests.append([spot,chest,chest_sprite])
 for a in m.npcs:
  if a[3]=="036/1/1" and second.progress()<38:continue
  if a[3]=="036/2/1" and second.progress()<37:continue
  if id==22 and a[3]=="022/2/1" and second.progress()!=24:continue
  if id==15 and a[3]=="015/12/1":continue # events.lever owns this door
  if a[2] in ["c妹红.png","c辉夜.png","c妖梦.png"] and not second.db.maps.has(str(id)) and a[3] not in ["043/9/1","031/2/1","022/2/1"]:continue
  var k=int(a[1]*m.w+a[0])
  var npc=actor(a[2],k,a[3])
  if a[2]=="c酒武药杂.png" and field_art.detail.map_id==3:field_art.detail.attach_sign(npc.get_child(1),hud.font)
  if events.is_eye(a[3]):events.bind_eye(npc)
  npcs.append([k,a[3],npc])
 if id==19 and stage in [14,16]:
  var director=track.db[stage][1]["0"][1]["10"]
  var spot=int(director[0]+director[1]*m.w)
  npcs.append([spot,route[stage][5],actor(director[2],spot,route[stage][5])])
 if id==11 and stage==31:
  # These four event sprites exist before the player reaches the rescue trigger.
  for event in ["24","25","26","27"]:
   var data=track.db[31][1]["0"][1]["27"] if event=="27" else track.db[31][2][event]
   var k=int(data[0]+data[1]*m.w)
   var node=actor(data[2],k)
   npcs.append([k,"011/"+event+"/1",node])
 var dark=float(id) in media.visual.night_maps
 fx.set_shader_parameter("night",1.0 if dark else 0.0)
 var bed=int(media.audio.map_bgs.get(str(int(id)),-1)) if mode!="title" else -1
 var revisit=second.progress() in [24,39] and mode!="title"
 var bed_gain=1.
 if revisit:
  # The mirror starts Wind02 explicitly. Map 002 itself has no autoplay.
  if id in [2,3]:bed=11
  elif id in [11,12,13,14,15,16]:
   bed=367
   bed_gain=.70 if id in [15,16] else .75
  elif id==24:
   bed=368
   bed_gain=.90
 if bed<0 or ambience!=bed or not bg.playing or fades.has(bg) or not is_equal_approx(ambient_gain,bed_gain):ambient(bed,bed_gain)
 if id==2 and stage in [0,2]:
  audio(-1)
  if stage==2:ambient(int(media.audio.forest_ambient))
 # Maps 19–22 have autoplay disabled. The office cue survives until
 # the party actually leaves the dojo, including reloads after the meeting.
 elif revisit and id in [19,20,21,22,23,24]:audio(1)
 elif id==44 and combat.state.variables.get("25",0)==26:audio(363)
 elif id==29 and stage==30:
  audio(9)
 elif id==21 and stage==29:
  audio(14)
  music.pitch_scale=.9
 elif id==73 and second.progress()>=38 and mode!="title":audio(int(media.audio.maps["29"]))
 elif id==33 and second.progress() in [24,39] and mode!="title":audio(int(media.audio.maps["32"]))
 elif id in [19,20,21,22] and stage==12 and mode!="title":audio(14)
 elif id in [19,20,21,22] and stage in [22,43] and mode!="title":audio(int(media.audio.maps["5"]))
 elif mode!="title":audio(int(media.audio.opening_map if id==2 and stage==0 else media.audio.maps.get(str(int(id)),media.audio.map_default)))
 if id==32:goal=int(10+13*m.w)
 town.prepare()
 sys.init()
 events.prepare()
 if not restoring_map:events.reset_steps()
 passages.refresh(self)
 street.setup(self)
 dojo_fire.setup(self)
 train.reset(self)
 fog.configure(self)
 if id==2 and combat.state.has("variables"):vm.tick(vm.cursor("002/41/1"),combat.state,0.)
 camera(true)

func camera(snap=false):
 var settings=media.motion
 # Speaker nodes anchor bubbles only. Keep the shot across lines and choices.
 var locked=mode in ["talk","pick","read","reveal","task_intro","gallery","crossing"]
 var center=settings.scene_centers.get(route[stage][5]) if map_id==route[stage][0] else null
 if locked and not actions.scripted and not snap and not forest_mask.visible:return
 cam.size=lerpf(cam.size,settings.dialogue_camera_size if mode=="title" else settings.field_camera_size,clampf(settings.camera_zoom_rate,0,1) if not snap else 1.0)
 # Keep the original fixed screen mask. Frame the actors with the event pan
 # in the narrower opening shot, then pull back during the reveal.
 if stage==0 and map_id==2 and forest_mask.visible:
  cam.size=lerpf(10.1,settings.field_camera_size,smoothstep(0.,1.,forest_mask.material.get_shader_parameter("progress")))
 var r=cam.size*.889
 var c=Vector3(player.position.x,0,player.position.z+.35)
 if stage==14 and map_id==19:
  # Frame the instructor during the opening lines. The party enters
  # the shot from the south as the two original camera pans run.
  c=Vector3(15.,0,16.7)+Vector3(actions.pan.x,0,actions.pan.y)
 elif stage==28 and map_id==28 and locked and 18<=ix and ix<43:
  # Keep the attacker and the three challengers above the bottom dialogue.
  c=Vector3(15.5,0,21.0)
 elif stage==28 and map_id==28 and ix>=43 and locked:
  # The original pan follows Youmu north beyond the standing party in 16:9.
  c=Vector3(15.5,0,19.4)
 elif stage==30 and map_id==29 and locked and ix>0:
  # The wide introductory pan ends on the group, even when advanced early.
  c=Vector3(19.5,0,37.35)
 elif locked and stage>=second.initial_stage and second.SHOTS.has(route[stage][5]) and map_id==route[stage][0]:
  var shot=second.SHOTS[route[stage][5]]
  c=Vector3(shot.x,0,shot.y)
 elif actions.scripted:
  c+=Vector3(actions.pan.x,0,actions.pan.y)
 elif center!=null:
  c=Vector3(center[0],0,center[1])
 elif mode=="field":
  c.x+=settings.field_lead[0]
  c.z+=settings.field_lead[1]
 # The 16:9 frame crops the original vertical field. Keep the walker in
 # the fixed light while the two scripted scroll commands catch up.
 if forest_mask.visible and stage==0 and map_id==2 and is_instance_valid(track.cast.get("17")):
  var walker=track.cast["17"].position
  c.x=minf(c.x,walker.x+1.8)
  c.z=maxf(c.z,walker.z+.12)
 # Clamp after smoothing, including frames where dialogue zoom is returning to field size.
 var dest=c+Vector3(0,14,8.4)
 var pos=dest if snap else cam.position.lerp(dest,clampf(settings.camera_follow,0,1))
 var half_z=cam.size*.5*sqrt(1.+.6*.6)+.01
 pos.x=clampf(pos.x,r,m.w-r) if m.w>=2*r else m.w*.5
 pos.z=8.4+(clampf(pos.z-8.4,half_z,m.h-half_z) if m.h>=2*half_z else m.h*.5)
 cam.position=pos
 cam.rotation.x=-atan2(1.0,.6)
 fx.set_shader_parameter("field_view",Vector3(pos.x,pos.z-8.4,cam.size))
 fx.set_shader_parameter("rays_strength",media.visual.light.rays_strength if field_art.outdoor else 0.)

func enter(i,defer_map=false):
 cinema.reset()
 events.active=""
 events.scene=""
 world.visible=true
 if i>=route.size():
  mode="end"
  return
 stage=i
 var r=route[i]
 seq=r[4]
 ix=0
 answers={}
 mode="field"
 if not defer_map:load_map(int(r[0]),r[2],r[3])

var guide_stop=-1
var guide_enemy=-1
func face_guide_stop():
 if cell!=guide_stop or cell==goal or not walk.is_empty():return
 var target=guide_enemy if guide_enemy>=0 else goal
 if guide_enemy>=0:
  if town.auto and second.target!="" and street.patrols.any(func(u):return u.actor[0]==guide_enemy and u.route.get("encounter",false)):
   goal=guide_enemy
   guide_enemy=-1
  else:town.auto=false
 var facing=[int(m.w),-1,1,-int(m.w)].find(int(target-cell))
 if facing>=0:
  train.trail[0][1]=facing
  player.get_child(1).frame=facing*4

func path():
 if map_id==30 and goal==12+10*m.w and field_art.solids.has(int(goal+m.w)):
  goal+=int(m.w)
 guide_enemy=-1
 var occupied=passages.occupancy(self)
 if search_path(occupied):return
 if not occupied[1].is_empty() and search_path([occupied[0],{}]):
  for i in walk.size():
   if occupied[1].has(walk[i]):
    guide_enemy=walk[i]
    walk.resize(i)
    guide_stop=walk.back() if i else cell
    break
 else:
  notice=texts.ui("road")
  until=clock+2
func search_path(occupied):
 var width=int(m.w)
 guide_stop=goal
 var prev={cell:-1}
 var map=passages.maps[str(map_id)]
 var adjacent=street.patrols.any(func(u):return u.route.get("cat",false) and u.actor[0]==goal) or field_art.solids.has(int(goal)) or goal in map.boxes or map.cells.has(str(goal)) and [1,2,4,8].all(func(bit):return not passages.allows(map,goal,bit,combat.state,true,occupied[0]))
 var q=[cell]
 var j=0
 while j<q.size():
  var k=q[j]
  j+=1
  if k==goal:break
  if adjacent and at(k).distance_to(at(goal))==1:
   guide_stop=k
   break
  for a in [k+width,k-width,k+1,k-1]:
   if not prev.has(int(a)) and passages.can_walk(self,k,a,occupied):
    prev[int(a)]=k
    q.append(int(a))
 walk=[]

 if prev.has(guide_stop):
  var v=guide_stop
  while v!=cell:
   walk.push_front(v)
   v=prev[v]
 return prev.has(guide_stop)

func _process(dt):
 if mode=="difficulty":
  difficulty.tick(dt)
  controls.update_layout()
  hud.queue_redraw()
  return
 if mode=="files":
  controls.update_layout()
  repeat_navigation(dt/Engine.time_scale)
  hud.queue_redraw()
  return
 if not on_title() and mode!="pause":slots.seconds+=dt/Engine.time_scale
 if mirror.visible:
  var step=dt/Engine.time_scale
  if mirror.elapsed<mirror.BREAK_AT and mirror.elapsed+step>=mirror.BREAK_AT:shatter()
  mirror.tick(step)
  return
 if speed_label.visible:
  speed_label.position.y=86 if mode in ["battle","win","lost"] else 12
  if Time.get_ticks_msec()>=speed_until:speed_label.hide()
 var window=get_window()
 var desired=Vector2i(800,600) if mode=="intro" else Vector2i(1280,720)
 if mode=="title" and not title.visible:
  ambient(-1)
  audio(int(media.audio.title))
 platform.apply(window,desired)
 controls.update_layout()
 if hud.tick_achievements(dt/Engine.time_scale):return
 content.volume(0 if muted else platform.voice)
 if forest_mask.visible and (stage!=0 or mode in ["title","intro"]):forest_mask.hide()
 if mode=="field" and combat.state.get("teach_pending",false) and not (cut.active or cinema.active or actions.waiting() or passages.active):
  combat.state.erase("teach_pending")
  backlog.open(self,true)
 if backlog.visible or mode=="pause":
  repeat_navigation(dt/Engine.time_scale)
  hud.queue_redraw()
  return
 clock+=dt
 if mode=="title":event_rewards.clear()
 if reward_visible():
  event_rewards[0].remaining-=dt/Engine.time_scale
  if event_rewards[0].remaining<=0:event_rewards.pop_front()
  hud.queue_redraw()
 # Queued attacks still draw the defending party during victory and defeat.
 if mode in ["battle","win","lost"]:idle_seconds+=dt/Engine.time_scale
 if events.switching:
  events.animate_switch(dt/Engine.time_scale)
  hud.queue_redraw()
  return
 if cinema.active and not cut.active:
  cinema.tick(dt/Engine.time_scale)
  hud.queue_redraw()
  return
 if cut.active:
  var real_dt=dt/Engine.time_scale
  actions.tick(real_dt)
  cut.tick(real_dt)
  hud.queue_redraw()
  return
 actions.tick(dt)
 if mode=="trap":
  if not actions.waiting():second.advance(false)
  hud.queue_redraw()
  return
 fog.tick(self,dt)
 var was_field=mode=="field"
 street.tick(self,dt)
 if was_field and mode!="field":return
 if not actions.waiting() or mode not in ["talk","pick"]:
  dialogue.tick(self,dt)
  repeat_dialogue(dt/Engine.time_scale)
  repeat_stat(dt/Engine.time_scale)
  repeat_navigation(dt/Engine.time_scale)
 if mode=="chapter_card":
  chapter.tick(dt/Engine.time_scale)
  hud.queue_redraw()
  return
 if mode=="bag":combat.book_tick(dt)
 if mode=="field":events.parallel_tick(dt)
 if mode=="reveal":
  track.tick_reveal(dt)
 if events.scene=="" or mode not in ["battle","win","lost"]:
  if mode in ["battle","win","lost"]:combat.advance_presentation(dt)
  else:combat.elapsed+=dt
 if mode in ["battle","win","lost"]:combat.tick_totals(dt/Engine.time_scale)
 combat.update_fx(hud)
 if defeat_pending:sync_defeat()
 if mode=="win":combat.sync_victory()
 if mode=="battle":
  combat.try_clear()
  combat.sync_escape()
 var events_manual=false
 # Share a single time budget across a tile boundary. With a held key
 # the next tile receives only the fraction left after the landing.
 var walk_dt=dt
 delay-=dt
 if delay<.00001:delay=0.
 flash=max(0,flash-dt)
 if mode=="crossing":
  hud.queue_redraw()
  if not actions.waiting() and actions.clips.is_empty():
   if interlude.finish_motion(self):return
   passages.complete(self)
  camera()
  return
 if mode=="field":
  passages.refresh(self)
  if passages.pending>=0 and delay<=0:
   var landed=passages.pending
   passages.pending=-1
   if landed==cell:
    var spent=minf(walk_dt,player.position.distance_to(at(cell))/train.speed)
    if spent>0.:train.tick(self,spent+.000001)
    walk_dt=maxf(0.,walk_dt-spent)
    if passages.manual and second.interact(landed):return
    if passages.manual and passages.contact(self,landed):return
    if events.desert_step():return
    if town.next_gate<0 and route[stage][0]==map_id and stage not in [7,8,9] and story_ready():
     var adjacent=at(cell).distance_to(at(goal))==1 and not passages.can_walk(self,cell,int(goal),[passages.occupancy(self)[0],{}])
     if goal==story_goal and (cell==goal or (adjacent and (passages.manual or (cell==guide_stop and guide_enemy<0)))):
      walk=[]
      town.auto=false
      advance()
      return
 # Check before accepting input, including a save restored on the far side
 # of the rescue tile. All three walkable lanes lead to this same encounter.
 if mode=="field" and stage==31 and map_id==11 and ix==0 and delay<=0 and combat.state.variables.get("25",0)==9:
  var tile=Vector2i(int(cell)%int(m.w),int(cell)/int(m.w))
  if Rect2i(19,35,9,3).has_point(tile):
   walk=[]
   town.auto=false
   cell=19+37*int(m.w)
   train.reset(self)
   advance()
   return
 if mode=="field" and delay<=0 and walk_dt>.00001:
  var dir=controls.direction()
  var dest=cell
  if dir!=Vector2.ZERO:
   town.auto=false
   walk=[]
   dest=passages.attempt(self,int(sign(dir.x)),0 if dir.x else int(sign(dir.y)))
   if mode!="field":return
  elif walk.size():
   if not passages.can_walk(self,cell,walk.front(),passages.occupancy(self)):
    path()
    if walk.is_empty():town.auto=false
   if walk.size():
    dest=walk.pop_front()
    passages.door(self,dest,true)
  events_manual=dir!=Vector2.ZERO
  if dest!=cell:
   var row=[int(m.w),-1,1,-int(m.w)].find(int(dest-cell))
   train.step(self,dest,row,0,true)
   passages.pending=int(dest)
   passages.manual=events_manual
   if mode=="field" and map_id==15 and stage==9 and cell==5+31*m.w and not combat.state.self_switches.get("015/11/A",0):
    combat.state.resume_guide=not events_manual
    begin_side("015/11/1")
    return
   if not events_manual:face_guide_stop()
   delay=maxf(0.,1./train.speed-walk_dt)
 if mode=="field":
  events.tick(dt,events_manual)
  town.tick()
 if mode=="field" and walk_dt>.00001:train.tick(self,walk_dt)
 camera()
 hud.queue_redraw()

func passes(tests):
 for t in tests:
  if t[0] is String and t[0]=="honey":
   if answers.get("honey",0)!=t[1]:return false
  elif t[0] is String and t[0]=="floor":
   if combat.state.variables.get("42",0)>0:return false
  elif t[0] is String and t[0]=="paid":
   if answers.get("paid",-1)!=t[1]:return false
  elif t[0] is String and t[0]=="stone":
   if int(kit.count("境界石")>0)!=t[1]:return false
  elif t[0] is String and t[0]=="var":
   var value=combat.state.variables.get(str(int(t[1])),0)
   var matched=value==t[2] if t[3]==0 else value>=t[2]
   if matched!=t[4]:return false
  elif t[0]<0:
   if int(combat.state.flags.get(str(-int(t[0])),0))!=int(t[1]):return false
  elif answers.get(str(int(t[0])),-1)!=int(t[1]):return false
 return true

# Map002 event 17 uses variable coordinates in the 640 x 480 RGSS viewport.
func update_mask():
 var p=combat.state.get("forest_mask",[])
 forest_mask.visible=stage==0 and map_id==2 and not p.is_empty() and mode not in ["title","intro"]
 if not forest_mask.visible:return
 var vars=combat.state.variables
 var pos=Vector2(vars[str(int(p[4]))],vars[str(int(p[5]))])
 var ratio=Vector2(1280./640.,720./480.)
 forest_mask.material.set_shader_parameter("mask_tex",tex(forest_wipe.mask))
 forest_mask.material.set_shader_parameter("softness",media.visual.wipe_softness)
 forest_mask.material.set_shader_parameter("progress",0.)
 forest_mask.texture=tex(p[1])
 forest_mask.position=pos*ratio
 forest_mask.scale=Vector2(p[6],p[7])/100.*ratio
 forest_mask.modulate.a=p[8]/255.
 camera(true)

var lessons=preload("res://scripts/lessons.gd").new()
func start_lesson():
 var s=combat.state
 if map_id!=29 or s.variables.get("25",0)!=23:return false
 for group in passages.maps["29"].cells.values():
  for ev in group:
   if ev.key!="029/8":continue
   if passages.page(ev,s)!=ev.pages[0]:return false
   var pos=at(cell)
   enter(34,true)
   town.place(29,pos.x-.5,pos.z-.5,2)
   advance()
   return true
 return false

var first_tasks=JSON.parse_string(FileAccess.get_file_as_string("res://assets/first_tasks.json"))
var gallery=JSON.parse_string(FileAccess.get_file_as_string("res://assets/gallery.json"))
var gallery_full=false
var gallery_return=""
func open_gallery():
 gallery_return=mode
 mode="gallery"
 page=0
 gallery_full=false

func commands(skipping=false):
 var s=combat.state
 for op in route[stage][7].get(str(ix),[]):
  if not passes(op[3]):continue
  if cinema.owns(self,op[0]) and int(op[1]) in [106,249,250]:continue
  if stage==28 and op[0]==171 and events.outcome!="victory":continue
  var key="%s:%d"%[route[stage][5],op[0]]
  var v=op[2]
  if not skipping and not s.history.has(key):
   if stage==10:actions.emote_before(int(op[0]))
   actions.transfer_before(route[stage][5],int(op[0]))
  if not s.history.has(key) and ((op[0]==0 and route[stage][5] in ["017/2/1","017/2/2","017/2/3"]) or (op[0]==4 and route[stage][5]=="168/7/1")):
   train.face_leader(self)
  match int(op[1]):
   207:
    if not skipping and not s.history.has(key):actions.expression(v)
   106,202,203,209,210:
    # In the fixed widescreen arrival shot the six old map pans are invisible.
    # Let the party look around while the first line types out.
    var obsolete=stage==30 and ix==0 and map_id==29 and int(op[1]) in [106,203,210] and (op[0]==4 or (op[0]>=27 and op[0]<=38))
    if not obsolete and not s.history.has(key):
     actions.command(int(op[1]),v)
     # 005/6/1 commands 6–7 follow the leader's turn and wait.
     if route[stage][5]=="005/6/1" and op[0]==5:
      actions.clips.append(["party_turn",actions.barrier,0.,[0,12],null,0])
   204:fog.configure(self)
   121:
    for n in range(int(v[0]),int(v[1])+1):s.flags[str(n)]=1-int(v[2])
   123:
    if not s.has("self_switches"):s.self_switches={}
    s.self_switches[route[stage][5].get_slice("/",0)+"/"+route[stage][5].get_slice("/",1)+"/"+v[0]]=1-int(v[1])
   133:s.victory_me=v[0]
   249,250:
    if key==dojo_fire.BREAK_KEY and not s.history.has(key):
     if skipping:dojo_fire.crack(self,1.,true)
     else:actions.clips.append(["ward_break",actions.barrier,40.,null,null,0])
    elif not skipping and not s.history.has(key):
     if stage==0 and op[0]==280 and actions.clips.any(func(c):return c[0]=="forest_light"):
      actions.clips.append(["forest_audio",actions.barrier,0.,ix,v,0])
     else:effect(v[0],v[2]/100.,v[1]/100.,op[1]==249)
   134:s.save_disabled=v[0]==0
   322:
    if not s.has("actor_graphics"):s.actor_graphics={}
    s.actor_graphics[str(int(v[0]))]=v.slice(1)
    if stage==0:
     # The event actors still own the scene until the forest fades out.
     var role=track.cast.get(str(16+int(v[0])))
     party[int(v[0])-1].visible=v[1]!="" and not (is_instance_valid(role) and role.visible)
   355:
    if s.history.has(key):continue
    if not s.has("tasks"):s.tasks=[]
    match v[0]:
     "award_tp":
      if not s.has("tp"):s.tp={}
      for who in [v[1],v[2]]:
       var id=str(int(who))
       s.tp[id]=s.tp.get(id,0)+int(v[3])
     "unlock_assist":
      if not s.has("unlocked_assists"):s.unlocked_assists={}
      s.unlocked_assists[str(int(v[1]))]=true
     "talents","assists":
      s.history[key]=true
      lessons.open(self,v[0])
      return true
     "scene_image":s.scene_image=v[1]
     "shop_change":
      town.change_stock(s,v)
     "gallery_add":
      if not s.has("gallery"):s.gallery={}
      s.gallery[v[1]]=1
     "gallery_change":
      if not s.has("gallery_mod"):s.gallery_mod={}
      s.gallery_mod[v[1]]=v[2]
     "gallery_open":
      s.history[key]=true
      gallery_full=false
      gallery_return="skip" if skipping else "advance"
      mode="gallery"
      page=0
      return true
     "checkpoint":
      s.history[key]=true
      save_game(true)
     "entry_fee":answers["paid"]=int(s.gold>=1000)
     "chapter_title":kit.award(str(int(v[1])))
     "learn_recipe":
      if sys.learn_recipe(int(v[1])-1) and not skipping and not s.history.has(key):effect("learn_se")
     "$scene = Scene_Task.new":
      s.history[key]=true
      if skipping and route[stage][5] not in ["002/22/1","017/2/1"]:continue
      mode="task_intro"
      sel=0
      return true
     "get_task(1)","get_task(2)","get_task(3)","get_task(4)","get_task(5)","get_task(6)","get_task(7)","get_task(8)","get_task(9)","get_task(10)","get_task(11)","get_task(12)":
      var task=v[0].trim_prefix("get_task(").trim_suffix(")")
      accept_task(task,skipping)
     _:push_error(key+" "+v[0])
   231:
    s.forest_mask=v
    update_mask()
   235:
    s.erase("forest_mask")
    if stage==0 and op[0]==278 and not skipping and forest_mask.visible:
     actions.clips.append(["forest_light",actions.barrier,forest_wipe.frames,ix,[],0])
     actions.barrier+=forest_wipe.frames
    else:update_mask()
   201:
    if stage in [32,33] and v[0]==0 and v[1]!=map_id:
     if stage==32:enter(33,true)
     town.place(int(v[1]),v[2],v[3],int(v[4]))
     s.history[key]=true
     if stage==33 and map_id==30:advance(skipping)
     elif not start_lesson():mode="end"
     return true
    if v[0]==0 and v[1]==map_id:
     cell=int(v[2]+v[3]*m.w)
     goal=cell
     # A same-map teleport invalidates the preceding movement origin.
     actions.poses.erase("-1")
     for j in range(1,party.size()):actions.poses.erase("party"+str(j))
     player.position=at(cell)
     if v[4]!=0:player.get_child(1).frame=(int(v[4])/2-1)*4
     train.reset(self)
     camera(true)
   122:
    if s.history.has(key):continue
    # 071:121, 027:37, 023:242. RGSS uses 128 units per tile.
    if v[3]==6 and v[4]==-1 and int(v[5]) in [3,4] and v[2]==0:
     var axis=int(v[5])-3
     var tile=[int(cell)%int(m.w),int(cell)/int(m.w)][axis]
     var center=[320-16,240-16][axis]*4
     var edge=[m.w-20,m.h-15][axis]*128
     var offset=maxi(0,mini(tile*128-center,edge))
     var coord=int((tile*128-offset+3)/4)+[16,32][axis]
     for n in range(int(v[0]),int(v[1])+1):vm.write_variable(s,n,coord)
     s.history[key]=true
     continue
    if v[3]!=0:continue
    for n in range(int(v[0]),int(v[1])+1):
     var old=s.variables.get(str(n),0)
     if int(v[2]) in [0,1,2]:vm.write_variable(s,n,[v[4],old+v[4],old-v[4]][int(v[2])])
   125:
    if s.history.has(key) or v[1]!=0:continue
    event_sound(125,combat.gain_gold(v[2]*(1 if v[0]==0 else -1)),skipping)
   129:
    if v[1]==1 and v[0]==5 and not s.history.has(key):
     s.youmu_left=true
     if party.size()==3:party.pop_back().queue_free()
    if not s.history.has(key) and v[1]==0 and v[2]==1 and combat.db.heroes.has(str(int(v[0]))):
     combat.set_level(int(v[0]),1)
     combat.recover(int(v[0]))
   318:
    if not s.has("skill_changes"):s.skill_changes={}
    var owner=str(int(v[0]))
    if not s.skill_changes.has(owner):s.skill_changes[owner]={}
    var member=combat.members().find(int(v[0]))
    if v[1]==0 and not skipping and not s.history.has(key) and member>=0 and int(v[2]) not in combat.stats(member).skills:effect("learn_se")
    s.skill_changes[owner][str(int(v[2]))]=v[1]==0
   314:
    if not s.history.has(key):combat.recover(int(v[0]))
   316:
    if not s.history.has(key) and v[2]==0:
     var ids=combat.members() if v[0]==0 else [int(v[0])]
     var learned=false
     for id in ids:
      var lv=combat.F.level(combat.xp_for(id),combat.curve(id))
      var member=combat.members().find(id)
      var prior=combat.stats(member).skills if member>=0 and not skipping else []
      combat.set_level(id,lv+int(v[3])*(1 if v[1]==0 else -1))
      if member>=0 and not skipping and combat.stats(member).skills.any(func(skill):return skill not in prior):learned=true
     if learned:effect("learn_se")
   126,127,128:
    if s.history.has(key) or v[2]!=0:continue
    event_item(op[1],v[0],op[4],v[3]*(1 if v[1]==0 else -1),skipping)
  s.history[key]=true
 return false

func empty_choice_prompt():
 return item[0]=="say" and item[1][1].strip_edges()=="" and ix<seq.size() and seq[ix][0] is String and seq[ix][0]=="pick"
# Side dialogues share the route interpreter, but must return to the current map.
func begin_side(event):
 var index=route.find_custom(func(r):return r[5]==event)
 if index<0:return false
 var s=combat.state
 s.side_return=[stage,ix,answers,goal]
 stage=index
 seq=route[index][4]
 ix=0
 answers={"honey":int(s.loot.get(events.db.honey,0)>0)}
 walk=[]
 town.auto=false
 stop_repeat()
 advance()
 return true

func finish_side():
 var s=combat.state
 for obj in events.field:
  if obj[1].get("script","")==route[stage][5]:obj[2].hide()
 var prev=s.side_return
 stage=int(prev[0])
 seq=route[stage][4]
 ix=int(prev[1])
 answers=prev[2]
 goal=int(prev[3])
 s.erase("side_return")
 mode="field"
 actions.reset()
 track.clear()
 for unit in party:unit.show()
 town.prepare()
 camera(true)
 if s.get("resume_guide",false):town.guide()
 s.erase("resume_guide")

func story_ready():
 if second.active():return false
 if interlude.unlocked(self):return false
 if map_id in [36,37,43,44,45]:return false
 if stage!=32:return true
 var vars=combat.state.variables
 return int(vars.get("25",0))==22 and int(vars.get("185",0))!=11

func finish_story_audio():
 # Finish pending fades and release any music held by a skipped ME.
 if fades.has(music):audio(-1)
 if fades.has(bg):ambient(-1)
 if is_instance_valid(fanfare):stop_fanfare()

func advance(skip=false,resuming=false):
 if skip:finish_story_audio()
 if stage>=second.initial_stage:
  second.advance(skip)
  return
 if skip and not cinema.pics.is_empty():cinema.reset()
 actions.finish()
 world.visible=true
 while ix<seq.size():
  if not resuming and not skip and cinema.begin(self):return
  if not resuming and not skip and route[stage][5] in ["003/34/1","030/4/1"]:
   if cut.paired(self,route[stage][5],0,advance,ix):return
  if not resuming and commands(skip):return
  if skip:actions.finish()
  if not resuming and not skip and track.db[stage][0].has(str(ix)):
   track.begin_reveal(track.db[stage][0][str(ix)])
   return
  resuming=false
  cues(ix,skip)
  item=seq[ix]
  ix+=1
  sel=0
  if item[0]=="pick":
   if not passes(item[3]):continue
   mode="pick"
   return
  if item[0]=="fight":
   if item.size()>5 and not passes(item[5]):continue
   fight()
   return
  if passes(item[2]):
   if skip:
    backlog.story(self)
    continue
   mode="talk"
   track.frame()
   actions.dialogue_reactions(route[stage][5],ix-1,false)
   if stage==30 and map_id==29 and ix==1:camera(true)
   actions.tick(0.)
   if empty_choice_prompt():continue
   return
 if not skip and cinema.begin(self):return
 if not skip and stage==33 and cut.paired(self,route[stage][5],0,advance,ix):return
 if commands(skip):return
 cues(ix,skip)
 if combat.state.has("side_return"):
  finish_side()
  return
 if not skip and stage in [7,8] and cut.fade_local(self,finish_route):return
 if not skip and cut.begin(self):return
 finish_route()

func finish_route():
 var old_id=map_id
 var old_pos=at(cell)
 var previous=stage
 # The original event IDs remain stable in saves even when the route branches.
 var following={2:41,41:5,5:3,4:42,42:6}.get(stage,stage+1)
 if interlude.unlocked(self):
  mode="field"
  world.visible=true
  cinema.reset()
  town.prepare()
  passages.refresh(self)
  return
 if route[stage][5] in [interlude.DESERT,interlude.TOWN,interlude.CAR,interlude.SUITE,interlude.NORTH,interlude.CONTEST]:
  interlude.complete_scene(self)
  return
 if stage==34:following=route.size()
 # In older saves the first restaurant scene could already be in progress after the footprints.
 if stage==5 and combat.state.variables.get("25",0)==5:following=42
 if stage in [7,8]:
  var local=combat.state.self_switches
  following=7 if not local.get("013/2/A",0) else (8 if not local.get("014/3/A",0) else 9)
 if stage==10 and combat.state.variables.get("25",0)==9:following=31
 if stage==31:following=11
 if stage==30:following=32
 if stage==11 and answers.get("174",1)==0:following=22
 if stage==22:following=12
 if stage==21:following=23
 var drop=events.transfers.get(route[previous][5])
 if previous==5 and following==42:drop=events.transfers["003/19/1"]
 if following>=route.size():
  enter(following)
  return
 var direction=2*(1+int(player.get_child(1).frame/4))
 var trail=train.trail.duplicate(true)
 # Never instantiate the next quest target as an intermediate map.
 enter(following,true)
 if drop==null:
  town.place(old_id,old_pos.x-.5,old_pos.z-.5,direction,trail)
  return
 # Apply the MOD transfer before running the next page's movement commands.
 town.place(int(drop[0]),drop[1],drop[2],int(drop[3]) if drop[3]!=0 else direction)
 if mode!="field":return
 if previous in [41,5,4,42,31]:
  advance()
 elif previous in [28,29] and combat.state.variables.get("25",0)==21:
  advance()
 elif following==2 and combat.state.variables.get("25",0)>=2 and not combat.state.history.has("002/22/1:217"):
  advance()

var battle_music_pending=false
func shatter():
 effect("mirror_break")
 if battle_music_pending:
  battle_music_pending=false
  if mode in ["battle","win","lost"]:start_battle_music()

func start_battle_music():
 var key=str(int(item[3]))
 var bed=int(media.audio.battle_bgs.get(key,-1))
 # Some encounters carry a musical BGS through from the map event.
 if ambience!=bed or (bed>=0 and (not bg.playing or fades.has(bg))):ambient(bed)
 audio(media.track_id(item[3]),0.,media.audio.battle_gain.get(key,1.))
 # Troop pages can reuse the same file at different speeds.
 if second.sound.battle.has(key):music.pitch_scale=second.sound.battle[key][2]/100.

func fight():
 if mirror.visible:return
 stop_defeat()
 if DisplayServer.get_name()!="headless" and is_processing():
  stop_repeat()
  controls.clear()
  mirror.begin(transition_frame())
  if fading and fading.is_valid():fading.kill()
  clear_curtain()
 actions.finish()
 effect("mirror_cracks" if mirror.visible else "battle_start_se")
 if mode!="lost":
  combat.state.pre_music=[song,music_position(),ambience,bg.get_playback_position(),music_gain,ambient_gain]
 world.visible=false
 if mirror.visible and media.track_id(item[3])>=0:
  ambient(-1)
  audio(-1)
  battle_music_pending=true
 else:start_battle_music()
 combat.start()
 if int(item[3]) not in [1,2,28]:combat.start_clock()
 events.start()
 if events.scene=="":combat.start_clock()
 # An automatic opener may finish a scripted battle before the first input.
 if int(item[3])==211 and mode=="lost":events.after()
 hud.queue_redraw()
# MOD script 147 plays System06/System05 on commands 125-128.
# The original System05 bytes are packaged as equip_se.ogg.
# Coalesce same-direction changes from a single interpreter batch.
var reward_frames={}
func accept_task(task,skipping=false):
 var s=combat.state
 if task in s.tasks:return
 s.tasks.push_front(task)
 # Interpreter.get_task -> frame_task.get_task (MOD script 379).
 if not skipping and not s.flags.get("999",0):effect("se_008-System08",1.,.8)

func event_sound(code,delta,skipping=false):
 if skipping or muted or delta==0 or combat.state.get("flags",{}).get(str(int(code)-115),0):return
 var cue="event_gain" if delta>0 else "event_loss"
 var frame_id=Engine.get_process_frames()
 if reward_frames.get(cue,-1)==frame_id:return
 reward_frames[cue]=frame_id
 effect(cue)

var effect_players=[]
var fanfare
func effect(key,pitch=1.,gain=1.,exclusive=false):
 if muted or key=="" or not media.audio.effects.has(key):return
 if DisplayServer.get_name()=="headless" and not "--test-sound" in OS.get_cmdline_user_args():return
 var channel=AudioStreamPlayer.new()
 media.setup(channel,content,media.audio.effects[key],pitch,gain)
 if not channel.stream:
  channel.free()
  return
 add_child(channel)
 if exclusive:
  if is_instance_valid(fanfare):
   fanfare.stop()
   fanfare.queue_free()
  fanfare=channel
  if music.playing:music.stream_paused=true
  channel.finished.connect(release_music.bind(channel))
 effect_players=effect_players.filter(func(c):return is_instance_valid(c) and not c.is_queued_for_deletion())
 effect_players.append(channel)
 channel.set_meta("cue",key)
 channel.finished.connect(channel.queue_free)
 channel.play()
 return channel

var defeat_pending=false
func sync_defeat():
 # The scheduler resolves HP before animating the queued attacks.
 # Story losses use the win screen to continue the plot.
 if not defeat_pending or not combat.defeat_ready():return
 if mode!="lost" and not (mode=="win" and events.outcome=="defeat"):return
 var team=combat.state.team
 if team.is_empty():return
 for i in team.size():
  if team[i].hp>0 or combat.shown_hp(-1-i)>0:return
 defeat_pending=false
 audio(-1)
 ambient(-1)
 effect("defeat",1.,1.,true)

func stop_defeat():
 defeat_pending=false
 if not is_instance_valid(fanfare) or fanfare.get_meta("cue","")!="defeat":return
 stop_fanfare()

func stop_fanfare():
 fanfare.stop()
 fanfare.queue_free()
 release_music(fanfare)

func play_victory():
 battle_music_pending=false
 ambient(-1)
 var cue=combat.state.get("victory_me",{"name":"004-Victory04","pitch":100,"volume":100})
 if muted or cue.name=="":return
 audio(-1)
 effect("victory",cue.pitch/100.,cue.volume/100.,true)
func act():
 combat.act()
 events.after()

var chest_reward={}
var event_rewards=[]

func event_item(code,id,label,amount,skip=false):
 var delta=combat.gain(label,amount,int(id) if code==126 else 0)
 event_sound(code,delta,skip)
 if delta<=0:return
 var name=texts.product({"id":id,"kind":code-126,"name":label})
 event_rewards.append({"name":name,"icon":kit.product(label).icon,"count":delta,"gold":false,"remaining":2.2,"caption":"获得物品"})

func reward_visible():
 if event_rewards.is_empty() or mode not in ["field","talk","read","pick"]:return false
 if cut.active or cinema.active or mirror.visible or backlog.visible or hud.achievement_visible():return false
 if mode!="field" and actions.waiting():return false
 return not (until>clock and chest_reward.get("notice")==notice and chest_reward.end==until)

var notice=""
var until=0.0
var difficulty=preload("res://scripts/difficulty.gd").new()
var slots=preload("res://scripts/save_slots.gd").new()
var saves=preload("res://scripts/save_store.gd").new()
func save_game(checkpoint=false,number=2,screen=null):
 combat.state.patrols=street.snapshot()
 combat.state.follow_trail=train.trail.duplicate(true)
 combat.state.map_pose=actions.snapshot()
 if cinema.cover.a>0.:
  combat.state.scene_cover=cinema.cover.to_html()
 else:combat.state.erase("scene_cover")
 combat.state.fog_offset=[fog.drift.x,fog.drift.y]
 if checkpoint:number=0
 if number<0 or number>slots.LAST:return false
 var path=slots.path(self,number)
 var saved_mode=mode
 if mode=="files":saved_mode="end" if slots.origin=="end" else "field"
 combat.state.erase("chapter_sound")
 if stage>=second.initial_stage and saved_mode in ["talk","pick"] and not checkpoint:
  combat.state.chapter_sound=[song,music_gain,-1 if fades.has(bg) else ambience,ambient_gain]
 var preview=slots.metadata(self,slots.capture(self) if screen==null else screen)
 var ok=saves.write(self,path,[stage,cell,"checkpoint" if checkpoint else saved_mode,ix,answers,sel,hp,sp,enemy,cap,turn,logtext,combat.state,map_id,events.save(),route[stage][5],player.get_child(1).frame],preview)
 notice=texts.ui("save_auto") if checkpoint else texts.ui("saved")
 if ok:
  slots.last_write=path
  slots.title_has_save=true
  if number>=2:slots.current=number
  if not checkpoint:notice=slots.label(number)+"   ·   "+texts.ui("saved")
 if not checkpoint:effect("save_se" if ok else "buzzer_se")
 if not ok:notice=saves.error if saves.error!="" else texts.ui("save_error")
 until=clock+2
 return ok

func restore(checkpoint=false,number=2):
 if checkpoint:number=0
 if number<0 or number>slots.LAST:return
 var path=slots.path(self,number)
 if not FileAccess.file_exists(path):
  notice=texts.ui("no_save")
  until=clock+2
  return
 var doc=saves.parse(FileAccess.get_file_as_string(path))
 var a=saves.decode(self,doc)
 if a.is_empty():
  notice=saves.error
  until=clock+4
  return
 event_rewards.clear()
 slots.loaded(number,doc)
 stop_defeat()
 content.stop()
 dialogue.token=""
 effect("load_se")
 var return_to_entry=saves.fallback
 if saves.relocated:
  notice=texts.ui("relocate")
  until=clock+3
 stop_repeat()
 combat.reset()
 combat.pouch=false
 combat.anim=0
 combat.tracks.clear()
 combat.result_start=0.
 combat.events=[]
 if a[12]!=null:
  combat.state.merge(a[12],true)
  backlog.trim(combat.state)
  chronicle.sync(self)
  combat.restore_data()
  sys.recover_tasks()
 town.init_state()
 restoring_map=true
 var saved_map=a[13]
 var resume_elsewhere=not return_to_entry and saved_map!=null and int(saved_map)!=int(route[int(a[0])][0])
 enter(int(a[0]),resume_elsewhere)
 if resume_elsewhere:town.place(int(saved_map),0,0)
 restoring_map=false
 if return_to_entry:
  notice=texts.ui("fallback")
  until=clock+4
  return
 cell=int(a[1])
 # The original scripted desk pose deliberately occupies the desk tile.
 if passages.rim(self,cell) and not (map_id==30 and cell==12+11*m.w and a[2] in ["talk","pick"] and route[stage][5].begins_with("030/4/")):
  cell=nearest(int(cell)%int(m.w),int(cell)/int(m.w))
 player.position=at(cell)
 mode="field" if a[2] in ["atlas","tour"] else a[2]
 if mode=="end" and interlude.unlocked(self):mode="field"
 if stage==30 and mode=="end" and combat.state.variables.get("25",0)==22:
  var saved_cell=cell
  enter(32)
  cell=saved_cell
  player.position=at(cell)
  a[3]=0
 if a.size()>16:player.get_child(1).frame=int(a[16])
 train.restore(self,combat.state.get("follow_trail",[]))
 street.restore(self,combat.state.get("patrols",{}))
 update_mask()
 combat.state.can_jump=false
 combat.state.flags["678"]=0
 ix=int(a[3])
 answers=a[4]
 for k in answers:answers[k]=int(answers[k])
 sel=int(a[5])
 hp=int(a[6])
 sp=int(a[7])
 enemy=int(a[8])
 cap=int(a[9])
 turn=int(a[10])
 logtext=a[11]
 if stage==33 and mode=="end" and start_lesson():return
 if town.arrival(map_id):return
 # Repair old saves whose forced approach began at the destination.
 var entry=town.ARRIVALS.get(stage)
 if entry!=null and map_id==entry[0] and stage in [12,14,15,16] and ix>0:
  var end_y=7 if stage==12 else 18
  if stage==14 and ix<=(6 if combat.state.flags.get("51",0) else 14):end_y=32
  var target=int(entry[1]+end_y*m.w)
  var saved=combat.state.get("map_pose",[])
  if saved.size()==4 and saved[0].has("-1"):
   saved[0]["-1"][0]=entry[1]
   saved[0]["-1"][1]=end_y
  if cell!=target:
   cell=target
   train.reset(self)
   camera(true)
 # Older builds started the eight-step route at the desk. After those
 # steps, 022/2/1 only changes facing, so saved dialogue keeps its line.
 if stage==22 and map_id==22:
  if mode=="field" and ix==0:
   town.place(22,9,18)
   return
  if mode=="talk" and ix>0:
   var saved_pose=combat.state.get("map_pose",[])
   if saved_pose.size()==4 and saved_pose[0].has("-1"):
    saved_pose[0]["-1"][0]=9
    saved_pose[0]["-1"][1]=10
    if cell!=int(9+10*m.w):
     cell=int(9+10*m.w)
     train.reset(self)
 actions.restore(combat.state.get("map_pose",[]))
 if mode in ["talk","pick","task_intro"] and combat.state.has("scene_cover"):
  cinema.cover=Color.from_string(combat.state.scene_cover,Color.TRANSPARENT)
  cinema.queue_redraw()
 var fog_pos=combat.state.get("fog_offset",[0,0])
 fog.drift=Vector2(fog_pos[0],fog_pos[1])
 if mode=="field" and ix==0 and stage==10 and map_id==16 and combat.state.variables.get("25",0)==8:
  cell=269
  player.get_child(1).frame=12
  train.reset(self)
  advance()
  return
 if mode=="field" and ix==0 and stage==11 and map_id==3 and combat.state.variables.get("25",0)==9:
  cell=int(13+34*m.w)
  player.get_child(1).frame=12
  train.reset(self)
  advance()
  return
 if mode=="field" and ix==0 and ((stage==41 and map_id==7) or (stage==42 and map_id==10)):
  advance()
  return
 if mode=="checkpoint":
  advance()
  return
 if ix:item=second.choice_row(seq[ix-1]) if stage>=second.initial_stage else seq[ix-1]
 if a[14]!=null:events.restore(a[14])
 if mode=="pick" and not passes(item[3]):
  advance()
  return
 if mode=="talk":track.frame()
 if mode in ["talk","pick"]:
  second.restore_computer()
  for j in ix:cues(j,true)
  if stage>=second.initial_stage and combat.state.has("chapter_sound"):
   var channels=combat.state.chapter_sound
   audio(int(channels[0]),0.,channels[1])
   ambient(int(channels[2]),channels[3])
  if mode=="talk" and empty_choice_prompt():
   advance()
   return
 if mode in ["battle","win","lost"]:
  world.visible=false
  start_battle_music()
  combat.ai.db=combat.db
  combat.ring.reset(self)
  if not combat.state.has("round_no"):
   if mode=="win":combat.state.cleared[str(stage)]=true
   fight()
 if mode=="field" and not saves.relocated:
  notice=texts.ui("loaded")
  until=clock+2
 camera(true)

func menu(n):
 if n=="rewards":hud.awards.reset()
 if mode not in ["book","chapters","rewards"]:back=mode
 mode=n
 page=0

func entries():
 if mode=="rewards":return rewards.filter(func(r):return combat.state.get("titles",{}).get(str(r[0]),false))
 if mode=="book":return kit.journal() if back=="field" else data.book.keys().filter(func(event):return not data.book[event].is_empty())
 return [0,1,2,41,5,3,4,42]+range(6,11)+[31,11,22]+range(12,22)+range(23,31)+[32,33,34]

var beds=JSON.parse_string(FileAccess.get_file_as_string("res://assets/beds.json"))
var bed={}
var bed_branch=0
func finish_bed():
 combat.recover(0)
 combat.state.flags["3"]=1
 mode=source
 bed={}

func bed_input(k,ok,step):
 if mode=="bed_choice":
  if step:sel=posmod(sel+step,2)
  if not ok and k!=KEY_ESCAPE:return
  bed_branch=2 if k==KEY_ESCAPE else sel+1
  reading=bed.lines[bed_branch]
  line_no=0
  mode="read"
  return
 if not ok and k!=KEY_ESCAPE:return
 line_no+=1
 if line_no<reading.size() and k!=KEY_ESCAPE:return
 if bed_branch==0 and k!=KEY_ESCAPE:
  sel=0
  mode="bed_choice"
 elif bed_branch==1:
  player.get_child(1).frame=0
  effect("rest_me",1.,1.,true)
  if not cut.paired(self,bed.key,0,finish_bed):finish_bed()
 else:
  combat.state.flags["3"]=1
  bed={}
  mode=source

func read_event(l):
 source=mode
 reading_event=l
 if source=="field":street.face_player(self,l)
 reading=kit.review(l) if source=="book" and back=="field" else data.book[l]
 line_no=0
 mode="read"

func take_chest():
 var front=cell+[int(m.w),-1,1,-int(m.w)][int(player.get_child(1).frame/4)]
 var facing=chests.find_custom(func(pair):return pair[0]==front and at(cell).distance_to(at(front))==1)
 for pair in ([chests[facing]] if facing>=0 else chests):
  var c=pair[1]
  if at(cell).distance_to(at(pair[0]))!=1 or combat.state.opened.has(c[3]):continue
  combat.state.opened[c[3]]=true
  combat.state.self_switches[c[3].rsplit("/",true,1)[0]+"/A"]=1
  pair[2].frame=12+int(c[5])
  notice=""
  for v in c[4]:
   if v[0]==125:
    event_sound(125,combat.gain_gold(int(v[3])))
    notice+=texts.ui("money",{"amount":int(v[3])})+"  "
    continue
   notice+=texts.product({"id":v[1],"kind":v[0]-126,"name":v[2]})+" ×"+str(int(v[3]))+"  "
   event_sound(v[0],combat.gain(v[2],v[3],v[1] if v[0]==126 else 0))
  if c[3]=="037/48/1":kit.award("34")
  var reward=c[4][0]
  var gold=int(reward[0])==125
  var name="金钱" if gold else texts.product({"id":reward[1],"kind":reward[0]-126,"name":reward[2]})
  var icon="" if gold else kit.product(reward[2]).icon
  until=clock+2.2
  chest_reward={"notice":notice,"end":until,"name":name,"icon":icon,"gold":gold,"count":int(reward[3])}
  if not muted:chime.play()
  return true
 return false
func open_section(index):
 walk=[]
 town.auto=false
 kit.reset()
 match index:
  0:mode="bag"
  3:sys.open("能力增强")
  1:
   combat.sheet=0
   mode="panel"
  2:sys.open("符卡技能")
  4:sys.open("物品制作")
  5:sys.open("系统管理")
  6:
   if not kit.journal().is_empty():menu("book")
   else:
    notice=kit.text("empty_journal")
    until=clock+2.
  7:
   if field_menu.available(self,1):sys.open("境界之力")
   else:
    notice=kit.text("border_locked")
    until=clock+2.
  8:sys.open("图鉴收集")
  9:sys.open("旅行手札")
  10:menu("rewards")
 return

var test_hint_until=0
func key(k):
 if mode=="trap":return
 if hud.achievement_input(k):return
 if mode=="difficulty":
  difficulty.key(self,k)
  return
 if mode=="files":
  slots.key(self,k)
  return
 if k==KEY_F1:
  if mode=="battle":
   combat.clear_requested=true
   combat.try_clear()
   hud.queue_redraw()
  return
 if backlog.input(self,k):return
 if mode=="pause":
  field_menu.key(self,k)
  return
 if events.switching or cut.active or (cinema.active and (cinema.poem.is_empty() or k not in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT])):return
 if k==KEY_F11:
  platform.change(self,11,1)
  return
 if k in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT]:
  var slot=5-sys.index if mode=="systems" and sys.tab=="系统管理" and sys.index in [4,5] else speed_slot()
  change_speed(slot,-1 if k in [KEY_MINUS,KEY_KP_SUBTRACT] else 1)
  return
 if mode=="panel" and k in [KEY_Q,KEY_R]:return
 if mode=="systems" and sys.tab=="物品制作" and k in [KEY_C,KEY_Q,KEY_R]:return
 if mode=="task_intro":
  if k==KEY_ESCAPE:advance()
  elif combat.state.tasks.size()>0:
   if k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:sel=posmod(sel+(1 if k in [KEY_DOWN,KEY_S] else -1),combat.state.tasks.size())
  return
 if mode=="chapter_card":return
 # Monologues follow scaled game time. Only hold-to-skip can interrupt.
 if mode=="intro":return
 var ok=k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] or (mode!="field" and k in [KEY_E,KEY_Z])
 var step=int(k in [KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S])-int(k in [KEY_LEFT,KEY_UP,KEY_A,KEY_W])
 if mode=="mirror_confirm":
  if step:
   sel=1-sel
   effect("cursor_se")
  elif ok or k==KEY_ESCAPE:interlude.answer_mirror(self,ok and sel==0)
  hud.queue_redraw()
  return
 if mode=="chronicle":
  chronicle.key(self,k,step,ok)
  return
 if lessons.awakening.active(self):
  lessons.awakening.input(self,k,step,ok)
  return
 if mode in ["pick","battle","shop","bag","panel","systems","book","chapters","rewards"] and (mode!="battle" or events.scene==""):
  if step or k in [KEY_Q,KEY_R]:effect("cursor_se")
  elif ok and mode!="shop" and not (mode=="battle" and combat.ring.insufficient()):
   if mode!="systems" or (sys.tab!="物品制作" and (not sys.confirming or sys.confirm_yes)):effect("decision_se")
  elif k==KEY_ESCAPE and mode!="battle":effect("cancel_se")
 if not bed.is_empty() and mode in ["read","bed_choice"]:
  bed_input(k,ok,step)
  return
 if mode=="recovery":
  if step:sel=posmod(sel+step,2)
  if ok or k==KEY_ESCAPE:events.recover(ok and sel==0)
  return
 if mode=="assists":
  lessons.input(self,k,step,ok)
  return
 if mode=="gallery":
  if k==KEY_ESCAPE:
   if gallery_full:gallery_full=false
   elif gallery_return in ["advance","skip"]:advance(gallery_return=="skip")
   else:mode=gallery_return
  elif step or k in [KEY_Q,KEY_R]:hud.portraits.move(self,k,step)
  elif ok and hud.portraits.unlocked(self,page):gallery_full=not gallery_full
  return
 if k==KEY_V and mode in ["field","end"]:
  open_gallery()
  return
 if k==KEY_F7 and mode in ["title","field","end"]:
  restore(true)
  return
 if mode=="field" and k==KEY_Q:
  if not actions.waiting() and not passages.active:train.cycle_leader(self)
  return
 if mode=="field" and k in [KEY_ESCAPE,KEY_F]:
  field_menu.open(self,k==KEY_F)
  return
 if (k==KEY_F12 and mode=="field") or (k==KEY_ESCAPE and mode=="end"):
  mode="title"
  title.start=true
  title.ticks=88
  title.choice=int(slots.scan(self))
  return
 if mode=="systems":
  sys.input(k,step,ok)
  return
 if mode=="field" and k==KEY_M:
  sys.minimap_visible=not sys.minimap_visible
  hud.queue_redraw()
  return
 if mode=="field" and k==KEY_C:
  field_menu.focus=field_menu.TABS
  field_menu.from_bag=false
  open_section(field_menu.ORDER[0])
  return
 if k==KEY_F6:
  toggle_audio()
  return
 if k==KEY_F8:
  if mode=="field":slots.quick(self,1)
  return
 if mode=="reveal":
  if ok or k==KEY_X:
   dissolve()
   advance(k==KEY_X,true)
  return
 if mode=="shop":
  town.input(k,step,ok)
  return
 if k==KEY_F9:
  if mode=="title":slots.open(self,false)
  elif slots.current>=2:restore(false,slots.current)
  elif FileAccess.file_exists(SAVE):restore()
  elif slots.scan(self):restore(false,slots.recent)
  else:restore()
  return
 if mode=="bag":
  if combat.state.has("book_flow"):
   combat.book_input(step,ok)
   return
  kit.bag_input(k,step,ok)
  return
 if mode=="panel":
  kit.panel_input(k,step,ok)
  return
 if mode=="crossing":return
 if mode=="read":
  if town.service!="" and town.service_key(k,ok):return
  if passages.active and actions.waiting():return
  if k==KEY_ESCAPE:mode=source
  elif ok or step:
   line_no=max(0,line_no+(1 if ok else step))
   if line_no>=reading.size():mode=source
  if source=="field" and mode=="field" and interlude.db.locals37.has(reading_event):interlude.end_chat(self)
  if source=="field" and reading_event==interlude.MIRROR and mode=="field":interlude.depart(self)
  if source=="field" and reading_event==interlude.INTRO:interlude.dialogue(self)
  if passages.active and mode!="read":passages.complete(self)
  return
 if mode=="rewards":
  hud.awards.input(self,k,step,ok)
  return
 if mode in ["book","chapters"]:
  if k==KEY_ESCAPE:mode=back
  elif entries().is_empty():return
  elif step:page=posmod(page+step,entries().size())
  elif k in [KEY_Q,KEY_R]:page=posmod(page+(10 if k==KEY_R else -10),entries().size())
  elif ok:
   if mode=="chapters":enter(entries()[page])
   elif mode=="book":read_event(entries()[page])
  return
 else:
  if k==KEY_J and mode=="title":
   menu("chapters")
   return
  if k==KEY_B and mode=="title":
   menu("book")
   return
  if k==KEY_F5 and mode!="title":
   if mode in ["field","end"]:slots.quick(self,slots.current)
   return
 if mode=="title":
  title.choose(step,ok)
 elif mode=="end":
  if ok:
   combat.reset()
   enter(0)
   advance()
 elif mode=="field":
  if k==KEY_T:town.guide()
  if ok:
   var front=cell+[int(m.w),-1,1,-int(m.w)][int(player.get_child(1).frame/4)]
   var target_cell=front
   if map_id==30 and front in [12+11*int(m.w),13+11*int(m.w)]:target_cell=int(12+10*m.w)
   if second.interact(target_cell,true) or second.interact(cell,true):return
   if interlude.start_mirror(self) or interlude.counter(self,front):return
   if map_id==30 and at(cell).distance_to(at(front))==1:
    var bx=int(front)%int(m.w)
    var by=int(front/m.w)
    # Both ends and both sides of each bed share its original event.
    var target=beds.get("%d,11"%bx,{}) if by in [10,11,12] else {}
    if not target.is_empty():
     bed=target
     bed_branch=0
     combat.state.flags["3"]=0
     source=mode
     mode="read"
     reading_event=bed.key
     reading=bed.lines[0]
     line_no=0
     return
   if mode=="field" and at(cell).distance_to(at(front))==1:
    if events.interact(front):return
    if passages.door(self,front):return
   if take_chest():return
   if mode=="field" and at(cell).distance_to(at(goal))<1.6:
    walk=[]
    if town.next_gate>=0:
     town.through(town.next_gate)
     return
    if stage in [18,21,31] and cell!=goal:return
    if stage==32:
     if not story_ready():return
     if cell!=goal and front!=goal:return
    if interlude.investigate_car(self):return
    if second.active() or interlude.unlocked(self) or map_id in [36,37,43,44,45]:return
    if events.use_switch():advance()
    return
   if mode=="field" and (sys.meet() or town.interact()):return
   if mode=="field" and events.engage():return
   street.talk_nearby(self,front)
 elif mode=="talk":
  if ok or k==KEY_X:advance(k==KEY_X)
 elif mode=="pick":
  if k==KEY_ESCAPE and (second.meal_event(route[stage][5]) or route[stage][5]=="045/31/1"):
   sel=1
   ok=true
  sel=posmod(sel+step,item[1].size())
  if ok:
   backlog.choice(self,item[1],sel,texts.line_id(route[stage][5],seq,ix-1))
   if route[stage][5]==interlude.CONTEST and item[2]==255 and sel==2:
    answers.erase("239")
    answers.erase("255")
    ix=seq.find_custom(func(r):return r[0]=="pick" and r[2]==239)
    advance()
    return
   answers[str(int(item[2]))]=sel
   advance()
 elif mode=="battle":
  if events.handle(k,step,ok):return
  if events.can_escape() and k==KEY_ESCAPE:
   combat.begin_escape()
   return
  if combat.pouch or k==KEY_I:
   combat.item_input(k,step,ok)
   events.after()
   return
  if k in [KEY_Q,KEY_R]:combat.choose_target(-1 if k==KEY_Q else 1)
  sel=combat.grid_step(sel,k,step,combat.actions().size())
  if ok:act()
 elif mode=="lost":
  if step:
   combat.retry_choice=1-combat.retry_choice
   effect("cursor_se")
  elif ok:
   effect("decision_se")
   if combat.retry_choice==0:fight()
   else:
    combat.hide_fx()
    events.active=""
    events.outcome=""
    mode="title"
    title.start=true
    title.ticks=88
    title.choice=int(slots.scan(self))
 elif mode=="win" and ok:
  if events.outcome in ["defeat","timeout"] and not combat.defeat_ready():return
  stop_defeat()
  var previous=combat.state.get("pre_music",[1,0,-1,0])
  audio(int(previous[0]),previous[1],previous[4] if previous.size()>4 else 1.)
  ambient(int(previous[2]),previous[5] if previous.size()>5 else 1.)
  if bg.playing:bg.seek(previous[3])
  if not events.finish():
   if stage==1 and int(item[3])==2 and cut.fade_local(self,advance):return
   advance()

func player_key(k):
 if hud.achievement_input(k):return
 if mode in ["files","difficulty"] or k==KEY_F1:
  key(k)
  return
 if mode=="lost" and not combat.defeat_ready():return
 if mirror.visible:return
 if mode=="win" and events.scene=="" and combat.state.has("result_sheet") and combat.elapsed<combat.result_start and k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E,KEY_Z]:return
 if backlog.input(self,k):return
 if field_menu.tab(self)>=0:
  k={KEY_W:KEY_UP,KEY_S:KEY_DOWN,KEY_A:KEY_LEFT,KEY_D:KEY_RIGHT}.get(k,k)
  if field_menu.navigate(self,k):return
 if mode=="battle" and events.scene=="" and combat.ring.input(k):
  hud.queue_redraw()
  return
 if mode in ["talk","pick","read"] and actions.waiting() and k in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_Z,KEY_SPACE]:return
 if k==KEY_KP_ENTER:k=KEY_ENTER
 if k in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_Z] and mode not in ["intro","chapter_card"] and dialogue.reveal(self):
  hud.queue_redraw()
  return
 if mode in ["talk","pick","read"] and k in [KEY_ENTER,KEY_E,KEY_Z,KEY_SPACE] and actions.party_moving():return
 var parent=field_menu.archive_index
 key(k)
 if parent>=0 and mode=="field":
  if k==KEY_ESCAPE:field_menu.open(self,true)
  else:field_menu.archive_index=-1
 dialogue.sync(self)
var held_confirm=0
var held_scene=""
var repeat_left=0.
var held_stat=0
var stat_delay=0.
func adjusting_stats():
 return mode=="systems" and sys.tab=="能力增强" and not sys.confirming and field_menu.focus==field_menu.CONTENT
func repeat_stat(seconds):
 if not held_stat:return
 if not adjusting_stats():
  held_stat=0
  return
 stat_delay-=seconds
 while stat_delay<=0.:
  stat_delay+=.065
  var direction=KEY_RIGHT if held_stat in [KEY_RIGHT,KEY_D] else KEY_LEFT
  if (sys.available()<=0 if direction==KEY_RIGHT else sys.pending[sys.index]<=0):
   held_stat=0
   return
  sys.allocate(direction,false)
  hud.queue_redraw()
var held_navigation=0
var navigation_delay=0.
func can_repeat_navigation(code):
 if mirror.visible or cut.active or cinema.active or events.switching:return false
 var vertical=code in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]
 if mode=="files":return vertical and not slots.confirming
 if backlog.visible:return vertical
 if lessons.awakening.active(self):
  if mode=="systems" and field_menu.focus==field_menu.TABS:return false
  return lessons.awakening.page in [lessons.awakening.TREE,lessons.awakening.CONFIRM] and (vertical or code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D])
 if mode=="shop":return not kit.confirming and (vertical or code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D])
 if mode=="systems" and sys.tab=="物品制作":
  if sys.confirming or sys.craft_warning!="":return false
  if code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
   return field_menu.focus==field_menu.CONTENT and sys.can_adjust(-1 if code in [KEY_LEFT,KEY_A] else 1)
 if not vertical:return false
 match mode:
  "systems":return not sys.confirming
  "bag":return not combat.state.has("book_flow")
  "battle":return events.scene=="" and combat.ring.tab!="escape" and not combat.ring.busy()
  "pick":return not actions.waiting()
  "pause","title","panel","book","chapters","rewards","gallery","task_intro","chronicle":return true
 return false

func repeat_navigation(seconds):
 if not held_navigation:return
 if not can_repeat_navigation(held_navigation):
  held_navigation=0
  return
 navigation_delay-=seconds
 if navigation_delay<=0.:
  navigation_delay=.085
  player_key(held_navigation)
  hud.queue_redraw()
func stop_repeat():
 held_navigation=0
 held_stat=0
 held_confirm=0
 held_scene=""
func dialogue_scene():
 match mode:
  "talk":return str([mode,stage,map_id])
  "read":
   if passages.active or source=="field" or town.service!="":return str(["read",map_id,reading_event])
  "battle","win","lost":
   if events.scene!="" and events.db.dialogue[events.scene][events.line][0]=="line":
    return str([mode,events.scene])
  "bag":
   var flow=combat.state.get("book_flow",{})
   if flow.has("prompt") and flow.prompt.options.is_empty():return "book"
 return ""
func repeat_dialogue(seconds):
 if not held_confirm:return
 if dialogue_scene()!=held_scene:
  stop_repeat()
  return
 repeat_left-=seconds
 if repeat_left<=0:
  repeat_left=media.motion.confirm_repeat
  player_key(held_confirm)
  if dialogue_scene()!=held_scene:stop_repeat()
func command(code,pressed):
 if pressed and hud.achievement_input(code):return
 if pressed and mode=="intro" and code==KEY_ESCAPE:intro.remind_skip()
 if not pressed:
  if code==held_confirm or code==held_stat or code==held_navigation:stop_repeat()
  return
 stop_repeat()
 if can_repeat_navigation(code):
  held_navigation=code
  navigation_delay=.30
 if code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D] and adjusting_stats():
  held_stat=code
  stat_delay=.30
 if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
  held_scene=dialogue_scene()
  if held_scene!="":
   held_confirm=code
   repeat_left=media.motion.confirm_delay
 var initiating=mode=="field" and code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
 player_key(code)
 if initiating and mode in ["read","talk"] and dialogue_scene()!="":
  held_scene=dialogue_scene()
  held_confirm=code
  repeat_left=media.motion.confirm_delay
 if held_confirm and dialogue_scene()!=held_scene:stop_repeat()
func story_choice_click(pos):
 var in_fight=mode=="battle" and events.scene!=""
 var options
 if in_fight:
  var row=events.db.dialogue[events.scene][events.line]
  if row[0]!="pick":return false
  options=row[1]
 elif mode=="pick":
  if actions.waiting():return true
  options=item[1]
 elif mode=="mirror_confirm":options=["前往","取消"]
 elif mode=="bed_choice":options=bed.choices
 else:return false
 var index=hud.skin.choice_at(pos,options.size(),events.selected if in_fight else sel)
 if index>=0:
  if in_fight:events.selected=index
  else:sel=index
  player_key(KEY_ENTER)
 return true

func _input(e):
 # Catch F1 before focused controls and achievement cards consume it.
 if mode=="battle" and e is InputEventKey and (e.keycode==KEY_F1 or e.physical_keycode==KEY_F1):
  get_viewport().set_input_as_handled()
  if e.pressed and not e.echo:
   combat.clear_requested=true
   combat.try_clear()
   hud.queue_redraw()

func _unhandled_input(e):
 if hud.achievement_visible():
  if e is InputEventScreenTouch:
   controls.device(true,false)
   if e.pressed and not e.canceled:hud.achievement_input(KEY_ENTER)
   return
  if e is InputEventScreenDrag:return
  if e is InputEventMouseButton:
   get_viewport().set_input_as_handled()
   return
 if e is InputEventKey and e.keycode==KEY_CTRL:
  if not e.echo:hold_speed(e.pressed)
  return
 if mirror.visible:
  if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F1:key(KEY_F1)
  return
 if controls.handle(e):return
 if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
 if mode=="title" and e is InputEventMouseMotion:title.pointer(e.position)
 if e is InputEventKey and not e.echo:command(e.keycode,e.pressed)
 if e is InputEventMouseButton and e.pressed:
  stop_repeat()
  if mode=="difficulty":
   if e.button_index==1:difficulty.pointer(self,e.position)
   elif e.button_index==2:difficulty.key(self,KEY_ESCAPE)
   return
  if mode=="files":
   if e.button_index==1:slots.pointer(self,e.position)
   elif e.button_index in [2,4,5]:player_key({2:KEY_ESCAPE,4:KEY_UP,5:KEY_DOWN}[e.button_index])
   return
  if backlog.visible:
   player_key({1:KEY_ENTER,2:KEY_ESCAPE,4:KEY_UP,5:KEY_DOWN}.get(e.button_index,0))
   return
  if mode=="lost" and e.button_index==1:
   if combat.defeat_ready():
    for i in 2:
     if combat.retry_rect(i).has_point(e.position):
      combat.retry_choice=i
      player_key(KEY_ENTER)
   return
  if e.button_index==1 and story_choice_click(e.position):return
  if e.button_index==1 and field_menu.pointer(self,e.position):return
  if e.button_index==1 and kit.pointer(e.position):return
  if e.button_index==1 and (mode!="title" or title.ticks<69 or title.pointer(e.position)):player_key(sys.click(e.position) if mode=="field" else KEY_ENTER)
  if e.button_index==2:player_key(KEY_ESCAPE)
  if e.button_index==4:player_key(KEY_UP)
  if e.button_index==5:player_key(KEY_DOWN)
func scaled_tiles(n,factor):
 var image=tex(n).get_image()
 var logical=Vector2i(tex(n).get_size())*factor
 if image.get_size()!=logical:image.resize(logical.x,logical.y,Image.INTERPOLATE_NEAREST)
 return image
var wind_texture
func split_trees(base):
 var mask=Image.create(int(m.w),int(m.h),false,Image.FORMAT_RGB8)
 var leaves=media.visual.foliage_tiles.get(m.atlas,[])
 var factor=int(base.get_width()/int(m.w)/32)
 var tile_size=32*factor
 var half_size=16*factor
 var fg=Image.create(base.get_width(),base.get_height(),false,Image.FORMAT_RGBA8)
 base.convert(Image.FORMAT_RGBA8)
 var atlas=scaled_tiles(m.atlas,factor)
 atlas.convert(Image.FORMAT_RGBA8)
 var autos=[null]
 for i in range(1,m.auto.size()):
  var im=scaled_tiles(m.auto[i],factor)
  im.convert(Image.FORMAT_RGBA8)
  autos.append(im)
 for tile in field_art.tiles(m.tiles):
  var pos=Vector2i(int(tile[0])%int(m.w),int(tile[0]/m.w))*tile_size
  var overlay=field_art.overlay(int(tile[0]))
  base.fill_rect(Rect2i(pos,Vector2i(tile_size,tile_size)),Color.TRANSPARENT if overlay else Color("637543"))
  for layer in tile[1]:
   if overlay and int(layer[0]) in [384,387,288]:continue
   var a=int(layer[0])
   if field_art.outdoor and a in [385,386,393,394]:a=384
   if a>=384:
    if layer[1]>0:
     var tx=int(tile[0])%int(m.w)
     var ty=int(tile[0]/m.w)
     var variant=posmod((tx-(a-384)%8)*7+(ty-int((a-384)/8))*11+map_id,5)
     mask.set_pixel(tx,ty,Color(1,variant*.25,0) if layer[0] in leaves else Color.BLACK)
    if field_art.replaced(a):continue
    var target=fg if layer[1]>0 else base
    var src=Vector2i((a-384)%8,int((a-384)/8))*tile_size
    target.blend_rect(atlas,Rect2i(src,Vector2i(tile_size,tile_size)),pos)
   elif a>=48:
    var im=autos[int(a/48)]
    for q in 4:
     var index=preload("res://scripts/parts.gd").PARTS[a%48][q]-1
     var dst=Vector2i(q%2,int(q/2))*half_size
     var src=Vector2i(index%6,int(index/6))*half_size if im.get_height()>=128*factor else dst
     base.blend_rect(im,Rect2i(src,Vector2i(half_size,half_size)),pos+dst)
 wind_texture=ImageTexture.create_from_image(mask)
 return [ImageTexture.create_from_image(base),ImageTexture.create_from_image(fg)]

func _exit_tree():
 content.stop()
 Engine.time_scale=1.0
 for channel in [music,bg]:
  channel.stop()
  channel.stream=null

func toggle_audio():
 muted=!muted
 if muted:
  for c in effect_players:
   if is_instance_valid(c):c.queue_free()
 content.volume(0 if muted else platform.voice)
 if muted:score_sound.stop()
 for pair in [[music,song],[bg,ambience]]:
  if pair[1]>=0:
   var gain=music_gain if pair[0]==music else ambient_gain
   pair[0].volume_db=-80 if muted else media.audio.tracks[str(int(pair[1]))].volume_db+linear_to_db(maxf(.0001,gain))
