extends AudioStreamPlayer

const RATE=24000
var spec
var library
var clips={}
func configure(settings,content):
 spec=settings
 library=content
 clips.clear()
 volume_db=spec.volume_db
 pitch_scale=spec.pitch
func melody(points):
 if points<=0:return null
 var file=spec.files.get(str(int(points)),"")
 if file!="" and file.is_valid_filename():
  if not clips.has(file):clips[file]=library.audio(file)
  if clips[file]:return clips[file]
 var count=int(spec.counts[mini(int(points),spec.counts.size())-1])
 if clips.has(count):return clips[count]
 var frames=roundi(RATE*((count-1)*spec.interval+spec.duration))
 var mix=PackedFloat32Array()
 mix.resize(frames)
 for n in count:
  var start=roundi(n*spec.interval*RATE)
  for i in mini(frames-start,roundi(spec.duration*RATE)):
   var t=float(i)/RATE
   var phase=TAU*spec.notes[n%spec.notes.size()]*t
   var envelope=minf(t/spec.attack,1.)*exp(-spec.decay*t)*clampf((spec.duration-t)/spec.release,0.,1.)
   var sample=0.
   for h in spec.harmonics:sample+=h[1]*sin(phase*h[0])*exp(-h[2]*t)
   mix[start+i]+=spec.amplitude*envelope*sample
 var pcm=PackedByteArray()
 pcm.resize(frames*2)
 for i in frames:pcm.encode_s16(i*2,roundi(clampf(mix[i],-1.,1.)*32767))
 var clip=AudioStreamWAV.new()
 clip.format=AudioStreamWAV.FORMAT_16_BITS
 clip.mix_rate=RATE
 clip.data=pcm
 clips[count]=clip
 return clip

func reward(points):
 if points<=0:return
 stream=melody(points)
 play()
