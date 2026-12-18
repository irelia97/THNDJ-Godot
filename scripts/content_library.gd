extends RefCounted
var root="user://packs/":
 set(value):
  root=value
  texts.root=value
var texts=preload("res://scripts/text_catalog.gd").new()
var textures={}
var sounds={}
var locale="zh_CN"
var player=AudioStreamPlayer.new()
var playing_id=""
var last_volume=-1

func read_table(path):
 if not FileAccess.file_exists(path):return {}
 var json=JSON.new()
 if json.parse(FileAccess.get_file_as_string(path))!=OK or not json.data is Dictionary:return {}
 return json.data

func select(language):
 stop()
 texts.root=root
 texts.select(language)
 locale=texts.locale
 textures=read_table(root+"hd/textures.json")
 sounds=read_table(root+"hd/audio.json")

func audio(name):
 var file=sounds.get(name,name)
 if file is String and file.is_valid_filename() and FileAccess.file_exists(root+"hd/"+file):
  var alternate=load_sound(root+"hd/"+file)
  if alternate:return alternate
 if not name.is_valid_filename() or not FileAccess.file_exists("res://assets/"+name):return null
 return load_sound("res://assets/"+name)
func load_sound(path):
 match path.get_extension().to_lower():
  "ogg":return AudioStreamOggVorbis.load_from_file(path)
  "mp3":return AudioStreamMP3.load_from_file(path)
  "wav":return AudioStreamWAV.load_from_file(path)
 return null
func art(name):
 var file=textures.get(name,name)
 if not file is String or not file.is_valid_filename():return ""
 var path=root+"hd/"+file
 return path if FileAccess.file_exists(path) else ""

func stop():
 player.stop()
 player.stream=null
 playing_id=""

func volume(value):
 if value==last_volume:return
 last_volume=value
 player.volume_db=linear_to_db(value/100.) if value>0 else -80.

func speak(id):
 if id==playing_id:return
 stop()
 playing_id=id
 if id=="" or ".." in id or ":" in id or "\\" in id:return
 var path=root+locale+"/voice/"+id+".ogg"
 if not FileAccess.file_exists(path):return
 var stream=AudioStreamOggVorbis.load_from_file(path)
 if stream:
  stream.loop=false
  player.stream=stream
  player.play()
