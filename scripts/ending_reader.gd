extends RefCounted
# Read-only Ruby Marshal 4.8 subset for Scene_Load_Ending. Never construct
# game objects or follow references. Keep only the fields used by the gate.
var bytes:PackedByteArray
var cursor=0
var bad=false
var symbols=[]
var budget=1500000

func byte():
 if cursor>=bytes.size():
  bad=true
  return 0
 cursor+=1
 return bytes[cursor-1]

func number():
 var size=byte()
 if size>=128:size-=256
 if abs(size)>4:return size-5*signi(size)
 var n=0
 for i in abs(size):n|=byte()<<(8*i)
 return n-(1<<(-8*size)) if size<0 else n

func count():
 var n=number()
 if n<0 or n>bytes.size()-cursor:
  bad=true
  return 0
 return n

func value(depth=0,collect=false):
 budget-=1
 if bad or depth>96 or budget<0:
  bad=true
  return null
 var tag=String.chr(byte())
 match tag:
  "0":return null
  "T":return true
  "F":return false
  "i":return number()
  "@":
   number()
   return null
  ":":
   var n=count()
   var key=bytes.slice(cursor,cursor+n).get_string_from_ascii() if n<=64 else ""
   cursor+=n
   symbols.append(key)
   return key
  ";":
   var i=number()
   if i>=0 and i<symbols.size():return symbols[i]
   bad=true
  '"',"f","u","l":
   if tag=="u":value(depth+1)
   if tag=="l":byte()
   var n=count()
   cursor+=n*(2 if tag=="l" else 1)
   if cursor>bytes.size():bad=true
  "U":
   value(depth+1)
   value(depth+1)
  "[":
   var entries={}
   for i in count():
    var v=value(depth+1)
    if bad:return null
    if collect and i in [210,211,400,455]:entries[i]=v
   if collect:return entries
  "o","{","}","I":
   var obj={}
   if tag=="o":obj.kind=value(depth+1)
   if tag=="I":value(depth+1)
   for i in count():
    var key=value(depth+1)
    var keep=depth==0 and key in ["@data","@game_round"]
    var v=value(depth+1,keep)
    if bad:return null
    if keep:obj[key]=v
   if tag=="}":value(depth+1)
   if depth==0:return obj
  _:bad=true
 return null

func read(file):
 var stream=FileAccess.open(file,FileAccess.READ)
 if not stream or stream.get_length()>16777216:return {}
 bytes=stream.get_buffer(stream.get_length())
 var roots=[]
 var classes=["Game_System","Game_Switches","Game_Variables","Game_SelfSwitches","Game_Screen","Game_Actors","Game_Party","Game_Troop","Game_Map","Game_Player"]
 for i in 12:
  if byte()!=4 or byte()!=8:return {}
  symbols.clear()
  var root=value()
  if bad:return {}
  if i>=2 and (not root is Dictionary or root.get("kind")!=classes[i-2]):return {}
  roots.append(root)
 var flags=roots[3].get("@data")
 var vars=roots[4].get("@data")
 var cycle=roots[8].get("@game_round")
 if cursor!=bytes.size() or not roots[1] is int or not cycle is int or cycle<0:return {}
 if not flags is Dictionary or not vars is Dictionary or not flags.has(211):return {}
 if flags[211]!=null and not flags[211] is bool:return {}
 return {"flags":{"211":int(flags[211]==true),"210":int(flags.get(210)==true),"455":int(flags.get(455)==true)},"variables":{"400":vars.get(400)},"game_round":cycle,"seconds":roots[1]/40}
