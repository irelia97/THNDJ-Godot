extends RefCounted
# Only presentation data belongs here. Combat scheduling stays in the MOD tables.
var audio={}
var animation={}
var score={}
var motion={}
var visual={}
var title={}
var battle_fx={}
var overrides="user://packs/settings/"

func table(path):
 var json=JSON.new()
 if not FileAccess.file_exists(path):return {}
 if json.parse(FileAccess.get_file_as_string(path).trim_prefix("\ufeff"))!=OK or not json.data is Dictionary:return {}
 return json.data
func patch(base,changes):
 for key in changes:
  var value=changes[key]
  if not base.has(key):
   if (value is String and value.is_valid_filename()) or value is float:base[key]=value
  elif value is Dictionary and base[key] is Dictionary:patch(base[key],value)
  elif typeof(value)==typeof(base[key]):
   if value is String and not value.is_valid_filename():continue
   if value is float and key in ["cell_size","columns","text_fade","attack","release","overlay_fps","duration","interval","pitch","title_fps"] and value<=0:continue
   if value is Array:
    if key in ["origins","buttons","offset","title_sounds"] and value.size()!=base[key].size():continue
    if key in ["counts","notes","harmonics"] and value.is_empty():continue
   base[key]=value
func load_pack(root):
 overrides=root+"settings/"
 for section in ["animation","audio","motion","visual","title","score","battle_fx"]:
  var data=table("res://config/"+section+".json")
  var override=table(overrides+section+".json")
  if section=="audio":
   for group in ["effects","tracks"]:
    if not override.get(group) is Dictionary:continue
    for k in override[group]:
     var row=override[group][k]
     if not data[group].has(k) or not row is Dictionary:continue
     var file=row.get("file","")
     if file is String and file.is_valid_filename() and not FileAccess.file_exists(root+"hd/"+file) and not FileAccess.file_exists("res://assets/"+file):row.erase("file")
  patch(data,override)
  set(section,data)
func timeline(key,original):
 var name=animation[key]
 if not name is String or not name.is_valid_filename():return original
 var path=overrides+name
 if not FileAccess.file_exists(path):path="res://assets/"+name
 if not FileAccess.file_exists(path):return original
 var json=JSON.new()
 if json.parse(FileAccess.get_file_as_string(path))!=OK or not json.data is Array or json.data.size()!=original.size():return original
 for i in original.size():
  if typeof(original[i])!=typeof(json.data[i]):return original
  if key=="scene_timeline" and original[i].size()>2:
   if json.data[i].size()==2:json.data[i].append(original[i][2])
   if json.data[i].size()<3 or not json.data[i][2] is Dictionary:return original
 return json.data
func track_id(troop):
 return int(audio.battle.get(str(int(troop)),audio.battle.default))
func setup(player,library,cue,pitch=1.,gain=1.,mute=false):
 player.stream=library.audio(cue.file)
 player.pitch_scale=clampf(cue.pitch*pitch,.01,4.)
 player.volume_db=-80. if mute else clampf(cue.volume_db+linear_to_db(maxf(.0001,gain)),-80.,12.)
 if player.stream is AudioStreamWAV:
  player.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD if cue.loop else AudioStreamWAV.LOOP_DISABLED
 elif player.stream:player.stream.loop=cue.loop
func sound(player,library,key,pitch=1.,gain=1.):
 setup(player,library,audio.effects[key],pitch,gain)
 if player.stream:player.play()
