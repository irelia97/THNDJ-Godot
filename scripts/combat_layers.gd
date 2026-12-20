extends RefCounted
const ROUTES=preload("routes.gd").FX
const N=[0,17,17,29,39,60,96,96,96,20,20,20,65,48,48,48,48]
const LARGE=["Thunder","Frost","Gale","Rift","Mist","Quake"]
var illustrations={}
func illustration(name):
 if not illustrations.has(name):
  var img=preload("res://scripts/hd_image.gd").art("res://art/skill_fx/"+name+".png")
  img.generate_mipmaps()
  illustrations[name]=ImageTexture.create_from_image(img)
 return illustrations[name]

var textures={}
var icons={}
var vp
var field
var used={}
var anchor=Vector2.ZERO
var scale=1.
var large=0
var secs=0.
var env=0.
var last=0.
var first=0.
var kind=0
var now=0.
var end=0.
var places=[]
func setup(root):
 vp=SubViewport.new()
 vp.size=Vector2i(1280,720)
 vp.transparent_bg=true
 vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
 root.add_child(vp)
 for key in ["bee","water-drop","water-splash","acid","feather","bubbles"]:
  var icon_image=Image.new()
  icon_image.load_svg_from_string(FileAccess.get_file_as_string("res://art/skill_fx/"+key+".svg"))
  icons[key]=ImageTexture.create_from_image(icon_image)
func bind_fx(b,f):
 f.layer_ready=true
 used={}
 if field:
  vp.remove_child(field)
  field.queue_free()
  field=null
 kind=f.id
 first=f.beats[0]
 last=f.beats[-1]
 end=f.beat_clock[-1]/40.
 places=[]
 for target in f.victims:places.append(b.body_foot(target))
 anchor=Vector2.ZERO
 for p in places:anchor+=p
 anchor/=maxi(places.size(),1)
 large=0
 for k in ROUTES[kind]:
  if k>=17:large=k
 vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if kind==73:large=0
 if not large:return
 field=load("res://fx3/"+LARGE[large-17]+".tscn").instantiate()
 field.auto_play=false
 field.skill=kind
 scale={98:.56,351:.44,305:.44,431:.35,336:.59,308:.75,348:.76,349:.86,359:1.08,432:.72,63:.9,339:.64}.get(kind,.89)
 if kind in [348,358,327]:anchor=Vector2(640,395)
 if kind in [351,332,294]:anchor.y+=36.
 if kind==98:anchor.y+=38.
 if kind==431:anchor.y+=12.
 if large==17 or large==22:
  for i in f.beats.size():
   var pos=places[i%places.size()]
   if not f.contacts[i].is_empty():pos=places[f.contacts[i][0]]
   if kind in [348,358]:
    pos=b.lights.review.choreo.state(b,f,f.hits[i])[0]
    if i==2 and kind==348:pos=places[0]
   if kind==327:pos=anchor+Vector2((i-1)*228.,0)
   if kind==358:pos=places[i%places.size()]
   if kind==337:
    for j in 5:
     field.times.append(timeline(f.beats[i]))
     field.centers.append((places[j%places.size()]-anchor)/scale+Vector2((j-2)*54.,0))
   else:
    field.times.append(timeline(f.beats[i]))
    field.centers.append((pos-anchor)/scale)
 field.position=anchor
 field.scale=Vector2.ONE*scale
 if kind in [349,359]:field.modulate=Color(1.55,.67,.32)
 if kind==336:field.modulate=Color(.55,2.5,.35)
 if kind==308:field.modulate=Color(.6,.6,.94)
 vp.add_child(field)
 vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
func timeline(s):
 var a={18:1.54,20:3.44,19:1.,21:.85}.get(large,.76)
 var z=2.66 if last>first else a
 if large==20 and last>first:z=3.4;a=1.1
 if s<=first:return a*s/maxf(.01,first)
 if s<last:return lerpf(a,z,(s-first)/(last-first))
 return lerpf(z,4.,clampf((s-last)/maxf(.01,end-last),0.,1.))
func prepare(b,f):
 now=clampf(b.elapsed*40.-f.start,0.,f.end-f.start)
 secs=b.SCORE.at(f.beat_clock,now)/40.
 env=smoothstep(0.,.28,secs)*(1.-smoothstep(end-.36,end,secs))
 if field:
  field.seek(timeline(secs))
  vp.render_target_update_mode=SubViewport.UPDATE_ONCE
func sprite(h,k,p,w,age,opacity=1.,rot=0.,stretch=1.,color=Color.WHITE):
 if age<0. or opacity<=.001:return
 var frame=int(age*24.)+1
 if frame>=N[k]:return
 var style=k+20 if k==6 or (kind==333 and k==7) else k
 var id=style*100+frame
 if not textures.has(id):
  var im=preload("res://scripts/hd_image.gd").art("res://art/skill_fx/%02d_%03d.png"%[style,frame])
  if im==null:return
  if textures.size()>=96:textures.erase(textures.keys()[0])
  textures[id]=ImageTexture.create_from_image(im)
 used[k]=true
 h.draw_set_transform(p,rot,Vector2(1.,stretch))
 h.draw_texture_rect(textures[id],Rect2(-w*.5,-w*.5,w,w),false,Color(color,env*opacity))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
func icon(h,key,p,size,angle,c):
 used[key]=true
 h.draw_set_transform(p,angle)
 h.draw_texture_rect(icons[key],Rect2(-size*.5,size),false,c)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
func draw_layer(b,h,f,back):
 if env<.001:return
 var home=b.body_foot(f.actor)
 var src=home-Vector2(0,b.body_height(f.actor)*.49)
 var n=f.id
 var c=f.tone
 var steps=f.beats.size()
 var rise=smoothstep(0.,maxf(first,.1),secs)
 var hold=1.-smoothstep(last+.08,last+.65,secs)
 var face=-1. if f.actor.actor else 1.
 if field and back:
  var gain={17:.69,18:.81,19:.79,20:.88,21:.8,22:.93}[large]
  h.draw_texture(vp.get_texture(),Vector2.ZERO,Color(1.,1.,1.,gain*env))
  used[large]=true
 if f.friendly and f.victims.has(f.actor):aura(b,h,f,back)
 if n==76:wind_field(h,b.lights.review,f,back)
 if n==72:return
 if n in [63,70,73,75,76,84,93,98,99,100]:
  if not back:special(b,h,f)
  return
 if ROUTES[n][0]==0:
  if not back:extra(b,h,f,src)
  return
 for k in ROUTES[n]:
  if k>=17:continue
  if k in [6,7,8,12,16] and back:
   if k==12:
    var pos=src if n not in [94,344] else anchor-Vector2(0,147)
    sprite(h,k,pos,313.,2.54*secs/end,.88,secs*.26,1.,Color(1.45,1.,1.))
   if k==7:
    sprite(h,k,Vector2(640,362),1320.,1.6+secs/end*2.28,.63 if n!=333 else .85,0.,.34,Color.WHITE if n==333 else Color("c2d8ff"))
   if k==6:
    var dest=anchor-Vector2(0,64) if f.friendly else anchor-Vector2(0,65)
    if n in [84,76,40,22]:dest=src
    for l in 3:
     var col=Color.WHITE if n in [333,84] else c.lightened(.21)
     if n in [29,82,321]:col=Color("9af8c6")
     if n in [320,616,617]:col=Color("cdf474")
     var pos=dest+Vector2((l-1)*77.,0)
     if n in [82,321,62,10] and l<places.size():pos=places[l]-Vector2(0,60)
     if n==84:pos=src.lerp(anchor-Vector2(0,60),smoothstep(first-.4,first,secs))
     var width=425. if n==333 else (259. if n==84 else 196.)
     sprite(h,k,pos,width,2.1+secs/end*1.8,.72,secs*.22+l*1.9,1.,col)
   if k==8:
    var loc=anchor if n!=85 else home.lerp(anchor,smoothstep(first*.5,first,secs)*(1.-smoothstep(last,end,secs)))
    sprite(h,k,loc-Vector2(0,58),386.,.75+secs/end*3.1,.93,0.,.9)
   if k==16 and n!=1:
    var pos=home if n in [35,27] else anchor
    if n==35:pos=pos.lerp(src,rise*.83)
    for j in 3:
     var d=Vector2((j-1)*(51.-27.*rise),-22.)
     if n==359:d=Vector2(cos(secs*6.+j*2.)*83.,-j*118.)
     sprite(h,k,pos+d,192. if n!=359 else 365.,.36+fmod(secs+j*.28,1.52),.71*hold,0.,1.,Color(.67,.4,2.5) if n==347 else Color.WHITE)
  if back:continue
  if k==15 and n==58:
   sprite(h,15,f.get("preview_tip",src),135.+rise*87.,.37+fmod(secs,1.5),.82*(1.-smoothstep(first,first+.3,secs)))
  if k==4 and n in [10,12,35,48,349,355,359,1385]:
   for m in 3:
    var center=src if f.friendly else src.lerp(anchor-Vector2(0,66),rise)
    if n==35:center=home.lerp(src,rise)
    if n in [349,359]:center=anchor-Vector2(0,m*83.)
    sprite(h,4,center,208.+m*76.,fmod(secs+m*.29,1.53),.87*hold,m*1.2)
  for i in steps:
   var age=secs-f.beats[i]
   if age<-.66 or age>2.5:continue
   if k in [5,14] and steps>3 and i!=f.contacts.rfind_custom(func(row):return not row.is_empty()) and n not in [15,23,5]:continue
   if i>0 and i<steps-1 and steps>10 and i%2==1 and k not in [1,2]:continue
   for j in f.contacts[i]:
    var foot=places[j]
    var pt=foot-Vector2(0,b.body_height(f.victims[j])*.5+b.lights.contact_fx.lift(f,j,now))
    var heavy=i==steps-1
    var w=1. if heavy else .72
    if n in [348,358] and k==3:foot=b.lights.review.choreo.state(b,f,f.hits[i])[0]
    match k:
     1:
      if n==348 and not heavy:continue
      sprite(h,k,pt,(286. if n in [348,354,84,25,352] else 165.)*w,age,.88,i*.97)
     2:sprite(h,k,pt,209.*w,age,.97,i*1.7)
     3:
      if n in [39,311]:
       if not heavy:continue
       age=secs-b.SCORE.at(f.beat_clock,minf(f.end-f.start,f.hits[-1]+11.))/40.
      sprite(h,k,foot,342.*w,age,.9,0.,.61)
     4:
      if n not in [35,10,355,1385]:sprite(h,k,pt,329.*w,age,.89,i*1.3)
     5:sprite(h,k,pt,367.*w,age,1.,i*.41)
     9,10,11:
      if n in [39,311] and (i==0 or (heavy and k==9) or (not heavy and k==10)):continue
      if n==41:
       sprite(h,9,src+Vector2(-44,21),95.,age,.62)
       continue
      var angle=(PI*.5+.59 if n in [39,311] and heavy else (.41+(.63 if i%2==0 else -.63))*face)
      sprite(h,k,pt,(355. if n==42 else 243.)*w,age+.078,.96,angle,1.,Color(1.7,.43,.36) if k==11 else Color.WHITE)
     13:
      var u=clampf((age+.59)/.59,0.,1.)
      sprite(h,k,src.lerp(pt,u)-Vector2(0,75.*sin(PI*u)),293.,age+.82,1.-smoothstep(0.,.17,age),PI if face<0 else 0.)
     14:sprite(h,k,pt,(322. if n==301 else 485.)*w,age,.9,0.,.84)
     15:
      if age>=0. and age<.51:sprite(h,k,pt,249.,age+.41,.94*(1.-smoothstep(.17,.5,age)),i*.93)
func extra(b,h,f,src):
 var n=f.id
 var rng=RandomNumberGenerator.new()
 rng.seed=700+n
 for j in places.size():
  var p=places[j]-Vector2(0,b.body_height(f.victims[j])*.49)
  var dt=secs-first
  if n in [317,345,322,306,324]:
   for i in (27 if n==317 else 12):
    var a=i*2.4+secs
    var u=fposmod(i*.618+secs*.44,1.)
    var k=env*sin(PI*u)
    var q=p+Vector2(sin(a)*91.,(u-.5)*337.)
    if n==345:
     icon(h,"feather",q,Vector2(42,58),sin(a)*.7,Color(.15,.11,.26,k))
     icon(h,"feather",q+Vector2(1,-1),Vector2(39,54),sin(a)*.7,Color(.58,.48,.86,k*.55))
    elif n==317:
     used["sakura"]=true
     h.draw_set_transform(q,a)
     h.draw_colored_polygon([Vector2(0,9),Vector2(-6,-1),Vector2(-4,-7),Vector2(0,-4),Vector2(5,-7),Vector2(6,1)],Color(1.,.64,.81,k))
     h.draw_set_transform_matrix(Transform2D.IDENTITY)
    elif n==322:icon(h,"bee",p+Vector2(cos(a*2.)*102.,sin(a*2.)*45.+sin(i+secs*19.)*7.),Vector2(28,28),sin(a),Color(1.,.76,.22,k))
    else:icon(h,"bubbles",p+Vector2(cos(a)*75.,88.-u*227.),Vector2(38,38),a*.16,Color(.5,.91,1.,k*.82))
  if n in [317,345,322,306,324]:continue
  for i in f.beats.size():
   var age=secs-f.beats[i]
   if age<-.54 or age>1.2 or j not in f.contacts[i]:continue
   var u=clampf((age+.49)/.49,0.,1.)
   if n in [323,430]:
    var line=PackedVector2Array()
    for m in 41:
     var v=m/40.*u
     line.append(src.lerp(p,v)+Vector2(0,(-69.+sin(m*.61+secs*13.)*7.)*sin(PI*v)))
    for z in 3:h.draw_polyline(line,Color([Color("3472d3"),Color("62dfff"),Color.WHITE][z],env*(1.-smoothstep(.02,.31,age))*.71),[27.,16.,3.][z],true)
    for z in 28:
     var idx=int(fposmod(z*7.+secs*79.,40.))
     var q=line[idx]+Vector2(0,16.*sin(7.*z+secs*14.))
     h.draw_line(q,q+(line[idx+1]-line[idx])*.75,Color(.84,1.,1.,.81*env*(1.-smoothstep(.0,.25,age))),1.8,true)
   if n==303:icon(h,"bee",src.lerp(p,u),Vector2(36.,36.),.7,Color(1.,.76,.12,env*(1.-smoothstep(.02,.16,age))))
   if age<0.:continue
   var color=Color("84ebff")
   if n in [303,392]:color=Color("c2f74b")
   if n in [335,390]:color=Color("fb3352")
   if n==307:color=Color("986338")
   if n==392:icon(h,"acid",p,Vector2(53,53),0.,Color(color,env*exp(-age*4.)))
   if n in [323,430,307]:icon(h,"water-splash",p+Vector2(0,29),Vector2(180,127),0.,Color(color,env*exp(-age*3.)))
   for m in 14:
    var v=Vector2.from_angle(m*2.4)*float(65+m*17%220)
    var q=p+v*age+Vector2(0,245.*age*age)
    if n==335:q=q.lerp(src,smoothstep(.01,.61,age))
    icon(h,"water-drop",q,Vector2(8,16),v.angle()+1.57,Color(color,env*(1.-smoothstep(.15,.7,age))))

const CUT="fx_a攻击-剑-重-002.wav"
const SHOT="fx_pistol.ogg"
const RIFLE="fx_rifle.ogg"
const PLASMA="fx_plasma.ogg"
const FOCUS="fx_focus.ogg"
const POWER="fx_swell.ogg"
const BEAM="fx_wave_cannon.ogg"
const ACCUMULATE="fx_accumulate.ogg"
const LIGHT_CUT="fx_a攻击-剑法-中-005.wav"
const SPEAR="fx_a攻击-刀-中-004.wav"
const GUNS=[91,92,93,94,95,478,964]
const CHARGES=[15,23,31,60,76,84,93,94,95,100,300,325,330,331,332,333,344,351,925,926,927,1065]
static func replaces_sound(n):
 return IMPACT.has(n) or n in GUNS or n in CHARGES
const FIRE="fx_119-Fire03.ogg"
const EARTH="fx_130-Earth02.ogg"
const AIR_CUT="fx_a攻击-刀-重-002.wav"
const FINISH_CUT="fx_a攻击-剑法-重-002.wav"
const IMPACT={70:CUT,73:EARTH,22:"fx_108-Heal04.ogg",35:FIRE,39:AIR_CUT,311:AIR_CUT,72:LIGHT_CUT,98:"fx_rift_burst.ogg",99:SPEAR}
func soundtrack(b,h,f):
 if not replaces_sound(kind):return
 var prev=f.get("audio_time",-1.)
 f.audio_time=secs
 if b.g.muted or prev>=secs:return
 if not f.has("sound_events"):f.sound_events=score_events(b,f)
 for event in f.sound_events:
  if prev<event[0] and secs>=event[0]:
   b.play_cue(h,{"id":str(kind)},{"pitch":1.,"volume":1.},[0,event[1],event[2],event[3]],roundi(event[0]*40.))

func score_events(b,f):
 var events=[]
 if kind in CHARGES:
  var launch=first-(.32 if kind in [84,93] else (.56 if kind==76 else .15))
  var duration=clampf(launch-.09,.47,3.22)
  var source=ACCUMULATE if duration>2.26 else (FOCUS if duration>1.18 else POWER)
  var span=3. if source==ACCUMULATE else (1.75 if source==FOCUS else 1.1)
  events.append([launch-duration,source,100.*span/duration,58])
  if kind in [300,925,926]:return events
  if kind in [84,60,325,333,351]:
   events.append([launch,BEAM,100 if kind==84 else 124,78])
   if kind==333:events.append([launch+1.39,BEAM,115,61])
   return events
  if kind==76:
   events.append([launch,"fx_m魔法-风-重-002.wav",92,59])
   events.append([first,BEAM,82,45])
   events.append([first+2.,BEAM,96,42])
   return events
  if kind==93:
   events.append([launch,RIFLE,91,75])
   events.append([launch,PLASMA,72,52])
   events.append([first,PLASMA,85,40])
   return events
 if kind in GUNS:
  var prev_shot=-2.
  for j in f.beats.size():
   var at=f.beats[j]-.09
   if kind==91:at=b.SCORE.at(f.beat_clock,f.hits[0]-5.)/40.
   if kind==94:at=b.SCORE.at(f.beat_clock,f.hits[j]-18.)/40.
   if at-prev_shot<.09:continue
   prev_shot=at
   events.append([maxf(0.,at),RIFLE if kind in [95,478,964] else SHOT,100,69 if kind==91 else 44])
  return events
 if kind in CHARGES:
  var last_pulse=-2.
  for beat in f.beats:
   if beat-last_pulse<.19:continue
   last_pulse=beat
   events.append([maxf(0.,beat-(.47 if kind==100 else .13)),PLASMA,86 if kind in [332,344,927] else 102,46])
  return events
 match kind:
  70,73:events.append([first-1.5,"fx_m魔法-圣-重-010.wav",90,49])
  35:events.append([first*.24,FIRE,78,40])
  98:events.append([first-1.75,FOCUS,100,57])
 for i in f.beats.size():
  if kind in [39,311]:
   # The kick has a 100 ms lead-in. Preserve the original pitch of both blades.
   if i==0:
    if not f.contacts[0].is_empty():events.append([first-.10,"fx_rising_kick.wav",100,78])
   elif i==f.beats.size()-1:events.append([last,FINISH_CUT,100,82])
   else:events.append([f.beats[i],AIR_CUT,100,60])
   continue
  if kind==72:
   var heavy=i in [1,5,8]
   events.append([f.beats[i],FINISH_CUT if heavy else LIGHT_CUT,100,76 if heavy else 57])
   continue
  var pitch=[123,139,117][i] if kind==70 else 100
  events.append([f.beats[i],IMPACT[kind],pitch,31 if kind==70 else (62 if f.beats.size()<10 else 52)])
  if kind==70 and i==2:events.append([f.beats[i],EARTH,92,51])
 return events

func collapse(b,h,unit):
 var pull=smoothstep(first-1.95,first-.18,secs)
 var release=smoothstep(first+.12,first+.76,secs)
 var u=pull*(1.-release)
 if u<.001:return false
 var tex=b.g.artwork(unit.img)
 var height=b.body_height(unit)
 var original=b.body_foot(unit)-Vector2(0,height*.5)
 var center=anchor-Vector2(0,160.*scale)
 var pos=original.lerp(center,u)
 var size=tex.get_size()*(height/tex.get_height())
 h.draw_set_transform(pos,TAU*(pull+release),Vector2.ONE*(1.-.988*u))
 h.draw_texture_rect(tex,Rect2(-size*.5,size),false,Color(Color.WHITE,1.-smoothstep(.92,1.,u)))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 return true

func aura(b,h,f,back):
 var fx=b.lights.review
 var p=b.body_foot(f.actor)
 var height=b.body_height(f.actor)
 var radius=clampf(height*.65,62.,138.)
 var c=f.tone
 var close=smoothstep(first-.76,first+.09,secs)
 if back:
  fx.reflection(h,p,c,radius*2.,env*.84)
  fx.ripple(h,p,radius*(1.-.35*close),c,env,secs*26.)
  if kind in [89,96,97]:sprite(h,12,p,radius*3.3,2.4*secs/end,.9,0.,.35,c)
 for i in 36:
  var u=fposmod(i*.618+secs*.56,1.)
  var theta=secs*(2.+kind%3*.32)+i*2.4
  if (sin(theta)<0.)!=back:continue
  var r=radius*(1.-.69*close)*(.62+.35*u)
  var q=p+Vector2(cos(theta)*r,sin(theta)*r*.26-height*lerpf(u*1.32,.51,close))
  fx.glint(h,q,3.+i%6,c,env*sin(u*PI),theta)

func special(b,h,f):
 var fx=b.lights.review
 var c=f.tone
 var tip=f.get("live_tip",b.body_foot(f.actor)-Vector2(50,60))
 var charge=smoothstep(.22,first-.19,secs)
 var fade=env*(1.-smoothstep(last+.02,last+.51,secs))
 if kind==98:
  singularity(h,fx,anchor-Vector2(0,160.*scale),secs-first)
  return
 if kind==100:
  var circle=Vector2(640.,396.)
  tip=circle-Vector2(0,190.*charge)
  sprite(h,12,circle,472.,2.45*secs/end,.97,0.,.39)
  fx.ripple(h,circle,154.,c,env,secs*23.)
  for i in 38:
   var u=fposmod(i*.618+secs*.6,1.)
   var q=circle.lerp(tip,u)+Vector2.from_angle(i*2.4+secs*3.)*(1.-u)*102.
   fx.glint(h,q,6.,c,sin(u*PI)*env)
 if kind in [84,93,100]:
  var r=(74. if kind==84 else 47.)*charge*(1.+.07*sin(secs*15.))
  fx.halo(h,tip,r*2.8,c,fade)
  if r>1.:
   h.draw_circle(tip,r*.42,Color(Color.WHITE,fade*.93),true,-1,true)
   for i in 4:fx.sweep(h,tip,secs*3.+i*PI*.5,r,4.,1.26,c,fade)
  for i in 64:
   var u=fposmod(i*.618+secs*.95,1.)
   var d=Vector2.from_angle(i*2.4+secs*.6)
   fx.facet(h,tip+d*(r*.5+(1.-u)*126.),d*8.,2.,Color(c,env*sin(PI*u)))
 if kind in [84,93,76]:
  var start=first-(.56 if kind==76 else .32)
  var u=clampf((secs-start)/(first-start),0.,1.)
  if u<=0.:return
  for j in places.size():
   var goal=places[j]-Vector2(0,b.body_height(f.victims[j])*.49)
   var axis=(goal-tip).normalized()
   var side=axis.orthogonal()
   var reach=tip.distance_to(goal)
   if kind==76:
    for i in 48:
     var v=fposmod(i*.618+(secs-start)*.97,1.)*u
     var eddy=sin(i*3.17+secs*5.+v*9.)*v*62.
     var pos=tip+axis*v*(reach+133.)+side*eddy
     fx.halo(h,pos,32.+92.*v,Color("ffca9d"),fade*.26*sin(PI*v)/places.size())
   else:
    var length=minf(reach+176.,reach*(secs-start)/(first-start))
    var width=29. if kind==84 else 9.
    var beam_end=tip+axis*length
    h.draw_line(tip,beam_end,Color(c,fade*.61),width*.93,true)
    h.draw_line(tip,beam_end,Color(Color.WHITE,fade),width*.33,true)
    for k in 56:
     var s=k/55.
     var wave=sin(s*18.-secs*21.)
     var q=tip+axis*s*length
     fx.halo(h,q,width*(1.94+.36*wave),c,.49*fade)
     fx.facet(h,q,axis*13.,width*(.31+.12*wave),Color(Color.WHITE,fade))
     if kind==84:
      for sign_y in [-1.,1.]:fx.halo(h,q+side*sign_y*wave*width,11.,c,fade)
    if secs>=first:fx.glint(h,goal,44.,c,fade)
  return
 for i in f.beats.size():
  var age=secs-f.beats[i]
  if age<-.78 or (age>.86 and kind!=75):continue
  var j=i%places.size()
  if i<f.contacts.size() and not f.contacts[i].is_empty():j=f.contacts[i][i%f.contacts[i].size()]
  var p=places[j]
  var q=p-Vector2(0,b.body_height(f.victims[j])*.48)
  var alpha=smoothstep(-.62,-.36,age)*(1.-smoothstep(.09,.51,age))*env
  if kind==100:
   var d=(q-tip).normalized()
   var u=clampf(1.+age/.47,0.,1.)
   var a=tip.lerp(q,u)+d.orthogonal()*sin(u*PI)*(i%5-2)*58.
   fx.halo(h,a,34.,c,alpha)
   for k in 14:
    var v=maxf(0.,u-k*.018)
    var tail=tip.lerp(q,v)+d.orthogonal()*sin(v*PI)*(i%5-2)*58.
    fx.facet(h,tail,d*9.,(14.-k)*.42,Color(c,alpha))
   if age>=0.:fx.glint(h,q,48.,c,alpha)
  elif kind in [73,75]:
   if kind==75:alpha=env*smoothstep(-.62,-.36,age)
   var self_hit=kind==73
   var target=b.body_foot(f.actor)-Vector2(0,b.body_height(f.actor)*.79) if self_hit else p+Vector2.from_angle(i*TAU/5.-.9)*Vector2(117.,56.)
   var span=.24 if self_hit else .55
   var rise=clampf(-age/span,0.,1.)
   var size=113. if self_hit else 96.
   if self_hit:alpha=env*smoothstep(-span,-span+.08,age)*(1.-smoothstep(.025,.155,age))
   var pos=target-Vector2(0,size*.455+rise*(312.+rise*82.))
   fx.reflection(h,target,c,size,alpha)
   h.draw_set_transform(pos,.13*sin(i*7.)+rise*.24)
   h.draw_texture_rect(illustration("keystone"),Rect2(-size*.5,-size*.5,size,size),false,Color(Color.WHITE,alpha))
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
   sprite(h,3,target,170. if self_hit else 240.,age,.7,0.,.51)
   if age>=0. and age<.56:fx.sparks(h,target,age*35.,c,17,-PI*.5,1.4,8.,.36)
  elif kind in [70,99]:
   var sword=kind==70
   var offset=(i%3-1)*76. if sword else (fposmod(i*.618,1.)-.5)*168.
   var point=p+Vector2(offset,-12.)-Vector2(0,560.*pow(clampf(-age/.54,0.,1.),.82))
   h.draw_set_transform(point,-offset*.002)
   if sword:
    var blade=illustration("sword")
    h.draw_texture_rect(blade,Rect2(-53.,-209.,106.,212.),false,Color(Color.WHITE,alpha))
   else:
    h.draw_line(Vector2(0,-224),Vector2(0,-41),Color("251641",alpha),10.,true)
    h.draw_line(Vector2(-2,-224),Vector2(-2,-41),Color("d9afff",alpha),2.,true)
    fx.facet(h,Vector2(0,-36),Vector2(0,38),14.,Color("5a2a89",alpha))
    fx.facet(h,Vector2(-3,-36),Vector2(0,34),6.,Color("f5dfff",alpha))
    for y in [-207,-72,-61]:fx.facet(h,Vector2(0,y),Vector2(15,0),5.,Color("ffdb90",alpha))
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
   if age>=0.:
    fx.glint(h,point,41.,c,alpha)
    fx.sparks(h,point,age*40.,c,15,-PI*.5,1.5,7.,.36)
    sprite(h,3,point,162.,age,.76,0.,.46)



func singularity(h,fx,center,age):
 if age<-.25 or age>.85:return
 var u=clampf(age/.8,0.,1.)
 var a=env*(1.-smoothstep(.07,.78,age))
 var violet=Color("976aff")
 var ice=Color("c5eeff")
 var pinch=1.-smoothstep(-.25,.045,age)
 fx.halo(h,center,270.*a,violet,a*.9)
 if pinch>.001:
  h.draw_circle(center,68.*pinch,Color("09041b",a),true,-1,true)
  h.draw_arc(center,69.*pinch,0.,TAU,80,Color(ice,a),3.,true)
 if age<0.:return
 var release=1.-pow(1.-u,3.)
 fx.glint(h,center,136.,ice,a*exp(-age*9.),-.23)
 for i in 3:
  var r=8.+release*(175.+i*72.)
  h.draw_set_transform(center,-.22+i*.15,Vector2(1.,[.26,.74,.19][i]))
  h.draw_arc(Vector2.ZERO,r,0.,TAU,128,Color(ice if i==0 else violet,a*.83),4.-i,true)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 for i in 106:
  var dir=Vector2.from_angle(i*2.4+release*.74)
  var pos=center+dir*(8.+release*(53.+fposmod(i*137.3,262.)))*Vector2(1.,.73)
  fx.facet(h,pos,dir*(6.+i%15)*a,1.+i%3,Color(ice if i%3 else violet,a))
  if i%4==0:fx.halo(h,pos,18.,violet,a*.6)

func wind_field(h,fx,f,back):
 var age=secs-first
 var a=env*smoothstep(-.98,-.21,age)*(1.-smoothstep(last+.04,last+.42,secs))
 if a<.001:return
 var tip=f.get("live_tip",Vector2(742,431))
 if back:
  # Broad, curved gusts pass behind the combatants at several depths.
  for i in 43:
   var u=fposmod(secs*(.49+i%5*.086)+i*.618,1.)
   var x=1580.-u*1960.
   var y=fposmod(i*191.73,770.)-35.+sin(i+secs*2.1)*65.
   var p=Vector2(x,y)
   h.draw_set_transform(p,-.16+.17*sin(i+secs),Vector2(1.,.18+i%4*.042))
   fx.halo(h,Vector2.ZERO,240.+i%6*39.,Color("ff9473"),.24*a*sin(PI*u))
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
   var path=PackedVector2Array()
   for j in 18:
    var v=j/17.
    path.append(p+Vector2(v*(212.+i%7*39.),32.*sin(i*7.+v*2.9+secs*3.)-v*45.))
   h.draw_polyline(path,Color("ffd6b0",a*.28*sin(PI*u)),1.+i%3*.65,true)
  return
 var extent=650.
 for p in places:extent=maxf(extent,p.x+96.)
 for i in 330:
  var u=fposmod(i*.61803+secs*(.69+.055*(i%9)),1.)
  var y=26.+fposmod(i*173.51,635.)+sin(i*7.+secs*4.+u*7.)*39.
  var dest=Vector2(extent-(extent+65.)*u,y)
  var p=tip.lerp(dest,smoothstep(0.,.36,u))
  var d=Vector2(-1.,.12*sin(i+secs*6.))
  var alpha=a*sin(u*PI)
  fx.facet(h,p,d*(3.+i%14),1.1+i%4*.32,Color("ffefce",alpha))
  if i%3==0:fx.halo(h,p,16.+i%5*5.,Color("ff9968"),alpha*.57)

