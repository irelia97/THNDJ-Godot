extends RefCounted
# Absolute 40 Hz ticks. Keep authored layers, including simultaneous ones.
func cue(plan,tick,name,gain=80.,pitch=100.):
 plan.append([maxi(0,roundi(tick)),"fx_field_"+name+".wav",pitch,gain])

const EDGE="fx_a攻击-剑-重-002.wav"
const BLADE="fx_a攻击-刀-重-001.wav"
func sample_at(plan,tick,file,gain,pitch=100.):
 plan.append([maxi(0,roundi(tick)-onset(file,pitch)),file,pitch,gain])

const SLASH="fx_158-Skill02.ogg" # Same attack as Youmu’s 现世斩.

# One contact per beat, irrespective of target count. Misses don't shift accents.
func sword_contact(plan,f,tick):
 var beat=f.hits.find(tick-f.start)
 var final=tick==f.start+f.hits[-1]
 if final:
  sample_at(plan,tick,SLASH,91,92)
 elif f.id==318 and beat>=8:
  sample_at(plan,tick,SLASH,78,96)
 else:
  sample_at(plan,tick,SLASH,65 if f.id in [316,318] else 78)

func director(plan,f):
 var start=f.start
 var beats=f.hits
 var first=start+beats[0]
 var last=start+beats[-1]
 match f.id:
  314:
   cue(plan,first-11,"draw",52)
   sample_at(plan,first-7,BLADE,67,92)
   sample_at(plan,first+2,BLADE,33,118)
   cue(plan,last,"sheathe",93)
  315:
   cue(plan,first-21,"flutter",53)
   cue(plan,last+16,"sheathe",76)
  316:
   cue(plan,start,"flutter",65)
   for i in [0,3,6]:
    sample_at(plan,start+beats[i]-17,BLADE,52,84+i*5)
    cue(plan,start+beats[i]-17,"flutter",64,90+i*4)
  317:
   cue(plan,start,"chant",64)
   cue(plan,start+58,"bloom",63,113)
   for i in 4:cue(plan,start+68+i*27,"flutter",46,80+i*11)
   cue(plan,last-45,"chant",42,142)
   cue(plan,last,"bloom",94)
  318:
   cue(plan,start,"chant",49)
   cue(plan,start+beats[8]-10,"sheathe",92)
  319:
   cue(plan,start,"chant",61,82)
   for i in 5:
    sample_at(plan,start+beats[i],SLASH,62)
   cue(plan,last-6,"sheathe",86)


# Measured onset (ms) of bundled samples, before pitch correction.
const ATTACK_MS={
 "fx_118-Fire02.ogg":43,"fx_048-Explosion01.ogg":10,"051":325,"063":20,"089":60,"090":40,"092":50,"094":35,"095":35,"160":74,
 "125":10,"106":25,"110":30,"117":30,"119":15,"126":130,"127":125,"132":60,
 "135":60,"137":70,"157":55,"158":45,"171":35,"174":25,
 "fx_m魔法-火-轻-001.wav":20,"fx_m魔法-火-轻-002.wav":55,"fx_Saint8.ogg":115}
static func onset(file,pitch):
 var ms=ATTACK_MS.get(file,ATTACK_MS.get(file.substr(3,3),0))
 return roundi(ms*4./maxf(1.,snappedf(pitch,.001)))

# Map effect-sheet cue times to contact ordinals when a move was re-choreographed.
# Unmapped cues (charge, movement, recovery) keep their authored time.
const GROUPS={
 "180":{0:0},"126":{10:0},"101":{10:0},"107":{0:0,22:0,26:0},"110":{44:0},"111":{0:0},
 "117":{2:0,42:1,82:2,122:3,162:4,202:5},
 "1326":{0:0},"137":{8:0,80:2,128:4,142:5,148:6,168:8},
 "173":{14:0,34:1,44:3},"194":{14:0,34:1,44:3},"174":{2:0},
 "141":{6:0},"198":{98:2,118:4,138:6},
 "200":{0:0,6:2,14:3,18:5,30:6,36:8,46:9,52:10}}
func contact_index(tr,c,beats):
 var offset=int(c[0])*2
 if GROUPS.has(tr.id):return GROUPS[tr.id].get(offset,-1)
 if c[4]==2 or c[1].contains("Jump"):return -1
 if tr.id=="199" and offset<38:return -1
 if tr.id=="115" and offset>=68 and offset<=138:return -1
 if tr.id=="2" and offset in [46,62]:return -1 # Between-hit accents
 var best=-1
 var gap=5.
 for i in beats.size():
  var d=absf(beats[i]-tr.at-offset-2.)
  if d<gap:
   best=i
   gap=d
 return best

func bind(b,begin,number,skill,a):
 if begin>=b.tracks.size():return
 var root=b.tracks[begin]
 var f=root.get("light")
 var id=int(skill.id) if skill!=null else 0
 var plan=[]
 var strikes=[]
 var beats=[]
 for i in range(number,b.events.size()):
  var ev=b.events[i]
  if (ev[0]<0)==a.actor:continue
  var tick=roundi(ev[1]*40.)
  if not beats.has(tick):beats.append(tick)
  if ev[3]<ev[4] and not strikes.has(tick):strikes.append(tick)
 strikes.sort()
 beats.sort()
 if f!=null and f.get("director",false):
  # Only the six redesigned director moves use a replacement score.
  for tr in b.tracks.slice(begin):tr.sound=false
  director(plan,f)
  for tick in strikes:
   if id==317:
    cue(plan,tick,"petal",60)
   else:
    sword_contact(plan,f,tick)
 elif root.has("fists") or b.tracks.slice(begin).any(func(tr):return tr.has("contacts")):
  return # Normal triple punch already routes PUNCH_IMPACT on each contact.
 elif not beats.is_empty():
  if f!=null and not f.hits.is_empty():
   beats=f.hits.map(func(t):return f.start+t)
  var covered={}
  var sources=[]
  for tr in b.tracks.slice(begin):
   if not tr.sound:continue
   if skill!=null and int(tr.id)!=int(skill.animation2_id):continue
   var fx=b.g.media.battle_fx[tr.id]
   for k in fx.sounds.size():
    var c=fx.sounds[k]
    if c[4]==2 or (tr.has("evaded") and strikes.is_empty()):continue
    if c[4]==1 and not tr.hit and strikes.is_empty():continue
    var idx=contact_index(tr,c,beats)
    if idx<0 or idx>=beats.size():continue
    var at=beats[idx]
    if c[4]==1 and not strikes.has(at):continue
    if not tr.has("retimed"):tr.retimed={}
    tr.retimed[k]=true
    var pitch=c[2]*fx.pitch
    var entry=[maxi(root.at,at-onset(c[1],pitch)),c[1],pitch,c[3]*fx.volume,tr.id]
    if id==313 and tr.id=="174":
     entry[1]=EDGE
     entry[0]=at
    plan.append(entry)
    covered[at]=true
    sources.append([at,entry])
  # For a flurry with fewer recorded cues than hits, repeat its own closest
  # impact quietly. Never replace the other layers with a generic sample.
  for tick in strikes:
   if covered.has(tick) or sources.is_empty():continue
   var nearest=sources[0]
   for source in sources:
    if source[0]<=tick and source[0]>nearest[0]:nearest=source
   var repeat=nearest[1].duplicate()
   repeat[0]=maxi(root.at,tick-onset(repeat[1],repeat[2]))
   repeat[3]*=.46
   plan.append(repeat)
 if f!=null and not f.hits.is_empty():
  var first=f.start+f.hits[0]
  match id:
   1:
    if f.phoenix:
     sample_at(plan,f.start+55,"fx_m魔法-火-中-001.wav",54,93)
     sample_at(plan,f.start+83,"fx_118-Fire02.ogg",65,137)
     # One burn per phase, shared by all targets and both hits.
     cue(plan,first,"ignite",95)
     cue(plan,f.start+f.hits[2],"blaze",88)
     sample_at(plan,first,"fx_a攻击-打击-重-006.wav",77,80)
     sample_at(plan,f.start+f.hits[1],"fx_a攻击-打击-重-006.wav",69,103)
     sample_at(plan,f.start+f.hits[2],"fx_048-Explosion01.ogg",73,103)
     sample_at(plan,f.start+f.hits[3],"fx_119-Fire03.ogg",58,114)
   8:
    sample_at(plan,f.start+4,"fx_m魔法-火-轻-002.wav",61,80)
    for i in 4:sample_at(plan,f.start+17+i*12,"fx_117-Fire01.ogg",44,108+i*9)
    cue(plan,first-52,"whirl",100,83)
    cue(plan,first-3,"whirl",76,93)
    for tick in strikes:sample_at(plan,tick,"fx_118-Fire02.ogg",55,138)
   15:
    for i in strikes.size():
     sample_at(plan,strikes[i],"fx_a攻击-打击-重-006.wav",70,125+i*5)
     cue(plan,strikes[i],"petal",72,102+i*8)
   42:
    for i in f.hits.size():
     sample_at(plan,f.start+f.hits[i]-b.lights.contact_fx.TRAVEL,BLADE,39,114+i%2*14)
 if plan.is_empty():return
 plan.sort_custom(func(x,y):return x[0]<y[0])
 root.audio_plan=plan
 # Samples retain natural pitch. Only the lead-in to their transient is real time.
 if root.has("title"):
  var playback=plan.duplicate(true)
  for entry in playback:
   var lead=onset(entry[1],entry[2])
   if lead==0:continue
   if root.has("clock"):
    var offset=entry[0]+lead-root.title[0]
    var when=b.wall_ticks(root,offset)-lead
    entry[0]=root.title[0]+b.SCORE.invert(root.clock,when)
   else:entry[0]+=lead*(1.-1./b.SKILL_DURATION)
  playback.sort_custom(func(x,y):return x[0]<y[0])
  root.playback_plan=playback
 root.audio_cursor=0
 for entry in plan:
  b.cue_stream(entry[1])

func advance(b,h,track,now):
 var plan=track.get("playback_plan",track.audio_plan)
 while track.audio_cursor<plan.size() and plan[track.audio_cursor][0]<=now+.00001:
  var entry=plan[track.audio_cursor]
  track.audio_cursor+=1
  if not b.g.muted:
   var source={"id":entry[4]} if entry.size()>4 else track
   b.play_cue(h,source,{"volume":1.,"pitch":1.},entry,int((entry[0]-track.at)/2.))
