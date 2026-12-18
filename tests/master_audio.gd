extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 assert(AudioServer.get_bus_effect_count(0)==1)
 var limiter=AudioServer.get_bus_effect(0,0)
 assert(limiter is AudioEffectHardLimiter and AudioServer.is_bus_effect_enabled(0,0))
 var dry=AudioEffectCapture.new()
 var wet=AudioEffectCapture.new()
 dry.buffer_length=2.
 wet.buffer_length=2.
 AudioServer.add_bus_effect(0,dry,0)
 AudioServer.add_bus_effect(0,wet)
 var music=AudioStreamPlayer.new()
 root.add_child(music)
 var spec=JSON.parse_string(FileAccess.get_file_as_string("res://config/audio.json"))
 var track=spec.tracks[str(int(spec.title))]
 music.stream=AudioStreamMP3.load_from_file("res://assets/"+track.file)
 music.volume_db=track.volume_db
 music.play(15.)
 await create_timer(.9).timeout
 var before=levels(dry)
 var after=levels(wet)
 var gain=linear_to_db(after.x/before.x)
 print("Title gain dB ",gain)
 assert(absf(gain-6.)<.45)
 var stream=AudioStreamWAV.load_from_file("res://assets/mirror_burst.wav")
 for i in 3:
  var fx=AudioStreamPlayer.new()
  root.add_child(fx)
  fx.volume_db=spec.effects.mirror_break.volume_db
  fx.stream=stream
  fx.play()
 await create_timer(.85).timeout
 var peak=levels(wet).y
 print("Stacked peak dB ",linear_to_db(peak))
 assert(peak<=db_to_linear(-.99) and peak>.8)
 music.stop()
 AudioServer.remove_bus_effect(0,2)
 AudioServer.remove_bus_effect(0,0)
 await create_timer(.4).timeout
 print("Master audio OK")
 quit()

func levels(probe):
 var data=probe.get_buffer(probe.get_frames_available())
 var power=0.
 var peak=0.
 for frame in data:
  power+=frame.length_squared()
  peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
 return Vector2(sqrt(power/data.size()),peak)
