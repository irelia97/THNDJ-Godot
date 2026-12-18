extends RefCounted
# Each channel owns a serializable cursor. Host callbacks handle rendering and sound.
var pages=JSON.parse_string(FileAccess.get_file_as_string("res://assets/commands.json"))
# Score counters from MOD System.rxdata. Exclude flags and mercenary contribution.
const SCORES=[40,41,42,43,44,45,46,47,48,50,76,77,78,79,80,81]
signal score_gained(points)
func write_variable(s,n,value):
 var key=str(int(n))
 var old=s.variables.get(key,0)
 s.variables[key]=value
 if int(n) in SCORES and value>old:score_gained.emit(int(value-old))
func cursor(key):
 return {"key":key,"pc":0,"wait":0.0,"answers":{},"done":false,"error":"","transfer":[]}
func fault(f,at,code,reason):
 f.error="%s #%d code=%d %s"%[f.key,at,code,reason]
 f.done=true
 push_warning(f.error)
func seek(f,ls,depth,targets):
 while f.pc<ls.size():
  var c=ls[int(f.pc)]
  if c[1]==depth and int(c[0]) in targets:return
  f.pc+=1
 fault(f,int(f.pc),-1,"missing branch terminator")
func tick(f,s,dt,emit=Callable()):
 if f.done or f.has("prompt") or f.has("voice"):return
 f.wait-=dt
 var ls=pages[f.key]
 for budget in 1024:
  if f.wait>0.000001:return
  if f.pc>=ls.size():
   f.done=true
   return
  var at=int(f.pc)
  var c=ls[at]
  var code=int(c[0])
  var depth=int(c[1])
  var p=c[2]
  var level=str(depth)
  f.pc=at+1
  match code:
   0,118,404,412,604:pass
   101:
    var lines=[p[0]]
    while f.pc<ls.size() and ls[f.pc][0]==401:
     lines.append(ls[f.pc][2][0])
     f.pc+=1
    f.prompt={"lines":lines,"at":at,"options":[]}
    if f.pc<ls.size() and ls[f.pc][0]==102:
     f.prompt.options=ls[f.pc][2][0]
     f.prompt.level=level
     f.pc+=1
    f.wait=0.
    return
   102:
    f.prompt={"lines":[],"at":at,"options":p[0],"level":level}
    f.wait=0.
    return
   104:s.message_style=p
   106:f.wait+=p[0]/20.
   111:
    var yes=false
    match int(p[0]):
     0:yes=s.flags.get(str(int(p[1])),0)==1-p[2]
     1:
      if p[2]!=0 or p[4]!=4:
       fault(f,at,code,str(p))
       return
      yes=s.variables.get(str(int(p[1])),0)<p[3]
     5:
      if not f.has("slot") or p[2]!=1:
       fault(f,at,code,str(p))
       return
      yes=p[1]>=0 and p[1]<s.foes.size() and s.foes[int(p[1])].effects.has(str(int(p[3])))
     12:
      if not f.has("slot") or p[1] not in ["$触发公共事件的角色站位排序 == 1","$触发公共事件的角色站位排序 == 2","$触发公共事件的角色站位排序 == 3","$触发公共事件的角色站位排序 == 4"]:
       fault(f,at,code,str(p))
       return
      yes=int(f.slot)+1==int(p[1].right(1))
     2:yes=s.get("self_switches",{}).get(self_key(f,p[1]),0)==1-p[2]
     _:
      fault(f,at,code,"condition "+str(p))
      return
    if not yes:
     seek(f,ls,depth,[411,412])
     f.pc+=1
   411:seek(f,ls,depth,[412])
   402:
    if f.answers.get(level,-1)!=p[0]:seek(f,ls,depth,[402,404])
   119:
    var target=ls.find_custom(func(x):return x[0]==118 and x[2][0]==p[0])
    if target<0:
     fault(f,at,code,"label "+str(p))
     return
    f.pc=target+1
   121:
    for n in range(int(p[0]),int(p[1])+1):s.flags[str(n)]=1-int(p[2])
   122:
    if p[3]!=0 or int(p[2]) not in [0,1,2]:
     fault(f,at,code,"operand "+str(p))
     return
    for n in range(int(p[0]),int(p[1])+1):
     var old=s.variables.get(str(n),0)
     write_variable(s,n,[p[4],old+p[4],old-p[4]][int(p[2])])
   123:
    if not s.has("self_switches"):s.self_switches={}
    s.self_switches[self_key(f,p[0])]=1-int(p[1])
   134:s.save_disabled=p[0]==0
   135:s.menu_disabled=p[0]==0
   201:
    if p[0]!=0:
     fault(f,at,code,"variable transfer")
     return
    f.transfer=p.slice(1)
    f.wait=0.
    return
   301:
    if not f.has("result"):
     fault(f,at,code,"missing battle result")
     return
   601,602,603:
    if f.result!=code-601:seek(f,ls,depth,[601,602,603,604])
   126,312,313,332,333,339,340:
    if not f.has("slot") or not emit.is_valid() or not emit.call(code,p):
     fault(f,at,code,str(p))
     return
    if code==339 and f.has("pending"):return
   355:
    var ruby=p[0]
    while f.pc<ls.size() and ls[f.pc][0]==655:
     ruby+="\n"+ls[f.pc][2][0]
     f.pc+=1
    if f.key=="009/1/1" and at in [9,19] and ruby.begins_with("show_text("):
     f.voice=at
     f.wait=0.
     return
    match ruby:
     "Talent.杀意回复提升行动力效果(\n$触发公共事件的角色,true)":
      if f.key!="CommonEvents/10" or not emit.is_valid():
       fault(f,at,code,ruby)
       return
      emit.call(355,p)
     "chat",'chat(0,"nil")':s.chat=ruby
     "$game_settings.can_jump = true":s.can_jump=true
     _:
      fault(f,at,code,ruby)
      return
   221,222,246:
    if f.key!="002/12/1" or not emit.is_valid():
     fault(f,at,code,str(p))
     return
    emit.call(code,p)
    if code==222:f.wait+=41./40. # 072 advances PC, 192 performs a 40-frame transition
   223,224,231,232,235,241,242,249,250:
    if not emit.is_valid():
     fault(f,at,code,"missing output")
     return
    emit.call(code,p)
   _:
    fault(f,at,code,"unsupported")
    return
  if f.done:return
 fault(f,int(f.pc),-1,"instruction budget")
func self_key(f,letter):
 return f.key.get_slice("/",0)+"/"+f.key.get_slice("/",1)+"/"+letter
func answer(f,index=0):
 if not f.has("prompt"):return
 if f.prompt.options.size():
  if index<0 or index>=f.prompt.options.size():return
  f.answers[f.prompt.level]=index
 f.erase("prompt")
